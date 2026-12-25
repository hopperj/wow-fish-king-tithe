-- Run with Lua 5.1 from the repository root. No game client required.
local Tithe = {}
assert(loadfile("GuildTithe/Ledger.lua"))("GuildTithe", Tithe)
local db = Tithe.newLedger()
local balance
local function observe(money)
    balance = Tithe.observe(db, balance, money)
end

observe(50000)
assert(db.received == 0 and db.spent == 0)
for copper = 1, 9 do observe(50000 + copper) end
assert(Tithe.due(db) == 0)
observe(50010)
observe(50010)
assert(db.received == 10 and Tithe.due(db) == 1)

-- Simulate reloading the UI with saved totals but no live baseline.
balance = nil
observe(45000)
assert(db.received == 10 and db.spent == 0)
observe(44900)
assert(Tithe.income(db, "net") == -90 and Tithe.due(db, "net") == 0)
assert(Tithe.due(db, "gross") == 1)
assert(Tithe.record(db, "paid", "2s"))
assert(Tithe.record(db, "exclude", "11c"))
assert(not Tithe.record(db, "paid", "3c"))
assert(Tithe.due(db) == 0)
observe(45000)
assert(Tithe.due(db) == 8)
assert(not Tithe.record(db, "undo"))
assert(db.paid == 0 and db.received == 110)
assert(Tithe.record(db, "undo"))

assert(Tithe.parseCoins("1g 2s 3c") == 10203)
assert(Tithe.parseCoins("2G5C") == 20005)
assert(Tithe.parseCoins("120s") == 12000)
for _, amount in ipairs({"", "2", "2g1g", "3g1s!", "1s1g", "0c", "-1c", "2.5g"}) do
    assert(not Tithe.parseCoins(amount), amount)
end
for _, rate in ipairs({"-1", "100.01", "10.001", "1e2", "", "20 percent"}) do
    assert(not Tithe.parseRate(rate), rate)
end
for _, rate in ipairs({"0", "0.01", "1.05", "7.5", "10", "100"}) do
    db.rate = Tithe.parseRate(rate .. "%")
    assert(Tithe.rateText(db) == rate)
end

-- Test numbered arguments, non-English strings, bonus money and icon markup.
YOU_LOOT_MONEY = "Ihr plündert %s."
LOOT_MONEY_SPLIT_GUILD = "Gilde (%2$s), Euer Anteil %1$s."
GOLD_AMOUNT, SILVER_AMOUNT, COPPER_AMOUNT = "%d Gold", "%d Silber", "%d Kupfer"
assert(loadfile("GuildTithe/Loot.lua"))("GuildTithe", Tithe)
assert(Tithe.lootAmount("Ihr plündert 3 Silber, 29 Kupfer.") == 329)
assert(Tithe.lootAmount("Gilde (2 Gold), Euer Anteil 1 Silber.") == 100)
assert(Tithe.lootAmount("Ihr plündert 5|TUI-GoldIcon:14|t 7|TUI-CopperIcon:14|t.") == 50007)
assert(Tithe.lootAmount("Someone loots 2 Gold.") == 0)
print("Ledger, input and loot checks passed")

-- An upgrade preserves existing gifts without fabricating a time for them.
local old = { paid = 2000, spent = 5000, received = 50000, excluded = 0, loot = 9,
    quests = 6000, basis = "net", rate = 1000, last = { field = "paid", amount = 500 } }
