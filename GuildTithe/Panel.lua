local _, Tithe = ...
local panel
local width, pageSize = 520, 6
local art = "Interface\\AddOns\\GuildTithe\\Art\\"
local gold, mint, muted = "|cffffd68a", "|cffa1e5c5", "|cffaccacb"
local mottos = {
    overview = "The King demands his tithe.",
    donations = "Every coin buys a breath.",
    settings = "The Crown takes its cut.",
    prices = "The guild weighs its offerings.",
    king = "Even the moon obeys him.",
    quiet = "The deep keeps its secrets.",
}
local descriptions = {
    gross = "The King taxes every coin in your net, less class spell costs and any transfers you exclude.",
    net = "The King taxes what remains after excluded transfers, class spells and other costs. Tribute counts separately.",
    loot = "The King taxes your share of looted coins and quest rewards, less class spell costs.",
}

local function fill(parent, layer, inset, r, g, b, a)
    local texture = parent:CreateTexture(nil, layer)
    texture:SetPoint("TOPLEFT", inset, -inset)
    texture:SetPoint("BOTTOMRIGHT", -inset, inset)
    texture:SetColorTexture(r, g, b, a or 1)
    return texture
end

local function place(child, x, y, w, h)
    child:SetPoint("TOPLEFT", x, -y)
    child:SetSize(w, h)
    return child
end

local function gradient(parent, layer, inset, direction, first, last)
    local t = fill(parent, layer, inset, 1, 1, 1)
    t:SetGradient(direction, first, last)
    return t
end

local function rule(parent, x, y, length)
    local t = place(parent:CreateTexture(nil, "ARTWORK"), x, y, length, 1)
    t:SetColorTexture(0.68, 0.46, 0.21, 0.78)
    return t
end

local function block(parent, x, y, w, h)
    return place(CreateFrame("Frame", nil, parent), x, y, w, h)
end

local function label(parent, x, y, text, font, right)
    local line = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlight")
    line:SetPoint(right and "RIGHT" or "LEFT", parent, "TOPLEFT", x, -y)
    line:SetText(text)
    return line
end

local function button(parent, x, y, w, text, callback)
    local b = place(CreateFrame("Button", nil, parent), x, y, w, 26)
    fill(b, "BACKGROUND", 0, 0.53, 0.34, 0.20)
    gradient(b, "BORDER", 1, "VERTICAL", CreateColor(0.16, 0.035, 0.057), CreateColor(0.33, 0.077, 0.10))
    fill(b, "HIGHLIGHT", 1, 0.9, 0.86, 0.6, 0.14)
    local title = b:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    title:SetPoint("CENTER")
    b:SetFontString(title)
    b:SetText("|cffffe6c3" .. text .. "|r")
    b:SetScript("OnClick", callback)
    b:SetScript("OnDisable", function(self) self:SetAlpha(0.42) end)
    b:SetScript("OnEnable", function(self) self:SetAlpha(1) end)
    return b
end

