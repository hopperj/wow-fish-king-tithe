local _, Tithe = ...
local Prices = {}
Tithe.prices = Prices

-- One selected TSM source per character. Only price requests and answers
-- travel over GUILD. All movement and accounting stay on the local client.
local prefix = "FishTitheP1"
local frame = CreateFrame("Frame")
local sources = { M = "DBMarket", B = "DBMinBuyout", R = "DBRecent" }
local queue, waiting, cache, recent = {}, {}, {}, {}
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
    queue, waiting, cache, recent = {}, {}, {}, {}
    frame:SetScript("OnUpdate", nil)
    Prices.status = nil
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

function Prices.cached(id, requested)
    if mode() == 0 then return end
    local record = cache[id]
    if record and record.expires > GetTime() and (not requested or record.requested) then return record end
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
            status("No guild reply for item " .. id .. ". Kept the existing price.")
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
            elseif m ~= 3 or not Prices.available() then return end
            local text = table.concat({"1", job.kind, market, GetServerTime(), job.token,
                job.id, Prices.settings().code, job.price or 0}, "|")
            lastSend = now
            local ok, result = pcall(C_ChatInfo.SendAddonMessage, prefix, text, "GUILD")
            if not ok or not success(result, Enum.SendAddonMessageResult) then
                if job.kind == "Q" then waiting[job.id] = nil end
                return status("Message failed. Kept the existing price.")
            end
            if job.kind == "Q" then
                w.sent, w.expires = true, now + 20
                status("Requested item " .. job.id .. ". Waiting up to 20 seconds.")
            else
                status("Answered a guild request for item " .. job.id .. ".")
            end
            return
        end
    end
end

local function enqueue(kind, id, token, price)
    if #queue >= 30 then return end
    local now = GetTime()
    queue[#queue + 1] = { kind = kind, id = id, price = price, token = token, scope = scope,
        ready = now + (price and (0.5 + math.random() * 2) or 0), expires = now + (price and 14 or 35) }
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
        if not trim(recent, now, 200) or recent[key] then return status("Please wait before requesting again.") end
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
    local record = Prices.cached(id)
    if record then
        return status(("Item %d from %s, %s each (%ds ago)"):format(id, record.sender,
            Tithe.money(record.unit), math.max(0, GetServerTime() - record.time)))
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
    local kind, tag, stamp, token, id, code, price = body:match(
        "^1|([QP])|(%d+%.%d+%.[AH])|(%d+)|(%d+%-%d+%-%d+)|(%d+)|([MBR])|(%d+)$")
    if not kind or tag ~= market or #token > 32 or #id > 7 or #stamp > 10 or #price > 12
        or code ~= Prices.settings().code then return end
    id, stamp, price = tonumber(id), tonumber(stamp), tonumber(price)
    local age, now = GetServerTime() - stamp, GetTime()
    if id < 1 or age < -5 or age > 30 then return end
    if kind == "Q" then
        if m ~= 3 or price ~= 0 or not Prices.available() or #queue >= 30 then return end
        local key = sender .. "/" .. id
        if not trim(recent, now, 200) or recent[key] or recent[sender] then return end
        recent[key], recent[sender] = { expires = now + 60 }, { expires = now + 0.8 }
        local unit = Prices.read(id, code)
        if unit then enqueue("P", id, token, unit) end
        return
    end
    if price < 1 then return end
    local w = waiting[id]
    local requested = w and w.sent and w.token == token and w.expires > now
    if not requested then
        if m == 3 then
            for i = #queue, 1, -1 do
                local job = queue[i]
                if job.kind == "P" and job.id == id and job.token == token and job.price == price then
                    table.remove(queue, i)
                end
            end
        end
        if m ~= 1 then return end
    end
    if not trim(cache, now, 100) and not cache[id] then
        if not requested then return end
        cache[next(cache)] = nil
    end
    if not requested and cache[id] and cache[id].time >= stamp then return end
    local record = { unit = price, sender = sender, time = stamp, requested = requested or false, expires = now + 300 }
    cache[id] = record
    if requested then
        waiting[id] = nil
        Tithe.sync()
        for entry in pairs(w.entries) do
            if Tithe.applyGuildPrice(entry, record) then Tithe.announceItem(entry.item, true) end
        end
    end
    status(("Item %d from %s, %s each"):format(id, sender, Tithe.money(price)))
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
