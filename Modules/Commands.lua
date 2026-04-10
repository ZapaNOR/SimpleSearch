local addonName, ns = ...

local DEFAULT_ICON = "Interface\\Icons\\UI_GreenFlag"

local Commands = {
    id = "commands",
    label = "Commands",
    prefixes = { "cmd", "commands", "command" },
    favoriteIDPrefixes = { "command:" },
    cache = {},
    dirty = true,
}

local eventFrame = CreateFrame("Frame")

local function trim(text)
    if not text then
        return ""
    end

    return (text:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function titleCase(text)
    return (text:gsub("(%a)([%w']*)", function(first, rest)
        return first:upper() .. rest:lower()
    end))
end

local function formatCommandLabel(commandKey)
    return titleCase((commandKey or ""):lower():gsub("_", " "))
end

local function getPrimaryAlias(aliases)
    return aliases[1] or ""
end

local function getSearchToken(rawQuery)
    local command = trim(rawQuery):match("^/([^%s]*)")
    if not command then
        return nil
    end

    return command
end

local function getCommandAlias(rawInput)
    return trim(rawInput):match("^(/[^%s]+)") or ""
end

local function getExecutionEditBox()
    if ChatFrameUtil and ChatFrameUtil.ChooseBoxForSend then
        return ChatFrameUtil.ChooseBoxForSend()
    end

    if ChatEdit_ChooseBoxForSend then
        return ChatEdit_ChooseBoxForSend()
    end

    return DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.editBox or nil
end

local function isKnownCommand(command)
    if command == "" then
        return false
    end

    if ChatFrameUtil and ChatFrameUtil.ImportAllListsToHash then
        ChatFrameUtil.ImportAllListsToHash()
    end

    if ChatFrameUtil and ChatFrameUtil.ImportEmoteTokensToHash then
        ChatFrameUtil.ImportEmoteTokensToHash()
    end

    command = command:upper()

    return (hash_SlashCmdList and hash_SlashCmdList[command])
        or (hash_ChatTypeInfoList and hash_ChatTypeInfoList[command])
        or (hash_EmoteTokenList and hash_EmoteTokenList[command])
        or (IsSecureCmd and IsSecureCmd(command))
end

local function executeRawInput(rawInput)
    local text = trim(rawInput)
    local command = getCommandAlias(text)
    if command == "" or not isKnownCommand(command) then
        return false
    end

    local editBox = getExecutionEditBox()
    if not editBox then
        return false
    end

    ns:Close()
    editBox:SetText(text)

    if ChatEdit_ParseText then
        ChatEdit_ParseText(editBox, 1)
        return true
    end

    if editBox.ParseText then
        editBox:ParseText(1)
        return true
    end

    return false
end

function Commands:MarkDirty()
    self.dirty = true
end

function Commands:GetImplicitQuery(rawQuery)
    return getSearchToken(rawQuery)
end

function Commands:TryExecuteInput(rawQuery)
    if trim(rawQuery):sub(1, 1) ~= "/" then
        return false
    end

    return executeRawInput(rawQuery)
end

function Commands:RefreshCache()
    if not self.dirty then
        return
    end

    self.dirty = false
    wipe(self.cache)

    local groupedCommands = {}

    if ChatFrameUtil and ChatFrameUtil.ImportAllListsToHash then
        ChatFrameUtil.ImportAllListsToHash()
    end

    if ChatFrameUtil and ChatFrameUtil.ImportEmoteTokensToHash then
        ChatFrameUtil.ImportEmoteTokensToHash()
    end

    for globalName, value in pairs(_G) do
        if type(value) == "string" then
            local commandKey, commandIndex = globalName:match("^SLASH_(.-)(%d+)$")
            if commandKey and value:sub(1, 1) == "/" then
                commandIndex = tonumber(commandIndex)

                local entry = groupedCommands[commandKey]
                if not entry then
                    entry = {
                        commandKey = commandKey,
                        aliasesByIndex = {},
                    }
                    groupedCommands[commandKey] = entry
                end

                entry.aliasesByIndex[commandIndex] = value
            end
        end
    end

    for commandKey, entry in pairs(groupedCommands) do
        local aliases = {}
        local seenAliases = {}

        for index = 1, 99 do
            local alias = entry.aliasesByIndex[index]
            if alias and not seenAliases[alias] then
                aliases[#aliases + 1] = alias
                seenAliases[alias] = true
            end
        end

        local primaryAlias = getPrimaryAlias(aliases)
        if primaryAlias ~= "" and isKnownCommand(primaryAlias) then
            local alternateAliases = {}
            for index = 2, #aliases do
                alternateAliases[#alternateAliases + 1] = aliases[index]
            end

            self.cache[#self.cache + 1] = {
                commandKey = commandKey,
                aliases = aliases,
                primaryAlias = primaryAlias,
                alternateAliases = alternateAliases,
                aliasText = table.concat(aliases, "  "),
                label = formatCommandLabel(commandKey),
                sortText = ns:NormalizeText(primaryAlias),
            }
        end
    end
end

function Commands:Search(query, limit)
    self:RefreshCache()

    local results = {}
    local normalizedQuery = ns:NormalizeText(query)

    for _, entry in ipairs(self.cache) do
        local score = ns:ScoreQuery(normalizedQuery, entry.primaryAlias, entry.aliasText, entry.label)
        if score then
            for _, alias in ipairs(entry.aliases) do
                if ns:NormalizeText(alias) == normalizedQuery then
                    score = score + 300
                    break
                end
            end

            local subtitle = entry.label
            if #entry.alternateAliases > 0 then
                subtitle = subtitle .. "  " .. table.concat(entry.alternateAliases, "  ")
            end

            results[#results + 1] = {
                id = "command:" .. entry.commandKey,
                title = entry.primaryAlias,
                icon = DEFAULT_ICON,
                score = score,
                sortText = entry.sortText,
                lineView = {
                    icon = DEFAULT_ICON,
                    title = subtitle,
                    subtitle = entry.primaryAlias,
                },
                action = function()
                    executeRawInput(entry.primaryAlias)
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

function Commands:OnInitialize()
    eventFrame:RegisterEvent("ADDON_LOADED")
end

eventFrame:SetScript("OnEvent", function()
    Commands:MarkDirty()
end)

ns:RegisterModule(Commands)
