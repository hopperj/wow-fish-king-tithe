local _, Tithe = ...

-- CHAT_MSG_MONEY contains localized text. Capture only the player's share
-- from Blizzard's formats, including variants with a separate guild bonus.
local function pattern(format, capture)
    local text = format:gsub("%%1%$[ds]", "\1"):gsub("%%2%$s", "\2")
    text = text:gsub("%%[ds]", "\1", 1):gsub("%%s", "\2")
    text = text:gsub("(%p)", "%%%1")
    return (text:gsub("\1", capture):gsub("\2", ".-"))
end

local formats = {}
local function add(format)
    if format then formats[#formats + 1] = "^" .. pattern(format, "(.-)") .. "$" end
end

add(YOU_LOOT_MONEY_GUILD)
add(LOOT_MONEY_SPLIT_GUILD)
add(YOU_LOOT_MONEY_MOD)
add(LOOT_MONEY_SPLIT_MOD)
add(YOU_LOOT_MONEY)
add(LOOT_MONEY_SPLIT)

local gold = pattern(GOLD_AMOUNT or "%d Gold", "(%%d+)")
local silver = pattern(SILVER_AMOUNT or "%d Silver", "(%%d+)")
local copper = pattern(COPPER_AMOUNT or "%d Copper", "(%%d+)")

local function coins(text, unit, icon)
    return tonumber(text:match(unit) or text:match("(%d+)%s*|T[^|]-UI%-" .. icon .. "Icon:")) or 0
end

function Tithe.lootAmount(message)
    for _, format in ipairs(formats) do
        local share = message:match(format)
        if share then
            share = share:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
            return coins(share, gold, "Gold") * 10000
                + coins(share, silver, "Silver") * 100
                + coins(share, copper, "Copper")
        end
    end
    return 0
end
