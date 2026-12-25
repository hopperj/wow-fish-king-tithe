-- Run from the repository root with Lua 5.1. Isolated addon instances
-- exchange real wire payloads over a simulated guild channel.
local clock = 100
local function step(dt) clock = clock + dt end
local function client(name, hasTSM, saved)
    local e = setmetatable({ name = name, guild = "Harbor", frames = {}, out = {},
        bags = 12, stock = 0, tab = 1, unit = 225, vendor = 10, links = true }, {__index = _G})
    e._G = e
    e.date = os.date
    e.Enum = { BagIndex = { Backpack = 0 }, SendAddonMessageResult = { Success = 0 },
        RegisterAddonMessagePrefixResult = { Success = 0 } }
    e.WOW_PROJECT_ID, e.NUM_TOTAL_EQUIPPED_BAG_SLOTS = 42, 0
    function e.GetServerTime() return 1800000000 + math.floor(clock) end
    function e.GetTime() return clock end
    function e.issecretvalue(v) return v == "restricted" end
    function e.GetRealmID() return 123 end
    function e.GetGuildInfo() return e.guild end
    function e.IsInGuild() return e.guild ~= nil end
    function e.UnitName() return name end
    function e.UnitFactionGroup() return "Alliance" end
    function e.CreateFrame()
        local f = { events = {} }
        function f:RegisterEvent(event) self.events[event] = true end
        function f:UnregisterAllEvents() self.events = {} end
        function f:SetScript(kind, fn) self[kind] = fn end
        table.insert(e.frames, f)
        return f
    end
    function e.fire(event, ...)
        for _, f in ipairs(e.frames) do
            if f.events[event] then f:OnEvent(event, ...) end
        end
    end
    function e.tick()
        step(1.1)
        for _, f in ipairs(e.frames) do if f.OnUpdate then f:OnUpdate(1.1) end end
    end
    function e.receive(msg, sender, channel)
        e.fire("CHAT_MSG_ADDON", "FishTitheP1", msg, channel or "GUILD", sender .. "-Realm")
    end
    e.C_ChatInfo = {
        RegisterAddonMessagePrefix = function(tag) assert(tag == "FishTitheP1") return 0 end,
        SendAddonMessage = function(tag, body, channel)
            assert(tag == "FishTitheP1" and channel == "GUILD" and #body <= 220)
            if e.block then return 1 end
            table.insert(e.out, body)
            return 0
        end,
    }
    if hasTSM then
        e.TSM_API = {GetCustomPriceValue = function(source, item)
            assert(source == "DBMarket" and item == "i:4306")
            return e.unit
        end}
    end
    local link = "|Hitem:4306:|h[Silk Cloth]|h"
    e.C_Item = {GetItemInfo = function() return "Silk Cloth",link,1,1,1,"","",20,"",1,e.vendor end}
    e.C_Container = {GetContainerNumSlots = function() return 1 end,
        GetContainerItemInfo = function() if e.bags > 0 then return {itemID=4306,stackCount=e.bags} end end}
    function e.GetCurrentGuildBankTab() return e.tab end
    function e.GetGuildBankItemInfo(_, slot) if slot==1 and e.stock>0 then return 1,e.stock end end
    function e.GetGuildBankItemLink() if e.links then return link end end
    local function noop() end
    local t = {refresh=noop, announceItem=noop, sync=noop, money=tostring}
    for _, mod in ipairs({"Ledger", "GuildPrices", "Items"}) do
        setfenv(assert(loadfile("GuildTithe/"..mod..".lua")), e)("GuildTithe", t)
    end
    e.t, e.p, e.db = t, t.prices, saved or t.newLedger()
    e.GuildTitheDB = e.db
    e.fire("PLAYER_ENTERING_WORLD")
    function e.bag(n) e.bags = e.bags+n e.fire("BAG_UPDATE_DELAYED") end
    function e.bank(n) e.stock = e.stock+n e.fire("GUILDBANKBAGSLOTS_CHANGED") end
    t.watchBank(true)
    e.bank(0)
    return e
end

local a, b = client("Alice", false), client("Ben", true)
local d = a.db
assert(a.p.mode()==0 and b.p.mode()==0)
a.p.configure(2)
b.p.configure(3)
a.bag(-3) a.bank(3)
a.bank(2) a.bag(-2)
assert(d.paid==50 and #d.history==2)
a.tick()
assert(#a.out==1 and a.out[1]:match("^1|Q|42%.123%.A|") and a.out[1]:match("|4306|M|0$"))
b.receive(a.out[1],"Alice")
b.receive(a.out[1],"Alice")
step(3) b.tick() b.tick()
assert(#b.out==1 and b.out[1]:match("|4306|M|225$") and #b.db.history==0)
local reply = b.out[1]
a.receive(reply,"Ben","PARTY")
a.receive(reply,"Alice")
a.receive(reply:gsub("123","999"),"Ben")
a.receive(reply:gsub("4306","4338"),"Ben")
a.receive(reply:gsub("M|225","B|225"),"Ben")
a.receive(reply:gsub("|225$","|0"),"Ben")
a.receive(reply:gsub("%-%d+%-","-0-"),"Ben")
a.receive("restricted","Ben")
assert(d.paid==50)
assert(not a.t.setItemPrice(d.history[2],"30c"))
a.t.resetGoal(d,"weekly")
a.receive(reply,"Ben")
a.receive(reply,"Ben")
assert(d.paid==735 and d.lifetime==735 and d.weekly.start.paid==735 and d.daily.paid==735)
assert(d.history[1].item.reporter=="Ben-Realm" and d.history[2].item.priceSource=="Custom")
d.itemPrices[4306]=nil
a.bank(-5) a.bag(5)
assert(d.paid==-390 and d.itemPaid==-390 and a.t.otherExpenses(d)==0 and a.t.due(d)==390)
assert(a.t.due(d,nil,"weekly")==1125 and d.history[3].item.withdrawal)
assert(not a.t.setItemPrice(d.history[3],"1s"))
assert(d.paid==235 and d.history[3].amount==-500)
assert(not a.t.setItemPrice(d.history[3],"0c") and d.paid==735)
a.p.settings().logOnly=true
a.bank(1) a.bag(-1) a.bag(1) a.bank(-1)
assert(d.paid==835 and d.history[5].amount==0 and d.history[5].item.logOnly)
assert(not a.t.setItemPrice(d.history[5],"3s") and d.paid==835)
assert(not a.t.record(d,"withdraw","1g",a.GetServerTime()) and d.paid==-9165)
assert(not a.t.record(d,"undo") and d.paid==835 and d.itemPaid==835)
print("Matched transfers, one request per item, private ledger, period resets and manual prices passed")

local c = client("Cora",false)
c.p.configure(1)
c.receive(reply,"Ben")
c.bag(-1) c.bank(1)
assert(c.db.paid==10 and c.p.cached(4306).unit==225)
assert(not c.t.askPrice(c.db.history[1]) and c.db.paid==225)
c.receive(a.out[1],"Alice")
c.tick()
assert(#c.out==0)
c.guild="Different"
c.fire("PLAYER_GUILD_UPDATE","player")
assert(c.p.mode()==0 and not c.p.cached(4306))
c.p.configure(2)
c.bag(-1) c.bank(1)
c.tick()
assert(#c.out==1)
step(21) c.tick()
assert(c.db.paid==235 and c.p.status:match("No guild reply"))
c.receive(reply, "Ben")
assert(c.db.paid==235)
step(61)
c.p.lookup("4306")
c.p.configure(0)
c.tick()
assert(#c.out==1)
c.p.configure(2)
c.block=true
c.p.lookup("4306")
c.tick()
assert(c.p.status:match("failed"))
print("Passive cache, opt-in, guild isolation, timeout, disable and send failures passed")

local x = client("X",true)
x.bag(-12) x.bank(12)
assert(x.db.paid==2700)
x.bag(12) x.bank(-12)
assert(x.db.paid==0 and #x.db.history==2 and #x.out==0)
x.bank(20) step(2) x.bag(-1)
x.tab=2 x.bank(0) x.bag(-1)
x.t.watchBank(false) x.bank(1)
assert(#x.db.history==2)
x.t.watchBank(true) x.bank(0)
x.links=false x.bank(1) x.bag(-1)
x.links=true x.bank(0)
assert(#x.db.history==2)
x.p.configure(2)
x.p.lookup("4306") x.tick()
assert(x.p.cached(4306).own and x.p.cached(4306).sender=="X")
b.receive(x.out[1],"X") step(3) b.tick()
x.receive(b.out[#b.out],"Ben")
assert(x.p.cached(4306).unit==225 and #x.db.history==2)
print("Local TSM, last stack, stale/missing updates, tab and manual price lookup passed")

-- A withdrawal with no vendor price can be valued after the daily reset.
local y = client("Yara",false)
y.vendor=0
y.p.configure(2)
y.stock=4
y.t.watchBank(false)
y.t.watchBank(true)
y.bank(0)
y.bank(-4) y.bag(4)
assert(#y.db.history==1 and y.db.paid==0 and y.db.history[1].item.withdrawal)
y.tick()
b.receive(y.out[1],"Yara")
step(3) b.tick()
y.db.daily.endsAt=1
y.t.advance(y.db,"daily",y.GetServerTime(),86400)
y.receive(b.out[#b.out],"Ben")
assert(y.db.paid==-900 and y.db.daily.paid==0 and y.db.weekly.itemPaid==-900)
assert(y.db.lifetime==-900 and y.t.otherExpenses(y.db)==0 and y.t.due(y.db)==900)
y.db.rate=0
assert(y.t.due(y.db)==0)
print("Unpriced withdrawal, asynchronous valuation, rate zero and daily reset passed")

-- X and Z lack TSM. Y supplies a direct report, then goes offline.
local X, Y = client("Xavier",false), client("Yvonne",true)
X.p.configure(2)
Y.p.configure(3)
X.bag(-1) X.bank(1) X.tick()
Y.receive(X.out[1],"Xavier")
local firstRead = Y.GetServerTime()
step(3) Y.tick()
X.receive(Y.out[1],"Yvonne")
assert(X.db.paid==225 and X.p.cached(4306).time==firstRead)
assert(Y.p.cached(4306).time==firstRead and Y.p.cached(4306).own)
Y=nil
step(3*86400)
X=client("Xavier",false,X.db) -- frame timers and session data were lost
assert(X.p.cached(4306).time==firstRead)
X.p.configure(3)
local Z=client("Zoe",false)
Z.p.configure(2)
Z.stock=2 Z.t.watchBank(false) Z.t.watchBank(true) Z.bank(0)
Z.bank(-2) Z.bag(2) Z.tick()
X.receive(Z.out[1],"Zoe")
step(6) X.tick()
assert(#X.out==1 and X.out[1]:match("^1|H|") and X.out[1]:match("|225|"..firstRead.."|Yvonne%-Realm$"))
local relay=X.out[1]
Z.receive(relay:gsub("|225|%d+|","|225|9999999999|"),"Xavier")
Z.receive(relay.."|bad","Xavier")
Z.receive(relay:gsub("|225|%d+|","|225|0|"),"Xavier")
assert(Z.db.paid==-20 and not Z.p.cached(4306))
Z.receive(relay,"Xavier")
local withdrawal=Z.db.history[1].item
assert(withdrawal.reporter=="Yvonne-Realm" and withdrawal.relay=="Xavier-Realm")
assert(withdrawal.readAt==firstRead and Z.db.paid==-450)
assert(#Z.p.reports(4306)==1 and #Z.db.history==1)
print("X saved Y's price, reloaded and answered Z's withdrawal three days later with Y offline")

-- The first reply need not be the newest. A later direct price can be
-- lower. Late stale or same-time relays must never undo the improvement.
local N=client("Newer",true)
N.p.configure(3)
N.unit=175
N.receive(Z.out[1],"Zoe")
local newerRead=N.GetServerTime()
step(3) N.tick()
Z.receive(N.out[1],"Newer")
Z.receive(relay,"Xavier")
Z.receive(relay:gsub("|225|%d+|","|800|"..newerRead.."|"),"Xavier")
assert(Z.db.paid==-350 and #Z.db.history==1 and withdrawal.readAt==newerRead)
assert(#Z.p.reports(4306)==2 and Z.p.cached(4306).sender=="Newer-Realm")
step(90)
Z=client("Zoe",false,Z.db)
Z.bag(-1) Z.bank(1) Z.tick()
assert(Z.db.paid==-175 and Z.db.history[2].item.unit==175)
X.receive(Z.out[1],"Zoe") step(6) X.tick()
assert(#X.out==2)
Z.receive(X.out[2],"Xavier")
assert(Z.db.paid==-175 and Z.p.cached(4306).time==newerRead)
assert(Z.db.history[2].item.reporter=="Newer-Realm")
assert(Z.t.askPrice(Z.db.history[2]) and Z.db.paid==-175)
Z.p.configure(2,"B")
assert(not Z.p.cached(4306))
Z.p.configure(2,"M")
assert(Z.p.cached(4306).unit==175)
Z.guild="Elsewhere"
Z.p.configure(3)
assert(not Z.p.cached(4306))
print("Newest observation wins in either order, ties stick, and persisted guild/source partitions passed")

-- Unsolicited traffic cannot reprice transactions. A Share client that
-- heard another member's question can keep the answer without a ledger edit.
local watcher, asker, provider = client("Watcher",false), client("Asker",false), client("Provider",true)
watcher.p.configure(3) asker.p.configure(2) provider.p.configure(3)
asker.p.lookup("4306") asker.tick()
watcher.receive(asker.out[1],"Asker")
provider.receive(asker.out[1],"Asker") step(3) provider.tick()
watcher.receive(provider.out[1],"Provider")
assert(watcher.p.cached(4306).sender=="Provider-Realm" and #watcher.db.history==0)
watcher.p.configure(2)
watcher.receive(asker.out[1],"Asker") step(6) watcher.tick()
assert(#watcher.out==0)
watcher.db.itemPrices[4306]=333
watcher.bag(-1) watcher.bank(1)
assert(watcher.db.paid==333 and watcher.db.history[1].item.priceSource=="Custom")
print("Observed question and reply, opt-in relay permission and manual priority passed")
