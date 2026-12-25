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

local function status(scope, atBank)
    local db = GuildTitheDB
    scope = scope or "total"
    local donated = Tithe.money(Tithe.period(db, scope).paid)
    local line = Tithe.periodNames[scope] .. "  •  " .. donated .. " tribute paid"
    if Tithe.showGoals(db) then
        line = line .. "  •  " .. Tithe.money(Tithe.due(db, nil, scope)) .. " tithe owed"
        if atBank then line = "The Fish King demands his tithe.  " .. line end
    end
    say(line)
end

function Tithe.announceDeposit(amount)
    say("The guild bank received " .. Tithe.money(amount) .. " in tribute. The Fish King bares his teeth.")
end

function Tithe.announceItem(item, updated)
    local gift = ("%d × %s"):format(item.count, item.name)
    local prefix = updated and "Price updated. " or ""
    if item.withdrawal then
        local amount = item.logOnly and "logged only" or Tithe.money(Tithe.itemAmount(item, item.unit)) .. " tribute"
        say(prefix .. "Withdrew " .. gift .. " (" .. amount .. ", " .. item.priceSource .. ").")
        return
    end
    if item.unit > 0 then
        say(prefix .. "The King claims " .. gift .. " for " .. Tithe.money(item.unit * item.count)
            .. " in tribute (" .. item.priceSource .. ").")
    else
        say("The King claims " .. gift .. ". Set its price in /tithe offerings.")
    end
end

local function help()
    say("/shrine opens the King's Ledger. /shrine offerings shows your Blood Offerings.")
    say("Who is the Fish King? Type /shrine king to learn the fate of Saltbell.")
    say("Check the tides with /tithe daily, /tithe weekly or /tithe total.")
    say("Set the King's cut with /tithe rate 10. At 0%, no tithe is owed.")
    say("Choose what the King taxes with /tithe basis gross, net or loot.")
    say("/tithe reminders on or off controls the King's demands at the guild bank.")
    say("/tithe goals off hides the tithe owed and silences bank reminders. Use on to restore them.")
    say("The shrine records tribute automatically. /tithe paid 2g5s adds a missed deposit.")
    say("Click an item in Blood Offerings to set its price. /tithe item 1g adds a missed item's total value.")
    say("/tithe withdraw 1g deducts a missed item withdrawal. /tithe prices opens guild pricing.")
    say("Class spells reduce earnings automatically. /shrine spells 2g marks a missed cost.")
    say("/tithe exclude 1g removes a transfer. /tithe undo reverses your last manual edit.")
    say("Seek a pardon with /tithe reset daily, weekly, total or all. Past tribute stays in the ledger.")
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
            fresh.itemPrices, fresh.itemSerial = db.itemPrices, db.itemSerial
            fresh.pricing = db.pricing
            fresh.afterItem, fresh.daily.afterItem, fresh.weekly.afterItem = db.itemSerial, db.itemSerial, db.itemSerial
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
    elseif action == "settings" or action == "king" or action == "prices" then
        Tithe.open(action)
    elseif action == "status" then
        for _, scope in ipairs(Tithe.scopes) do status(scope) end
    elseif Tithe.periodNames[action] then
        status(action)
    elseif action == "reset" and (value == "" or value == "all" or Tithe.periodNames[value]) then
        Tithe.askReset(value == "" and "all" or value)
    elseif action == "rate" or action == "basis" or action == "paid" or action == "item" or action == "withdraw"
        or action == "exclude" or action == "spells"
        or action == "reminders" or action == "goals" or action == "reset"
        or (action == "undo" and value == "") then
        local problem = Tithe.change(action, value)
        if problem then say(problem)
        elseif action == "reset" then say("The Fish King grants a pardon. Your tribute remains in the King's Ledger.")
        elseif action == "reminders" then say("The Fish King's bank reminders are " .. value .. ".")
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
            say("The Fish King demands his tithe. Click the crowned fish on your minimap or type /shrine to face him.")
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
            if db.reminders and Tithe.showGoals(db) and Tithe.due(db) > 0 then status("total", true) end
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
