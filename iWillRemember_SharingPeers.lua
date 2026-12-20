-- Only explicit whitelist entries may become sharing peers. Use native
-- presence checks and paced Who searches where the client permits them.
local known, checks, whoQueue = {}, {}, {}
local whoActive, nextWhoAt, rosterAt, groupRosterAt = nil, 0, -100, -100
local MAX_CONTACTS, PRESENCE_TTL = 100, 20
local SUGGESTION_TTL, lastPruneAt = 300, -300

local function now() return GetTime() end
local function safe(callback, ...) return iWR:SharingCall(callback, ...) end
function iWR:GetSharingPlayerKey(name, realm)
    if self:IsSharingSecret(name) or type(name) ~= "string" then return nil end
    if self:IsForeverClient() then
        -- WoW may append a hidden realm to an already complete name in chat or roster data.
        name = name:match("^%s*([^%s%-]+%s+[^%s%-][^%-]*)%-") or name
    end
    local id, fullName = self:GetPlayerDatabaseKey(name, realm)
    return id and id:lower(), fullName
end
local function key(name) return iWR:GetSharingPlayerKey(name) end
local function guid(value)
    return not iWR:IsSharingSecret(value) and type(value) == "string" and #value <= 80
        and value:match("^Player%-%w[%w%-]*$") and value or nil
end
local function changed()
    if iWR.RefreshSharingPanel then iWR:RefreshSharingPanel() end
end

function iWR:GetWhitelistEntry(name)
    local wanted = key(name)
    if not wanted then return nil end
    for _, entry in ipairs(iWRSettings.SyncList or {}) do
        if type(entry) == "table" and entry.type == "wow" and key(entry.name) == wanted then return entry end
    end
end

