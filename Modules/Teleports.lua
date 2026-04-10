local addonName, ns = ...

local SPELLBOOK_BANK_PLAYER = Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player or "player"
local LEARNED_SPELL_EVENT = "LEARNED_SPELL_IN_SKILL_LINE"

local TELEPORT_DESTINATIONS = {
    [393273] = { destination = "Algeth'ar Academy", category = "Dungeon" },
    [445417] = { destination = "Ara-Kara, City of Echoes", category = "Dungeon" },
    [424187] = { destination = "Atal'Dazar", category = "Dungeon" },
    [159897] = { destination = "Auchindoun", category = "Dungeon" },
    [424153] = { destination = "Black Rook Hold", category = "Dungeon" },
    [159895] = { destination = "Bloodmaul Slag Mines", category = "Dungeon" },
    [393267] = { destination = "Brackenhide Hollow", category = "Dungeon" },
    [445440] = { destination = "Cinderbrew Meadery", category = "Dungeon" },
    [445416] = { destination = "City of Threads", category = "Dungeon" },
    [393766] = { destination = "Court of Stars", category = "Dungeon" },
    [445441] = { destination = "Darkflame Cleft", category = "Dungeon" },
    [424163] = { destination = "Darkheart Thicket", category = "Dungeon" },
    [424197] = { destination = "Dawn of the Infinite", category = "Dungeon" },
    [354468] = { destination = "De Other Side", category = "Dungeon" },
    [1237215] = { destination = "Eco-Dome Al'dani", category = "Dungeon" },
    [410071] = { destination = "Freehold", category = "Dungeon" },
    [131225] = { destination = "Gate of the Setting Sun", category = "Dungeon" },
    [445424] = { destination = "Grim Batol", category = "Dungeon" },
    [159900] = { destination = "Grimrail Depot", category = "Dungeon" },
    [354465] = { destination = "Halls of Atonement", category = "Dungeon" },
    [393283] = { destination = "Halls of Infusion", category = "Dungeon" },
    [393764] = { destination = "Halls of Valor", category = "Dungeon" },
    [159896] = { destination = "Iron Docks", category = "Dungeon" },
    [1254572] = { destination = "Magisters' Terrace", category = "Dungeon" },
    [1254559] = { destination = "Maisara Caverns", category = "Dungeon" },
    [354464] = { destination = "Mists of Tirna Scithe", category = "Dungeon" },
    [131222] = { destination = "Mogu'shan Palace", category = "Dungeon" },
    [410078] = { destination = "Neltharion's Lair", category = "Dungeon" },
    [393276] = { destination = "Neltharus", category = "Dungeon" },
    [1254563] = { destination = "Nexus-Point Xenas", category = "Dungeon" },
    [1216786] = { destination = "Operation: Floodgate", category = "Dungeon" },
    [373274] = { destination = "Operation: Mechagon", category = "Dungeon" },
    [1254555] = { destination = "Pit of Saron", category = "Dungeon" },
    [354463] = { destination = "Plaguefall", category = "Dungeon" },
    [445444] = { destination = "Priory of the Sacred Flame", category = "Dungeon" },
    [373262] = { destination = "Return to Karazhan", category = "Dungeon" },
    [393256] = { destination = "Ruby Life Pools", category = "Dungeon" },
    [354469] = { destination = "Sanguine Depths", category = "Dungeon" },
    [131231] = { destination = "Scarlet Halls", category = "Dungeon" },
    [131229] = { destination = "Scarlet Monastery", category = "Dungeon" },
    [131232] = { destination = "Scholomance", category = "Dungeon" },
    [1254551] = { destination = "Seat of the Triumvirate", category = "Dungeon" },
    [131206] = { destination = "Shado-Pan Monastery", category = "Dungeon" },
    [159899] = { destination = "Shadowmoon Burial Grounds", category = "Dungeon" },
    [445418] = { destination = "Siege of Boralus", category = "Dungeon" },
    [464256] = { destination = "Siege of Boralus", category = "Dungeon" },
    [131228] = { destination = "Siege of Niuzao Temple", category = "Dungeon" },
    [159898] = { destination = "Skyreach", category = "Dungeon" },
    [1254557] = { destination = "Skyreach", category = "Dungeon" },
    [354466] = { destination = "Spires of Ascension", category = "Dungeon" },
    [131205] = { destination = "Stormstout Brewery", category = "Dungeon" },
    [367416] = { destination = "Tazavesh, the Veiled Market", category = "Dungeon" },
    [131204] = { destination = "Temple of the Jade Serpent", category = "Dungeon" },
    [393279] = { destination = "The Azure Vault", category = "Dungeon" },
    [445414] = { destination = "The Dawnbreaker", category = "Dungeon" },
    [159901] = { destination = "The Everbloom", category = "Dungeon" },
    [467553] = { destination = "The MOTHERLODE!!", category = "Dungeon" },
    [467555] = { destination = "The MOTHERLODE!!", category = "Dungeon" },
    [354462] = { destination = "The Necrotic Wake", category = "Dungeon" },
    [393262] = { destination = "The Nokhud Offensive", category = "Dungeon" },
    [445443] = { destination = "The Rookery", category = "Dungeon" },
    [445269] = { destination = "The Stonevault", category = "Dungeon" },
    [410074] = { destination = "The Underrot", category = "Dungeon" },
    [410080] = { destination = "The Vortex Pinnacle", category = "Dungeon" },
    [354467] = { destination = "Theater of Pain", category = "Dungeon" },
    [424142] = { destination = "Throne of the Tides", category = "Dungeon" },
    [393222] = { destination = "Uldaman: Legacy of Tyr", category = "Dungeon" },
    [159902] = { destination = "Upper Blackrock Spire", category = "Dungeon" },
    [424167] = { destination = "Waycrest Manor", category = "Dungeon" },
    [1254400] = { destination = "Windrunner Spire", category = "Dungeon" },

    [432257] = { destination = "Aberrus, the Shadowed Crucible", category = "Raid" },
    [432258] = { destination = "Amirdrassil, the Dream's Hope", category = "Raid" },
    [373190] = { destination = "Castle Nathria", category = "Raid" },
    [1226482] = { destination = "Liberation of Undermine", category = "Raid" },
    [1239155] = { destination = "Manaforge Omega", category = "Raid" },
    [373191] = { destination = "Sanctum of Domination", category = "Raid" },
    [373192] = { destination = "Sepulcher of the First Ones", category = "Raid" },
    [432254] = { destination = "Vault of the Incarnates", category = "Raid" },
}

