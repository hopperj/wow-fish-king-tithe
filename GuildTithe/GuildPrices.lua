local _, Tithe = ...
local Prices = {}
Tithe.prices = Prices

-- One selected TSM source per character. Only price requests and answers
-- travel over GUILD. All movement and accounting stay on the local client.
local prefix = "FishTitheP1"
local frame = CreateFrame("Frame")
local sources = { M = "DBMarket", B = "DBMinBuyout", R = "DBRecent" }
local queue, waiting, recent, heard = {}, {}, {}, {}
local scope, market, registered, lastSend
local nextTick, serial = 0, 0
local function status(text)
    Prices.status = text
    Tithe.refresh()
end

function Prices.settings()
    local db = GuildTitheDB
    db.pricing = db.pricing or { mode = 0, code = "M" }
    return db.pricing
end

function Prices.source()
    return sources[Prices.settings().code]
end

function Prices.available()
    return TSM_API and type(TSM_API.GetCustomPriceValue) == "function"
end

function Prices.read(id, code)
    if not Prices.available() or not sources[code] then return end
    local ok, result = pcall(TSM_API.GetCustomPriceValue, sources[code], "i:" .. id)
    if ok and not issecretvalue(result) and type(result) == "number"
        and result >= 1 and result <= 999999999999 then
        return math.floor(result + 0.5)
    end
end

local function identity()
    if not IsInGuild() then return end
    local guild, _, _, realm = GetGuildInfo("player")
    local faction = UnitFactionGroup("player")
    local id = GetRealmID()
    if issecretvalue(guild) or issecretvalue(realm) or issecretvalue(faction)
        or not guild or not id or id <= 0 or not WOW_PROJECT_ID
        or (faction ~= "Alliance" and faction ~= "Horde") then return end
    local tag = WOW_PROJECT_ID .. "." .. id .. "." .. faction:sub(1, 1)
    return guild .. "/" .. (realm or "") .. "/" .. tag, tag
end

local function clear()
    queue, waiting, recent, heard = {}, {}, {}, {}
    frame:SetScript("OnUpdate", nil)
    Prices.status = nil
    Prices.displayID = nil
end

local function mode()
    if Prices.settings().mode == 0 then return 0 end
    local key, tag = identity()
    if key ~= scope then
        clear()
        scope, market = key, tag
    end
    local cfg = Prices.settings()
    if not key or key ~= cfg.guild then return 0 end
    return cfg.mode
end
Prices.mode = mode

local function success(value, enum)
    if value == false then return false end
    if type(value) == "number" then return value == (enum and enum.Success or 0) end
    return true -- older clients can return nil on success
end

local function connect()
    if registered then return true end
    if not C_ChatInfo or not C_ChatInfo.RegisterAddonMessagePrefix or not C_ChatInfo.SendAddonMessage then return end
    local ok, result = pcall(C_ChatInfo.RegisterAddonMessagePrefix, prefix)
    registered = ok and (success(result, Enum.RegisterAddonMessagePrefixResult)
        or (C_ChatInfo.IsAddonMessagePrefixRegistered and C_ChatInfo.IsAddonMessagePrefixRegistered(prefix)))
    if registered then frame:RegisterEvent("CHAT_MSG_ADDON") end
    return registered
end

function Prices.configure(newMode, code)
    local cfg = Prices.settings()
    local key = identity()
    if newMode > 0 and not key then return status("Join a guild before enabling price sharing.") end
    if newMode > 0 and not connect() then return status("Guild messaging unavailable.") end
    clear()
    cfg.mode, cfg.guild, cfg.code = newMode, key, code or cfg.code
    mode()
    Tithe.refresh()
end

local function trim(tbl, now, max)
    local n = 0
    for k, v in pairs(tbl) do
        if v.expires <= now then tbl[k] = nil else n = n + 1 end
    end
    return n < max
end

-- Saved per character, separate from the ephemeral network queue. Keep one
-- observation per original reporter, ordered newest first. Never use relay
-- arrival time for ordering. Equal times preserve the previous winner.
local function bookKey(id)
    return scope .. "/" .. Prices.settings().code .. "/" .. id
end

local function saveReport(id, record)
    local cfg = Prices.settings()
    cfg.reports = cfg.reports or {}
    local book, key = cfg.reports, bookKey(id)
    local rows = book[key]
    if not rows then
        -- Bound disk usage even if a listener sees many different items.
        if (cfg.keys or 0) >= 1000 then
            local oldest
            for k, list in pairs(book) do
                if not oldest or list[1].time < book[oldest][1].time then oldest = k end
            end
            if oldest then book[oldest] = nil end
        else
            cfg.keys = (cfg.keys or 0) + 1
        end
        rows = {}
        book[key] = rows
    end
    for i, prior in ipairs(rows) do
        if prior.sender == record.sender then
            if prior.time >= record.time then return rows[1] end
            table.remove(rows, i)
            break
        end
    end
    local pos = #rows + 1
    while pos > 1 and rows[pos - 1].time < record.time do pos = pos - 1 end
    table.insert(rows, pos, record)
    rows[33] = nil
    return rows[1]
