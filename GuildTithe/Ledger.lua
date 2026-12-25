local _, Tithe = ...

Tithe.bases = { "gross", "net", "loot" }
Tithe.labels = { gross = "Gross income", net = "Net income", loot = "Loot + quests" }
Tithe.scopes = { "daily", "weekly", "total" }
Tithe.periodNames = { daily = "Daily", weekly = "Weekly", total = "Total" }

local function counters()
    return { received = 0, spent = 0, loot = 0, quests = 0, excluded = 0, paid = 0,
        itemPaid = 0, training = 0 }
end

function Tithe.period(db, scope)
    if not scope or scope == "total" then return db end
    return db[scope]
end

local function wasWithdrawal(entry)
    return entry.source == "withdraw" or (entry.item and entry.item.withdrawal)
end

-- In 0.11.0 automatic entries have serials, but manual corrections do not.
-- Walk back to the saved serial and balance to find the active part of the
-- history. At a tied boundary prefer the shorter span to avoid extra credit.
local function pastDeductions(db, boundary, paid, itemPaid)
    local serial, restore = db.itemSerial, 0
    for i = #db.history, 1, -1 do
        if serial == boundary and paid == 0 and (not itemPaid or itemPaid == 0) then break end
        local entry = db.history[i]
        if entry.serial then
            if boundary and entry.serial <= boundary then break end
            serial = entry.serial - 1
        end
        if wasWithdrawal(entry) then restore = restore - entry.amount end
        paid = paid - entry.amount
        if itemPaid and (entry.source == "item" or entry.source == "withdraw") then
            itemPaid = itemPaid - entry.amount
        end
    end
    return restore
end

