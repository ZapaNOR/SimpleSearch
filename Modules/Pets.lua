local addonName, ns = ...

local Pets = {
    id = "pets",
    label = "Pets",
    prefixes = { "pet", "pets", "battlepet", "battlepets" },
    favoriteIDPrefixes = { "pet:" },
    cache = {},
    dirty = true,
}

local eventFrame = CreateFrame("Frame")

local function capturePetJournalFilters()
    local typeFilters = {}
    local sourceFilters = {}

    for filterIndex = 1, C_PetJournal.GetNumPetTypes() do
        typeFilters[filterIndex] = C_PetJournal.IsPetTypeChecked(filterIndex)
    end

    for filterIndex = 1, C_PetJournal.GetNumPetSources() do
        sourceFilters[filterIndex] = C_PetJournal.IsPetSourceChecked(filterIndex)
    end

    return {
        search = C_PetJournal.GetSearchFilter and C_PetJournal.GetSearchFilter() or "",
        collected = C_PetJournal.IsFilterChecked(LE_PET_JOURNAL_FILTER_COLLECTED),
        uncollected = C_PetJournal.IsFilterChecked(LE_PET_JOURNAL_FILTER_NOT_COLLECTED),
        battlePets = C_PetJournal.IsFilterChecked(LE_PET_JOURNAL_FILTER_TYPE_BATTLE_PETS),
        nonCombatPets = C_PetJournal.IsFilterChecked(LE_PET_JOURNAL_FILTER_TYPE_NON_COMBAT_PETS),
        typeFilters = typeFilters,
        sourceFilters = sourceFilters,
    }
end

local function restorePetJournalFilters(snapshot)
    if not snapshot then
        return
    end

    C_PetJournal.SetSearchFilter(snapshot.search or "")
    C_PetJournal.SetFilterChecked(LE_PET_JOURNAL_FILTER_COLLECTED, snapshot.collected)
    C_PetJournal.SetFilterChecked(LE_PET_JOURNAL_FILTER_NOT_COLLECTED, snapshot.uncollected)
    C_PetJournal.SetFilterChecked(LE_PET_JOURNAL_FILTER_TYPE_BATTLE_PETS, snapshot.battlePets)
    C_PetJournal.SetFilterChecked(LE_PET_JOURNAL_FILTER_TYPE_NON_COMBAT_PETS, snapshot.nonCombatPets)

    for filterIndex, isChecked in pairs(snapshot.typeFilters) do
        C_PetJournal.SetPetTypeFilter(filterIndex, isChecked)
    end

    for filterIndex, isChecked in pairs(snapshot.sourceFilters) do
        C_PetJournal.SetPetSourceChecked(filterIndex, isChecked)
    end
end

function Pets:MarkDirty()
    self.dirty = true
end

function Pets:RefreshCache()
    if not self.dirty then
        return
    end

    self.dirty = false
    wipe(self.cache)

    if not C_PetJournal or not C_PetJournal.GetNumPets or not C_PetJournal.GetPetInfoByIndex then
        return
    end

    local filterSnapshot = capturePetJournalFilters()

    C_PetJournal.SetSearchFilter("")
    C_PetJournal.SetFilterChecked(LE_PET_JOURNAL_FILTER_COLLECTED, true)
    C_PetJournal.SetFilterChecked(LE_PET_JOURNAL_FILTER_NOT_COLLECTED, false)
    C_PetJournal.SetFilterChecked(LE_PET_JOURNAL_FILTER_TYPE_BATTLE_PETS, true)
    C_PetJournal.SetFilterChecked(LE_PET_JOURNAL_FILTER_TYPE_NON_COMBAT_PETS, true)

    for filterIndex = 1, C_PetJournal.GetNumPetTypes() do
        C_PetJournal.SetPetTypeFilter(filterIndex, true)
    end

    for filterIndex = 1, C_PetJournal.GetNumPetSources() do
        C_PetJournal.SetPetSourceChecked(filterIndex, true)
    end

    local petCount = C_PetJournal.GetNumPets() or 0

    for index = 1, petCount do
        local petID, speciesID, isOwned, customName, level, isFavorite, isRevoked, speciesName, icon, petType, _, source, description = C_PetJournal.GetPetInfoByIndex(index)

        if petID and isOwned and speciesName then
            local displayName = customName or speciesName
            local isSummonable, _, summonErrorText = C_PetJournal.GetPetSummonInfo(petID)
            local isSummoned = C_PetJournal.IsCurrentlySummoned and C_PetJournal.IsCurrentlySummoned(petID) or false

            self.cache[#self.cache + 1] = {
                petID = petID,
                speciesID = speciesID,
                displayName = displayName,
                customName = customName,
                speciesName = speciesName,
                icon = icon,
                petType = petType,
                level = level,
                isFavorite = isFavorite,
                isRevoked = isRevoked,
                isSummonable = isSummonable and not isRevoked,
                isSummoned = isSummoned,
                source = source or "",
                description = description or "",
                summonErrorText = summonErrorText or "",
                sortText = ns:NormalizeText(displayName),
            }
        end
    end

    restorePetJournalFilters(filterSnapshot)
end

function Pets:Search(query, limit)
    self:RefreshCache()

    local results = {}
    local normalizedQuery = ns:NormalizeText(query)

    for _, entry in ipairs(self.cache) do
        local score = ns:ScoreQuery(normalizedQuery, entry.displayName, entry.speciesName, entry.source .. " " .. entry.description)
        if score then
            if entry.isFavorite then
                score = score + 25
            end

            if entry.isSummonable then
                score = score + 10
            end

            if entry.isSummoned then
                score = score + 5
            end

            local subtitle = entry.customName and entry.speciesName or "Pet"
            if not entry.isSummonable and entry.summonErrorText ~= "" then
                subtitle = entry.summonErrorText
            end

            results[#results + 1] = {
                id = "pet:" .. entry.petID,
                title = entry.displayName,
                icon = entry.icon,
                score = score,
                sortText = entry.sortText,
                lineView = {
                    icon = entry.icon,
                    title = entry.displayName,
                    subtitle = subtitle,
                    disabled = not entry.isSummonable,
                },
                action = entry.isSummonable and function()
                    ns:Close()
                    C_PetJournal.SummonPetByGUID(entry.petID)
                end or nil,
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

function Pets:OnInitialize()
    eventFrame:RegisterEvent("NEW_PET_ADDED")
    eventFrame:RegisterEvent("PET_JOURNAL_PET_DELETED")
    eventFrame:RegisterEvent("UPDATE_SUMMONPETS_ACTION")
end

eventFrame:SetScript("OnEvent", function(_, event)
    if event == "UPDATE_SUMMONPETS_ACTION" then
        Pets.dirty = true
        return
    end

    Pets:MarkDirty()
end)

ns:RegisterModule(Pets)