end

function Prices.reports(id)
    if mode() == 0 then return end
    local book = Prices.settings().reports
    return book and book[bookKey(id)]
end

function Prices.cached(id, automatic)
    if automatic and mode() < 2 then return end
    local rows = Prices.reports(id)
    return rows and rows[1]
end

local function playerName()
    local name = UnitName("player")
    local realm = GetNormalizedRealmName and GetNormalizedRealmName()
    return realm and realm ~= "" and (name .. "-" .. realm) or name
end

function Prices.localReport(id)
    local unit = Prices.read(id, Prices.settings().code)
    if not unit then return end
    local report = { unit = unit, sender = playerName(), time = GetServerTime(), own = true }
    if mode() > 0 then saveReport(id, report) end
    return report
end

local function describe(id, report)
    local via = report.via and (" via " .. report.via) or ""
    return ("Item %d   %s each   %s%s\nTSM read %s"):format(id,
        Tithe.money(report.unit), report.sender, via, date("%Y-%m-%d %H:%M:%S", report.time))
end

-- A pending request can belong to several separate stacks. Apply one
-- quote to each original entry only while its automatic price is untouched.
function Prices.cancel(entry)
    local w = waiting[entry.item.id]
    if w then
        w.entries[entry] = nil
        if not next(w.entries) and not w.preview and not w.sent then
            waiting[entry.item.id] = nil
            recent["Q" .. entry.item.id] = nil
        end
    end
end

local function tick()
    local now = GetTime()
    if now < nextTick then return end
    nextTick = now + 0.2
    local m = mode()
    if m == 0 then return clear() end
    for id, w in pairs(waiting) do
        if w.expires <= now then
            waiting[id] = nil
            if not w.answered then
                local prior = Prices.cached(id)
                status(prior and describe(id, prior) or ("No guild reply for item " .. id .. ". Kept the existing price."))
            end
        end
    end
    if not next(waiting) and not queue[1] then frame:SetScript("OnUpdate", nil) return end
    if lastSend and now - lastSend < 1 then return end
    for i, job in ipairs(queue) do
        if now >= job.ready then
            table.remove(queue, i)
            local w = waiting[job.id]
            if job.expires <= now or job.scope ~= scope then return end
            if job.kind == "Q" then
                if m < 2 or not w or w.token ~= job.token or (not w.preview and not next(w.entries)) then return end
            elseif m ~= 3 then return end
            local report = job.report
            -- P retains the original direct-response format. H is a historical
            -- answer. Old builds ignore H instead of interpreting it as fresh.
            local stamp = job.kind == "P" and report.time or GetServerTime()
            local text = table.concat({"1", job.kind, market, stamp, job.token,
                job.id, Prices.settings().code, report and report.unit or 0}, "|")
            if job.kind == "H" then
                text = text .. "|" .. report.time .. "|" .. report.sender
            end
            if #text > 220 then return end
            lastSend = now
            local ok, result = pcall(C_ChatInfo.SendAddonMessage, prefix, text, "GUILD")
            if not ok or not success(result, Enum.SendAddonMessageResult) then
                if job.kind == "Q" then waiting[job.id] = nil end
                return status("Message failed. Kept the existing price.")
            end
            if job.kind == "Q" then
                w.sent, w.expires = true, now + 20
                local saved = Prices.cached(job.id)
                status(saved and describe(job.id, saved) or ("Requested item " .. job.id .. ". Waiting up to 20 seconds."))
            else
                status("Answered a guild request for item " .. job.id .. ".")
            end
            return
        end
    end
end

local function enqueue(kind, id, token, report)
    if #queue >= 30 then return end
    local now = GetTime()
    local delay = kind == "Q" and 0 or ((kind == "H" and 3 or 0.5) + math.random() * 2)
    queue[#queue + 1] = { kind = kind, id = id, report = report, token = token, scope = scope,
        ready = now + delay, expires = now + (report and 14 or 35) }
    frame:SetScript("OnUpdate", tick)
    return true
end

