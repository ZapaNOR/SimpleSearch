local addonName, ns = ...

local DEFAULT_ICON = "Interface\\ICONS\\INV_Misc_Gear_01"

local Options = {
    id = "options",
    label = "Options",
    prefixes = { "option", "options", "setting", "settings" },
    favoriteIDPrefixes = { "option-category:", "option-entry:" },
    cache = {},
    dirty = true,
}

local eventFrame = CreateFrame("Frame")

local function buildSearchWords(query)
    local words = {}
    local upperQuery = (query or ""):upper()

    if upperQuery ~= "" then
        words[#words + 1] = upperQuery
    end

    for word in string.gmatch(upperQuery, "([^, ]+)") do
        words[#words + 1] = word
    end

    return words
end

local function ensureSettingsAvailable()
    if C_AddOns and C_AddOns.LoadAddOn and C_AddOns.IsAddOnLoaded and not C_AddOns.IsAddOnLoaded("Blizzard_Settings") then
        C_AddOns.LoadAddOn("Blizzard_Settings")
    end

    return SettingsPanel and Settings and Settings.OpenToCategory and SettingsPanel.GetAllCategories and SettingsPanel.GetLayout
end

local function getCategoryQualifiedName(category)
    if category.GetQualifiedName then
        return category:GetQualifiedName()
    end

    if category.GetName then
        return category:GetName()
    end

    return ""
end

local function buildOptionEntryID(categoryID, initializer, initializerIndex)
    local setting = initializer.GetSetting and initializer:GetSetting() or nil
    local variable = setting and setting.GetVariable and setting:GetVariable() or nil
    local initializerName = initializer.GetName and initializer:GetName() or ""

    if variable and variable ~= "" then
        return "option-entry:" .. categoryID .. ":" .. variable
    end

    initializerName = ns:NormalizeText(initializerName)
    if initializerName ~= "" then
        return "option-entry:" .. categoryID .. ":" .. initializerName
    end

    return "option-entry:" .. categoryID .. ":" .. tostring(initializerIndex)
end

local function openSettingsTarget(categoryID, elementName)
    ns:Close()
    Settings.OpenToCategory(categoryID, elementName)
end

function Options:MarkDirty()
    self.dirty = true
end

function Options:RefreshCache()
    if not self.dirty then
        return
    end

    self.dirty = false
    wipe(self.cache)

    if not ensureSettingsAvailable() then
        return
    end

    local seenCategories = {}
    local seenEntries = {}

    local function addCategory(category)
        if not category or not category.GetID or not category.GetName then
            return
        end

        local categoryID = category:GetID()
        if seenCategories[categoryID] then
            return
        end

        seenCategories[categoryID] = true

        local categoryName = category:GetName()
        local qualifiedName = getCategoryQualifiedName(category)
        local redirectCategory = category.redirectCategory or category
        local redirectCategoryID = redirectCategory:GetID()

        self.cache[#self.cache + 1] = {
            id = "option-category:" .. categoryID,
            kind = "category",
            title = categoryName,
            subtitle = category:HasParentCategory() and qualifiedName or "Options Category",
            categoryID = redirectCategoryID,
            elementName = nil,
            icon = DEFAULT_ICON,
            scoreText = ns:NormalizeText(qualifiedName),
            searchTitle = categoryName,
            searchSubtitle = qualifiedName,
            sortText = ns:NormalizeText(qualifiedName),
        }

        local layout = SettingsPanel:GetLayout(category)
        if layout and layout.IsVerticalLayout and layout:IsVerticalLayout() then
            for initializerIndex, initializer in layout:EnumerateInitializers() do
                local displayInitializer = initializer
                if displayInitializer and displayInitializer.GetParentInitializer then
                    displayInitializer = displayInitializer:GetParentInitializer() or displayInitializer
                end

                if displayInitializer and displayInitializer.GetName and displayInitializer.ShouldShow and displayInitializer:ShouldShow() and not displayInitializer:IsSearchIgnoredInLayout(layout) then
                    local initializerName = displayInitializer:GetName()
                    if initializerName and initializerName ~= "" then
                        local entryID = buildOptionEntryID(redirectCategoryID, displayInitializer, initializerIndex)
                        if not seenEntries[entryID] then
                            seenEntries[entryID] = true

                            local setting = displayInitializer.GetSetting and displayInitializer:GetSetting() or nil
                            local variable = setting and setting.GetVariable and setting:GetVariable() or nil

                            self.cache[#self.cache + 1] = {
                                id = entryID,
                                kind = "setting",
                                title = initializerName,
                                subtitle = qualifiedName,
                                categoryID = redirectCategoryID,
                                elementName = initializerName,
                                icon = DEFAULT_ICON,
                                initializer = displayInitializer,
                                variable = variable,
                                searchTitle = initializerName,
                                searchSubtitle = qualifiedName,
                                sortText = ns:NormalizeText(qualifiedName .. " " .. initializerName),
                            }
                        end
                    end
                end
            end
        end

        if category.GetSubcategories then
            for _, subcategory in ipairs(category:GetSubcategories()) do
                addCategory(subcategory)
            end
        end
    end

    for _, category in ipairs(SettingsPanel:GetAllCategories() or {}) do
        addCategory(category)
    end
end

function Options:Search(query, limit)
    self:RefreshCache()

    local results = {}
    local seenResults = {}
    local normalizedQuery = ns:NormalizeText(query)
    local searchWords = buildSearchWords(query)

    for _, entry in ipairs(self.cache) do
        local score = ns:ScoreQuery(normalizedQuery, entry.searchTitle, entry.searchSubtitle)

        if entry.kind == "setting" and entry.initializer and #searchWords > 0 then
            local tagScore = entry.initializer:MatchesSearchTags(searchWords)
            if tagScore then
                score = math.max(score or 0, tagScore + 150)
            end
        end

        if score then
            if entry.kind == "setting" then
                score = score + 25
            end

            local resultKey = (entry.categoryID or "") .. ":" .. (entry.elementName or "") .. ":" .. ns:NormalizeText(entry.title) .. ":" .. ns:NormalizeText(entry.subtitle)
            if not seenResults[resultKey] then
                seenResults[resultKey] = true

                results[#results + 1] = {
                    id = entry.id,
                    title = entry.title,
                    icon = entry.icon,
                    score = score,
                    sortText = entry.sortText,
                    lineView = {
                        icon = entry.icon,
                        title = entry.title,
                        subtitle = entry.subtitle,
                    },
                    action = function()
                        openSettingsTarget(entry.categoryID, entry.elementName)
                    end,
                }
            end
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

function Options:OnInitialize()
    eventFrame:RegisterEvent("ADDON_LOADED")
end

eventFrame:SetScript("OnEvent", function()
    Options:MarkDirty()
end)

ns:RegisterModule(Options)
