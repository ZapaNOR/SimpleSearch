local addonName, ns = ...

local Toys = {
    id = "toys",
    label = "Toys",
    prefixes = { "toy", "toys" },
    favoriteIDPrefixes = { "toy:" },
    cache = {},
    dirty = true,
}

local eventFrame = CreateFrame("Frame")

local function captureToyFilters()
    local sourceFilters = {}
    local expansionFilters = {}

    for filterIndex = 1, C_PetJournal.GetNumPetSources() do
        if C_ToyBoxInfo.IsToySourceValid(filterIndex) then
            sourceFilters[filterIndex] = C_ToyBox.IsSourceTypeFilterChecked(filterIndex)
        end
    end

    for filterIndex = 1, GetNumExpansions() do
        expansionFilters[filterIndex] = C_ToyBox.IsExpansionTypeFilterChecked(filterIndex)
    end

    return {
        collectedShown = C_ToyBox.GetCollectedShown(),
        uncollectedShown = C_ToyBox.GetUncollectedShown(),
        unusableShown = C_ToyBox.GetUnusableShown(),
        sourceFilters = sourceFilters,
        expansionFilters = expansionFilters,
    }
end

local function restoreToyFilters(snapshot)
    if not snapshot then
        return
    end

    C_ToyBox.SetCollectedShown(snapshot.collectedShown)
    C_ToyBox.SetUncollectedShown(snapshot.uncollectedShown)
    C_ToyBox.SetUnusableShown(snapshot.unusableShown)

    for filterIndex, isChecked in pairs(snapshot.sourceFilters) do
        C_ToyBox.SetSourceTypeFilter(filterIndex, isChecked)
    end

    for filterIndex, isChecked in pairs(snapshot.expansionFilters) do
        C_ToyBox.SetExpansionTypeFilter(filterIndex, isChecked)
    end

    C_ToyBox.ForceToyRefilter()
end

function Toys:MarkDirty()
    self.dirty = true
end

function Toys:RefreshCache()
    if not self.dirty then
        return
    end

    self.dirty = false
    wipe(self.cache)

    if not C_ToyBox or not C_ToyBox.GetNumFilteredToys or not C_ToyBox.GetToyFromIndex or not C_ToyBox.GetToyInfo then
        return
    end

    local filterSnapshot = captureToyFilters()

    C_ToyBox.SetCollectedShown(true)
    C_ToyBox.SetUncollectedShown(false)
    C_ToyBox.SetUnusableShown(true)
    C_ToyBox.SetAllSourceTypeFilters(true)
    C_ToyBox.SetAllExpansionTypeFilters(true)
    C_ToyBox.ForceToyRefilter()

    local toyCount = C_ToyBox.GetNumFilteredToys() or 0

    for index = 1, toyCount do
        local itemID = C_ToyBox.GetToyFromIndex(index)
        if itemID and itemID ~= -1 then
            local resolvedItemID, name, icon, isFavorite = C_ToyBox.GetToyInfo(itemID)
            if resolvedItemID and name then
                self.cache[#self.cache + 1] = {
                    itemID = itemID,
                    name = name,
                    icon = icon,
                    isFavorite = isFavorite,
                    isUsable = PlayerHasToy(itemID),
                    sortText = ns:NormalizeText(name),
                }
            end
        end
    end

    restoreToyFilters(filterSnapshot)
end

function Toys:Search(query, limit)
    self:RefreshCache()

    local results = {}
    local normalizedQuery = ns:NormalizeText(query)

    for _, entry in ipairs(self.cache) do
        local score = ns:ScoreQuery(normalizedQuery, entry.name)
        if score then
            if entry.isFavorite then
                score = score + 25
            end

            if entry.isUsable then
                score = score + 10
            end

            results[#results + 1] = {
                id = "toy:" .. entry.itemID,
                title = entry.name,
                icon = entry.icon,
                score = score,
                sortText = entry.sortText,
                macroText = "/use " .. entry.name,
                lineView = {
                    icon = entry.icon,
                    title = entry.name,
                    subtitle = "Toy",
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

function Toys:OnInitialize()
    eventFrame:RegisterEvent("NEW_TOY_ADDED")
    eventFrame:RegisterEvent("TOYS_UPDATED")
    eventFrame:RegisterEvent("SPELLS_CHANGED")
end

eventFrame:SetScript("OnEvent", function()
    Toys:MarkDirty()
end)

ns:RegisterModule(Toys)