local function removeWithdrawals(db)
    if db.pricing then db.pricing.logOnly = nil end
    -- The last manual correction still has exact period and reset markers.
    local lastGift = db.last and db.last.index and db.history[db.last.index]
    if lastGift and lastGift.source == "withdraw" then
        Tithe.record(db, "undo")
    end
    local kept = {}
    for i, entry in ipairs(db.history) do
        if wasWithdrawal(entry) then
            db.lifetime = db.lifetime - entry.amount
        else
            kept[#kept + 1] = entry
            if db.last and db.last.index == i then db.last.index = #kept end
        end
    end
    if #kept == #db.history then return end
    for _, scope in ipairs(Tithe.scopes) do
        local p = Tithe.period(db, scope)
        local restore = pastDeductions(db, p.afterItem, p.paid, p.itemPaid)
        if p.start then
            local since = pastDeductions(db, p.start.afterItem, p.paid - p.start.paid)
            p.start.paid = p.start.paid + math.max(0, restore - since)
        end
        p.paid, p.itemPaid = p.paid + restore, p.itemPaid + restore
    end
    db.history = kept
end

-- The original saved data had a single donated total and no transaction dates.
function Tithe.prepare(db)
    if not db.history then
        db.history, db.lifetime = {}, db.paid
        if db.paid > 0 then
            db.history[1] = { amount = db.paid, source = "earlier" }
            if db.last and db.last.field == "paid" then db.last.index = 1 end
        end
    end
    db.daily = db.daily or counters()
    db.weekly = db.weekly or counters()
    db.itemPrices = db.itemPrices or {}
    db.itemSerial = db.itemSerial or 0
    -- Older ledgers may predate spell or item tracking.
    for _, scope in ipairs(Tithe.scopes) do
        local p = Tithe.period(db, scope)
        p.training = p.training or 0
        p.itemPaid = p.itemPaid or 0
    end
    if not db.depositsOnly then
        removeWithdrawals(db)
        db.depositsOnly = true
    end
    if db.reminders == nil then db.reminders = false end
    return db
end

function Tithe.newLedger()
    local db = counters()
    db.basis, db.rate = "gross", 1000 -- hundredths of one percent
    return Tithe.prepare(db)
end

-- Store absolute boundaries across reloads. If the server is between reset
-- schedules, retain the new counters until it supplies the next deadline.
function Tithe.advance(db, scope, now, seconds)
    local p = db[scope]
    if p.endsAt and now >= p.endsAt then
        p = counters()
        p.afterItem = db.itemSerial
        db[scope] = p
        if db.last then db.last[scope] = nil end
    end
    if not p.endsAt and seconds and seconds > 0 then p.endsAt = now + seconds end
end

function Tithe.add(db, field, amount)
    db[field] = db[field] + amount
    db.daily[field] = db.daily[field] + amount
    db.weekly[field] = db.weekly[field] + amount
end

function Tithe.donate(db, amount, source, timestamp, item)
    Tithe.add(db, "paid", amount)
    if source == "item" then Tithe.add(db, "itemPaid", amount) end
    db.lifetime = db.lifetime + amount
    local entry = { amount = amount, source = source, time = timestamp, item = item }
    if item then
        db.itemSerial = db.itemSerial + 1
        entry.serial = db.itemSerial
    end
    db.history[#db.history + 1] = entry
    return entry
end

-- A player can set the price after leaving the bank. Sequence numbers keep
-- corrections on the original side of a reset, even in the same second.
function Tithe.reprice(db, entry, unit, source)
    local item = entry.item
    local amount = unit * item.count
    if amount >= 2^53 then return "That stack value is too large." end
    local delta = amount - entry.amount
    entry.amount, item.unit, item.priceSource = amount, unit, source
    db.lifetime = db.lifetime + delta
    for _, scope in ipairs(Tithe.scopes) do
        local p = Tithe.period(db, scope)
        if entry.serial > (p.afterItem or 0) then
            p.paid, p.itemPaid = p.paid + delta, p.itemPaid + delta
            if p.start and entry.serial <= (p.start.afterItem or 0) then
                p.start.paid = p.start.paid + delta
            end
        end
    end
end

-- Keep only the live balance in memory. Money held before login isn't income.
function Tithe.observe(db, previous, current)
    if previous then
        local change = current - previous
        if change > 0 then
            Tithe.add(db, "received", change)
        else
            Tithe.add(db, "spent", -change)
        end
    end
    return current
end

function Tithe.otherExpenses(p)
    -- Only gold offerings left the wallet. Item credit reduces the tithe
    -- without changing net income or how much spending can be reclassified.
    local goldPaid = p.paid - p.itemPaid
    return math.max(0, p.spent - goldPaid - p.training)
end

function Tithe.income(p, basis)
    -- The wallet already includes class training in spent. Split it out so
    -- all three bases deduct it once, before applying the offering rate.
    if basis == "loot" then return p.loot + p.quests - p.training end
    local gross = p.received - p.excluded - p.training
    if basis == "net" then return gross - Tithe.otherExpenses(p) end
    return gross
end

-- A fresh goal starts at the current figures. Keep the underlying income,
-- donations and history intact, even when the player later changes basis.
function Tithe.resetGoal(db, scope)
    for _, name in ipairs(Tithe.scopes) do
        if scope == "all" or scope == name then
            local p = Tithe.period(db, name)
            p.start = { paid = p.paid, afterItem = db.itemSerial }
            for _, basis in ipairs(Tithe.bases) do
                p.start[basis] = Tithe.income(p, basis)
            end
            if db.last then db.last[name .. "Reset"] = true end
        end
    end
end

function Tithe.due(db, basis, scope)
    if db.rate == 0 then return 0 end
    local p = Tithe.period(db, scope)
    basis = basis or db.basis
    local income, paid = Tithe.income(p, basis), p.paid
    if p.start then
        income, paid = income - p.start[basis], paid - p.start.paid
    end
    -- Work in copper. Round once on the running total, even for tiny drops.
    local target = math.floor(math.max(0, income) * db.rate / 10000)
    return math.max(0, target - paid)
end

function Tithe.parseRate(text)
    local whole, fraction = text:match("^(%d+)%.(%d%d?)%%?$")
    if not whole then whole = text:match("^(%d+)%%?$") end
    if not whole then return end
    local rate = tonumber(whole) * 100 + tonumber(((fraction or "") .. "00"):sub(1, 2))
    if rate <= 10000 then return rate end
end

function Tithe.rateText(db)
    return (("%.2f"):format(db.rate / 100):gsub("0+$", ""):gsub("%.$", ""))
end

-- Require explicit units. Accept "2g 4s", "204s" or "20400c", rejecting
-- repeated units, signs and trailing junk instead of guessing the amount.
function Tithe.parseCoins(text)
    local amount, rest = 0, text:lower()
    for _, unit in ipairs({ "g", "s", "c" }) do
        local digits, tail = rest:match("^%s*(%d+)%s*" .. unit .. "(.*)$")
        if digits then
            local multiplier = (unit == "g" and 10000) or (unit == "s" and 100) or 1
            amount = amount + tonumber(digits) * multiplier
            rest = tail
        end
    end
    if rest:match("^%s*$") and amount > 0 and amount < 2^53 then return amount end
end

local function undo(db)
    local last = db.last
    if not last then return "There are no manual edits to undo." end
    for _, name in ipairs(Tithe.scopes) do
        local p = Tithe.period(db, name)
        local delta = name == "total" and last.amount or last[name]
        if delta then
            p[last.field] = p[last.field] - delta
            if last.item then p.itemPaid = p.itemPaid - delta end
            if p.start and last[name .. "Reset"] then
                if last.field == "paid" then
                    p.start.paid = p.start.paid - delta
                    if not last.item then p.start.net = p.start.net - delta end
                elseif last.field == "training" then
                    p.start.gross = p.start.gross + delta
                    p.start.loot = p.start.loot + delta
                else
                    p.start.gross = p.start.gross + delta
                    p.start.net = p.start.net + delta
                end
            end
        end
    end
    if last.index then
        local gift = db.history[last.index]
        gift.amount = gift.amount - last.amount
        if gift.amount == 0 then table.remove(db.history, last.index) end
        db.lifetime = db.lifetime - last.amount
    end
    db.last = nil
end

local function includedReceipts(p)
    return p.received - p.excluded
end

function Tithe.record(db, action, text, timestamp)
    if action == "undo" then return undo(db) end
    local amount = Tithe.parseCoins(text)
    if not amount then return "Enter an amount like 2g 5s or 35c." end

    if action == "exclude" or action == "spells" then
        local field = action == "spells" and "training" or "excluded"
        local available = action == "spells" and Tithe.otherExpenses or includedReceipts
        if amount > available(db) then
            if action == "spells" then return "Only amounts in Other costs can be marked as class spells." end
            return "That exceeds included income."
        end
        db.last = { field = field, amount = amount }
        db[field] = db[field] + amount
        for _, name in ipairs({ "daily", "weekly" }) do
            local p = db[name]
            db.last[name] = math.min(amount, available(p))
            p[field] = p[field] + db.last[name]
        end
    elseif action == "paid" or action == "item" then
        if action == "paid" and amount > Tithe.otherExpenses(db) then
            return "Record a payment after gold has left your bags this period."
        end
        Tithe.donate(db, amount, action == "paid" and "manual" or action, timestamp)
        db.last = { field = "paid", amount = amount, daily = amount, weekly = amount,
            item = action == "item", index = #db.history }
    else
        return "Unknown entry."
    end
end
