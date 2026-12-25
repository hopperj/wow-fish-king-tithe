local _, Tithe = ...

-- Bank and trainer requests can fail. Match them to a debit from this
-- character's wallet during the same visit before classifying any spending.
local BANK, TRAINER = Enum.PlayerInteractionType.GuildBanker, Enum.PlayerInteractionType.Trainer
local TIMEOUT = 5
local active, recentChange, ignoreReceipt
local pending, credited, awaitingSpell = {}, {}, {}

function Tithe.clearRequests()
    pending, credited, awaitingSpell = {}, {}, {}
    recentChange, ignoreReceipt = nil, nil
    Tithe.watchBank(active == BANK)
end

function Tithe.setInteraction(kind, open)
    if kind ~= BANK and kind ~= TRAINER then return end
    if (open and active ~= kind) or (not open and active == kind) then
        active = open and kind or nil
        Tithe.clearRequests()
    end
end

local function expire(now)
    while pending[1] and now - pending[1].time > TIMEOUT do
        table.remove(pending, 1)
    end
    for name, request in pairs(awaitingSpell) do
        if now - request.time > TIMEOUT then awaitingSpell[name] = nil end
    end
end

local function credit(request)
    local amount = request.amount
    if active == BANK then
        Tithe.donate(GuildTitheDB, amount, "bank", GetServerTime())
    elseif request.classSpell then
        Tithe.add(GuildTitheDB, "training", amount)
    else
        -- The wallet can update before a new spell appears in the book.
        awaitingSpell[request.name] = request
        return
    end
    credited[amount] = true
end

function Tithe.spellLearned(id, index, guildPerk)
    if active ~= TRAINER then return end
    expire(GetTime())
    local name = Tithe.learnedClassSpell(id, index, guildPerk)
    if not name then return end
    local request = awaitingSpell[name]
    if request then
        awaitingSpell[name] = nil
        request.classSpell = true
        credit(request)
        return
    end
    for _, item in ipairs(pending) do
        if item.name == name then
            item.classSpell = true
            return
        end
    end
end

-- Prevent a duplicate manual entry while the transaction is still visible.
function Tithe.checkManualEntry(action, amount)
    local deposit = action == "paid"
    if active ~= (deposit and BANK or TRAINER) then return end
    if credited[amount] then
        return deposit and "A deposit of this amount was already counted this visit."
            or "A spell of this price was already counted this visit."
    end
    expire(GetTime())
    for _, request in ipairs(pending) do
        if request.amount == amount then return "Still waiting for this amount to leave your bags." end
    end
    for _, request in pairs(awaitingSpell) do
        if request.amount == amount then return "Waiting for the spellbook to update." end
    end
end

local function requested(amount, name, classSpell)
    if issecretvalue(amount) or type(amount) ~= "number" or amount <= 0 then return end
    local now = GetTime()
    local request = { amount = amount, name = name, classSpell = classSpell, time = now }
    -- A secure post-hook can run just after a synchronous PLAYER_MONEY.
    if recentChange and recentChange.time == now and recentChange.amount == amount then
        recentChange = nil
        credit(request)
        if active == BANK then Tithe.announceDeposit(amount) end
        Tithe.refresh()
        return
    end
    expire(now)
    pending[#pending + 1] = request
end

function Tithe.walletChanged(debit)
    if not active or debit == 0 then return end
    recentChange = nil
    local receipt = ignoreReceipt
    ignoreReceipt = nil
    if debit < 0 then
        if active ~= BANK then return end
        local now = GetTime()
        if receipt and receipt.amount == -debit and now - receipt.time <= TIMEOUT then
            Tithe.add(GuildTitheDB, "received", debit)
        else
            recentChange = { amount = debit, time = now }
        end
        return
    end
    if active == TRAINER and not Tithe.isGeneralTrainer() then return end
    local now = GetTime()
    expire(now)
    local sum = 0
    for i, request in ipairs(pending) do
        sum = sum + request.amount
        -- One debit may cover several purchases. A lone matching request
        -- can also follow an earlier failed attempt.
        if debit == sum or debit == request.amount then
            local first = debit == sum and 1 or i
            for j = first, i do credit(pending[j]) end
            for j = 1, i do table.remove(pending, 1) end
            if active == BANK then
                credited[debit] = true
                Tithe.announceDeposit(debit)
            end
            return
        end
    end
    recentChange = { amount = debit, time = now }
end

-- A transfer from the guild bank looks like income to PLAYER_MONEY.
-- Cancel only the matching gain. Keep no log or saved withdrawal counter.
hooksecurefunc("WithdrawGuildBankMoney", function(amount)
    if active ~= BANK or issecretvalue(amount) or type(amount) ~= "number" or amount <= 0 then return end
    local now = GetTime()
    if recentChange and recentChange.time == now and recentChange.amount == -amount then
        recentChange = nil
        Tithe.add(GuildTitheDB, "received", -amount)
        Tithe.refresh()
    else
        ignoreReceipt = { amount = amount, time = now }
    end
end)

hooksecurefunc("DepositGuildBankMoney", function(amount)
    if active == BANK then requested(amount) end
end)

hooksecurefunc("BuyTrainerService", function(index)
    if active == TRAINER then requested(Tithe.trainerService(index)) end
end)
