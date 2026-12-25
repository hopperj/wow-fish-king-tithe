-- Smoke-test the complete TOC with a small WoW frame mock in Lua 5.1.
local t, objects, methods = {}, {}, {}
local function noop() end
local function frame(kind, name, parent)
    local f = { parent=parent, name=name, scripts={}, events={}, shown=true, text="" }
    setmetatable(f,{__index=methods})
    if name then _G[name]=f end
    objects[#objects+1]=f
    return f
end
for key in ("SetPoint SetAllPoints SetWidth SetHeight SetColorTexture SetGradient SetTexture SetWordWrap SetJustifyH SetFontString SetFontObject SetHitRectInsets SetAutoFocus SetMaxLetters SetFrameStrata SetClampedToScreen EnableMouse SetMovable RegisterForDrag SetShadowColor SetShadowOffset SetAlpha SetChecked SetFocus ClearFocus ClearAllPoints StartMoving StopMovingOrSizing"):gmatch("%S+") do
    methods[key]=noop
end
methods.SetSpacing=noop
function methods:HasFocus() return false end
function methods:CreateFontString() return frame(nil,nil,self) end
methods.CreateTexture=methods.CreateFontString
function methods:GetName() return self.name end
function methods:GetHeight() return 900 end
function methods:GetWidth() return self.width end
function methods:GetParent() return self.parent end
function methods:SetSize(w) self.width=w end
function methods:GetStringWidth() return #self.text*6 end
function methods:SetText(s) self.text=s end
function methods:GetText() return self.text end
function methods:SetEnabled(v) self.enabled=v end
function methods:SetShown(v) self.shown=v end
function methods:Hide() self.shown=false end
function methods:Show() self.shown=true end
function methods:IsShown() return self.shown end
function methods:RegisterEvent(ev) self.events[ev]=true end
function methods:UnregisterEvent(ev) self.events[ev]=nil end
function methods:UnregisterAllEvents() self.events={} end
function methods:SetScript(k,v) self.scripts[k]=v end
local function fire(ev,...)
    for _,f in ipairs(objects) do if f.events[ev] then f.scripts.OnEvent(f,ev,...) end end
end
local function click(text)
    for _,f in ipairs(objects) do
        if f.scripts.OnClick and f.text:find(text,1,true) then
            assert(f.enabled~=false)
            f.scripts.OnClick(f)
            return
        end
    end
    error("missing button "..text)
end
CreateFrame, CreateColor, hooksecurefunc = frame, noop, noop
UIParent, UISpecialFrames, SlashCmdList = frame(), {}, {}
Enum={PlayerInteractionType={GuildBanker=1,Trainer=2}}
C_DateAndTime={GetSecondsUntilDailyReset=function() return 500 end,GetSecondsUntilWeeklyReset=function() return 600 end}
C_CurrencyInfo={GetCoinTextureString=tostring}
C_ChatInfo={RegisterAddonMessagePrefix=function() return true end,SendAddonMessage=noop}
GetServerTime,GetTime,GetMoney=function() return 1800000000 end,function() return 1 end,function() return 0 end
GetGuildInfo,UnitFactionGroup,GetRealmID=function() return "Harbor" end,function() return "Alliance" end,function() return 123 end
WOW_PROJECT_ID=42
issecretvalue,IsInGuild,date=function() return false end,function() return true end,os.date
for line in io.lines("GuildTithe/GuildTithe.toc") do
    local file=line:match("^([%w]+%.lua)")
    if file then assert(loadfile("GuildTithe/"..file))("GuildTithe",t) end
end
fire("ADDON_LOADED","GuildTithe")
fire("PLAYER_ENTERING_WORLD")
local cmd=SlashCmdList.GUILDTITHE
cmd("")
click("Guild prices")
local panel=GuildTithePanel
assert(panel.view=="prices" and panel.prices.shown and not panel.overview.shown)
click("Query")
assert(t.prices.mode()==2)
click("DBRecent")
assert(t.prices.source()=="DBRecent")
TSM_API={GetCustomPriceValue=function() return 225 end}
function UnitName() return "Rina" end
assert(t.prices.localReport(4306).unit==225)
t.prices.displayID=4306
click("Saved prices")
for _,f in ipairs(objects) do assert(not f.text:lower():find("withdraw")) end
click("Offerings")
assert(panel.donations.shown and not panel.prices.shown)
cmd("withdraw 2g")
assert(GuildTitheDB.paid==0 and #GuildTitheDB.history==0 and not GuildTitheDB.last)
cmd("item 2g")
assert(GuildTitheDB.paid==20000 and panel.donations.entries[1].source.text=="Item (manual)")
cmd("undo")
assert(GuildTitheDB.paid==0)
cmd("settings")
cmd("reset confirm")
cmd("prices")
assert(t.prices.mode()==2 and panel.prices.shown)
assert(t.prices.cached(4306).sender=="Rina")
click("Off")
assert(t.prices.mode()==0)
print("Complete addon load, guild settings, navigation, donation edit, undo and reset passed")
