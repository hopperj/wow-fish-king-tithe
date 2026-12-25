local addonName, Tithe = ...

local watcher = CreateFrame("Frame")
local slotsPerTab = 98 -- Seven columns of fourteen in Forever's GuildBankFrame.
local visit
local prices = Tithe.prices

-- Store the price used for each offering. Future scans must never rewrite
-- the value of something already given to the guild.
local function automaticPrice(id, link, vendor)
    local direct = prices.localReport(id)
    if direct then return direct.unit, "TSM " .. prices.source(), direct end
    local report = prices.cached(id, true)
    if report then return report.unit, "Saved " .. prices.source(), report end
    local api = Auctionator and Auctionator.API and Auctionator.API.v1
    local lookup = api and ((link and api.GetAuctionPriceByItemLink) or api.GetAuctionPriceByItemID)
    if lookup then
        local key = lookup == api.GetAuctionPriceByItemLink and link or id
        local ok, value = pcall(lookup, addonName, key)
        if ok and not issecretvalue(value) and type(value) == "number" and value >= 1 and value < 2^53 then
            return math.floor(value), "Auctionator"
        end
    end
    if not issecretvalue(vendor) and vendor and vendor > 0 then return vendor, "Vendor" end
    return 0, "Unpriced"
end

local function remember(item, report)
    item.reporter = report and report.sender
    item.readAt = report and report.time
    item.relay = report and report.via
end

function Tithe.applyGuildPrice(entry, report)
    if entry.item.readAt and entry.item.readAt >= report.time then return false end
    local problem = Tithe.reprice(GuildTitheDB, entry, report.unit, "Guild " .. prices.source())
    if problem then return false end
    remember(entry.item, report)
    return true
end

local function needsQuote(source)
    return source == "Vendor" or source == "Auctionator" or source == "Unpriced"
        or source:match("^Saved ")
end

function Tithe.askPrice(entry)
    local record = prices.cached(entry.item.id)
    if record then
        if entry.item.readAt and entry.item.readAt >= record.time then return "This entry already has an equal or newer price." end
        Tithe.sync()
        prices.cancel(entry)
        if not Tithe.applyGuildPrice(entry, record) then return "That stack value is too large." end
    elseif prices.mode() < 2 then
        return "No cached price. Enable queries under Guild prices."
    elseif not prices.request(entry) then
        return prices.status or "Request unavailable."
    end
end

function Tithe.setItemPrice(entry, text)
    Tithe.sync()
    local db, id = GuildTitheDB, entry.item.id
    local unit, source, report
    if text then
        if text:lower():match("^%s*0c%s*$") then
            unit, source = 0, "Skipped"
        else
            unit, source = Tithe.parseCoins(text), "Custom"
            if not unit then return "Enter the price of one item, such as 1g or 25s." end
        end
    else
        local _, link, _, _, _, _, _, _, _, _, vendor = C_Item.GetItemInfo(id)
        unit, source, report = automaticPrice(id, link, vendor)
    end
    local problem = Tithe.reprice(db, entry, unit, source)
    if problem then return problem end
    prices.cancel(entry)
    remember(entry.item, report)
    if source ~= "Skipped" then db.itemPrices[id] = text and unit or nil end
    if needsQuote(source) then prices.request(entry) end
end

local function offer(id, count, link, withdrawal)
    local name, _, _, _, _, _, _, _, _, _, vendor = C_Item.GetItemInfo(link)
    if issecretvalue(name) then name = nil end
    name = name or link:match("%[(.-)%]") or ("Item " .. id)
    local unit, source, report = GuildTitheDB.itemPrices[id], "Custom"
    if not unit then unit, source, report = automaticPrice(id, link, vendor) end
    if unit * count >= 2^53 then unit, source, report = 0, "Unpriced", nil end
    local item = { id = id, name = name, count = count, unit = unit, priceSource = source,
        withdrawal = withdrawal, logOnly = withdrawal and prices.settings().logOnly }
    remember(item, report)
    Tithe.sync()
    local entry = Tithe.donate(GuildTitheDB, Tithe.itemAmount(item, unit), "item", GetServerTime(), item)
    if needsQuote(source) then prices.request(entry) end
    Tithe.announceItem(item)
    Tithe.refresh()