Tithe.prepare(old)
Tithe.prepare(old)
assert(old.lifetime == 2000 and #old.history == 1 and old.history[1].source == "earlier")
assert(old.history[1].time == nil and old.daily.paid == 0 and old.weekly.received == 0)
assert(Tithe.due(old) == 2700 and Tithe.due(old, nil, "daily") == 0)
assert(not Tithe.record(old, "undo"))
assert(old.lifetime == 1500 and old.history[1].amount == 1500)

db = Tithe.newLedger()
Tithe.advance(db, "daily", 1000, 100)
Tithe.advance(db, "weekly", 1000, 900)
Tithe.observe(db, 0, 100000)
Tithe.add(db, "quests", 30000)
Tithe.add(db, "loot", 5000)
Tithe.observe(db, 100000, 95000)
Tithe.donate(db, 2000, "bank", 1020)
for _, scope in ipairs(Tithe.scopes) do
    assert(Tithe.due(db, "gross", scope) == 8000)
    assert(Tithe.due(db, "net", scope) == 7700)
    assert(Tithe.due(db, "loot", scope) == 1500)
end
Tithe.resetGoal(db, "daily")
for _, basis in ipairs(Tithe.bases) do assert(Tithe.due(db, basis, "daily") == 0) end
assert(db.daily.paid == 2000 and db.daily.received == 100000)
assert(Tithe.due(db, nil, "weekly") == 8000 and Tithe.due(db) == 8000)
Tithe.observe(db, 95000, 105000)
assert(Tithe.due(db, "net", "daily") == 1000)
assert(Tithe.due(db, "loot", "daily") == 0)
assert(Tithe.due(db) == 9000)
assert(not Tithe.record(db, "paid", "5s", 1030))
assert(Tithe.due(db, "net", "daily") == 550)
Tithe.advance(db, "daily", 1100, 100)
Tithe.donate(db, 100, "bank", 1101)
assert(not Tithe.record(db, "undo"))
assert(db.daily.paid == 100 and db.weekly.paid == 2100 and db.lifetime == 2100)
assert(#db.history == 2 and db.history[2].time == 1101)
assert(db.daily.received == 0 and db.weekly.received == 110000)
Tithe.advance(db, "weekly", 1900, 0)
Tithe.add(db, "received", 20000)
Tithe.advance(db, "weekly", 1901, 900)
assert(db.weekly.received == 20000 and db.weekly.endsAt == 2801)
assert(db.weekly.paid == 0 and db.paid == 2100)
assert(not Tithe.record(db, "exclude", "1g"))
Tithe.resetGoal(db, "all")
assert(not Tithe.record(db, "undo"))
for _, scope in ipairs(Tithe.scopes) do assert(Tithe.due(db, "gross", scope) == 0) end
assert(db.lifetime == 2100 and #db.history == 2)
print("Upgrade, independent goals, rollover and donation history checks passed")

-- A 0.4 ledger can already have active goal baselines and partial periods.
db = Tithe.newLedger()
Tithe.observe(db, 0, 10000)
Tithe.resetGoal(db, "all")
db.training, db.daily.training, db.weekly.training = nil, nil, nil
Tithe.prepare(db)
for _, scope in ipairs(Tithe.scopes) do
    assert(Tithe.period(db, scope).training == 0)
    assert(Tithe.due(db, "gross", scope) == 0)
end

-- Earn 10g, train for 2g, then spend 1g elsewhere and give 30s.
Tithe.observe(db, 10000, 110000)
Tithe.add(db, "quests", 75000)
Tithe.add(db, "loot", 25000)
Tithe.observe(db, 110000, 90000)
Tithe.add(db, "training", 20000)
Tithe.prepare(db)
for _, scope in ipairs(Tithe.scopes) do
    for _, basis in ipairs(Tithe.bases) do
        assert(Tithe.due(db, basis, scope) == 8000)
    end
end
Tithe.observe(db, 90000, 80000)
Tithe.observe(db, 80000, 77000)
Tithe.donate(db, 3000, "bank", 1000)
for _, scope in ipairs(Tithe.scopes) do
    assert(Tithe.due(db, "gross", scope) == 5000)
    assert(Tithe.due(db, "loot", scope) == 5000)
    assert(Tithe.due(db, "net", scope) == 4000)
end
assert(Tithe.otherExpenses(db) == 10000)
assert(Tithe.record(db, "paid", "1g1c"))
assert(Tithe.record(db, "spells", "1g1c"))
assert(not Tithe.record(db, "spells", "1g"))
assert(Tithe.otherExpenses(db) == 0 and db.spent == 33000)
assert(Tithe.due(db, "gross") == 4000 and Tithe.due(db, "net") == 4000)
assert(Tithe.record(db, "spells", "1c"))
Tithe.resetGoal(db, "daily")
assert(not Tithe.record(db, "undo"))
assert(db.training == 20000 and db.daily.training == 20000)
assert(db.paid == 3000 and #db.history == 1)
Tithe.add(db, "received", 10000)
Tithe.add(db, "loot", 10000)
for _, basis in ipairs(Tithe.bases) do assert(Tithe.due(db, basis, "daily") == 1000) end

-- An early purchase can exceed today's earnings. A transfer can still be
-- excluded, and only spending that occurred in a period can be reclassified.
Tithe.advance(db, "daily", 1200, 100)
Tithe.advance(db, "daily", 1300, 100)
assert(db.daily.training == 0 and db.weekly.training == 20000)
Tithe.add(db, "received", 500)
Tithe.add(db, "spent", 1000)
assert(not Tithe.record(db, "spells", "1g"))
assert(db.daily.training == 1000 and db.weekly.training == 30000)
assert(Tithe.income(db.daily, "gross") == -500 and Tithe.due(db, "gross", "daily") == 0)
Tithe.advance(db, "daily", 1400, 100)
assert(not Tithe.record(db, "undo"))
assert(db.daily.training == 0 and db.weekly.training == 20000 and db.training == 20000)
Tithe.add(db, "received", 500)
Tithe.add(db, "spent", 1000)
Tithe.add(db, "training", 1000)
assert(not Tithe.record(db, "exclude", "5s"))
assert(db.daily.excluded == 500 and Tithe.income(db.daily, "gross") == -1000)
Tithe.add(db, "received", 2000)
assert(Tithe.due(db, "gross", "daily") == 100)
print("Class spell deductions, corrections, upgrades and goal resets passed")

-- Gold and items both pay the tithe. Only gold can offset a wallet debit.
db = Tithe.newLedger()
Tithe.advance(db, "daily", 1000, 100)
Tithe.advance(db, "weekly", 1000, 900)
Tithe.add(db, "received", 400000)
Tithe.add(db, "loot", 400000)
Tithe.add(db, "spent", 30000)
Tithe.donate(db, 10000, "bank", 1001)
db.itemPaid, db.daily.itemPaid, db.weekly.itemPaid = nil, nil, nil
Tithe.prepare(db)
local flask = { id = 13512, name = "Flask of Supreme Power", count = 1, unit = 10000 }
Tithe.donate(db, 10000, "item", 1002, flask)
Tithe.prepare(db)
assert(db.history[2].item.name == flask.name and db.lifetime == 20000)
for _, scope in ipairs(Tithe.scopes) do
    local p = Tithe.period(db, scope)
    assert(p.paid == 20000 and p.itemPaid == 10000)
    assert(p.received == 400000 and p.spent == 30000 and Tithe.otherExpenses(p) == 20000)
    assert(Tithe.due(db, "gross", scope) == 20000 and Tithe.due(db, "loot", scope) == 20000)
    assert(Tithe.income(p, "net") == 380000 and Tithe.due(db, "net", scope) == 18000)
end
assert(Tithe.record(db, "spells", "2g1c") and Tithe.record(db, "paid", "2g1c"))
assert(not Tithe.record(db, "paid", "2g") and Tithe.otherExpenses(db) == 0)
assert(not Tithe.record(db, "undo") and Tithe.otherExpenses(db) == 20000)
Tithe.resetGoal(db, "daily")
Tithe.add(db, "received", 100000)
assert(Tithe.due(db, "net", "daily") == 10000)
Tithe.donate(db, 10000, "item", 1003, flask)
assert(Tithe.due(db, "net", "daily") == 0)
Tithe.advance(db, "daily", 1100, 100)
assert(db.daily.itemPaid == 0 and db.weekly.itemPaid == 20000)
assert(db.lifetime == 30000 and db.paid == 30000)
print("Mixed gold and item offerings, net expenses and item rollovers passed")

-- Editing the original stack updates the lifetime and weekly amounts.
-- A fresh day and a pardoned total cannot inherit retroactive credit.
local first = db.history[2]
Tithe.resetGoal(db, "total")
Tithe.add(db, "received", 200000)
assert(not Tithe.reprice(db, first, 20000, "Custom"))
assert(db.lifetime == 40000 and db.weekly.itemPaid == 30000 and db.itemPaid == 30000)
assert(db.daily.paid == 0 and Tithe.otherExpenses(db) == 20000)
assert(Tithe.due(db) == 20000 and Tithe.due(db, nil, "daily") == 20000)
assert(Tithe.due(db, nil, "weekly") == 30000)
assert(not Tithe.reprice(db, first, 0, "Unpriced"))
assert(Tithe.due(db) == 20000 and Tithe.due(db, nil, "weekly") == 50000)
assert(Tithe.reprice(db, first, 2^53, "Custom"))
assert(first.amount == 0 and db.lifetime == 20000)

-- Manual item credits do not require cash spending. Undo crosses a reset.
db = Tithe.newLedger()
Tithe.add(db, "received", 200000)
assert(not Tithe.record(db, "item", "1g", 1500))
assert(Tithe.due(db, "net") == 10000 and db.spent == 0 and db.itemPaid == 10000)
Tithe.resetGoal(db, "all")
Tithe.add(db, "received", 100000)
Tithe.donate(db, 3000, "item", 1500, { id = 123, count = 3, unit = 1000 })
assert(not Tithe.record(db, "undo"))
assert(#db.history == 1 and db.lifetime == 3000)
for _, scope in ipairs(Tithe.scopes) do
    assert(Tithe.period(db, scope).itemPaid == 3000)
    assert(Tithe.due(db, "net", scope) == 7000)
end
assert(not Tithe.reprice(db, db.history[1], 2000, "Custom"))
assert(Tithe.due(db, "net") == 4000 and db.lifetime == 6000)
print("Item price corrections, period boundaries and manual offering undo passed")

-- v0.11.0 counted withdrawals, including zero-value "log only" rows. The
-- weekly balance includes them, the daily one starts later, and the total
-- goal was reset between the two deductions.
db = Tithe.newLedger()
db.depositsOnly = nil
db.pricing = { mode = 2, code = "M", logOnly = true }
db.history = {
    { amount = 10000, source = "item", serial = 1, item = { id = 1, count = 1, unit = 10000 } },
    { amount = -30000, source = "item", serial = 2, item = { withdrawal = true } },
    { amount = 0, source = "item", serial = 3, item = { withdrawal = true, logOnly = true } },
    { amount = -15000, source = "withdraw" },
    { amount = 5000, source = "manual" },
}
db.itemSerial, db.lifetime = 3, -30000
db.paid, db.itemPaid, db.spent = -30000, -35000, 7000
db.weekly.paid, db.weekly.itemPaid, db.weekly.spent = -30000, -35000, 7000
db.daily.afterItem, db.daily.paid, db.daily.spent = 3, 5000, 5000
db.start = { paid = -20000, afterItem = 2, net = 0, gross = 0, loot = 0 }
db.last = { field = "paid", amount = 5000, daily = 5000, weekly = 5000, index = 5 }
Tithe.add(db, "received", 200000)
Tithe.prepare(db)
Tithe.prepare(db)
assert(#db.history == 2 and db.last.index == 2 and db.lifetime == 15000)
assert(db.paid == 15000 and db.itemPaid == 10000 and db.weekly.itemPaid == 10000)
assert(db.daily.paid == 5000 and db.daily.itemPaid == 0 and db.start.paid == 10000)
assert(Tithe.due(db) == 15000 and Tithe.due(db, nil, "weekly") == 5000)
assert(Tithe.otherExpenses(db) == 2000 and db.pricing.mode == 2 and db.pricing.logOnly == nil)
assert(not Tithe.record(db, "undo"))
assert(#db.history == 1 and db.lifetime == 10000 and db.daily.paid == 0)
assert(not Tithe.reprice(db, db.history[1], 20000, "Custom"))
assert(db.lifetime == 20000 and db.daily.paid == 0 and Tithe.due(db) == 20000)

-- Remove a final manual deduction with a saved undo record, including its
-- goal baseline. No prior-period amount may leak into the new day.
db = Tithe.newLedger()
db.depositsOnly = nil
db.history = { { amount = -10000, source = "withdraw" } }
db.paid, db.itemPaid, db.lifetime = -10000, -10000, -10000
db.weekly.paid, db.weekly.itemPaid = -10000, -10000
db.last = { field = "paid", item = true, index = 1, amount = -10000, weekly = -10000 }
Tithe.resetGoal(db, "weekly")
Tithe.prepare(db)
assert(not db.last and #db.history == 0 and db.lifetime == 0 and db.weekly.start.paid == 0)
for _, name in ipairs(Tithe.scopes) do
    local p = Tithe.period(db, name)
    assert(p.paid == 0 and p.itemPaid == 0 and Tithe.due(db, nil, name) == 0)
end
print("Legacy withdrawal cleanup, preserved donations, repricing and undo passed")
