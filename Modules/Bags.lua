local addonName, ns = ...

local Bags = {
    id = "bags",
    label = "Bags",
    prefixes = { "bag", "bags", "inventory", "inv" },
    favoriteIDPrefixes = { "bag:" },
    cache = {},
    dirty = true,
    waitingForItemInfo = false,
}

local eventFrame = CreateFrame("Frame")

local function iterateBagIDs(callback)
    for bagID = 0, NUM_BAG_SLOTS do
        callback(bagID)
    end

    local reagentBagID = Enum.BagIndex and Enum.BagIndex.ReagentBag
    if reagentBagID and reagentBagID > NUM_BAG_SLOTS then
        callback(reagentBagID)
    end
end

local function getItemInfo(itemReference)
    if C_Item and C_Item.GetItemInfo then
        return C_Item.GetItemInfo(itemReference)
    end

    return GetItemInfo(itemReference)
end

local function getItemSpell(itemReference)
    if C_Item and C_Item.GetItemSpell then
        return C_Item.GetItemSpell(itemReference)
    end

    return GetItemSpell(itemReference)
end

local function isItemUsable(itemReference)
    if C_Item and C_Item.IsUsableItem then
        local isUsable = C_Item.IsUsableItem(itemReference)
        return isUsable == true
    end

    local isUsable = IsUsableItem(itemReference)
    return isUsable == true
end

local function buildSubtitle(entry)
    local typeLabel = entry.itemType or "Bag Item"

    if entry.totalCount > 1 then
        return string.format("%s  x%d", typeLabel, entry.totalCount)
    end

    return typeLabel
end

function Bags:MarkDirty()
    self.dirty = true
end

function Bags:RefreshCache()
    if not self.dirty then
        return
    end

    self.dirty = false
    self.waitingForItemInfo = false
    wipe(self.cache)

    if not C_Container or not C_Container.GetContainerNumSlots or not C_Container.GetContainerItemInfo then
        return
    end

    local groupedItems = {}

    iterateBagIDs(function(bagID)
        local slotCount = C_Container.GetContainerNumSlots(bagID) or 0

        for slotID = 1, slotCount do
            local containerInfo = C_Container.GetContainerItemInfo(bagID, slotID)
            local itemID = containerInfo and containerInfo.itemID

            if itemID then
                local itemLink = containerInfo.hyperlink
                local itemName, resolvedItemLink, _, _, _, itemType, itemSubType, _, _, icon = getItemInfo(itemLink or itemID)

                if not itemName then
                    self.waitingForItemInfo = true
                else
                    local entry = groupedItems[itemID]
                    if not entry then
                        entry = {
                            itemID = itemID,
                            itemLink = resolvedItemLink or itemLink,
                            name = itemName,
                            icon = icon or containerInfo.iconFileID,
                            itemType = itemType,
                            itemSubType = itemSubType,
                            totalCount = 0,
                            hasUseEffect = false,
                            isUsable = false,
                            sortText = ns:NormalizeText(itemName),
                        }
                        groupedItems[itemID] = entry
                    end

                    entry.totalCount = entry.totalCount + (containerInfo.stackCount or 1)
                    entry.itemLink = entry.itemLink or resolvedItemLink or itemLink
                    entry.icon = entry.icon or icon or containerInfo.iconFileID
                    entry.itemType = entry.itemType or itemType
                    entry.itemSubType = entry.itemSubType or itemSubType
                    entry.hasUseEffect = entry.hasUseEffect or getItemSpell(entry.itemLink or entry.itemID) ~= nil
                    entry.isUsable = entry.hasUseEffect and isItemUsable(entry.itemLink or entry.itemID)
                end
            end
        end
    end)

    for _, entry in pairs(groupedItems) do
        self.cache[#self.cache + 1] = entry
    end
end

function Bags:Search(query, limit)
    self:RefreshCache()

    local results = {}
    local normalizedQuery = ns:NormalizeText(query)

    for _, entry in ipairs(self.cache) do
        local score = ns:ScoreQuery(normalizedQuery, entry.name, entry.itemType, entry.itemSubType)
        if score then
            if entry.isUsable then
                score = score + 10
            end

            results[#results + 1] = {
                id = "bag:" .. entry.itemID,
                title = entry.name,
                icon = entry.icon,
                score = score,
                sortText = entry.sortText,
                macroText = entry.isUsable and ("/use item:" .. entry.itemID) or nil,
                lineView = {
                    icon = entry.icon,
                    title = entry.name,
                    subtitle = buildSubtitle(entry),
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

function Bags:OnInitialize()
    eventFrame:RegisterEvent("BAG_UPDATE_DELAYED")
    eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
    eventFrame:RegisterEvent("GET_ITEM_INFO_RECEIVED")
end

eventFrame:SetScript("OnEvent", function(_, event)
    if event == "GET_ITEM_INFO_RECEIVED" and not Bags.waitingForItemInfo then
        return
    end

    Bags:MarkDirty()
end)

ns:RegisterModule(Bags)
