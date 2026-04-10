local addonName, ns = ...

local Mounts = {
    id = "mounts",
    label = "Mounts",
    prefixes = { "mount", "mounts", "mt" },
    favoriteIDPrefixes = { "mount:" },
    cache = {},
    dirty = true,
}

local eventFrame = CreateFrame("Frame")

function Mounts:MarkDirty()
    self.dirty = true
end

function Mounts:RefreshCache()
    if not self.dirty then
        return
    end

    self.dirty = false
    wipe(self.cache)

    if not C_MountJournal or not C_MountJournal.GetMountIDs then
        return
    end

    local mountIDs = C_MountJournal.GetMountIDs() or {}

    for _, mountID in ipairs(mountIDs) do
        local name, spellID, icon, isActive, isUsable, _, isFavorite, _, _, shouldHideOnChar, isCollected = C_MountJournal.GetMountInfoByID(mountID)

        if name and isCollected and not shouldHideOnChar then
            local _, description, source = C_MountJournal.GetMountInfoExtraByID(mountID)

            self.cache[#self.cache + 1] = {
                mountID = mountID,
                name = name,
                spellID = spellID,
                icon = icon,
                isActive = isActive,
                isUsable = isUsable,
                isFavorite = isFavorite,
                description = description or "",
                source = source or "",
                sortText = ns:NormalizeText(name),
            }
        end
    end
end

function Mounts:Search(query, limit)
    self:RefreshCache()

    local results = {}
    local normalizedQuery = ns:NormalizeText(query)

    for _, entry in ipairs(self.cache) do
        local score = ns:ScoreQuery(normalizedQuery, entry.name, entry.source, entry.description)

        if score then
            if entry.isFavorite then
                score = score + 25
            end

            if entry.isUsable then
                score = score + 10
            end

            if entry.isActive then
                score = score + 5
            end

            results[#results + 1] = {
                id = "mount:" .. entry.mountID,
                title = entry.name,
                icon = entry.icon,
                score = score,
                sortText = entry.sortText,
                lineView = {
                    icon = entry.icon,
                    title = entry.name,
                    subtitle = "Mount",
                    disabled = not entry.isUsable,
                },
                action = function()
                    ns:Close()
                    C_MountJournal.SummonByID(entry.mountID)
                end,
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

function Mounts:OnInitialize()
    eventFrame:RegisterEvent("COMPANION_UPDATE")
    eventFrame:RegisterEvent("MOUNT_JOURNAL_USABILITY_CHANGED")
    eventFrame:RegisterEvent("NEW_MOUNT_ADDED")
end

eventFrame:SetScript("OnEvent", function()
    Mounts:MarkDirty()
end)

ns:RegisterModule(Mounts)