local Teleports = {
    id = "teleports",
    label = "Teleports",
    prefixes = { "teleport", "teleports", "tp", "dungeon", "dungeons", "raid", "raids"},
    favoriteIDPrefixes = { "teleport:" },
    cache = {},
    dirty = true,
}

local eventFrame = CreateFrame("Frame")

if C_EventUtils and C_EventUtils.IsEventValid and not C_EventUtils.IsEventValid(LEARNED_SPELL_EVENT) then
    if C_EventUtils.IsEventValid("LEARNED_SPELL_IN_TAB") then
        LEARNED_SPELL_EVENT = "LEARNED_SPELL_IN_TAB"
    else
        LEARNED_SPELL_EVENT = nil
    end
end

local function buildCastName(spellID, spellName)
    local subtext = C_Spell.GetSpellSubtext and C_Spell.GetSpellSubtext(spellID)
    if subtext and subtext ~= "" then
        return string.format("%s(%s)", spellName, subtext)
    end

    return spellName
end

local function shouldIncludeSpell(spellID, spellName)
    if TELEPORT_DESTINATIONS[spellID] then
        return true
    end

    local normalizedName = ns:NormalizeText(spellName)
    if normalizedName:sub(1, 7) == "path of" then
        return true
    end

    return normalizedName:sub(1, 9) == "teleport "
end

function Teleports:MarkDirty()
    self.dirty = true
end