function Prices.request(entry, previewID)
    if mode() < 2 then return end
    if not connect() then return status("Guild messaging unavailable.") end
    local id, now = previewID or entry.item.id, GetTime()
    local w = waiting[id]
    if not w or w.expires <= now then
        local key = "Q" .. id
        if not trim(recent, now, 200) or recent[key] then
            if previewID or not Prices.cached(id) then status("Please wait before requesting again.") end
            return
        end
        serial = serial + 1
        local token = GetServerTime() .. "-" .. math.random(100000, 999999) .. "-" .. serial
        if not enqueue("Q", id, token) then return status("Price queue full. Try again shortly.") end
        w = { token = token, entries = {}, expires = now + 35 }
        waiting[id], recent[key] = w, { expires = now + 60 }
    end
    if entry then w.entries[entry] = true else w.preview = true end
    return true
end

function Prices.lookup(text)
    local id = tonumber(text:match("^%s*(%d+)%s*$") or text:match("item:(%d+)"))
    if not id or id < 1 or id > 9999999 then return status("Enter an item ID, for example 4306.") end
    Prices.displayID = id
    local record = Prices.localReport(id) or Prices.cached(id)
    if record then
        if mode() >= 2 and not waiting[id] then Prices.request(nil, id) end
        return status(describe(id, record))
    end
    if mode() < 2 then return status("No cached report. Select Query or Share to ask the guild.") end
    if Prices.request(nil, id) then status("Queued guild request for item " .. id .. ".") end
end

local function receive(body, channel, sender)
    if issecretvalue(body) or issecretvalue(channel) or issecretvalue(sender)
        or channel ~= "GUILD" or type(body) ~= "string" or #body > 220
        or type(sender) ~= "string" or #sender > 100 then return end
    local m = mode()
    if m == 0 or sender:match("^[^-]+") == UnitName("player") then return end
    local kind, tag, stamp, token, id, code, price, extra = body:match(
        "^1|([QPH])|(%d+%.%d+%.[AH])|(%d+)|(%d+%-%d+%-%d+)|(%d+)|([MBR])|(%d+)(.*)$")
    if not kind or tag ~= market or #token > 32 or #id > 7 or #stamp > 10 or #price > 12
        or code ~= Prices.settings().code or (kind ~= "H" and extra ~= "") then return end
    id, stamp, price = tonumber(id), tonumber(stamp), tonumber(price)
    local age, now = GetServerTime() - stamp, GetTime()
    if id < 1 or age < -2 or age > 30 then return end
    -- Small client clock differences must not create future observations.
    stamp = math.min(stamp, GetServerTime())
    if kind == "Q" then
        if m ~= 3 or price ~= 0 or #queue >= 30 then return end
        local key = sender .. "/" .. id
        if not trim(recent, now, 200) or recent[key] or recent[sender] then return end
        recent[key], recent[sender] = { expires = now + 60 }, { expires = now + 0.8 }
        if trim(heard, now, 100) then heard[token] = { id = id, expires = now + 20 } end
        local direct = Prices.localReport(id)
        local best = direct or Prices.cached(id)
        if best then enqueue(direct and "P" or "H", id, token, best) end
        return
    end
    if price < 1 then return end
    local record = { unit = price, sender = sender, time = stamp }
    if kind == "H" then
        local observed, origin = extra:match("^|(%d+)|([^|%c%s]+)$")
        if not observed or #observed > 10 or #origin > 100 then return end
        observed = tonumber(observed)
        if observed < 1 or observed > stamp or origin == playerName() then return end
        record.time, record.sender, record.via = observed, origin, sender
    end
    local w = waiting[id]
    local requested = w and w.sent and w.token == token and w.expires > now
    if not requested then
        if m == 3 then
            for i = #queue, 1, -1 do
                local job = queue[i]
                if job.report and job.id == id and job.token == token and record.time >= job.report.time
                    and (job.kind == "H" or (kind == "P" and job.report.unit == price)) then
                    table.remove(queue, i)
                end
            end
        end
        -- Sharing peers can remember a response to another player's observed
        -- request. Only replies to our own request can touch our ledger.
        local query = heard[token]
        if m ~= 1 and not (m == 3 and query and query.id == id and query.expires > now) then return end
    end
    local best = saveReport(id, record)
    if requested then
        -- Keep the window open. A slower answer can carry a newer price.
        w.answered = true
        Tithe.sync()
        for entry in pairs(w.entries) do
            if Tithe.applyGuildPrice(entry, best) then Tithe.announceItem(entry.item, true) end
        end
    end
    if requested or m == 1 or Prices.displayID == id then
        Prices.displayID = id
        status(describe(id, best))
    end
end

frame:RegisterEvent("PLAYER_ENTERING_WORLD")
frame:RegisterEvent("PLAYER_GUILD_UPDATE")
frame:SetScript("OnEvent", function(_, event, tag, ...)
    if not GuildTitheDB then return end
    if event == "CHAT_MSG_ADDON" then
        if not issecretvalue(tag) and tag == prefix then receive(...) end
    else
        if mode() > 0 and not connect() then status("Guild messaging unavailable.") end
        Tithe.refresh()
    end
end)
