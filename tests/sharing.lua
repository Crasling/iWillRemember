-- Independent clients exercise the real serializer, scope storage, peer
-- discovery, handshakes, and transfer queues without WoW or network access.
local function read(path)
    local file = assert(io.open(path, "rb")); local value = file:read("*a"); file:close()
    return value:gsub("\r\n", "\n")
end
local functions = read("iWillRemember_iWRFunctions.lua")
local constants = assert(load("return " .. assert(read("iWillRemember_Main.lua"):match("iWR%.CONSTANTS%s*=%s*(%b{})"))))()
local clockAddon, clockEnv, clockSecond = {}, {}, 1
setmetatable(clockEnv, { __index = _G })
clockEnv.iWR = clockAddon
clockEnv.date = function() return string.format("12/00/%02d/07/11/26", clockSecond) end
clockEnv.strsplit = function(separator, value)
    local values = {}; for part in value:gmatch("[^" .. separator .. "]+") do values[#values + 1] = part end
    return table.unpack(values)
end
assert(load(assert(functions:match("(function iWR:GetCurrentTimeByHours%b().-\nend)")), "note clock", "t", clockEnv))()
local firstStamp, firstDate = clockAddon:GetCurrentTimeByHours()
clockSecond = 2
local nextStamp = clockAddon:GetCurrentTimeByHours()
assert(nextStamp > firstStamp and firstDate == "2026-11-07", "new edits have second precision and keep their saved date")
assert(math.floor(firstStamp) == 12 + 7 * 24 + 11 * 720 + 26 * 8640, "new timestamps stay comparable with legacy hour values")
local clients, wire, clock = {}, {}, 100
local secret = {}
local function copy(value)
    if type(value) ~= "table" then return value end
    local result = {}; for k, v in pairs(value) do result[copy(k)] = copy(v) end; return result
end
local function note(name, private)
    -- The editor always saves class/race slots, including empty strings when
    -- the player is unknown. Exercise that real layout in every transfer.
    return { "helpful player", 6, 999999, name, "2026-11-06", "Note Author", "Forever", "Alliance", private,
        [12] = "PALADIN", [13] = "Human" }
end
local function client(name, options)
    options = options or {}
    local env, addon, state = {}, { L = { Yes = "Yes", No = "No", KeepAsPersonal = "Keep as personal" },
        Version = "0.24.3", GameTocVersion = options.gameTocVersion or 16001, CurrentRealm = "Forever" }, {}
    setmetatable(env, { __index = _G }); env._G = env
    env.iWR, env.unpack = addon, table.unpack
    env.strmatch = string.match
    env.wipe = function(value) for k in pairs(value) do value[k] = nil end; return value end
    env.iWRSettings = { DataSharing = true, SyncList = copy(options.whitelist or {}), DeletedEntries = {}, MyCharacters = {} }
    env.iWRDatabase, env.iWRDatabaseBackup, env.iWRMemory = copy(options.database or {}), {}, { GroupLog = {} }
    env.iWRRulesetStores = copy(options.stores)
    addon.Queues, addon.State, addon.Colors = { RemoveRequests = {} }, {}, { Reset = "|r" }
    addon.Cache = { Data = "" }
    addon.SettingsDefault = {}
    addon.CONSTANTS = copy(constants)
    state.env, state.addon, state.name, state.guid = env, addon, name, "Player-1-" .. tostring(#clients + 1)
    state.hardcore, state.mode, state.record = options.hardcore == true, 0, 10
    state.pvp, state.rp = options.pvp == true, options.rp == true
    state.scopeSecret = options.scopeSecret
    state.roster, state.frames, state.timers, state.sent, state.logs, state.who = {}, {}, {}, {}, {}, {}
    env.WOW_PROJECT_ID = 18
    env.issecretvalue = function(value) return rawequal(value, secret) end
    env.GetTime = function() return clock end
    env.time = function() return 1800000000 + math.floor(clock) end
    env.GetCurrentRegion = function() return 3 end
    env.CopyTable, env.StripColorCodes = copy, function(value) return value:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "") end
    env.C_GameRules = {
        GetActiveGameMode = function() return state.scopeSecret and secret or state.mode end,
        GetCurrentGameModeRecordID = function() return state.record end,
        IsHardcoreActive = function() return state.hardcore end,
        IsGameRuleActive = function(rule)
            if state.secretRule == rule then return secret end
            if rule == 1 then return state.hardcore end
            if rule == 2 then return state.pvp end
            if rule == 3 then return state.rp end
            error("unexpected server rule")
        end,
    }
    env.UnitGUID = function(unit) return unit == "player" and state.guid or nil end
    env.UnitName = function() return name end
    env.UnitIsPlayer = function() return false end
    env.IsInRaid, env.GetNumSubgroupMembers = function() return false end, function() return 0 end
    env.InCombatLockdown = function() return state.combat == true end
    env.GetNumGuildMembers = function() return #state.roster end
    env.GetGuildRosterInfo = function(index)
        local member = state.roster[index]
        return member.name, nil, nil, nil, nil, nil, nil, nil, member.online, nil, nil, nil, nil, nil, nil, nil, member.guid
    end
    env.Enum = { SendAddonMessageResult = { Success = 0, TargetOffline = 12 },
        ChatWhisperTargetStatus = { CanWhisper = 0, Offline = 2, WrongFaction = 3 },
        GameRule = { HardcoreRuleset = 1, PvPRuleset = 2, RPRuleset = 3 } }
    env.C_EventUtils = { IsEventValid = function() return true end }
    env.C_ChatInfo = {
        InChatMessagingLockdown = function() return state.locked or false end,
        RequestCanLocalWhisperTarget = function(playerGuid)
            state.preflights = (state.preflights or 0) + 1
            if state.preflightTimeout then return end
            local status = 2
            for _, member in ipairs(state.roster) do if member.guid == playerGuid and member.online then status = 0 end end
            state:event("CAN_LOCAL_WHISPER_TARGET_RESPONSE", playerGuid, state.secretStatus and secret or state.preflightStatus or status)
        end,
        SendAddonMessage = function(prefix, message, distribution, target)
            assert(#message <= 255 and distribution == "WHISPER", "all sharing packets fit one private addon packet")
            state.sent[#state.sent + 1] = { prefix = prefix, message = message, target = target }
            if state.sendError then return state.sendError == true and 7 or state.sendError end
            wire[#wire + 1] = { from = state, target = target, message = message, prefix = prefix }
            return 0
        end,
    }
    env.C_FriendList = {
        GetNumFriends = function() error("legacy friends must not be consulted") end,
        AddFriend = function() error("sharing must never add friends") end,
        SendWho = function(query)
            state.who[#state.who + 1] = query
            if addon:IsForeverClient() then error("SendWho is protected on Forever") end
        end,
        GetNumWhoResults = function() return #(state.whoResults or {}) end,
        GetWhoInfo = function(index) return state.whoResults[index] end,
    }
    env.ERR_CHAT_PLAYER_NOT_FOUND_S = "No player named '%s' is currently playing."
    env.StaticPopupDialogs = {}
    env.StaticPopup_Show = function(id) state.popup = env.StaticPopupDialogs[id] end
    env.StaticPopup_Hide = function() state.popup = nil end
    env.C_Timer = {
        After = function(delay, callback) state.timers[#state.timers + 1] = { at = clock + delay, callback = callback } end,
        NewTicker = function(interval, callback)
            local ticker = { interval = interval, callback = callback }
            state.syncTicker = ticker
            if options.runSyncTicker then
                local function tick()
                    callback()
                    env.C_Timer.After(interval, tick)
                end
                env.C_Timer.After(interval, tick)
            end
            return ticker
        end,
    }
    env.CreateFrame = function()
        local frame = { shown = false, events = {} }
        function frame:Hide() self.shown = false end
        function frame:Show() self.shown = true end
        function frame:RegisterEvent(event) self.events[event] = true end
        function frame:SetScript(event, callback) self[event] = callback end
        state.frames[#state.frames + 1] = frame
        return frame
    end
    function state:event(event, ...)
        for _, frame in ipairs(self.frames) do if frame.events[event] and frame.OnEvent then frame:OnEvent(event, ...) end end
    end
    assert(loadfile("libs/LibStub/LibStub.lua", "t", env))()
    assert(loadfile("libs/AceSerializer-3.0/AceSerializer-3.0.lua", "t", env))()
    env.LibStub("AceSerializer-3.0"):Embed(addon)
    local start = assert(functions:find("local function UTF8FirstCharLen", 1, true))
    local stop = assert(functions:find("function iWR:VerifyRealm", start, true))
    assert(load("local L = iWR.L\n" .. functions:sub(start, stop - 1), "identity helpers", "t", env))()
    for _, method in ipairs({ "IsNeedToUpdate", "CreateShareableEntry", "MergeNoteHistory", "TombstoneEntireEntry",
        "IsEntryFullyTombstoned", "ApplyGlobalTombstones", "GetNoteAuthorship" }) do
        local body = assert(functions:match("(function iWR:" .. method .. "%b().-\nend)"), method)
        assert(load(body, method, "t", env))()
    end
    function addon:DebugMsg(message) state.logs[#state.logs + 1] = message end
    function addon:PrintToChat() end
    function addon:GetCurrentTimeByHours() return 1000000 end
    function addon:UpdateTargetFrame() end
    function addon:PopulateDatabase() state.databaseRefreshes = (state.databaseRefreshes or 0) + 1 end
    function addon:UpdateTooltip() end
    function addon:RegisterComm(prefix, method) state.prefix, state.method = prefix, method end
    for _, file in ipairs({ "iWillRemember_SharingScope.lua", "iWillRemember_SharingPeers.lua", "iWillRemember_Sharing.lua" }) do
        assert(loadfile(file, "t", env))()
    end
    function addon:ShowSharedRemovalReview(requests)
        if not self.SharedRemovalReview then
            self.SharedRemovalReview = env.CreateFrame("Frame")
            function self.SharedRemovalReview:IsShown() return self.shown end
        end
        self.SharedRemovalReview:Show()
        state.reviewRequests = requests
    end
    assert(addon:ActivateSharingRuleset() == (not options.scopeSecret))
    addon:InitializeSharing()
    clients[#clients + 1] = state
    return state
end
local function link(a, b, online)
    a.roster[#a.roster + 1] = { name = b.name, guid = b.guid, online = online ~= false }
end
local function whitelist(a, b) assert(a.addon:AddSharingContact(b.name)) end
local drop
local function advance(seconds)
    local stop = clock + seconds
    while clock < stop do
        clock = math.min(stop, clock + 0.1)
        for _, state in ipairs(clients) do
            for index = #state.timers, 1, -1 do
                local timer = state.timers[index]
                if timer.at <= clock then table.remove(state.timers, index); timer.callback() end
            end
            for _, frame in ipairs(state.frames) do if frame.shown and frame.OnUpdate then frame:OnUpdate(0.1) end end
        end
        local packets = wire; wire = {}
        for _, packet in ipairs(packets) do
            if not drop or not drop(packet) then
                for _, target in ipairs(clients) do
                    if target.name == packet.target:gsub("-", " ") then
                        local sender = packet.from.wireName or packet.from.name:gsub(" ", "-")
                        target.addon[target.method](target.addon, packet.prefix, packet.message, "WHISPER", sender)
                    end
                end
            end
        end
    end
end

local a, b = client("Alice Paladin"), client("Bob Warrior")
link(a, b); link(b, a)
whitelist(a, b)
a.env.iWRDatabase["Helpful Healer-Forever"] = note("Helpful Healer")
a.addon:SyncWhitelistAutomatically()
advance(4)
assert(not next(b.env.iWRDatabase) and #b.sent == 0, "one-sided whitelisting cannot receive or trigger a reply")
whitelist(b, a)
advance(31)
a.addon:SyncWithWhitelist()
advance(10)
assert(b.env.iWRDatabase["Helpful Healer-Forever"], "mutually whitelisted non-friends can share: "
    .. table.concat(a.logs, " / ") .. " | " .. table.concat(b.logs, " / ") .. " packets=" .. #a.sent .. "/" .. #b.sent)
assert(b.env.iWRDatabase["Helpful Healer-Forever"][12] == "PALADIN"
    and b.env.iWRDatabase["Helpful Healer-Forever"][13] == "Human", "full sharing retains class and race details")
assert(a.addon:GetSharingPeerStatus(b.name) == "iWR ready", "a matching handshake confirms iWR availability")
assert(a.env.iWRSettings.SyncList[1].lastSeen, "a real response records last seen")
local sent = #a.sent + #b.sent
advance(30)
assert(#a.sent + #b.sent == sent, "idle clients send no periodic whispers")

local regional, regionalPeer = client("Regional Sender"), client("Regional Receiver")
regional.wireName, regionalPeer.wireName = "Regional Sender-Hidden123", "Regional Receiver-Other456"
link(regional, regionalPeer); link(regionalPeer, regional)
regional.roster[1].name, regionalPeer.roster[1].name = regionalPeer.wireName, regional.wireName
assert(regional.addon:AddSharingContact(regionalPeer.wireName))
whitelist(regionalPeer, regional)
assert(regional.env.iWRSettings.SyncList[1].name == regionalPeer.name,
    "pasting a realm-qualified Forever character stores their full regional name")
regional.addon:RefreshSharingRoster()
assert(regional.addon:GetSharingPeerStatus(regionalPeer.name) == "Online",
    "a realm-qualified roster name matches the whitelist")
regional.preflightStatus = 2
regionalPeer.env.iWRDatabase["Regional Note-Forever"] = note("Regional Note")
regional.addon:SyncWithWhitelist(); advance(8)
assert(regional.env.iWRDatabase["Regional Note-Forever"]
    and regional.addon:GetSharingPeerStatus(regionalPeer.name) == "iWR ready",
    "a current roster sighting can recover from a contradictory Forever GUID result")
for _, clientState in ipairs({ regional, regionalPeer }) do
    local otherName = clientState == regional and regionalPeer.name or regional.name
    assert(#clientState.sent > 0)
    for _, packet in ipairs(clientState.sent) do
        assert(packet.target == otherName, "every Forever whisper uses just the full character name")
    end
end

-- Create notes through the editor's real save path, rather than only building
-- network fixtures. Its optional identity fields must survive both send paths.
local editor, reader = client("Editor Paladin"), client("Editor Reader")
link(editor, reader); link(reader, editor); whitelist(editor, reader); whitelist(reader, editor)
local editorEnv, editorAddon = editor.env, editor.addon
for _, method in ipairs({ "CreateNote", "FormatNameAndRealm", "GetDatabaseEntry" }) do
    local body = assert(functions:match("(function iWR:" .. method .. "%b().-\nend)"), method)
    assert(load("local L = iWR.L\n" .. body, method, "t", editorEnv))()
end
setmetatable(editorAddon.L, { __index = function(_, value) return value end })
editorAddon.Colors.iWR, editorAddon.Colors.Gray, editorAddon.Colors[6] = "", "", ""
editorAddon.Colors.Classes, editorAddon.Cache.DataTable = {}, {}
editorEnv.GetUnitName = function() return nil end
editorEnv.UnitClass = function() return "Paladin", "PALADIN" end
editorEnv.strsplit = function(_, value) return value end
editorEnv.print = function() end
function editorAddon:GetTypeName() return "Friendly" end
function editorAddon:ColorizePlayerNameByClass(value) return value end
local editorTime = 1000000
function editorAddon:GetCurrentTimeByHours() return editorTime, "2026-11-06" end
editorAddon.PendingNoteIdentity = { name = "New Player", class = "WARLOCK", race = "Scourge" }
editorAddon:CreateNote("New Player", "created through the note editor", 6, false)
advance(8)
local created = assert(reader.env.iWRDatabase["New Player-Forever"], "editor-created notes share automatically")
assert(created[12] == "WARLOCK" and created[13] == "Scourge", "incremental sharing keeps the editor's class/race fields")
local longNote = string.rep("備", 299) .. "\n" .. string.rep("x", constants.MAX_NOTE_BYTES - 898)
assert(#longNote == constants.MAX_NOTE_BYTES)
editorTime = editorTime + 1 / 3600
editorAddon:CreateNote("New Player", longNote, 6, false)
advance(12)
assert(editor.env.iWRDatabase["New Player-Forever"][1] == longNote
    and reader.env.iWRDatabase["New Player-Forever"][1] == longNote, "max-size multiline UTF-8 notes save and share intact")
assert(editorAddon:CreateNote("New Player", longNote .. "x", 6, false) == false
    and editor.env.iWRDatabase["New Player-Forever"][1] == longNote, "a save beyond the shared byte cap leaves the note intact")
editorTime = editorTime + 1 / 3600
editorAddon:CreateNote("New Player", "Follow-up to the long note", 6, false)
editorAddon:CreateNote("Unknown Player", "unknown class and race", 6, false)
editorAddon:CreateNote("Personal Player", "must stay private", 6, true)
editor.env.iWRDatabase["Old Player-Forever"] = note("Old Player")
editor.env.iWRDatabase["Old Player-Forever"][3] = 990000
editor.env.iWRDatabase["Invalid Player-Forever"] = note("Invalid Player")
editor.env.iWRDatabase["Invalid Player-Forever"][12] = {}
reader.env.iWRDatabase["New Player-Forever"] = nil
editorAddon:SyncWithWhitelist(); advance(20)
local synced = assert(reader.env.iWRDatabase["New Player-Forever"], "Sync now includes editor-created notes")
assert(synced[1] == "Follow-up to the long note" and synced[10][#synced[10]][1] == longNote,
    "Sync now keeps the whole long note in history")
local unknown = assert(reader.env.iWRDatabase["Unknown Player-Forever"], "empty identity fields are valid")
assert(unknown[12] == "" and unknown[13] == "" and not reader.env.iWRDatabase["Personal Player-Forever"],
    "unknown identity remains empty and personal notes stay local")
assert(not reader.env.iWRDatabase["Old Player-Forever"] and not reader.env.iWRDatabase["Invalid Player-Forever"],
    "old and malformed notes remain excluded")
local explained
for _, message in ipairs(editor.logs) do
    if message:find("2 notes; skipped 1 personal, 1 older than 100 days, 1 invalid.", 1, true) then explained = true end
end
assert(explained, "snapshot diagnostics explain why notes were skipped without logging their contents")

local private = note("Secret Person", true)
a.env.iWRDatabase["Secret Person-Forever"] = private
local public = note("Public Person")
public[10] = { { "private history", 1, 999998, "date", "author", true }, { "public history", 1, 999997, "date", "author", false } }
a.env.iWRDatabase["Public Person-Forever"] = public
a.addon:SyncWithWhitelist(); advance(10)
assert(not b.env.iWRDatabase["Secret Person-Forever"], "private entries do not travel")
assert(#b.env.iWRDatabase["Public Person-Forever"][10] == 1, "private history does not travel")

local c = client("Carol Mage")
link(c, b); link(b, c); whitelist(c, b); whitelist(b, c)
for index = 1, 20 do
    a.env.iWRDatabase["Alice Note" .. index .. "-Forever"] = note("Alice Note" .. index)
    c.env.iWRDatabase["Carol Note" .. index .. "-Forever"] = note("Carol Note" .. index)
end
a.addon:SyncWithWhitelist(); c.addon:SyncWithWhitelist(); advance(25)
assert(b.env.iWRDatabase["Alice Note20-Forever"] and b.env.iWRDatabase["Carol Note20-Forever"],
    "interleaved senders have independent receive buffers")

local dropped = false
drop = function(packet)
    if packet.from == c and packet.message:find("\tDATA\t", 1, true) and not dropped then dropped = true; return true end
end
c.env.iWRDatabase["Retry Person-Forever"] = note("Retry Person")
c.addon:SyncWithWhitelist(); advance(15)
assert(not b.env.iWRDatabase["Retry Person-Forever"], "an incomplete snapshot cannot partially merge")
advance(950)
assert(b.env.iWRDatabase["Retry Person-Forever"], "a lost fragment recovers through a bounded retransmission")
drop = nil

a.addon:RemoveSharingContact(b.name)
local before = #a.sent
b.addon:SyncWithWhitelist(); advance(10)
assert(#a.sent == before, "removing a contact cancels access immediately")

local oldScope = b.addon:GetSharingScope()
b.env.iWRSettings.DeletedEntries["Old Person-Forever"] = { timestamps = { [1] = true }, deletedAt = 1 }
b.addon:SaveRulesetStorage()
b.hardcore = true
assert(b.addon:ActivateSharingRuleset())
assert(not next(b.env.iWRDatabase) and #b.env.iWRSettings.SyncList == 0 and not next(b.env.iWRSettings.DeletedEntries),
    "notes, whitelist, and deletion history are separate on Hardcore")
assert(b.addon:GetSharingScope() ~= oldScope)
b.env.iWRDatabase["Hardcore Only-Forever"] = note("Hardcore Only")
b.hardcore = false; b.addon:ActivateSharingRuleset()
assert(b.env.iWRDatabase["Helpful Healer-Forever"] and not b.env.iWRDatabase["Hardcore Only-Forever"], "switching back restores only the original ruleset")
assert(b.env.iWRSettings.DeletedEntries["Old Person-Forever"], "tombstones return with their ruleset")
b.scopeSecret = true
assert(not b.addon:GetSharingScope(), "secret ruleset information blocks sharing rather than defaulting to Normal")
before = #b.sent; b.addon:SyncWithWhitelist(); advance(1)
assert(#b.sent == before)
b.scopeSecret = false

local d = client("Dana Rogue")
assert(d.addon:AddSharingContact("Unknown Player"))
d.addon:SyncWhitelistAutomatically(); advance(1)
assert(#d.sent == 0 and #d.who == 0, "unknown names do not cause blind whispers or background Who searches")
d.addon:RefreshSharingStatus()
assert(#d.who == 0 and #d.sent == 0, "Forever refresh does not use protected Who or send a blind handshake")
d.whoResults = { { fullName = "Different Player" } }; d:event("WHO_LIST_UPDATE"); advance(1)
assert(#d.sent == 0 and d.addon:GetSharingPresence("Unknown Player") == "Unknown", "unrelated Who results are not proof of offline status")
d:event("CHAT_MSG_SYSTEM", "No player named 'Unknown Player' is currently playing.")
assert(d.addon:GetSharingPeerStatus("Unknown Player") == "Unknown", "a regular whisper error cannot interrupt a peer before iWR sends")

local e, f = client("Erin Priest"), client("Finn Hunter")
link(e, f, false); whitelist(e, f)
e.addon:SyncWithWhitelist(); advance(1)
assert(#e.sent == 0 and e.addon:GetSharingPresence(f.name) == "Offline", "native offline status prevents a whisper")
e.roster[1].online = true
advance(31); e.secretStatus = true; e.addon:SyncWithWhitelist(); advance(6)
assert(#e.sent == 0, "secret native status does not permit a whisper")
advance(31); e.secretStatus, e.preflightStatus = false, 3
e.addon:SyncWithWhitelist(); advance(1)
assert(#e.sent == 0, "an online roster does not override the native wrong-faction result")

local legacy = client("Legacy Owner", { database = { ["Legacy Note-Forever"] = note("Legacy Note") }, whitelist = { { name = "Saved Contact", realm = "Forever", type = "wow" } } })
assert(legacy.env.iWRDatabase["Legacy Note-Forever"] and #legacy.env.iWRSettings.SyncList == 1)
assert(legacy.env.iWRRulesetStores.legacy.database["Legacy Note-Forever"], "an untouched copy of unscoped saves is retained")
legacy.hardcore = true; legacy.addon:ActivateSharingRuleset()
assert(not next(legacy.env.iWRDatabase) and #legacy.env.iWRSettings.SyncList == 0, "legacy notes are assigned once, not copied into every ruleset")

local p, q = client("Iris Druid"), client("Jules Paladin")
link(p, q); link(q, p); whitelist(p, q); whitelist(q, p)
p.env.iWRDatabase["Incremental Person-Forever"] = note("Incremental Person")
q.env.iWRDatabase["Private Local-Forever"] = note("Private Local", true)
p.addon:SyncWithWhitelist(); advance(5)
local updated = note("Incremental Person"); updated[1], updated[3] = "updated note", 1000000
p.addon.Cache.Data = p.addon:Serialize({ ["Incremental Person-Forever"] = updated,
    ["Private Local-Forever"] = note("Private Local") })
p.addon:SendNewDBUpdateToWhitelist(); advance(5)
assert(q.env.iWRDatabase["Incremental Person-Forever"][1] == "updated note", "new-note updates use the same whitelist session")
assert(q.env.iWRDatabase["Private Local-Forever"][9] == true, "shared notes never overwrite a local personal entry")

-- Sync now must combine two independently populated databases. Legacy note
-- timestamps have hour precision, so different notes commonly share a stamp.
local firstDB, secondDB = client("Merge Author"), client("Local Author")
link(firstDB, secondDB); link(secondDB, firstDB); whitelist(firstDB, secondDB); whitelist(secondDB, firstDB)
local remoteOnly, localOnly = "Remote Only-Forever", "Local Only-Forever"
local sharedKey = "Common Player-Forever"
firstDB.env.iWRDatabase[remoteOnly] = note("Remote Only")
secondDB.env.iWRDatabase[localOnly] = note("Local Only")
local remoteNote, localNote = note("Common Player"), note("Common Player")
remoteNote[1], remoteNote[6] = "sender's independent note", "Merge Author"
localNote[1], localNote[6] = "recipient's independent note", "Local Author"
firstDB.env.iWRDatabase[sharedKey], secondDB.env.iWRDatabase[sharedKey] = remoteNote, localNote
local receiverDatabase = secondDB.env.iWRDatabase
firstDB.addon:SyncWithWhitelist(); advance(8)
assert(secondDB.env.iWRDatabase == receiverDatabase and receiverDatabase[sharedKey] == localNote,
    "sharing preserves the recipient's database and existing entry objects")
assert(secondDB.env.iWRDatabase[localOnly] and secondDB.env.iWRDatabase[remoteOnly],
    "a full share retains unrelated local entries and adds the sender's entries")
assert(firstDB.env.iWRDatabase[localOnly], "one Sync now click also retrieves the other client's independent database")
local merged = secondDB.env.iWRDatabase[sharedKey]
assert(merged[1] == "recipient's independent note" and merged[10]
    and merged[10][1][1] == "sender's independent note", "same-hour notes are combined without replacing the recipient's note")
local sameAuthorEdit = copy(merged)
local sameAuthorDestination = copy(merged)
sameAuthorEdit[1] = "another note by the same author"
secondDB.addon:MergeNoteHistory(sameAuthorEdit, sameAuthorDestination)
assert(sameAuthorDestination[1] == "recipient's independent note" and #sameAuthorDestination[10] == 2,
    "different legacy notes by the same author in one hour also remain distinct")
firstDB.addon:SyncWithWhitelist(); advance(8)
assert(#secondDB.env.iWRDatabase[sharedKey][10] == 1, "repeating Sync now does not duplicate the merged note")
secondDB.addon:SyncWithWhitelist(); advance(8)
assert(firstDB.env.iWRDatabase[localOnly] and firstDB.env.iWRDatabase[remoteOnly]
    and firstDB.env.iWRDatabase[sharedKey][10], "both independent databases combine safely in both directions")
secondDB.env.iWRSettings.MyCharacters["Local Author"] = true
remoteNote[1], remoteNote[3] = "a genuinely newer note", 1000000
firstDB.addon:SyncWithWhitelist(); advance(8)
merged = secondDB.env.iWRDatabase[sharedKey]
assert(merged[1] == "a genuinely newer note" and #merged[10] == 2,
    "newer shared notes retain both original notes in history")
local mine, fromOthers = secondDB.addon:GetNoteAuthorship(merged)
assert(mine and fromOthers, "Mine and Friends filters account for retained history, not only the newest author's name")

local emptySync, populatedSync = client("Empty Sync"), client("Populated Sync")
link(emptySync, populatedSync); link(populatedSync, emptySync); whitelist(emptySync, populatedSync); whitelist(populatedSync, emptySync)
populatedSync.env.iWRDatabase["Receive Only-Forever"] = note("Receive Only")
emptySync.addon:SyncWithWhitelist(); advance(8)
assert(emptySync.env.iWRDatabase["Receive Only-Forever"], "an empty database can initiate a two-way sync and receive notes")
local queuedSync, queuedPeer = client("Queued Sync"), client("Queued Peer")
link(queuedSync, queuedPeer); link(queuedPeer, queuedSync); whitelist(queuedSync, queuedPeer); whitelist(queuedPeer, queuedSync)
queuedSync.addon:RefreshSharingStatus(); advance(4)
queuedPeer.env.iWRDatabase["Queued Reply-Forever"] = note("Queued Reply")
advance(31)
queuedSync.addon:RefreshSharingStatus()
queuedSync.addon:SyncWithWhitelist(); advance(8)
assert(queuedSync.env.iWRDatabase["Queued Reply-Forever"],
    "Sync now upgrades an already queued status handshake without losing the return transfer")
local oldReceiver = client("Old Receiver")
oldReceiver.addon.Version = "0.24.2"
link(emptySync, oldReceiver); link(oldReceiver, emptySync); whitelist(emptySync, oldReceiver); whitelist(oldReceiver, emptySync)
emptySync.addon:SyncWithWhitelist(); advance(8)
for _, packet in ipairs(emptySync.sent) do
    assert(packet.target ~= oldReceiver.name or not packet.message:find("\tDATA\t", 1, true),
        "updated clients do not send databases to old receivers with the destructive merge bug")
end
q.combat = true
local incrementalID = "Incremental Person-Forever"
p.addon:SendRemoveRequestToWhitelist(incrementalID); advance(5)
assert(q.addon.Queues.RemoveRequests[incrementalID] and not q.addon.SharedRemovalReview,
    "removal review waits for combat")
q.combat = false; q:event("PLAYER_REGEN_ENABLED")
assert(q.addon.SharedRemovalReview:IsShown(), "a shared removal opens the review after combat")
local confirmation = { [incrementalID] = q.reviewRequests[incrementalID] }
q.addon:RemoveSharingContact(p.name)
q.addon:ApplySharedRemovals(confirmation, "remove")
assert(q.env.iWRDatabase[incrementalID] and not q.addon.SharedRemovalReview:IsShown(),
    "revoking trust invalidates a selected removal and closes the empty review")
q.addon:ApplySharedRemovals(confirmation, "personal")
assert(not q.env.iWRDatabase[incrementalID][9], "revoking trust also invalidates keep-as-personal")
q.env.iWRSettings.DataSharing = false
before = #q.sent; p.addon:SyncWithWhitelist(); advance(5)
assert(#q.sent == before, "disabling sharing prevents incoming requests from sending replies")

local author, keeper, observer = client("Removal Author"), client("Personal Keeper"), client("Personal Observer")
link(author, keeper); link(keeper, author); whitelist(author, keeper); whitelist(keeper, author)
local keptId = "Retained Player-Forever"
local secondKeptId, sharedId = "Another Retained-Forever", "Stay Shared-Forever"
local firstRemovedId, secondRemovedId = "First Removed-Forever", "Second Removed-Forever"
local editedId = "Edited Since Review-Forever"
local retained = note("Retained Player")
retained[10] = { { "earlier shared note", 1, 999998, "date", "Earlier Author", false } }
author.env.iWRDatabase[keptId] = retained
for _, id in ipairs({ secondKeptId, sharedId, firstRemovedId, secondRemovedId, editedId }) do
    author.env.iWRDatabase[id] = note(id:match("^(.*)%-Forever$"))
end
author.addon:SyncWithWhitelist(); advance(10)
local localCopy = assert(keeper.env.iWRDatabase[keptId])
keeper.env.iWRDatabase["Unaffected Player-Forever"] = note("Unaffected Player")
link(keeper, observer); link(observer, keeper); whitelist(keeper, observer); whitelist(observer, keeper)
keeper.addon:RefreshSharingStatus(); advance(10)
assert(not next(observer.env.iWRDatabase), "availability checks do not enqueue a new full snapshot")
for _, id in ipairs({ keptId, secondKeptId, sharedId, firstRemovedId, secondRemovedId, editedId }) do
    author.addon:SendRemoveRequestToWhitelist(id)
end
advance(10)
assert(keeper.addon.SharedRemovalReview:IsShown(), "shared removals open a single review")
local requests = keeper.reviewRequests
local selectedCount = 0
for _ in pairs(requests) do selectedCount = selectedCount + 1 end
assert(selectedCount == 6, "all requests are available together before a decision")
observer.addon:SendRemoveRequestToWhitelist(keptId); advance(5)
assert(requests[keptId].senders[keeper.addon:GetSharingPlayerKey(author.name)] == author.name
    and requests[keptId].senders[keeper.addon:GetSharingPlayerKey(observer.name)] == observer.name,
    "two contacts removing the same player share one row")
keeper.addon:ApplySharedRemovals({ [sharedId] = requests[sharedId] }, "keep")
assert(keeper.env.iWRDatabase[sharedId] and not keeper.env.iWRDatabase[sharedId][9] and not requests[sharedId],
    "Keep shared dismisses the request and preserves the note and its privacy setting")
local authorKey = keeper.addon:GetSharingPlayerKey(author.name)
local keptRecord = keeper.env.iWRRulesetStores.buckets[keeper.addon:GetSharingScope()].memory.KeptSharedRemovals[sharedId]
assert(keptRecord.senders[authorKey], "the Keep shared decision is stored with the current ruleset")
local beforeRepeat = #author.sent
author.addon:SendRemoveRequestToWhitelist(sharedId); advance(5)
local sentAgain = false
for index = beforeRepeat + 1, #author.sent do
    local packet = author.sent[index]
    if packet.target == keeper.name and packet.message:find("\tDATA\t", 1, true) then sentAgain = true end
end
assert(sentAgain and not requests[sharedId], "the same contact's repeated removal is acknowledged without asking again")
observer.addon:SendRemoveRequestToWhitelist(sharedId); advance(5)
assert(requests[sharedId], "another contact can still ask about that player")
keeper.addon:ApplySharedRemovals({ [sharedId] = requests[sharedId] }, "keep")
assert(keptRecord.senders[authorKey] and keptRecord.senders[keeper.addon:GetSharingPlayerKey(observer.name)],
    "keeping the note again remembers both contacts")
keeper.env.iWRDatabase[sharedId][1] = "A new local version of the shared note"
author.addon:SendRemoveRequestToWhitelist(sharedId); advance(5)
assert(requests[sharedId], "a different local copy is eligible for a new decision")
keeper.addon:ApplySharedRemovals({ [sharedId] = requests[sharedId] }, "keep")
-- Queue a snapshot before the privacy choice, but prevent it from being sent.
keeper.locked = true
keeper.addon:SyncWithWhitelist()
local stale = requests[editedId]
local newEntry = note("Edited Since Review")
keeper.env.iWRDatabase[editedId] = newEntry
keeper.addon:ApplySharedRemovals({ [editedId] = stale }, "remove")
assert(keeper.env.iWRDatabase[editedId] == newEntry, "an old selection cannot remove a newly edited note")
local beforeReviewRefresh = keeper.databaseRefreshes
keeper.addon:ApplySharedRemovals({ [keptId] = requests[keptId], [secondKeptId] = requests[secondKeptId] }, "personal")
assert(keeper.databaseRefreshes == beforeReviewRefresh + 1 and keeper.env.iWRDatabase[secondKeptId][9],
    "a batch makes both copies personal and refreshes the database once")
assert(keeper.env.iWRDatabase[keptId] == localCopy and localCopy[1] == retained[1] and localCopy[9],
    "Keep as personal retains the original note and sets its privacy flag")
assert(localCopy[10][1][1] == "earlier shared note" and localCopy[10][1][6] == true,
    "retained history is also personal so a later public edit cannot expose it")
assert(not keeper.env.iWRSettings.DeletedEntries[keptId], "keeping as personal does not delete or tombstone the local note")
assert(keeper.env.iWRRulesetStores.buckets[keeper.addon:GetSharingScope()].database[keptId][9],
    "the personal choice is saved in the active ruleset store")
local beforeMerge = requests[firstRemovedId]
local reviewedEntry = keeper.env.iWRDatabase[firstRemovedId]
local mergedHistory = note("First Removed")
mergedHistory[1], mergedHistory[3] = "History added by another sync", 999998
keeper.addon:MergeNoteHistory(mergedHistory, reviewedEntry)
keeper.addon:ApplySharedRemovals({ [firstRemovedId] = beforeMerge }, "remove")
assert(keeper.env.iWRDatabase[firstRemovedId] == reviewedEntry and reviewedEntry[10]
    and requests[firstRemovedId] ~= beforeMerge, "history merged during review requires a fresh selection")
beforeReviewRefresh = keeper.databaseRefreshes
keeper.addon:ApplySharedRemovals({ [firstRemovedId] = requests[firstRemovedId], [secondRemovedId] = requests[secondRemovedId] }, "remove")
assert(keeper.databaseRefreshes == beforeReviewRefresh + 1 and not keeper.env.iWRDatabase[firstRemovedId]
    and not keeper.env.iWRDatabase[secondRemovedId] and keeper.env.iWRSettings.DeletedEntries[firstRemovedId]
    and keeper.env.iWRSettings.DeletedEntries[secondRemovedId], "batch removal deletes and tombstones both notes with one refresh")
-- A recipient's deletion request must not invalidate a newly personal copy.
author.addon:SendRemoveRequestToWhitelist(keptId); advance(5)
assert(not keeper.addon.SharedRemovalReview:IsShown() and not next(keeper.addon.Queues.RemoveRequests),
    "repeated shared removals ignore the personal copy")
keeper.locked = false
keeper.addon:SyncWithWhitelist(); advance(15)
assert(observer.env.iWRDatabase["Unaffected Player-Forever"] and not observer.env.iWRDatabase[keptId],
    "future sharing excludes the retained private note while sending unrelated notes")
assert(not author.env.iWRDatabase[keptId][9] and not author.env.iWRDatabase[keptId][10][1][6],
    "keeping a local personal copy does not change the sender's own copy")

local hc = client("Hardcore Warrior", { hardcore = true })
link(p, hc); link(hc, p); whitelist(p, hc); whitelist(hc, p)
p.addon:SyncWithWhitelist(); advance(6)
assert(not next(hc.env.iWRDatabase) and hc.addon:GetSharingPeerStatus(p.name) == "Different ruleset",
    "a whitelist entry does not bypass the wire ruleset check")

local blocked, available = client("Blocked Sender"), client("Available Receiver")
link(blocked, available); link(available, blocked); whitelist(blocked, available); whitelist(available, blocked)
blocked.sendError = true
blocked.addon:SyncWithWhitelist(); advance(8)
assert(#blocked.sent == 3 and not next(available.env.iWRDatabase)
    and blocked.addon:GetSharingPeerStatus(available.name) == "Send failed", "numeric transport errors get bounded retries and a visible status")
advance(6)
blocked.sendError = 12
blocked.addon:SyncWithWhitelist(); advance(5)
assert(#blocked.sent == 4 and blocked.addon:GetSharingPeerStatus(available.name) == "Unreachable",
    "a delivery failure to a currently online player does not relabel them Offline or retry the same send")
local locked = client("Locked Sender")
link(locked, available); whitelist(locked, available); whitelist(available, locked)
locked.locked = secret
locked.addon:SyncWithWhitelist(); advance(4)
assert(#locked.sent == 0, "an unreadable messaging lock fails closed")
locked.locked = false; advance(5)
assert(locked.addon:GetSharingPeerStatus(available.name) == "iWR ready", "a short messaging restriction can recover")
locked.env.ERR_CHAT_PLAYER_NOT_FOUND_S = "No player named '%1$s' is currently playing."
locked:event("CHAT_MSG_SYSTEM", "No player named 'Available Receiver-Hidden123' is currently playing.")
before = #locked.sent
locked.addon:SyncWithWhitelist(); advance(10)
assert(#locked.sent == before and locked.addon:GetSharingPeerStatus(available.name) == "Unreachable",
    "the localized system delivery error matches the active send and pauses further whispers")

local waiting = client("Waiting Owner", { scopeSecret = true,
    database = { ["Existing Note-Forever"] = note("Existing Note") } })
waiting.env.iWRDatabase = { ["Pending Note-Forever"] = note("Pending Note") }
waiting.addon:SaveRulesetStorage()
waiting.scopeSecret = false; waiting.addon:ActivateSharingRuleset()
assert(waiting.env.iWRDatabase["Existing Note-Forever"] and waiting.env.iWRDatabase["Pending Note-Forever"],
    "waiting for ruleset data preserves old saves and notes created while waiting")

local big, receiver = client("Large Sender"), client("Large Receiver")
link(big, receiver); link(receiver, big); whitelist(big, receiver); whitelist(receiver, big)
for index = 1, 1000 do big.env.iWRDatabase["Large Note" .. index .. "-Forever"] = note("Large Note" .. index) end
big.addon:SyncWithWhitelist(); advance(5)
big.roster, big.preflightStatus = {}, 2
advance(40)
assert(not receiver.env.iWRDatabase["Large Note1000-Forever"])
big.syncTicker.callback()
advance(195)
assert(receiver.env.iWRDatabase["Large Note1000-Forever"], "an established transfer survives inconclusive hidden-realm checks")
assert(big.preflights > 1 and #big.who == 0, "long transfers recheck delivery without background Who searches on Forever")
local largeHandshakes = 0
for _, packet in ipairs(big.sent) do if packet.message:find("\tHELLO\t", 1, true) then largeHandshakes = largeHandshakes + 1 end end
assert(largeHandshakes == 1, "the scheduled tick does not start another sync during an active transfer")

local modern, modernFriend = client("Modern Owner"), client("Modern Friend")
whitelist(modern, modernFriend); whitelist(modernFriend, modern); link(modernFriend, modern)
modern.env.BNGetNumFriends = function() return 1 end
modern.env.C_BattleNet = {
    GetFriendNumGameAccounts = function() return 1 end,
    GetFriendGameAccountInfo = function() return { characterName = modernFriend.name, wowProjectID = 18,
        isOnline = true, isInCurrentRegion = true, isAppearOffline = false, playerGuid = modernFriend.guid } end,
}
modern.env.C_ChatInfo.RequestCanLocalWhisperTarget = function(playerGuid)
    assert(playerGuid == modernFriend.guid, "new friends supply the native player GUID")
    modern:event("CAN_LOCAL_WHISPER_TARGET_RESPONSE", playerGuid, 0)
end
modern.env.iWRDatabase["Modern Note-Forever"] = note("Modern Note")
modern.addon:SyncWithWhitelist(); advance(5)
assert(modernFriend.env.iWRDatabase["Modern Note-Forever"], "new WoW friends can supply presence without the legacy friend list")

local lookupSender = client("Lookup Sender", { gameTocVersion = 11508 })
local lookup = client("Lookup Receiver", { gameTocVersion = 11508 })
lookupSender.wireName, lookup.wireName = lookupSender.name, lookup.name
whitelist(lookup, lookupSender)
lookupSender.env.iWRDatabase["Lookup Note-Forever"] = note("Lookup Note")
assert(lookupSender.addon:AddSharingContact(lookup.name))
lookupSender.addon:SyncWithWhitelist()
lookupSender.whoResults = { { fullName = lookup.name } }
lookupSender:event("WHO_LIST_UPDATE"); advance(6)
assert(lookup.env.iWRDatabase["Lookup Note-Forever"], "a positive name lookup can start sharing without a friend or known GUID")

local chatLookup = client("Chat Lookup", { gameTocVersion = 11508 })
local chatReceiver = client("Chat Receiver", { gameTocVersion = 11508 })
chatLookup.wireName, chatReceiver.wireName = chatLookup.name, chatReceiver.name
whitelist(chatLookup, chatReceiver); whitelist(chatReceiver, chatLookup)
chatLookup.env.WHO_LIST_FORMAT = "%s: Level %d %s - %s"
chatLookup.env.iWRDatabase["Chat Result-Forever"] = note("Chat Result")
chatLookup.addon:SyncWithWhitelist()
chatLookup:event("CHAT_MSG_SYSTEM", "Other Person: Level 60 Paladin - Stormwind")
assert(#chatLookup.sent == 0, "a different Who result cannot confirm the requested player")
chatLookup:event("CHAT_MSG_SYSTEM", "|Hplayer:Chat Receiver|h[Chat Receiver]|h: Level 60 Paladin - Stormwind")
advance(6)
assert(chatReceiver.env.iWRDatabase["Chat Result-Forever"], "chat-routed Who results also support manually entered non-friends")

local ordered = client("Ordered Lookup", { gameTocVersion = 11508 })
assert(ordered.addon:AddSharingContact("Ordered Player"))
ordered.env.WHO_LIST_FORMAT = "%2$d / %1$s / %3$s"
ordered.addon:SyncWithWhitelist()
ordered:event("CHAT_MSG_SYSTEM", "60 / Ordered Player / Paladin")
assert(ordered.addon:GetSharingPresence("Ordered Player") == "Online", "localized positional Who formats identify the name argument")

local restart, restarted = client("Restart Sender"), client("Restart Receiver")
link(restart, restarted); link(restarted, restart); whitelist(restart, restarted); whitelist(restarted, restart)
for index = 1, 60 do restart.env.iWRDatabase["Restart Note" .. index .. "-Forever"] = note("Restart Note" .. index) end
restart.addon:SyncWithWhitelist(); advance(2)
restarted.addon:ResetSharingSession(); advance(20)
assert(restarted.env.iWRDatabase["Restart Note60-Forever"], "a receiver reload restarts the session and pending share")

local function forge(from, target, data, transferId)
    local template
    for index = #from.sent, 1, -1 do
        if from.sent[index].message:find("\tDATA\t", 1, true) then template = from.sent[index].message; break end
    end
    local fields = {}; for value in template:gmatch("[^\t]+") do fields[#fields + 1] = value end
    local payload, hash = from.addon:Serialize(data), 5381
    for index = 1, #payload do hash = (hash * 33 + payload:byte(index)) % 2147483647 end
    local total = math.ceil(#payload / 120)
    for index = 1, total do
        target.addon:OnSharePacket("iWRShareV1", table.concat({ "1", "DATA", fields[3], fields[4], fields[5], transferId,
            index, total, string.format("%x", hash), payload:sub((index - 1) * 120 + 1, index * 120) }, "\t"), "WHISPER", from.name)
    end
end
for _, field in ipairs({ 12, 13, 14 }) do
    local malformed = note("Invalid Metadata")
    malformed[field] = field == 12 and {} or field == 13 and string.rep("x", 81) or "unknown field"
    forge(restart, restarted, { kind = "NOTES", entries = {
        ["Metadata Must Not Merge-Forever"] = note("Metadata Must Not Merge"),
        ["Invalid Metadata-Forever"] = malformed,
    } }, "abcdef01" .. field)
    assert(not restarted.env.iWRDatabase["Metadata Must Not Merge-Forever"],
        "malformed class/race details and unknown fields reject the whole snapshot")
end
local invalid = note("Invalid Player"); invalid[2] = "bad relation"
local retained = assert(restarted.env.iWRDatabase["Restart Note1-Forever"])
local deletionInjection = note("Restart Note1")
deletionInjection[1], deletionInjection[6], deletionInjection[11] = "independent note", "Other Author", { [retained[3]] = true }
forge(restart, restarted, { kind = "NOTES", entries = { ["Restart Note1-Forever"] = deletionInjection } }, "abcdef020")
assert(restarted.env.iWRDatabase["Restart Note1-Forever"] == retained and retained[1] == "helpful player"
    and retained[10] and retained[10][1][1] == "independent note",
    "an incoming snapshot cannot silently delete the recipient's note through remote tombstones")
forge(restart, restarted, { kind = "NOTES", entries = {
    ["Must Not Merge-Forever"] = note("Must Not Merge"), ["Invalid Player-Forever"] = invalid,
} }, "abcdef001")
assert(not restarted.env.iWRDatabase["Must Not Merge-Forever"], "malformed entries reject the whole snapshot before any merge")
local privateInjection = note("Injected Private", true)
forge(restart, restarted, { kind = "NOTES", entries = { ["Injected Private-Forever"] = privateInjection } }, "abcdef002")
assert(not restarted.env.iWRDatabase["Injected Private-Forever"], "a peer cannot inject personal-flagged entries")

local lag, lagReceiver = client("Delayed Sender"), client("Delayed Receiver")
link(lag, lagReceiver); link(lagReceiver, lag); whitelist(lag, lagReceiver); whitelist(lagReceiver, lag)
lag.env.iWRDatabase["Delayed Note-Forever"] = note("Delayed Note")
drop = function(packet)
    if packet.from ~= lag and packet.from ~= lagReceiver then return false end
    local target = packet.from == lag and lagReceiver or lag
    target.env.C_Timer.After(300, function()
        target.addon:OnSharePacket(packet.prefix, packet.message, "WHISPER", packet.from.name)
    end)
    return true
end
lag.addon:SyncWithWhitelist(); advance(1250)
assert(lagReceiver.env.iWRDatabase["Delayed Note-Forever"], "five-minute one-way chat delays preserve the original handshake and transfer")
for _, message in ipairs(lag.logs) do assert(not message:find("not confirmed", 1, true), "slow successful transfers do not fail early") end
drop = nil

local migration = client("Migration Owner", { whitelist = {
    { name = "Crasling", realm = "Mordaine", type = "wow" },
    { name = "Crasling Mordaine", realm = "Forever", type = "wow" },
    { name = "Account Alias", type = "bnet" },
} })
migration.addon:NormalizeSharingWhitelist()
assert(#migration.env.iWRSettings.SyncList == 1 and migration.addon:GetWhitelistEntry("Crasling-Mordaine"),
    "old full-name forms migrate and deduplicate")
assert(not migration.addon:GetWhitelistEntry("Account Alias") and #migration.env.iWRRulesetStores.archivedContacts == 1,
    "an old account alias is preserved but never becomes character-name authorization")

b.env.iWRDatabaseBackup = { ["Normal Backup-Forever"] = note("Normal Backup") }
b.env.iWRSettings.iWRDatabaseBackupInfo = { backupDate = "normal backup" }
b.addon:SaveRulesetStorage()
b.hardcore = true; b.addon:ActivateSharingRuleset()
assert(not next(b.env.iWRDatabaseBackup), "another ruleset cannot restore the previous ruleset's backup")
b.env.iWRDatabaseBackup = { ["Hardcore Backup-Forever"] = note("Hardcore Backup") }
b.addon:SaveRulesetStorage()
local reloaded = client(b.name, { hardcore = true, stores = b.env.iWRRulesetStores,
    database = { ["Stale Global-Forever"] = note("Stale Global") } })
assert(reloaded.env.iWRDatabase["Hardcore Only-Forever"] and not reloaded.env.iWRDatabase["Stale Global-Forever"],
    "a new addon instance selects its saved ruleset instead of stale active globals")
assert(reloaded.env.iWRDatabaseBackup["Hardcore Backup-Forever"] and #reloaded.env.iWRSettings.SyncList == 0,
    "backups and the whitelist survive a real environment reload in the correct ruleset")
reloaded.hardcore = false; reloaded.addon:ActivateSharingRuleset()
assert(reloaded.env.iWRDatabaseBackup["Normal Backup-Forever"]
    and reloaded.env.iWRSettings.iWRDatabaseBackupInfo.backupDate == "normal backup", "switching back restores the matching backup metadata")

print("PASS: whitelist-only non-friend sharing, private notes/history, parallel transfers, lost packets, immediate revocation, ruleset isolation, secret/offline guards, paced lookups, and safe migration")

local rules = client("Ruleset Reader")
rules.env.UnitIsPVP = function() error("a character's PvP flag is not a server ruleset") end
rules.env.C_PvP = { IsWarModeDesired = function() error("War Mode is not a server ruleset") end }
rules.env.C_GameRules.IsHardcoreActive = function() error("read the actual server rule flags") end
local categories = {
    { "Normal (PvE)", false, false, false },
    { "PvP", false, true, false },
    { "Hardcore", true, false, false },
    { "RP-PvP", false, true, true },
    { "RP-PvE", false, false, true },
}
local scopes = {}
for _, category in ipairs(categories) do
    rules.hardcore, rules.pvp, rules.rp = category[2], category[3], category[4]
    assert(rules.addon:ActivateSharingRuleset())
    assert(rules.addon:GetSharingRulesetLabel() == category[1], "the display names all five actual server rulesets")
    local scope = rules.addon:GetSharingScope()
    assert(not scopes[scope], "each server category has a distinct storage/sharing key")
    scopes[scope] = true
    assert(not next(rules.env.iWRDatabase) and #rules.env.iWRSettings.SyncList == 0, "new categories start with their own notes and whitelist")
    local entry = note("Only Note"); entry[1] = category[1]
    rules.env.iWRDatabase["Only Note-Forever"] = entry
    assert(rules.addon:AddSharingContact("Only Contact"))
end
for _, category in ipairs(categories) do
    rules.hardcore, rules.pvp, rules.rp = category[2], category[3], category[4]
    assert(rules.addon:ActivateSharingRuleset())
    assert(rules.env.iWRDatabase["Only Note-Forever"][1] == category[1] and #rules.env.iWRSettings.SyncList == 1,
        "returning to each of the five categories restores only its own data")
end
rules.secretRule = rules.env.Enum.GameRule.PvPRuleset
assert(not rules.addon:GetSharingScope(), "an unreadable PvP rule never silently becomes PvE")
rules.secretRule = nil
local rpRule = rules.env.Enum.GameRule.RPRuleset
rules.env.Enum.GameRule.RPRuleset = nil
assert(not rules.addon:GetSharingScope(), "a missing RP rule never silently becomes a non-RP namespace")
rules.env.Enum.GameRule.RPRuleset = rpRule

local oldKey = "f-18-3-10-0-0"
local corrected = client("Old Test Owner", { pvp = true, stores = { buckets = {
    [oldKey] = { database = { ["Old Test Note-Forever"] = note("Old Test Note") }, backup = {}, memory = {},
        settings = { SyncList = { { name = "Old Test Contact", realm = "Forever", type = "wow" } } } },
} } })
assert(corrected.env.iWRDatabase["Old Test Note-Forever"] and corrected.addon:GetWhitelistEntry("Old Test Contact"),
    "early 0.24.1 test data is preserved in the currently confirmed PvP namespace")
assert(corrected.env.iWRRulesetStores.buckets[oldKey].database["Old Test Note-Forever"], "the old test bucket remains an untouched recovery copy")
corrected.pvp = false; corrected.addon:ActivateSharingRuleset()
assert(not next(corrected.env.iWRDatabase) and #corrected.env.iWRSettings.SyncList == 0,
    "the old ambiguous test bucket is adopted once, not also copied into PvE")

local pvpSender, pvpReceiver, pveReceiver = client("PvP Sender", { pvp = true }), client("PvP Receiver", { pvp = true }), client("PvE Receiver")
for _, target in ipairs({ pvpReceiver, pveReceiver }) do
    link(pvpSender, target); link(target, pvpSender); whitelist(pvpSender, target); whitelist(target, pvpSender)
end
pvpSender.env.iWRDatabase["PvP Only-Forever"] = note("PvP Only")
pvpSender.addon:SyncWithWhitelist(); advance(7)
assert(pvpReceiver.env.iWRDatabase["PvP Only-Forever"] and not pveReceiver.env.iWRDatabase["PvP Only-Forever"],
    "PvP clients can share with each other while the same-project PvE client rejects their notes")
print("PASS: all five server rulesets, separate data stores, secret-rule guards, early test-save migration, and PvP/PvE wire isolation")

local diagnostic, offline = client("Diagnostic Sender"), client("Offline Contact")
link(diagnostic, offline, false); whitelist(diagnostic, offline)
diagnostic.addon:RefreshSharingStatus()
diagnostic.addon:SyncWithWhitelist()
local function hasLog(fragment)
    for _, message in ipairs(diagnostic.logs) do if message:find(fragment, 1, true) then return true end end
    return false
end
assert(hasLog("no handshake sent; availability is Offline") and hasLog("availability was checked recently; recheck in"),
    "manual actions explain native offline status and the short recheck cooldown")
diagnostic:event("CHAT_MSG_SYSTEM", "No player named 'Offline Contact' is currently playing.")
diagnostic.addon:SyncWithWhitelist()
local sentBeforeRetry = #diagnostic.sent
advance(5)
diagnostic.addon:RefreshSharingStatus(); advance(1)
assert(#diagnostic.sent == sentBeforeRetry, "manual refresh during an offline pause still verifies availability without an offline whisper")
link(diagnostic, offline); link(offline, diagnostic); whitelist(offline, diagnostic)
offline.env.iWRDatabase["Recovered Contact-Forever"] = note("Recovered Contact")
advance(5)
diagnostic.addon:SyncWithWhitelist(); advance(8)
assert(diagnostic.env.iWRDatabase["Recovered Contact-Forever"],
    "manual sync recovers an online contact after five seconds instead of waiting out the five-minute offline pause")

local reloadOwner, reloadPeer = client("Reload Owner"), client("Reload Peer")
link(reloadOwner, reloadPeer); link(reloadPeer, reloadOwner)
whitelist(reloadOwner, reloadPeer); whitelist(reloadPeer, reloadOwner)
reloadOwner.addon:SyncWithWhitelist(); advance(5)
local contact = reloadOwner.addon:GetWhitelistEntry(reloadPeer.name)
assert(contact.guid and contact.lastSeen)
reloadOwner.addon:ResetSharingSession()
reloadOwner.roster, reloadOwner.preflightStatus = {}, 2
local reloadSends = #reloadOwner.sent
reloadOwner.addon:CheckSharingPresence(contact, false, function(online)
    assert(online == nil, "a stored GUID alone is inconclusive on Forever")
end)
advance(1)
assert(reloadOwner.addon:GetSharingPeerStatus(reloadPeer.name) == "Unknown" and #reloadOwner.who == 0
    and #reloadOwner.sent == reloadSends, "a stored GUID alone cannot prove a Forever contact is offline after reload")
reloadPeer.env.iWRDatabase["Reload Recovery-Forever"] = note("Reload Recovery")
reloadOwner.addon:SyncWithWhitelist()
advance(8)
assert(reloadOwner.env.iWRDatabase["Reload Recovery-Forever"]
    and reloadOwner.addon:GetSharingPeerStatus(reloadPeer.name) == "iWR ready"
    and reloadOwner.addon:GetSharingPresence(reloadPeer.name) == "Online" and #reloadOwner.who == 0,
    "manual sync reconnects by full name after an inconclusive Forever GUID check without calling Who")

local retrySender, retryReceiver = client("Ready Sender"), client("Ready Receiver")
link(retrySender, retryReceiver); whitelist(retrySender, retryReceiver); whitelist(retryReceiver, retrySender)
local function countPackets(sender, kind)
    local count = 0
    for _, packet in ipairs(sender.sent) do
        if packet.message:find("\t" .. kind .. "\t", 1, true) then count = count + 1 end
    end
    return count
end

local distant, distantPeer = client("Distant Sender"), client("Distant Receiver")
whitelist(distant, distantPeer); whitelist(distantPeer, distant)
distant.addon:GetWhitelistEntry(distantPeer.name).guid = distantPeer.guid
distant.preflightStatus = 2
distantPeer.wireName = "Distant Receiver-Askalon123"
distantPeer.env.iWRDatabase["Distant Note-Forever"] = note("Distant Note")
distant.addon:RefreshSharingStatus()
advance(6)
assert(#distant.who == 0 and #distant.sent == 0, "refreshing status skips protected Who and leaves an inconclusive contact alone")
distant.preflightTimeout = true
distant.addon:SyncWithWhitelist(); advance(14)
assert(#distant.who == 0 and countPackets(distant, "HELLO") == 1 and distant.env.iWRDatabase["Distant Note-Forever"],
    "explicit manual sync finds a whitelisted peer by full name when the Forever GUID lookup times out")
local distantChecks = distant.preflights
distant.addon:SyncWithWhitelist(); advance(6)
assert(countPackets(distant, "HELLO") == 2 and distant.preflights == distantChecks,
    "manual sync can reuse a confirmed Forever session without another GUID check")

local unverified, unverifiedPeer = client("Unverified Sender"), client("Unverified Receiver")
whitelist(unverified, unverifiedPeer)
unverified.env.iWRDatabase["Unverified Note-Forever"] = note("Unverified Note")
unverified.env.WhoFrame = { IsShown = function() return true end }
unverified.addon:SyncWithWhitelist(); advance(6)
unverified.addon:SyncWithWhitelist(); advance(1)
assert(countPackets(unverified, "HELLO") == 1 and countPackets(unverified, "DATA") == 0 and #unverified.who == 0
    and not next(unverifiedPeer.env.iWRDatabase), "a name probe skips protected Who and sends no notes before a reciprocal reply")

drop = function(packet) return packet.from == retryReceiver and packet.message:find("\tREADY\t", 1, true) end
retrySender.addon:RefreshSharingStatus(); advance(1)
local hello = assert(retrySender.sent[1])
for _ = 1, 3 do retryReceiver.addon:OnSharePacket(hello.prefix, hello.message, "WHISPER", retrySender.name) end
advance(1)
assert(countPackets(retryReceiver, "READY") == 1, "duplicate HELLO packets do not cause a burst of READY replies")
assert(retryReceiver.addon:GetSharingPresence(retrySender.name) == "Online",
    "an accepted iWR handshake confirms presence without a roster sighting")
drop = nil
advance(10)
retryReceiver.addon:OnSharePacket(hello.prefix, hello.message, "WHISPER", retrySender.name)
advance(1)
assert(countPackets(retryReceiver, "READY") == 2 and retrySender.addon:GetSharingPeerStatus(retryReceiver.name) == "iWR ready",
    "a later retry can recover a lost READY reply")

local delayedRefresh, delayedContact = client("Delayed Refresh"), client("Delayed Contact")
link(delayedRefresh, delayedContact); link(delayedContact, delayedRefresh)
whitelist(delayedRefresh, delayedContact); whitelist(delayedContact, delayedRefresh)
delayedContact.env.iWRDatabase["Delayed Refresh Note-Forever"] = note("Delayed Refresh Note")
delayedRefresh.locked = true
delayedRefresh.addon:SyncWithWhitelist()
local initialChecks = delayedRefresh.preflights
advance(5)
delayedRefresh.addon:RefreshSharingStatus()
assert(delayedRefresh.preflights == initialChecks + 1, "manual refresh checks again after five seconds rather than thirty")
delayedRefresh.locked = false; advance(8)
assert(delayedRefresh.env.iWRDatabase["Delayed Refresh Note-Forever"] and countPackets(delayedRefresh, "HELLO") == 1,
    "refreshing preserves the pending two-way request without sending duplicate handshakes")
print("PASS: manual refresh, reload recovery, live reply status, and bounded handshake retries")

local automatic, automaticPeer = client("Automatic Owner", { runSyncTicker = true }), client("Automatic Peer")
link(automatic, automaticPeer); link(automaticPeer, automatic)
whitelist(automatic, automaticPeer); whitelist(automaticPeer, automatic)
automatic.env.iWRDatabase["Login Sent-Forever"] = note("Login Sent")
automaticPeer.env.iWRDatabase["Login Received-Forever"] = note("Login Received")
local loginHandler = assert(read("iWillRemember_EventHandler.lua"):match('(local loginFrame = CreateFrame%("Frame"%).-\nend%))'))
assert(load(loginHandler, "automatic login sync", "t", automatic.env))()
local ticker = assert(automatic.syncTicker)
assert(ticker.interval == 300, "automatic sync is scheduled every five minutes")
automatic.addon:InitializeSharing()
assert(automatic.syncTicker == ticker, "sharing initialization keeps a single ticker")
automatic:event("PLAYER_LOGIN")
advance(12)
assert(automaticPeer.env.iWRDatabase["Login Sent-Forever"] and automatic.env.iWRDatabase["Login Received-Forever"],
    "the startup handler exchanges notes in both directions without either player clicking Sync Now")

automaticPeer.env.iWRDatabase["Periodic Note-Forever"] = note("Periodic Note")
local helloCount = countPackets(automatic, "HELLO")
automatic:event("PLAYER_ENTERING_WORLD", false, false)
advance(287)
assert(countPackets(automatic, "HELLO") == helloCount and not automatic.env.iWRDatabase["Periodic Note-Forever"],
    "zone changes do not trigger sync and the five-minute timer has not run early")
advance(8)
assert(countPackets(automatic, "HELLO") == helloCount + 1 and automatic.env.iWRDatabase["Periodic Note-Forever"],
    "the five-minute tick requests the peer's new notes")

automatic.addon:ResetSharingSession()
automatic.roster, automatic.preflightStatus = {}, 2
automaticPeer.env.iWRDatabase["After Reload-Forever"] = note("After Reload")
local beforeUnknown, checksBeforeReload = #automatic.sent, automatic.preflights
automatic:event("PLAYER_LOGIN")
advance(12)
assert(automatic.preflights == checksBeforeReload + 1 and #automatic.sent == beforeUnknown and #automatic.who == 0
    and automatic.addon:GetSharingPresence(automaticPeer.name) == "Unknown",
    "after reload an inconclusive GUID check stays silent even for a previously confirmed contact")

-- A saved GUID can become usable again without a guild or group sighting.
automatic.preflightStatus = 0
advance(30)
ticker.callback()
advance(12)
assert(automatic.env.iWRDatabase["After Reload-Forever"] and #automatic.who == 0,
    "automatic sync resumes when the silent presence check confirms the player")

automatic.env.iWRSettings.DataSharing = false
local beforeDisabled = #automatic.sent
advance(300)
assert(#automatic.sent == beforeDisabled, "scheduled sync stops when whitelist sharing is disabled")
print("PASS: automatic two-way sync on login, after reload, and every five minutes")

local postponed, postponedPeer = client("Postponed Owner"), client("Postponed Peer")
link(postponed, postponedPeer); link(postponedPeer, postponed)
whitelist(postponed, postponedPeer); whitelist(postponedPeer, postponed)
postponedPeer.env.iWRDatabase["Postponed Note-Forever"] = note("Postponed Note")
postponed.addon:SyncWhitelistAutomatically()
postponed.locked = true
advance(31)
assert(#postponed.sent == 0 and postponed.addon:GetSharingPeerStatus(postponedPeer.name) ~= "Waiting for iWR",
    "an unsent handshake does not keep waiting after it expires under chat lockdown")
postponed.locked = false
postponed.addon:SyncWhitelistAutomatically()
advance(10)
assert(countPackets(postponed, "HELLO") == 1 and postponed.env.iWRDatabase["Postponed Note-Forever"],
    "the next automatic check can restart a sync that expired before its handshake was sent")
-- Observations from old rosters should expire even if the player never opens
-- the sharing UI again. Check the actual cache instead of only its TTL view.
local presenceClient = client("Presence Cleanup")
presenceClient.roster = {{ name = "Forgotten Contact", guid = "Player-1-99999", online = true }}
presenceClient.addon:RefreshSharingRoster()
local presenceCache
for index = 1, 20 do
    local name, value = debug.getupvalue(presenceClient.addon.PruneSharingPresence, index)
    if name == "known" then presenceCache = value; break end
end
assert(presenceCache and next(presenceCache), "roster observations populate the cache")
presenceClient.roster = {}
presenceClient.env.iWRSettings.DataSharing = false
local presenceTime = presenceClient.env.GetTime()
presenceClient.env.GetTime = function() return presenceTime + 301 end
presenceClient.addon:SyncWhitelistAutomatically()
assert(not next(presenceCache), "automatic cleanup frees expired observations even with sharing disabled")
print("PASS: expired sharing presence observations are released")

return { client = client, advance = advance }