function Teleports:RefreshCache()
    if not self.dirty then
        return
    end

    self.dirty = false
    wipe(self.cache)

    if not C_SpellBook or not C_SpellBook.GetSpellBookSkillLineInfo or not C_SpellBook.GetSpellBookItemInfo then
        return
    end

    local generalSkillLine = Enum.SpellBookSkillLineIndex and Enum.SpellBookSkillLineIndex.General or 1
    local skillLineInfo = C_SpellBook.GetSpellBookSkillLineInfo(generalSkillLine)
    if not skillLineInfo then
        return
    end

    local seenSpellIDs = {}

    local function addSpell(spellID)
        if not spellID then
            return
        end

        local resolvedSpellID = C_Spell.GetOverrideSpell and C_Spell.GetOverrideSpell(spellID) or spellID
        if resolvedSpellID then
            spellID = resolvedSpellID
        end

        if seenSpellIDs[spellID] then
            return
        end

        seenSpellIDs[spellID] = true

        local spellInfo = C_Spell.GetSpellInfo(spellID)
        if not spellInfo or not spellInfo.name or C_Spell.IsSpellPassive(spellID) then
            return
        end

        if not shouldIncludeSpell(spellID, spellInfo.name) then
            return
        end

        local metadata = TELEPORT_DESTINATIONS[spellID]
        local isUsable = true
        if C_Spell.IsSpellUsable then
            isUsable = C_Spell.IsSpellUsable(spellID)
        end

        self.cache[#self.cache + 1] = {
            spellID = spellID,
            spellName = spellInfo.name,
            castName = buildCastName(spellID, spellInfo.name),
            destination = metadata and metadata.destination or spellInfo.name,
            category = metadata and metadata.category or "Teleport",
            icon = spellInfo.iconID,
            isUsable = isUsable and not UnitAffectingCombat("player"),
            sortText = ns:NormalizeText((metadata and metadata.destination or spellInfo.name) .. " " .. spellInfo.name),
        }
    end

    local firstSlot = skillLineInfo.itemIndexOffset + 1
    local lastSlot = skillLineInfo.itemIndexOffset + skillLineInfo.numSpellBookItems

    for slotIndex = firstSlot, lastSlot do
        local itemInfo = C_SpellBook.GetSpellBookItemInfo(slotIndex, SPELLBOOK_BANK_PLAYER)
        if itemInfo then
            if itemInfo.itemType == Enum.SpellBookItemType.Flyout and itemInfo.actionID and GetFlyoutInfo and GetFlyoutSlotInfo then
                local _, _, numFlyoutSlots = GetFlyoutInfo(itemInfo.actionID)
                numFlyoutSlots = numFlyoutSlots or 0
                for flyoutIndex = 1, numFlyoutSlots do
                    local flyoutSpellID = GetFlyoutSlotInfo(itemInfo.actionID, flyoutIndex)
                    if flyoutSpellID and IsSpellKnownOrOverridesKnown(flyoutSpellID) then
                        addSpell(flyoutSpellID)
                    end
                end
            elseif itemInfo.spellID then
                addSpell(itemInfo.spellID)
            end
        end
    end
end

function Teleports:Search(query, limit)
    self:RefreshCache()

    local results = {}
    local normalizedQuery = ns:NormalizeText(query)

    for _, entry in ipairs(self.cache) do
        local score = ns:ScoreQuery(normalizedQuery, entry.destination, entry.spellName, entry.category)
        if score then
            if entry.isUsable then
                score = score + 10
            end

            local subtitle = entry.category == "Teleport" and "Teleport" or (entry.category .. " Teleport")
            if entry.destination ~= entry.spellName then
                subtitle = entry.spellName
            end

            results[#results + 1] = {
                id = "teleport:" .. entry.spellID,
                title = entry.destination,
                icon = entry.icon,
                score = score,
                sortText = entry.sortText,
                macroText = "/cast " .. entry.castName,
                lineView = {
                    icon = entry.icon,
                    title = entry.destination,
                    subtitle = subtitle,
                    disabled = not entry.isUsable,
                },
            }
        end
    end

    table.sort(results, function(left, right)
        if left.score ~= right.score then
            return left.score > right.score
        end

        return left.sortText < right.sortText
    end)

    while #results > limit do
        table.remove(results)
    end

    return results
end

function Teleports:OnInitialize()
    if LEARNED_SPELL_EVENT then
        eventFrame:RegisterEvent(LEARNED_SPELL_EVENT)
    end
    eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
    eventFrame:RegisterEvent("PLAYER_REGEN_DISABLED")
    eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
    eventFrame:RegisterEvent("SPELLS_CHANGED")
    eventFrame:RegisterEvent("SPELL_UPDATE_COOLDOWN")
    eventFrame:RegisterEvent("SPELL_UPDATE_USABLE")
end

eventFrame:SetScript("OnEvent", function(_, event)
    if event == LEARNED_SPELL_EVENT or event == "SPELLS_CHANGED" or event == "PLAYER_ENTERING_WORLD" then
        Teleports:MarkDirty()
        return
    end

    Teleports.dirty = true
end)

ns:RegisterModule(Teleports)
