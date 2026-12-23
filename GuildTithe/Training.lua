local _, Tithe = ...

-- The General trainer type also covers services such as riding. Require
-- a match to a player class tab, using the client's localized names.
local function classTab(index)
    if not index or index <= Enum.SpellBookSkillLineIndex.General then return end
    local tab = C_SpellBook.GetSpellBookSkillLineInfo(index)
    if tab and not tab.isGuild then return tab end
end

local function isClassSpell(name, category)
    local slot, bank = C_SpellBook.FindSpellBookSlotForSpell(name, true, true, true, true)
    if slot then
        return bank == Enum.SpellBookSpellBank.Player
            and classTab(C_SpellBook.GetSpellBookItemSkillLineIndex(slot, bank)) ~= nil
    end
    if category and category ~= "" then
        for i = 1, C_SpellBook.GetNumSpellBookSkillLines() do
            local tab = classTab(i)
            if tab and tab.name == category then return true end
        end
    end
    -- A first rank may only appear in the spellbook after the server reply.
    return false
end

function Tithe.isGeneralTrainer()
    return C_Trainer.GetTrainerType() == Enum.TrainerType.General and not IsTradeskillTrainer()
end

function Tithe.trainerService(index)
    if issecretvalue(index) or type(index) ~= "number" or index < 1 then return end
    if not Tithe.isGeneralTrainer() then return end
    local cost, profession = GetTrainerServiceCost(index)
    if issecretvalue(cost) or not cost or cost <= 0 or profession == true then return end
    local name, state, _, _, _, category = GetTrainerServiceInfo(index)
    if issecretvalue(name) or not name or name == "" or state ~= "available" then return end
    if issecretvalue(category) then category = nil end
    return cost, name, isClassSpell(name, category)
end

function Tithe.learnedClassSpell(id, index, guildPerk)
    if issecretvalue(id) or issecretvalue(index) or guildPerk or not classTab(index) then return end
    local name = C_Spell.GetSpellName(id)
    if not issecretvalue(name) then return name end
end
