local addonName, Tithe = ...
local frame = CreateFrame("Frame")
local balance, lastLootLine

local function say(message)
    print("|TInterface\\AddOns\\GuildTithe\\Art\\FishKing.tga:16:16|t |cffffcf85Blood Shrine|r  " .. message)
end

function Tithe.money(amount)
    if amount == 0 then return "0c" end
    local coins = C_CurrencyInfo.GetCoinTextureString(math.abs(amount))
    return amount < 0 and "-" .. coins or coins
end

-- Check on login, before transactions, and while the panel is open.
function Tithe.sync()
    local db, now = GuildTitheDB, GetServerTime()
    local changed = false
    if not db.daily.endsAt or now >= db.daily.endsAt then
        Tithe.advance(db, "daily", now, C_DateAndTime.GetSecondsUntilDailyReset())
        changed = true
    end
    if not db.weekly.endsAt or now >= db.weekly.endsAt then
        Tithe.advance(db, "weekly", now, C_DateAndTime.GetSecondsUntilWeeklyReset())
        changed = true
    end
    return changed
end

function Tithe.showGoals(db)
    return not db.hideGoals and db.rate > 0
end

local function status(scope)
    local db = GuildTitheDB
    scope = scope or "total"
    local donated = Tithe.money(Tithe.period(db, scope).paid)
    local line = Tithe.periodNames[scope] .. "  •  " .. donated .. " offered"
    if Tithe.showGoals(db) then
        line = line .. "  •  " .. Tithe.money(Tithe.due(db, nil, scope)) .. " to your goal"
    end
    say(line)
end

function Tithe.announceDeposit(amount)
    say("Your offering of " .. Tithe.money(amount) .. " reached the guild bank. May your nets be full.")
end

local function help()
    say("/shrine opens the Fish King's Blood Shrine. /shrine offerings shows your gifts.")
    say("/tithe daily, /tithe weekly and /tithe total show your personal totals.")
    say("Choose your rate with /tithe rate 10 and your income with /tithe basis gross, net or loot.")
    say("/tithe reminders on or off controls private guild bank reminders.")
    say("Deposits count automatically. /tithe paid 2g5s corrects a missed gift.")
    say("Class spells reduce earnings automatically. /shrine spells 2g marks a missed cost.")
    say("/tithe exclude 1g removes a transfer. /tithe undo reverses your last manual edit.")
    say("/tithe reset daily, weekly, total or all lets you start a goal over.")
end

function Tithe.change(action, value)
    Tithe.sync()
    local db = GuildTitheDB
    if action == "rate" then
        local rate = Tithe.parseRate(value)
        if not rate then return "Use 0 to 100 percent, with up to two decimal places." end
        db.rate = rate
    elseif action == "basis" then
        if not Tithe.labels[value] then return "Choose gross, net or loot." end
        db.basis = value
    elseif action == "reminders" or action == "goals" then
        if value ~= "on" and value ~= "off" then return "Choose on or off." end
        if action == "reminders" then db.reminders = value == "on"
        else db.hideGoals = value == "off" end
    elseif action == "reset" then
        local scope = value:match("^(%a+)%s+confirm$")
        if scope == "all" or Tithe.periodNames[scope] then
            Tithe.resetGoal(db, scope)
        elseif value == "confirm" then
            -- Preserve the original new-period command and the lifetime log.
            local fresh = Tithe.newLedger()
            fresh.rate, fresh.basis = db.rate, db.basis
            fresh.reminders, fresh.hideGoals = db.reminders, db.hideGoals
            fresh.minimapAngle = db.minimapAngle
            fresh.history, fresh.lifetime = db.history, db.lifetime
            Tithe.clearRequests()
            GuildTitheDB = fresh
            Tithe.sync()
        else
            return "Use /tithe reset daily, weekly, total or all to choose a goal."
        end
    else
        if action == "paid" or action == "spells" then
            local problem = Tithe.checkManualEntry(action, Tithe.parseCoins(value))
            if problem then return problem end
        end
        local problem = Tithe.record(db, action, value, GetServerTime())
        if problem then return problem end
    end
    Tithe.refresh()