end

local function bags()
    local totals = {}
    for bag = Enum.BagIndex.Backpack, NUM_TOTAL_EQUIPPED_BAG_SLOTS do
        for slot = 1, C_Container.GetContainerNumSlots(bag) do
            local info = C_Container.GetContainerItemInfo(bag, slot)
            if info then
                if issecretvalue(info.itemID) or issecretvalue(info.stackCount) then return end
                totals[info.itemID] = (totals[info.itemID] or 0) + info.stackCount
            end
        end
    end
    return totals
end

local function bank(tab)
    local totals, links = {}, {}
    for slot = 1, slotsPerTab do
        local texture, count = GetGuildBankItemInfo(tab, slot)
        if issecretvalue(texture) or issecretvalue(count) then return end
        if texture and count and count > 0 then
            local link = GetGuildBankItemLink(tab, slot)
            if issecretvalue(link) then return end
            local id = link and tonumber(link:match("item:(%d+)"))
            if not id then return end -- Never treat an incomplete tab as empty.
            totals[id] = (totals[id] or 0) + count
            links[id] = link
        end
    end
    return totals, links
end

-- Positive on both sides means a deposit. Negative on both means a
-- withdrawal. Keep the old bank link when the last unit leaves the tab.
local function match(id, side, amount, link)
    if amount == 0 then return end
    local now = GetTime()
    local pending = visit.pending[id]
    local withdrawal = amount < 0
    if not pending or now - pending.time > 1 or pending.withdrawal ~= withdrawal then
        pending = { time = now, bags = 0, bank = 0, withdrawal = withdrawal }
        visit.pending[id] = pending
    end
    pending[side] = pending[side] + math.abs(amount)
    pending.link = link or pending.link
    local count = math.min(pending.bags, pending.bank)
    if count > 0 then
        pending.bags, pending.bank = pending.bags - count, pending.bank - count
        if pending.bags == 0 and pending.bank == 0 then visit.pending[id] = nil end
        offer(id, count, pending.link, withdrawal)
    end
end

local function baseline(tab)
    local inventory = bags()
    local contents, links = bank(tab)
    if inventory and contents then
        return { tab = tab, bags = inventory, bank = contents, links = links, pending = {} }
    end
end

watcher:SetScript("OnEvent", function(_, event)
    local tab = GetCurrentGuildBankTab()
    if not tab or tab < 1 then visit = nil return end
    if not visit or tab ~= visit.tab then
        visit = nil
        if event ~= "GUILDBANKBAGSLOTS_CHANGED" then return end
        visit = baseline(tab)
    elseif event == "BAG_UPDATE_DELAYED" then
        local current = bags()
        if not current then visit = nil return end
        for id, count in pairs(visit.bags) do
            match(id, "bags", count - (current[id] or 0))
        end
        for id, count in pairs(current) do
            if not visit.bags[id] then match(id, "bags", -count) end
        end
        visit.bags = current
    else
        local current, links = bank(tab)
        if not current then visit = nil return end
        for id, count in pairs(current) do
            match(id, "bank", count - (visit.bank[id] or 0), links[id])
        end
        for id, count in pairs(visit.bank) do
            if not current[id] then match(id, "bank", -count, visit.links[id]) end
        end
        visit.bank, visit.links = current, links
    end
end)

function Tithe.watchBank(open)
    -- A fresh tracking period can start without closing the bank.
    visit = open and visit and baseline(visit.tab) or nil
    watcher:UnregisterAllEvents()
    if open then
        watcher:RegisterEvent("GUILDBANKBAGSLOTS_CHANGED")
        watcher:RegisterEvent("BAG_UPDATE_DELAYED")
    end
end