function iWR:NormalizeSharingWhitelist()
    local normalized, seen, archived = {}, {}, {}
    for _, entry in ipairs(iWRSettings.SyncList or {}) do
        local name
        if type(entry) == "table" and (entry.type == nil or entry.type == "wow") then
            local _, resolved = self:GetSharingPlayerKey(entry.name, entry.realm)
            name = resolved
        end
        local id = name and key(name)
        if id and #name <= 120 and not name:find("[%c|:%d]")
            and (not self:IsForeverClient() or name:find("%S+%s+%S+")) and #normalized < MAX_CONTACTS then
            if not seen[id] then
                seen[id], entry.name, entry.realm, entry.type = true, name, self.CurrentRealm, "wow"
                entry.guid = guid(entry.guid)
                normalized[#normalized + 1] = entry
            end
        else archived[#archived + 1] = entry end
    end
    iWRSettings.SyncList = normalized
    if #archived > 0 and iWRRulesetStores then
        iWRRulesetStores.archivedContacts = iWRRulesetStores.archivedContacts or {}
        for _, entry in ipairs(archived) do iWRRulesetStores.archivedContacts[#iWRRulesetStores.archivedContacts + 1] = entry end
        self:DebugMsg("Preserved " .. #archived .. " old sharing entries outside the active whitelist; re-add valid full character names to share with them.", 2)
    end
end

function iWR:AddSharingContact(name)
    if not self:GetSharingScope() then return false, "The server ruleset is not available yet." end
    if self:IsSharingSecret(name) or type(name) ~= "string" or #name > 120
        or name:find("[%c|:]") then return false, "Enter a full character name." end
    local _, resolved = self:GetSharingPlayerKey(name)
    if resolved and resolved:find("%d") then return false, "Enter a full character name." end
    if not resolved or (self:IsForeverClient() and not resolved:find("%S+%s+%S+")) then
        return false, "Enter the character's first and last name."
    end
    if self:GetWhitelistEntry(resolved) then return false, "This player is already on the whitelist." end
    if key(resolved) == key(self:SharingCall(self.GetUnitPlayerIdentity, self, "player")) then
        return false, "You cannot add this character to its own whitelist."
    end
    iWRSettings.SyncList = iWRSettings.SyncList or {}
    if #iWRSettings.SyncList >= MAX_CONTACTS then return false, "The whitelist is full (100 players)." end
    local entry = { name = resolved, realm = self.CurrentRealm, type = "wow" }
    iWRSettings.SyncList[#iWRSettings.SyncList + 1] = entry
    self:SaveRulesetStorage()
    self:DebugMsg("Added sharing contact: " .. resolved .. ".", 3)
    changed()
    return true
end

function iWR:RemoveSharingContact(name)
    for index, entry in ipairs(iWRSettings.SyncList or {}) do
        if key(entry.name) == key(name) then
            table.remove(iWRSettings.SyncList, index)
            if self.ForgetSharingPeer then self:ForgetSharingPeer(entry.name) end
            self:SaveRulesetStorage()
            changed()
            return true
        end
    end
    return false
end

local function remember(name, playerGuid, online, fromWhisperCheck)
    local id, fullName = key(name)
    if not id or iWR:IsSharingSecret(online) or type(online) ~= "boolean" then return end
    local entry = known[id] or {}
    entry.name, entry.at, entry.online = fullName, now(), online
    entry.fromWhisperCheck = fromWhisperCheck
    entry.guid = guid(playerGuid) or entry.guid
    known[id] = entry
    local contact = iWR:GetWhitelistEntry(name)
    if contact and entry.guid then contact.guid = entry.guid end
end

local function refreshSharingGroup(addon)
    local units = { "target", "mouseover" }
    local raid = safe(IsInRaid)
    local count = safe(raid and GetNumGroupMembers or GetNumSubgroupMembers) or 0
    if type(count) ~= "number" then count = 0 end
    for index = 1, math.min(40, count) do units[#units + 1] = (raid and "raid" or "party") .. index end
    for _, unit in ipairs(units) do
        if safe(UnitIsPlayer, unit) then
            local name = safe(addon.GetUnitPlayerIdentity, addon, unit)
            if name then remember(name, safe(UnitGUID, unit), safe(UnitIsConnected, unit)) end
        end
    end
end

function iWR:PruneSharingPresence()
    local time = now()
    if time - lastPruneAt < 30 then return end
    lastPruneAt = time
    for id, entry in pairs(known) do
        if time - entry.at >= SUGGESTION_TTL then known[id] = nil end
    end
end

function iWR:RefreshSharingRoster(groupOnly)
    self:PruneSharingPresence()
    local time = now()
    if time - groupRosterAt >= 2 then
        groupRosterAt = time
        refreshSharingGroup(self)
    end
    if groupOnly or time - rosterAt < 2 then return end
    rosterAt = time
    local count = safe(GetNumGuildMembers) or 0
    if type(count) ~= "number" then count = 0 end
    for index = 1, math.min(1000, count) do
        local name, _, _, _, _, _, _, _, online, _, _, _, _, _, _, _, playerGuid = safe(GetGuildRosterInfo, index)
        if name then remember(name, playerGuid, online) end
    end
    if C_BattleNet and BNGetNumFriends then
        count = safe(BNGetNumFriends) or 0
        if type(count) ~= "number" then count = 0 end
        for index = 1, math.min(500, count) do
            local accounts = safe(C_BattleNet.GetFriendNumGameAccounts, index) or 0
            if type(accounts) ~= "number" then accounts = 0 end
            for account = 1, math.min(20, accounts) do
                local info = safe(C_BattleNet.GetFriendGameAccountInfo, index, account)
                if type(info) == "table" and not self:IsSharingSecret(info.characterName)
                    and not self:IsSharingSecret(info.wowProjectID) and info.wowProjectID == WOW_PROJECT_ID
                    and not self:IsSharingSecret(info.isOnline) and info.isOnline == true then
                    local name = info.characterName
                    if not self:IsForeverClient() then
                        name = self:SharingCall(self.ResolvePlayerIdentity, self, name, info.realmName)
                    end
                    if not self:IsSharingSecret(info.isInCurrentRegion) and info.isInCurrentRegion == true
                        and not self:IsSharingSecret(info.isAppearOffline) and info.isAppearOffline ~= true then
                        remember(name, info.playerGuid, true)
                    end
                end
            end
        end
    end
end

function iWR:GetSharingSuggestions()
    self:RefreshSharingRoster()
    local values, seen = {}, {}
    local function add(name)
        local id = key(name)
        if id and not seen[id] and not self:GetWhitelistEntry(name) then
            seen[id] = true
            values[#values + 1] = { value = name, label = name }
        end
    end
    for _, entry in pairs(known) do if now() - entry.at < SUGGESTION_TTL then add(entry.name) end end
    for _, entry in ipairs(iWRMemory.GroupLog or {}) do add(entry.name) end
    for _, entry in pairs(iWRDatabase) do add(StripColorCodes(entry[4] or "")) end
    table.sort(values, function(a, b) return a.value < b.value end)
    return values
end

local function recentObservation(name)
    local entry = known[key(name)]
    if entry and now() - entry.at <= PRESENCE_TTL then return entry end
end

function iWR:GetSharingPresence(name)
    local entry = recentObservation(name)
    if entry then return entry.online and "Online" or "Offline" end
    return "Unknown"
end

function iWR:ResetSharingPresence()
    known, checks, whoQueue, whoActive, rosterAt, nextWhoAt = {}, {}, {}, nil, -100, 0
    groupRosterAt = -100
    lastPruneAt = -300
    self.sharingWhoScheduled = nil
end

local function finishPresenceCheck(request, online)
    for _, callback in ipairs(request.callbacks) do callback(online) end
end

local function addPresenceCallback(request, callback)
    if #request.callbacks < 8 then request.callbacks[#request.callbacks + 1] = callback else callback(false) end
end

local function queueWho(name, scope, callback)
    -- On Forever, SendWho can be protected even outside combat. Leave
    -- presence unknown so Sync Now can use its existing full-name handshake.
    if iWR:IsForeverClient() then return callback(nil) end
    local id = key(name)
    for _, request in ipairs(whoQueue) do
        if request.scope == scope and key(request.name) == id then return addPresenceCallback(request, callback) end
    end
    if whoActive and whoActive.scope == scope and key(whoActive.name) == id then return addPresenceCallback(whoActive, callback) end
    whoQueue[#whoQueue + 1] = { name = name, scope = scope, callbacks = { callback } }
    iWR:PumpSharingWho()
end

local function checkForeverName(check)
    if check.scope ~= iWR:GetSharingScope() or not iWR:GetWhitelistEntry(check.name) then
        return finishPresenceCheck(check, false)
    end
    local observation = recentObservation(check.name)
    if observation and not observation.fromWhisperCheck then return finishPresenceCheck(check, observation.online) end
    known[key(check.name)] = nil
    finishPresenceCheck(check, nil)
end

-- True confirms presence, false stops delivery, and nil means the lookup was inconclusive.
function iWR:CheckSharingPresence(contact, allowWho, callback)
    local scope = self:GetSharingScope()
    if not contact or not scope or not self:GetWhitelistEntry(contact.name) then return callback(false) end
    self:RefreshSharingRoster()
    local observation = known[key(contact.name)]
    local playerGuid = guid(contact.guid) or (observation and observation.guid)
    if playerGuid and C_ChatInfo and C_ChatInfo.RequestCanLocalWhisperTarget then
        local check = checks[playerGuid]
        if check then
            if key(check.name) == key(contact.name) then
                return addPresenceCallback(check, callback)
            end
            if allowWho then return queueWho(contact.name, scope, callback) end
            return callback(nil)
        end
        check = { name = contact.name, callbacks = { callback }, scope = scope }
        checks[playerGuid] = check
        safe(C_ChatInfo.RequestCanLocalWhisperTarget, playerGuid)
        C_Timer.After(5, function()
            if checks[playerGuid] ~= check then return end
            checks[playerGuid] = nil
            if self:IsForeverClient() then checkForeverName(check) else finishPresenceCheck(check, false) end
        end)
        return
    end
    if observation and now() - observation.at <= PRESENCE_TTL then return callback(observation.online == true) end
    if allowWho then
        queueWho(contact.name, scope, callback)
    else callback(nil) end
end

function iWR:PumpSharingWho()
    if whoActive or #whoQueue == 0 then return end
    if now() < nextWhoAt then
        if self.sharingWhoScheduled then return end
        self.sharingWhoScheduled = true
        C_Timer.After(nextWhoAt - now(), function() self.sharingWhoScheduled = nil; self:PumpSharingWho() end)
        return
    end
    local request = table.remove(whoQueue, 1)
    -- Respect an open Who window and combat; never change Blizzard's Who routing.
    if request.scope ~= self:GetSharingScope() or not self:GetWhitelistEntry(request.name)
        or safe(InCombatLockdown) ~= false then
        finishPresenceCheck(request, false); self:PumpSharingWho(); return
    end
    if (WhoFrame and WhoFrame:IsShown()) or not C_FriendList or not C_FriendList.SendWho then
        finishPresenceCheck(request, nil); self:PumpSharingWho(); return
    end
    whoActive, nextWhoAt = request, now() + 10
    self:DebugMsg("Checking whitelist availability: " .. request.name .. ".", 3)
    safe(C_FriendList.SendWho, 'n-"' .. request.name:gsub('"', '') .. '"')
    C_Timer.After(8, function()
        if whoActive ~= request then return end
        whoActive = nil
        finishPresenceCheck(request, nil)
        self:PumpSharingWho()
    end)
end

function iWR:OnSharingPresenceEvent(event, ...)
    if event == "CAN_LOCAL_WHISPER_TARGET_RESPONSE" then
        local playerGuid, status = ...
        if not guid(playerGuid) then return end
        local check = checks[playerGuid]
        if not check then return end
        checks[playerGuid] = nil
        local current = check.scope == self:GetSharingScope() and self:GetWhitelistEntry(check.name) ~= nil
        if not current or self:IsSharingSecret(status) then return finishPresenceCheck(check, false) end
        local statuses = Enum and Enum.ChatWhisperTargetStatus or {}
        local allowed = status == (statuses.CanWhisper or 0) or status == (statuses.CanWhisperGuild or 1)
        if allowed then
            remember(check.name, playerGuid, true, true)
        elseif status == (statuses.Offline or 2) then
            -- A live roster, chat message, or iWR reply can contradict the GUID lookup on Forever.
            if self:IsForeverClient() then return checkForeverName(check) end
            remember(check.name, playerGuid, false, true)
        end
        finishPresenceCheck(check, allowed)
        changed()
    elseif event == "WHO_LIST_UPDATE" and whoActive then
        local request = whoActive
        whoActive = nil
        local count = safe(C_FriendList.GetNumWhoResults) or 0
        local online = false
        if type(count) ~= "number" then count = 0 end
        for index = 1, math.min(50, count) do
            local info = safe(C_FriendList.GetWhoInfo, index)
            if type(info) == "table" and key(info.fullName) == key(request.name) then online = true end
        end
        if request.scope == self:GetSharingScope() and self:GetWhitelistEntry(request.name) then
            -- An empty or unrelated Who result is not proof that someone is offline.
            if online then remember(request.name, nil, true) end
            finishPresenceCheck(request, online or nil)
        else finishPresenceCheck(request, false) end
        changed()
        self:PumpSharingWho()
    end
end

function iWR:ObserveSharingChat(name, playerGuid)
    if self:GetWhitelistEntry(name) and guid(playerGuid) then remember(name, playerGuid, true) end
end

function iWR:ObserveSharingReply(name)
    remember(name, nil, true)
end

local function escapePattern(value)
    return (value:gsub("([%^%$%(%)%%%.%[%]%*%+%-%?])", "%%%1"))
end

-- A short Who query may be returned as a localized system line instead of
-- WHO_LIST_UPDATE. Read its name argument without redirecting the Who UI.
function iWR:OnSharingWhoMessage(message)
    if not whoActive or self:IsSharingSecret(message) or type(message) ~= "string" then return end
    for _, globalName in ipairs({ "WHO_LIST_FORMAT", "WHO_LIST_GUILD_FORMAT" }) do
        local format = _G[globalName]
        if type(format) == "string" then
            local pattern, position, argument, found = "^", 1, 0, false
            while true do
                local first, last, explicit, kind = format:find("%%(%d*)%$?([sd])", position)
                if not first then pattern = pattern .. escapePattern(format:sub(position)) .. "$"; break end
                argument = argument + 1
                local index = tonumber(explicit) or argument
                pattern = pattern .. escapePattern(format:sub(position, first - 1))
                if kind == "s" and index == 1 then pattern, found = pattern .. "(.-)", true
                elseif kind == "d" then pattern = pattern .. "%d+"
                else pattern = pattern .. ".-" end
                position = last + 1
            end
            local name = found and message:match(pattern)
            if name then
                name = name:match("|Hplayer:([^:|]+)") or StripColorCodes(name):match("^%[(.-)%]$") or StripColorCodes(name)
                if key(name) == key(whoActive.name) then
                    local request = whoActive
                    whoActive = nil
                    if request.scope == self:GetSharingScope() and self:GetWhitelistEntry(request.name) then
                        remember(request.name, nil, true)
                        finishPresenceCheck(request, true)
                    else finishPresenceCheck(request, false) end
                    changed()
                    self:PumpSharingWho()
                    return
                end
            end
        end
    end
end