end

SLASH_GUILDTITHE1 = "/tithe"
SLASH_GUILDTITHE2 = "/shrine"
SlashCmdList.GUILDTITHE = function(text)
    local action, value = text:lower():match("^%s*(%S*)%s*(.-)%s*$")
    Tithe.sync()
    if action == "" then
        Tithe.toggle()
    elseif action == "history" or action == "donations" or action == "offerings" then
        Tithe.open("donations")
    elseif action == "settings" then
        Tithe.open("settings")
    elseif action == "status" then
        for _, scope in ipairs(Tithe.scopes) do status(scope) end
    elseif Tithe.periodNames[action] then
        status(action)
    elseif action == "reset" and (value == "" or value == "all" or Tithe.periodNames[value]) then
        Tithe.askReset(value == "" and "all" or value)
    elseif action == "rate" or action == "basis" or action == "paid" or action == "exclude" or action == "spells"
        or action == "reminders" or action == "goals" or action == "reset"
        or (action == "undo" and value == "") then
        local problem = Tithe.change(action, value)
        if problem then say(problem)
        elseif action == "reset" then say("Fresh start. Your offerings are still in the ledger.")
        elseif action == "reminders" then say("Bank reminders turned " .. value .. ".")
        else status() end
    else
        help()
    end
end

frame:RegisterEvent("ADDON_LOADED")
frame:SetScript("OnEvent", function(self, event, arg1, arg2, arg3, ...)
    if event == "ADDON_LOADED" then
        if arg1 ~= addonName then return end
        self:UnregisterEvent(event)
        if GuildTitheDB then
            Tithe.prepare(GuildTitheDB)
        else
            GuildTitheDB = Tithe.newLedger()
            say("Welcome to the Fish King's Blood Shrine. Click the Fish King on your minimap or type /shrine.")
        end
        self:RegisterEvent("PLAYER_ENTERING_WORLD")
        self:RegisterEvent("PLAYER_MONEY")
        self:RegisterEvent("QUEST_TURNED_IN")
        self:RegisterEvent("CHAT_MSG_MONEY")
        self:RegisterEvent("PLAYER_INTERACTION_MANAGER_FRAME_SHOW")
        self:RegisterEvent("PLAYER_INTERACTION_MANAGER_FRAME_HIDE")
        self:RegisterEvent("LEARNED_SPELL_IN_SKILL_LINE")
        return
    end

    local db = GuildTitheDB
    if not balance and event ~= "PLAYER_ENTERING_WORLD" then return end
    Tithe.sync()
    if event == "PLAYER_ENTERING_WORLD" or event == "PLAYER_MONEY" then
        local current = GetMoney()
        if issecretvalue(current) or not current then return end
        local previous = balance
        balance = Tithe.observe(db, balance, current)
        if previous then Tithe.walletChanged(previous - current) end
        if event == "PLAYER_ENTERING_WORLD" then Tithe.initMinimap() end
    elseif event == "PLAYER_INTERACTION_MANAGER_FRAME_SHOW" then
        Tithe.setInteraction(arg1, true)
        if arg1 == Enum.PlayerInteractionType.GuildBanker then
            if db.reminders and Tithe.showGoals(db) and Tithe.due(db) > 0 then status() end
        end
        return
    elseif event == "PLAYER_INTERACTION_MANAGER_FRAME_HIDE" then
        Tithe.setInteraction(arg1, false)
        return
    elseif event == "LEARNED_SPELL_IN_SKILL_LINE" then
        Tithe.spellLearned(arg1, arg2, arg3)
    elseif event == "QUEST_TURNED_IN" then
        if issecretvalue(arg3) or not arg3 or arg3 <= 0 then return end
        Tithe.add(db, "quests", arg3)
    elseif event == "CHAT_MSG_MONEY" then
        if issecretvalue(arg1) or not arg1 then return end
        local line = select(8, ...) -- Chat line ID is event argument 11.
        if line and line > 0 then
            if lastLootLine == line then return end
            lastLootLine = line
        end
        Tithe.add(db, "loot", Tithe.lootAmount(arg1))
    end
    Tithe.refresh()
end)