local function check(x, text, action)
    local box = place(CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate"), x, 565, 24, 24)
    local caption = label(box, 26, 12, muted .. text .. "|r")
    box:SetHitRectInsets(0, -caption:GetStringWidth() - 3, 0, 0)
    box:SetScript("OnClick", function(self)
        Tithe.change(action, self:GetChecked() and "on" or "off")
    end)
    return box
end

local function input(parent, x, y, w, length)
    local box = place(CreateFrame("EditBox", nil, parent, "InputBoxTemplate"), x, y, w, 24)
    box:SetAutoFocus(false)
    box:SetMaxLetters(length)
    box:SetScript("OnEscapePressed", box.ClearFocus)
    return box
end

local function overview(page)
    local banner = block(page, 0, 0, width, 72)
    gradient(banner, "BACKGROUND", 0, "HORIZONTAL", CreateColor(0.035, 0.21, 0.22), CreateColor(0.04, 0.105, 0.14))
    local crest = block(banner, 10, 10, 52, 52)
    fill(crest, "BACKGROUND", 0, 0.69, 0.48, 0.23)
    local icon = place(crest:CreateTexture(nil, "ARTWORK"), 1, 1, 50, 50)
    icon:SetTexture(art .. "FishKing.tga")
    label(banner, 76, 21, gold .. "Lifetime tribute to the Crown|r")
    page.lifetime = label(banner, 76, 46, "", "GameFontNormalLarge")
    page.goalLabel = label(banner, 504, 19, "", nil, true)
    page.goal = label(banner, 504, 46, "", nil, true)

    label(page, 12, 98, "Tide", "GameFontNormal")
    page.earned = label(page, 197, 98, "Your catch", "GameFontNormal", true)
    page.donated = label(page, 321, 98, "Tribute paid", "GameFontNormal", true)
    page.toGoal = label(page, 440, 98, "Tithe owed", "GameFontNormal", true)
    page.rows = {}
    for i, name in ipairs(Tithe.scopes) do
        local row = block(page, 0, 113 + (i - 1) * 42, width, 40)
        fill(row, "BACKGROUND", 0, 0.048, 0.143, 0.163, i == 2 and 0.52 or 1)
        label(row, 12, 20, Tithe.periodNames[name])
        row.income = label(row, 197, 20, "", nil, true)
        row.given = label(row, 321, 20, "", nil, true)
        row.due = label(row, 440, 20, "", nil, true)
        row.reset = button(row, 452, 7, 62, "Reset", function() Tithe.askReset(name) end)
        page.rows[name] = row
    end

    page.footer = block(page, 0, 249, width, 71)
    page.decree = label(page.footer, 12, 11, "", "GameFontNormal")
    label(page.footer, 12, 34, "One payment counts toward all three tides.")
    label(page.footer, 12, 54, muted .. "Daily and weekly tides follow WoW resets.|r", "GameFontHighlightSmall")
    page.all = button(page.footer, 384, 19, 130, "Reset all tithes", function() Tithe.askReset("all") end)

    local confirm = block(page, 0, 249, width, 69)
    page.confirm = confirm
    fill(confirm, "BACKGROUND", 0, 0.06, 0.15, 0.17)
    confirm.title = label(confirm, 12, 20, "", "GameFontNormal")
    confirm.note = label(confirm, 12, 45, "", "GameFontHighlightSmall")
    confirm.cancel = button(confirm, 336, 22, 80, "Cancel", function()
        page.pending = nil
        Tithe.refresh()
    end)
    confirm.accept = button(confirm, 425, 22, 83, "Reset", function()
        local scope = page.pending
        page.pending = nil
        if scope then Tithe.change("reset", scope .. " confirm") end
    end)

    function page:update(db)
        local visible = Tithe.showGoals(db)
        self.lifetime:SetText(mint .. Tithe.money(db.lifetime) .. "|r")
        self.goalLabel:SetText(muted .. (visible and "The King's cut" or "What fills your net") .. "|r")
        local basis = Tithe.labels[db.basis]
        self.goal:SetText(visible and (Tithe.rateText(db) .. "% of " .. basis:lower()) or basis)
        self.toGoal:SetShown(visible)
        if self.goalsVisible ~= visible then
            self.goalsVisible = visible
            local function columns(earned, donated, y)
                earned:ClearAllPoints()
                earned:SetPoint("RIGHT", earned:GetParent(), "TOPLEFT", visible and 197 or 280, -y)
                donated:ClearAllPoints()
                donated:SetPoint("RIGHT", donated:GetParent(), "TOPLEFT", visible and 321 or 506, -y)
            end
            columns(self.earned, self.donated, 98)
            for _, row in pairs(self.rows) do columns(row.income, row.given, 20) end
        end
        local totalOwed
        for name, row in pairs(self.rows) do
            local p = Tithe.period(db, name)
            local owed = Tithe.due(db, nil, name)
            if name == "total" then totalOwed = owed end
            row.income:SetText(Tithe.money(Tithe.income(p, db.basis)))
            row.given:SetText(mint .. Tithe.money(p.paid) .. "|r")
            row.due:SetShown(visible)
            row.due:SetText(Tithe.money(owed))
            row.reset:SetShown(visible)
        end
        if not visible then
            self.decree:SetText('"Even the sharks bow to my crown."')
        elseif totalOwed > 0 then
            self.decree:SetText('"Pay my tithe in gold, or pay it in scales."')
        elseif db.paid > 0 then
            self.decree:SetText('"You may keep your gills. For now."')
        else
            self.decree:SetText('"I own the sea. You fish by my leave."')
        end
        self.all:SetShown(visible)
        self.footer:SetShown(not self.pending)
        self.confirm:SetShown(self.pending ~= nil)
        if self.pending then
            local which = self.pending == "all" and "all tithes" or "your " .. self.pending .. " tithe"
            confirm.title:SetText("Reset " .. which .. "?")
            confirm.note:SetText("A royal pardon. Your earnings and payments stay.")
        end
    end
end

local function appraisal(page)
    local editor = block(page, 0, 76, width, 202)
    fill(editor, "BACKGROUND", 0, 0.048, 0.143, 0.163)
    editor.title = label(editor, 14, 23, "", "GameFontNormalLarge")
    editor.title:SetWidth(490)
    editor.title:SetJustifyH("LEFT")
    editor.title:SetWordWrap(false)
    editor.summary = label(editor, 14, 51, "")
    rule(editor, 14, 71, 492)
    label(editor, 14, 96, "Price per item", "GameFontNormal")
    editor.price = input(editor, 136, 84, 128, 20)
    editor.message = label(editor, 14, 126, "")
    label(editor, 14, 150, muted .. "Save for future transfers too. Enter 0c to skip only this entry.|r")
    local function close()
        editor.price:ClearFocus()
        editor.entry = nil
        editor:Hide()
        Tithe.refresh()
    end
    local function apply(text)
        local problem = Tithe.setItemPrice(editor.entry, text)
        if problem then editor.message:SetText(gold .. problem .. "|r") else close() end
    end
    local function save() apply(editor.price:GetText()) end
    editor.save = button(editor, 278, 83, 108, "Save price", save)
    editor.auto = button(editor, 396, 83, 110, "Use auto", function() apply(nil) end)
    editor.guild = button(editor, 14, 164, 166, "Use guild price", function()
        local problem = Tithe.askPrice(editor.entry)
        if problem then editor.message:SetText(gold .. problem .. "|r") else close() end
    end)
    editor.cancel = button(editor, 396, 164, 110, "Cancel", close)
    editor.price:SetScript("OnEnterPressed", save)
    editor.price:SetScript("OnEscapePressed", close)
    function editor:showItem(entry)
        local item = entry.item
        self.entry = entry
        self.title:SetText((item.withdrawal and "Withdrawal   " or "Deposit   ") .. ("%d × %s"):format(item.count, item.name))
        self.guild:SetEnabled(Tithe.prices.mode() > 0)
        self.summary:SetText(item.priceSource .. "   •   " .. Tithe.money(item.unit) .. " each   •   "
            .. mint .. Tithe.money(entry.amount) .. "|r in tribute")
        self.price:SetText("")
        self.message:SetText(muted .. "Auto uses TSM, then guild lookup if enabled, Auctionator or vendor.|r")
        self:Show()
        Tithe.refresh()
        self.price:SetFocus()
    end
    editor:Hide()
    return editor
end

local function donations(page)
    local sources = { bank = "Guild bank", manual = "Manual entry", earlier = "Previous total",
        item = "Item (manual)", withdraw = "Withdrawal (manual)" }
    page.number = 1
    label(page, 10, 20, gold .. "Lifetime tribute to the Crown|r", "GameFontNormalLarge")
    page.lifetime = label(page, 510, 20, "", "GameFontNormalLarge", true)
    page.headers = block(page, 0, 42, width, 32)
    label(page.headers, 12, 17, "Date and local time", "GameFontNormal")
    label(page.headers, 165, 17, "Offering", "GameFontNormal")
    page.hint = label(page.headers, 228, 17, muted .. "Click an item to price it|r", "GameFontHighlightSmall")
    label(page.headers, 506, 17, "Tribute paid", "GameFontNormal", true)
    page.editor = appraisal(page)
    page.empty = block(page, 0, 76, width, 202)
    page.summons = page.empty:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    page.summons:SetPoint("CENTER", 0, 22)
    local invitation = page.empty:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    invitation:SetPoint("CENTER", 0, -8)
    invitation:SetText(muted .. "Your guild bank transfers appear here.|r")
    page.entries = {}
    for i = 1, pageSize do
        local row = place(CreateFrame("Button", nil, page), 0, 76 + (i - 1) * 34, width, 32)
        if i % 2 == 1 then fill(row, "BACKGROUND", 0, 0.048, 0.143, 0.163) end
        fill(row, "HIGHLIGHT", 0, 1, 0.83, 0.43, 0.12)
        row.when = label(row, 12, 16, "")
        row.source = label(row, 165, 16, "")
        row.source:SetWidth(212)
        row.source:SetJustifyH("LEFT")
        row.source:SetWordWrap(false)
        row.amount = label(row, 506, 16, "", nil, true)
        row:SetScript("OnClick", function(self) page.editor:showItem(self.entry) end)
        row:SetScript("OnEnter", function(self)
            local item = self.entry.item
            if not item then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(item.name)
            GameTooltip:AddLine(item.withdrawal and (item.logOnly and "Withdrawal (logged only)" or "Withdrawal") or "Deposit")
            GameTooltip:AddLine(item.priceSource .. "   •   " .. Tithe.money(item.unit) .. " each", 1, 1, 1)
            if item.reporter then
                GameTooltip:AddLine("TSM read by " .. item.reporter .. " on " .. date("%Y-%m-%d %H:%M:%S", item.readAt))
                if item.relay then GameTooltip:AddLine("Relayed by " .. item.relay) end
                GameTooltip:AddLine("TSM snapshot age unknown.")
            end
            GameTooltip:AddLine("Click to set the King's price.")
            GameTooltip:Show()
        end)
        row:SetScript("OnLeave", function() GameTooltip:Hide() end)
        page.entries[i] = row
    end
    page.prev = button(page, 6, 291, 108, "Newer scroll", function()
        page.number = page.number - 1
        Tithe.refresh()
    end)
    page.next = button(page, 406, 291, 108, "Older scroll", function()
        page.number = page.number + 1
        Tithe.refresh()
    end)
    page.count = page:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    page.count:SetPoint("TOP", 0, -297)
    page:SetScript("OnHide", function(self)
        self.editor:Hide()
        self.editor.entry = nil
        self.editor.price:ClearFocus()
    end)
    function page:update(db)
        local n = #db.history
        local pages = math.max(1, math.ceil(n / pageSize))
        self.number = math.min(pages, math.max(1, self.number))
        self.lifetime:SetText(mint .. Tithe.money(db.lifetime) .. "|r")
        local browsing = not self.editor:IsShown()
        self.headers:SetShown(browsing)
        self.prev:SetShown(browsing)
        self.next:SetShown(browsing)
        self.count:SetShown(browsing)
        self.empty:SetShown(n == 0)
        self.summons:SetText(Tithe.showGoals(db) and '"Must I send the eels to collect?"' or "The Blood Shrine lies still.")
        self.prev:SetEnabled(self.number > 1)
        self.next:SetEnabled(self.number < pages)
        self.count:SetText(("Scroll %d of %d"):format(self.number, pages))
        local hasItems = false
        for i, row in ipairs(self.entries) do
            local entry = db.history[n - (self.number - 1) * pageSize - i + 1]
            row.entry = entry
            row:SetShown(browsing and entry ~= nil)
            if entry then
                local item = entry.item
                row:SetEnabled(item ~= nil)
                if item then hasItems = true end
                row.when:SetText(entry.time and date("%Y-%m-%d   %H:%M", entry.time) or "Before this update")
                row.source:SetText(item and (item.withdrawal and "Out  " or "In  ") .. ("%d × %s"):format(item.count, item.name) or sources[entry.source])
                local amount = (entry.amount < 0 and "|cffff9988" or mint) .. Tithe.money(entry.amount) .. "|r"
                if item and item.logOnly then
                    amount = muted .. "Logged only|r"
                elseif item and item.unit == 0 then
                    amount = item.priceSource == "Skipped" and muted .. "Skipped|r" or gold .. "Set price|r"
                end
                row.amount:SetText(amount)
            end
        end
        self.hint:SetShown(hasItems)
    end
end

local function settings(page)
    local hint = "Choose what the King taxes. At 0%, no tithe is owed."
    local message = label(page, 10, 52, muted .. hint .. "|r")
    local function apply(action, value)
        local problem = Tithe.change(action, value)
        message:SetText((problem and gold or muted) .. (problem or hint) .. "|r")
        return not problem
    end
    label(page, 10, 18, gold .. "The King's tithe|r", "GameFontNormalLarge")
    page.rate = input(page, 300, 6, 65, 6)
    label(page, 373, 18, "%")
    local function setRate()
        if apply("rate", page.rate:GetText()) then
            page.rate:ClearFocus()
            page.rate:SetText(Tithe.rateText(GuildTitheDB))
        end
    end
    page.rate:SetScript("OnEnterPressed", setRate)
    page.rate:SetScript("OnEscapePressed", function(box)
        box:ClearFocus()
        box:SetText(Tithe.rateText(GuildTitheDB))
    end)
    page.apply = button(page, 402, 5, 108, "Set rate", setRate)
    label(page, 12, 83, "Tithe basis", "GameFontNormal")
    label(page, 320, 83, "Total catch", "GameFontNormal", true)
    page.goalLabel = label(page, 506, 83, "Total owed", "GameFontNormal", true)
    page.rows = {}
    for i, basis in ipairs(Tithe.bases) do
        local row = place(CreateFrame("Button", nil, page), 0, 98 + (i - 1) * 32, width, 31)
        row.active = gradient(row, "BACKGROUND", 0, "HORIZONTAL", CreateColor(0.32, 0.06, 0.09), CreateColor(0.16, 0.045, 0.075))
        fill(row, "HIGHLIGHT", 0, 1, 0.83, 0.43, 0.12)
        row.title = label(row, 12, 16, "")
        row.income = label(row, 320, 16, "", nil, true)
        row.due = label(row, 506, 16, "", nil, true)
        row:SetScript("OnClick", function() apply("basis", basis) end)
        row:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(Tithe.labels[basis])
            GameTooltip:AddLine(descriptions[basis], 1, 1, 1, true)
            GameTooltip:Show()
        end)
        row:SetScript("OnLeave", function() GameTooltip:Hide() end)
        page.rows[basis] = row
    end

    page.details = {}
    local function detail(field, name, x, y)
        label(page, x, y, muted .. name .. "|r")
        page.details[field] = label(page, x + 228, y, "", nil, true)
    end
    detail("received", "Gold in", 12, 209)
    detail("spent", "Gold out", 278, 209)
    detail("loot", "Loot", 12, 230)
    detail("training", "Class spells", 278, 230)
    detail("quests", "Quests", 12, 251)
    detail("expenses", "Other costs", 278, 251)
    detail("excluded", "Excluded", 12, 272)
    detail("paid", "Tribute paid", 278, 272)

    page.amount = input(page, 16, 291, 116, 20)
    local function correct(action)
        if apply(action, page.amount:GetText()) then
            page.amount:SetText("")
            page.amount:ClearFocus()
        end
    end
    page.exclude = button(page, 144, 290, 136, "Exclude transfer", function() correct("exclude") end)
    page.spells = button(page, 288, 290, 122, "Mark spell cost", function() correct("spells") end)
    page.spells:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("Did a spell slip through the net?")
        GameTooltip:AddLine("The shrine tracks class training automatically. Enter a missed price, such as 2g 5s, to move it from Other costs to Class spells.", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    page.spells:SetScript("OnLeave", function() GameTooltip:Hide() end)
    page.undo = button(page, 418, 290, 92, "Undo edit", function() apply("undo") end)
    page:SetScript("OnHide", function()
        page.amount:SetText("")
        page.amount:ClearFocus()
        page.rate:ClearFocus()
        message:SetText(muted .. hint .. "|r")
    end)
    function page:update(db)
        if not self.rate:HasFocus() then self.rate:SetText(Tithe.rateText(db)) end
        self.goalLabel:SetShown(Tithe.showGoals(db))
        for basis, row in pairs(self.rows) do
            local selected = basis == db.basis
            row.active:SetShown(selected)
            row.title:SetText(selected and (gold .. "> " .. Tithe.labels[basis] .. "|r") or Tithe.labels[basis])
            row.income:SetText(Tithe.money(Tithe.income(db, basis)))
            row.due:SetShown(Tithe.showGoals(db))
            row.due:SetText(Tithe.money(Tithe.due(db, basis)))
        end
        for field, line in pairs(self.details) do
            local amount = field == "expenses" and Tithe.otherExpenses(db) or db[field]
            line:SetText(Tithe.money(amount))
        end
        self.undo:SetEnabled(db.last ~= nil)
    end
end

local function guildPrices(page)
    local prices = Tithe.prices
    label(page, 10, 16, gold .. "Guild prices|r", "GameFontNormalLarge")
    local provider = label(page, 510, 16, "", nil, true)
    label(page, 10, 43, "Share answers from TSM or saved reports, even without TSM.")
    label(page, 10, 61, muted .. "Guild only. Prices include the original reader and time. Your ledger stays private.|r", "GameFontHighlightSmall")
    local modes, choices = {}, {}
    local function selection(b, selected)
        b:SetEnabled(not selected)
        b:SetAlpha(1)
        b.selected:SetShown(selected)
    end
    for i, caption in ipairs({"Off", "Receive only", "Query", "Share"}) do
        local m = i - 1
        modes[m] = button(page, 10 + m * 126, 76, 121, caption, function() prices.configure(m) end)
        modes[m].selected = rule(page, 10 + m * 126, 103, 121)
    end
    local note = label(page, 10, 118, "", "GameFontHighlightSmall")
    for i, code in ipairs({"M", "B", "R"}) do
        local key = code
        choices[key] = button(page, 10 + (i - 1) * 169, 134, 163,
            ({M="DBMarket", B="DBMinBuyout", R="DBRecent"})[key], function()
                prices.configure(prices.mode(), key)
            end)
        choices[key].selected = rule(page, 10 + (i - 1) * 169, 161, 163)
    end
    label(page, 10, 177, muted .. "Saved prices show read times. The TSM snapshot may be older.|r", "GameFontHighlightSmall")
    local toggle = button(page, 10, 194, 500, "", function()
        local cfg = prices.settings()
        cfg.logOnly = not cfg.logOnly
        Tithe.refresh()
    end)
    label(page, 10, 244, "Item ID")
    local id = input(page, 76, 232, 105, 7)
    local function lookup() id:ClearFocus() prices.lookup(id:GetText()) end
    id:SetScript("OnEnterPressed", lookup)
    id:SetScript("OnEscapePressed", function() id:ClearFocus() end)
    page:SetScript("OnHide", function() id:ClearFocus() end)
    button(page, 192, 231, 177, "Check guild price", lookup)
    button(page, 378, 231, 132, "Offerings", function() Tithe.open("donations") end)
    local saved = button(page, 378, 274, 132, "Saved prices", function()
        local itemID = tonumber(id:GetText()) or prices.displayID
        local reports = itemID and prices.reports(itemID)
        if not reports then
            print("Blood Shrine   No saved prices for this item and source.")
            return
        end
        print("Blood Shrine   " .. prices.source() .. "   Item " .. itemID .. "   Latest TSM reads")
        for _, r in ipairs(reports) do
            print(date("%Y-%m-%d %H:%M:%S", r.time) .. "   " .. r.sender ..
                (r.via and (" via " .. r.via) or "") .. "   " .. Tithe.money(r.unit))
        end
    end)
    saved:SetScript("OnEnter", function(self)
        local itemID = tonumber(id:GetText()) or prices.displayID
        local reports = itemID and prices.reports(itemID)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(itemID and (prices.source() .. "  •  Item " .. itemID) or "Saved prices")
        if not reports then
            GameTooltip:AddLine("Enter an item ID to see its saved reports.")
        else
            GameTooltip:AddLine("Latest TSM reads. Click to print locally.")
            for _, r in ipairs(reports) do
                local via = r.via and (" via " .. r.via) or ""
                GameTooltip:AddDoubleLine(r.sender .. via .. "   " .. date("%Y-%m-%d %H:%M:%S", r.time),
                    Tithe.money(r.unit), 1, 1, 1, 1, 0.84, 0.55)
            end
        end
        GameTooltip:Show()
    end)
    saved:SetScript("OnLeave", function() GameTooltip:Hide() end)
    local result = label(page, 10, 287, "", "GameFontHighlightSmall")
    result:SetWidth(359)
    result:SetJustifyH("LEFT")
    function page:update()
        local m, cfg = prices.mode(), prices.settings()
        provider:SetText(prices.available() and "Local TSM loaded" or "No local TSM")
        for n, b in pairs(modes) do selection(b, n == m) end
        for key, b in pairs(choices) do selection(b, key == cfg.code) end
        note:SetText(({
            [0]="Off. Only local prices are used.",
            "Receive only. Click an offering to apply a saved guild price.",
            "Query. Use saved prices while waiting for newer reports. No replies sent.",
            "Share. Query is on. You can relay a saved price when its reader is offline.",
        })[m])
        toggle:SetText(cfg.logOnly and "New withdrawals  •  Log only     (click to deduct)" or
            "New withdrawals  •  Deduct full value     (click to log only)")
        result:SetText(prices.status or "Check an item such as 4306 (Silk Cloth). Saved prices survive reloads.")
    end
end

local function king(page)
    local function centered(parent, y, text, font)
        local line = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlight")
        line:SetPoint("CENTER", parent, "TOP", 0, -y)
        line:SetText(text)
        return line
    end

    rule(page, 12, 16, 137)
    page.heading = centered(page, 16, gold .. "Who is the Fish King?|r", "GameFontNormalLarge")
    rule(page, 371, 16, 137)

    local court = block(page, 0, 38, width, 120)
    gradient(court, "BACKGROUND", 0, "HORIZONTAL", CreateColor(0.04, 0.22, 0.23), CreateColor(0.03, 0.11, 0.14))
    local frame = block(court, 8, 6, 108, 108)
    gradient(frame, "BACKGROUND", 0, "VERTICAL", CreateColor(0.53, 0.29, 0.10), CreateColor(1, 0.77, 0.37))
    local portrait = place(frame:CreateTexture(nil, "ARTWORK"), 2, 2, 104, 104)
    portrait:SetTexture(art .. "FishKingTribute.tga")

    local titles = block(court, 120, 0, 400, 120)
    page.name = centered(titles, 23, "Fish King.", "GameFontNormalHuge")
    page.realm = centered(titles, 51, "King of all Fish, crustaceans, and invertebrates.")
    page.waters = centered(titles, 72, "Lord of the ocean, the sea, and the lake.")
    page.rank = centered(titles, 98, "First of his name.", "GameFontNormal")

    local story = page:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    story:SetPoint("TOPLEFT", 12, -173)
    story:SetWidth(width - 24)
    story:SetJustifyH("LEFT")
    story:SetSpacing(4)
    story:SetText("The port of Saltbell once paid its tithe one copper short. "
        .. "With a flick of his fin, the King raised the sea above the city. "
        .. "For seven days, whales cast shadows across the market square.")
    label(page, 12, 246, "On the eighth day, the mayor brought the missing copper.")

    local verdict = block(page, 0, 269, width, 45)
    gradient(verdict, "BACKGROUND", 0, "VERTICAL", CreateColor(0.15, 0.025, 0.045), CreateColor(0.31, 0.05, 0.08))
    rule(verdict, 0, 0, width)
    centered(verdict, 23, gold .. "The King took the coin and let the sea fall.|r", "GameFontNormalLarge")
end

local function masthead()
    -- The full-width painting is stored at power-of-two texture dimensions.
    local scene = place(panel:CreateTexture(nil, "ARTWORK"), 4, 4, 540, 180)
    scene:SetTexture(art .. "BloodShrine.tga")
    local function inscription(y, words, font, color)
        local line = panel:CreateFontString(nil, "OVERLAY", font)
        line:SetPoint("CENTER", panel, "TOPLEFT", 123, -y)
        line:SetShadowColor(0, 0, 0, 1)
        line:SetShadowOffset(1, -2)
        line:SetText(color .. words .. "|r")
        return line
    end
    inscription(51, "THE FISH KING'S", "GameFontHighlightLarge", "|cffffba86")
    local title = inscription(89, "Blood Shrine", "Fancy36Font", "|cffffda91")
    if title:GetStringWidth() > 226 then title:SetFontObject("QuestFont_30") end
    rule(panel, 51, 115, 62)
    rule(panel, 133, 115, 62)
    -- A small, gilt-edged ruby between the two rules.
    for y = -5, 5 do
        local half = 5 - math.abs(y)
        local rim = place(panel:CreateTexture(nil, "ARTWORK"), 123 - half, 115 + y, half * 2 + 1, 1)
        rim:SetColorTexture(0.98, 0.68, 0.28, 1)
        if half > 0 then
            local facet = place(panel:CreateTexture(nil, "OVERLAY"), 124 - half, 115 + y, half * 2 - 1, 1)
            facet:SetColorTexture(0.84 - y * 0.06, 0.06, 0.12, 1)
        end
    end
    panel.motto = inscription(138, "", "GameFontHighlight", muted)
    rule(panel, 4, 184, 540)
end

local function build()
    panel = CreateFrame("Frame", "GuildTithePanel", UIParent)
    panel:Hide()
    panel:SetSize(548, 598)
    -- Leave room for the action bar and new-player tips on taller screens.
    local lift = math.min(84, math.max(0, (UIParent:GetHeight() - 638) / 2))
    panel:SetPoint("CENTER", UIParent, "CENTER", 0, lift)
    panel:SetFrameStrata("DIALOG")
    panel:SetClampedToScreen(true)
    panel:EnableMouse(true)
    panel:SetMovable(true)
    panel:RegisterForDrag("LeftButton")
    panel:SetScript("OnDragStart", panel.StartMoving)
    panel:SetScript("OnDragStop", panel.StopMovingOrSizing)
    table.insert(UISpecialFrames, panel:GetName())
    gradient(panel, "BACKGROUND", 0, "VERTICAL", CreateColor(0.46, 0.25, 0.10), CreateColor(0.94, 0.70, 0.34))
    fill(panel, "BORDER", 2, 0.016, 0.065, 0.082)
    masthead()
    local close = CreateFrame("Button", nil, panel, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -4, -4)
    close:SetScript("OnClick", function() panel:Hide() end)
    rule(panel, 14, 557, width)
    panel.goals = check(18, "Show tithe owed", "goals")
    panel.reminders = check(178, "Bank reminders", "reminders")
    button(panel, 384, 564, 150, "Guild prices", function() Tithe.open("prices") end)
    panel.prices = block(panel, 14, 232, width, 320)
    guildPrices(panel.prices)
    panel.prices:Hide()

    panel.tabs = {}
    local function tab(name, title, index, render)
        local b = place(CreateFrame("Button", nil, panel), 5 + index * 135, 185, 133, 36)
        fill(b, "BACKGROUND", 0, 0.042, 0.115, 0.132)
        b.active = gradient(b, "BORDER", 0, "VERTICAL", CreateColor(0.23, 0.025, 0.05), CreateColor(0.47, 0.065, 0.084))
        b.edge = place(b:CreateTexture(nil, "ARTWORK"), 0, 34, b:GetWidth(), 2)
        b.edge:SetColorTexture(0.93, 0.65, 0.27, 1)
        b.caption = b:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        b.caption:SetPoint("CENTER")
        b.title = title
        fill(b, "HIGHLIGHT", 0, 1, 0.83, 0.43, 0.12)
        b:SetScript("OnClick", function() Tithe.open(name) end)
        panel.tabs[name] = b
        panel[name] = block(panel, 14, 232, width, 320)
        render(panel[name])
        panel[name]:Hide()
    end
    tab("overview", "The King's Ledger", 0, overview)
    tab("donations", "Blood Offerings", 1, donations)
    tab("settings", "Tithe Settings", 2, settings)
    tab("king", "The Fish King", 3, king)
    local elapsed = 0
    panel:SetScript("OnUpdate", function(_, delta)
        elapsed = elapsed + delta
        if elapsed >= 1 then
            elapsed = 0
            if Tithe.sync() then Tithe.refresh() end
        end
    end)
end

function Tithe.refresh()
    if not panel or not panel:IsShown() then return end
    local db = GuildTitheDB
    local motto = (panel.view == "king" or Tithe.showGoals(db)) and mottos[panel.view] or mottos.quiet
    panel.motto:SetText(muted .. motto .. "|r")
    panel.goals:SetChecked(Tithe.showGoals(db))
    panel.goals:SetEnabled(db.rate > 0)
    panel.goals:SetAlpha(db.rate > 0 and 1 or 0.5)
    panel.reminders:SetEnabled(Tithe.showGoals(db))
    panel.reminders:SetChecked(Tithe.showGoals(db) and db.reminders)
    panel.reminders:SetAlpha(Tithe.showGoals(db) and 1 or 0.5)
    local page = panel[panel.view]
    if page.update then page:update(db) end
end

function Tithe.open(view)
    if not panel then build() end
    Tithe.sync()
    panel.view = view
    panel.prices:SetShown(view == "prices")
    panel.overview.pending = nil
    panel.donations.number = 1
    for name, b in pairs(panel.tabs) do
        local active = name == view
        b.active:SetShown(active)
        b.edge:SetShown(active)
        b.caption:SetText((active and gold or muted) .. b.title .. "|r")
        panel[name]:SetShown(active)
    end
    panel:Show()
    Tithe.refresh()
end

function Tithe.askReset(scope)
    Tithe.open("overview")
    panel.overview.pending = scope
    Tithe.refresh()
end

function Tithe.toggle()
    if panel and panel:IsShown() then panel:Hide() else Tithe.open("overview") end
end

-- Keep the launcher independent of the ledger panel so the panel can still
-- be created on the first click. Save the angle, not screen coordinates.
local launcher
local function positionLauncher()
    local angle = GuildTitheDB.minimapAngle or math.rad(195)
    local x = (Minimap:GetWidth() / 2 + 6) * math.cos(angle)
    local y = (Minimap:GetHeight() / 2 + 6) * math.sin(angle)
    launcher:ClearAllPoints()
    launcher:SetPoint("CENTER", Minimap, "CENTER", x, y)
end

local function dragLauncher()
    local cx, cy = Minimap:GetCenter()
    if not cx or not cy then return end
    local x, y = GetCursorPosition()
    local scale = Minimap:GetEffectiveScale()
    GuildTitheDB.minimapAngle = math.atan2(y / scale - cy, x / scale - cx)
    positionLauncher()
end

local function stopDragging(self)
    self:SetScript("OnUpdate", nil)
end

function Tithe.initMinimap()
    if launcher or not Minimap then return end
    launcher = CreateFrame("Button", "GuildTitheMinimapButton", Minimap)
    launcher:SetSize(32, 32)
    launcher:SetFrameStrata("MEDIUM")
    launcher:SetFrameLevel(Minimap:GetFrameLevel() + 8)
    launcher:EnableMouse(true)
    launcher:RegisterForClicks("LeftButtonUp")
    launcher:RegisterForDrag("LeftButton")

    local icon = launcher:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("CENTER")
    icon:SetSize(25, 25)
    icon:SetTexture(art .. "FishKing.tga")
    icon:SetMask("Interface\\CharacterFrame\\TempPortraitAlphaMask")
    local ring = launcher:CreateTexture(nil, "OVERLAY")
    ring:SetPoint("TOPLEFT")
    ring:SetSize(54, 54)
    ring:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    launcher:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

    launcher:SetScript("OnClick", Tithe.toggle)
    launcher:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText("The Fish King's Blood Shrine")
        GameTooltip:AddLine('"I own the sea. You fish by my leave."', 1, 0.75, 0.4)
        GameTooltip:AddLine("Click to open or close the King's Ledger.", 1, 1, 1)
        GameTooltip:AddLine("Drag the Fish King around the minimap.", 0.65, 0.8, 0.8)
        GameTooltip:Show()
    end)
    launcher:SetScript("OnLeave", function() GameTooltip:Hide() end)
    launcher:SetScript("OnDragStart", function(self)
        GameTooltip:Hide()
        self:SetScript("OnUpdate", dragLauncher)
    end)
    launcher:SetScript("OnDragStop", stopDragging)
    launcher:SetScript("OnHide", stopDragging)
    Minimap:HookScript("OnSizeChanged", positionLauncher)
    positionLauncher()
end
