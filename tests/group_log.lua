-- Exercise session persistence and the actual expandable Group Log controls.
local fixture = assert(loadfile("tests/sharing.lua"))()
local state = fixture.client("Group Log Owner")
local env, addon = state.env, state.addon
local members, grouped, raid = { "First Player", "Second Player" }, true, false
local zone, kind, map, difficulty = "The Barrens", "none", 1, 0
env.iWRSettings.GroupLogEnabled = true
addon.LoggedThisSession = {}
addon.CONSTANTS.MAX_GROUP_LOG_ENTRIES = 200
env.date = function(format, stamp) return os.date(format, stamp or env.time()) end
env.IsInGroup = function() return grouped end
env.IsInRaid = function() return raid end
env.GetNumGroupMembers = function() return grouped and #members + 1 or 0 end
env.UnitName = function(unit)
    if unit == "player" then return state.name end
    local index = tonumber(unit:match("%d+"))
    if raid and index == #members + 1 then return state.name end
    if members[index] == "First Player" then return "First" end
    return members[index]
end
env.GetUnitName = function(unit, fullName)
    if fullName and env.UnitName(unit) == "First" then return "First Player" end
    return env.UnitName(unit)
end
env.UnitExists = function(unit) return env.UnitName(unit) ~= nil end
env.UnitIsUnit = function(unit) return env.UnitName(unit) == state.name end
env.UnitClass = function() return "Paladin", "PALADIN" end
env.UnitRace = function() return "Undead", "Scourge" end
env.UnitFactionGroup = function() return "Horde" end
env.GetRealZoneText = function() return zone end
env.IsInInstance = function() return kind ~= "none", kind end
env.GetInstanceInfo = function() return zone, kind, difficulty, "Normal", 5, 0, false, map end
local function reload() assert(loadfile("iWillRemember_GroupLog.lua", "t", env))() end
reload()
local function log() addon:LogGroupMembers(); return env.iWRMemory.GroupLog end
local entries = log()
assert(#entries == 2 and #entries[1].visits == 1, "one row per group member")
local first, second = entries[1], entries[2]
assert(first.name == "First Player", "a roster entry keeps the full name when UnitName returns only the first name")

local functionSource = assert(io.open("iWillRemember_iWRFunctions.lua", "rb"))
local warningSource = functionSource:read("*a"):gsub("\r\n", "\n")
functionSource:close()
addon.Theme = assert(load("return " .. assert(warningSource:match("iWR%.Theme = iWR%.Theme or (%b{})"))))()
for _, method in ipairs({ "CheckGroupMembersAgainstDatabase", "GetDatabaseEntry", "StyleDatabaseRow" }) do
    local body = assert(warningSource:match("(function iWR:" .. method .. "%b().-\nend)"))
    assert(load("local L = iWR.L\n" .. body, method, "t", env))()
end
addon.WarnedPlayers, addon.Colors[-10], addon.L.GroupWarning = {}, "|cffff0000", "Group warning:"
env.iWRDatabase["First Player-Forever"] = { "Saved note", -10, 0, "First Player", "", "", "Forever" }
local warned
function addon:ShowNotificationPopup(matches) warned = matches end
function addon:GetTypeName() return "Hated" end
env.print = function() end
addon:CheckGroupMembersAgainstDatabase()
assert(warned and #warned == 1 and warned[1].note == "Saved note", "group warnings use the full saved name too")
env.iWRDatabase["First Player-Forever"] = nil

log(); log()
assert(#entries == 2 and #first.visits == 1, "repeated roster events do not duplicate rows or visits")
zone = "Durotar"; log()
assert(#entries == 2 and #first.visits == 2, "outdoor zones collect under the existing player")
zone, kind, map = "Ragefire Chasm", "party", 389; log(); log()
zone, kind, map = "Wailing Caverns", "party", 43; log()
assert(#first.visits == 4 and first.visits[3].mapID == 389 and first.visits[4].mapID == 43,
    "different dungeons are retained in the same group session")
zone, kind, map = "The Barrens", "none", 1; log()
zone, kind, map = "Wailing Caverns", "party", 43; log()
assert(#first.visits == 6, "another entrance to the same dungeon is retained as a separate visit")
assert(addon:GetGroupLogSummary(first) == "Wailing Caverns", "the latest dungeon appears in the collapsed row")
local laterZone = env.CopyTable(first)
laterZone.visits[#laterZone.visits + 1] = { zone = "Durotar", isInstance = false }
local summary, noteLocation = addon:GetGroupLogSummary(laterZone)
assert(summary == "Wailing Caverns" and noteLocation == summary, "a later outdoor zone does not replace a dungeon")
assert(addon:GetGroupLogSummary({ visits = { { zone = "The Barrens" }, { zone = "Durotar" } } }) == "Durotar",
    "without a dungeon the latest zone appears in the collapsed row")
assert(addon:GetGroupLogSummary({ zone = "Old Dungeon" }) == "Old Dungeon", "legacy rows keep their location")
local _, legacyDungeon = addon:GetGroupLogSummary({ zone = "Old Dungeon", isInstance = true })
assert(legacyDungeon == "Old Dungeon", "legacy dungeon rows can prefill their location")
local _, battleground = addon:GetGroupLogSummary({ zone = "Warsong Gulch", isInstance = true, instanceType = "pvp" })
assert(battleground == nil, "battlegrounds do not get a dungeon note")
reload(); log()
assert(#entries == 2 and #first.visits == 6, "reload in the same instance preserves the group and current visit")
addon:OnGroupLogWorldEvent("PLAYER_ENTERING_WORLD", false, true)
assert(#first.visits == 6, "the reload world-entry event does not create another dungeon visit")
addon:OnGroupLogWorldEvent("PLAYER_LEAVING_WORLD")
addon:UpdateGroupLogZone(); log()
assert(#first.visits == 6, "roster and zone events during a loading screen do not record stale locations")
addon:OnGroupLogWorldEvent("PLAYER_ENTERING_WORLD", false, false)
addon:UpdateGroupLogZone(); log()
assert(#entries == 2 and #first.visits == 7,
    "a new entrance to another copy of the same dungeon survives even when its map ID is unchanged")
raid = true; log()
assert(#entries == 2, "party-to-raid conversion does not create another group session")
raid = false
members = { "Second Player" }; log()
members = { "First Player", "Second Player" }; log()
assert(#entries == 2, "a returning player stays in the same group session")
table.remove(entries, 1); reload(); log()
assert(#entries == 1 and entries[1] == second, "a dismissed player stays dismissed after roster updates and reload")
grouped = false; log()
grouped = true; log()
assert(#entries == 3 and entries[2].session ~= second.session, "leaving and regrouping starts a distinct session")
local previousMemory = env.iWRMemory
env.iWRMemory = { GroupLog = {} }; log()
assert(#env.iWRMemory.GroupLog == 2 and #previousMemory.GroupLog == 3, "ruleset history and active sessions remain isolated")
env.iWRMemory = previousMemory
local old = { name = "Legacy Player", realm = "Forever", timestamp = 100, date = "2026-11-01", zone = "Old Dungeon", isInstance = true }
entries[#entries + 1] = old
entries[#entries + 1] = { name = old.name, realm = old.realm, timestamp = 200, date = old.date, zone = old.zone, isInstance = true }
addon:NormalizeGroupLog()
assert(#entries == 5 and entries[4].visits[1].timestamp == 100 and entries[5].visits[1].timestamp == 200,
    "old encounters without session IDs are preserved instead of deleting possible dungeon runs")
local secret = setmetatable({}, { __tostring = function() error("secret converted to text") end })
local oldSecret = env.issecretvalue
env.issecretvalue = function(value) return rawequal(value, secret) or oldSecret(value) end
members = { secret }; log()
assert(#entries == 5, "secret player names are not compared, formatted, or stored")
members = { "First Player", "Second Player" }
local savedInfo, savedGroup = env.GetInstanceInfo, env.IsInGroup
env.GetInstanceInfo = function() return secret end
local currentVisits = #entries[3].visits
log()
env.GetInstanceInfo = savedInfo
env.IsInGroup = function() return secret end
log()
env.IsInGroup = savedGroup
log()
assert(#entries == 5 and #entries[3].visits == currentVisits,
    "unreadable instance and group data cannot invent zone changes or end the current session")
addon.CONSTANTS.MAX_GROUP_LOG_ENTRIES = 4
addon:PruneGroupLog(); assert(#entries == 4, "the session history retains the configured row bound")
addon:ClearGroupLog(); log()
assert(#entries == 0, "cleared rows are not immediately recreated in the current session")
print("PASS: group-session rows, reloads, zone/dungeon history, repeat visits, dismissals, and ruleset isolation")

-- Minimal widgets support the real row builder and its expand/dismiss buttons.
local widgets = {}
local function widget(parent)
    local value = { shown = true, height = 34, width = 650, scripts = {}, parent = parent, points = {} }
    local methods = {}
    function methods:SetScript(name, callback) self.scripts[name] = callback end
    function methods:SetText(text) self.text = text end
    function methods:SetPoint(point, relative, relativePoint, x, y)
        self.points[point] = { relative, relativePoint, x, y }
    end
    function methods:SetHeight(height) self.height = height end
    function methods:SetWidth(width) self.width = width end
    function methods:GetHeight() return self.height end
    function methods:GetWidth() return self.width end
    function methods:SetSize(width, height) self.width, self.height = width, height end
    function methods:Show() self.shown = true end
    function methods:Hide() self.shown = false end
    function methods:IsShown() return self.shown end
    function methods:GetChildren()
        local children = {}
        for _, item in ipairs(widgets) do
            if item.parent == self and item.isFrame then children[#children + 1] = item end
        end
        return table.unpack(children)
    end
    function methods:SetShown(shown) self.shown = shown end
    function methods:GetVerticalScroll() return rawget(self, "scroll") or 0 end
    function methods:SetVerticalScroll(value) self.scroll = value end
    function methods:CreateTexture() return widget(self) end
    function methods:CreateFontString() return widget(self) end
    setmetatable(value, { __index = function(_, name)
        if methods[name] then return methods[name] end
        if name:match("^[A-Z]") then return function() end end
    end })
    widgets[#widgets + 1] = value
    return value
end
env.CreateFrame = function(_, _, parent)
    local frame = widget(parent)
    frame.isFrame = true
    return frame
end
env.glContainer, env.glEmptyText, env.glScrollFrame = widget(), widget(), widget()
env.glScrollFrame.height = 100
env.IWR_RACE_ICONS, env.CLASS_ICON_TCOORDS, env.RAID_CLASS_COLORS = {}, {}, {}
env.L, addon.Colors.Default = {}, ""
function addon:StyleButton() end
addon.StyleSettingsButton = function() end
local file = assert(io.open("iWillRemember_Frames.lua", "rb"))
local source = file:read("*a"):gsub("\r\n", "\n"); file:close()
local rowStart = assert(source:find("local glRowCache", 1, true))
assert(load(source:sub(rowStart, assert(source:find("local gwFormCard", rowStart, true)) - 1), "Group Log rows", "t", env))()
entries[1], entries[2] = { name = "Outdoor Player", zone = "The Barrens" }, laterZone
addon:PopulateGroupLog()
local row, nextRow
for _, item in ipairs(widgets) do
    if type(rawget(item, "expand")) == "table" then
        if not row then row = item else nextRow = item; break end
    end
end
assert(row and row:GetHeight() == 34 and row.expandText.text == "+", "session row starts collapsed")
assert(row.zoneText.text == "Wailing Caverns", "the collapsed row names the latest dungeon before expansion")
assert(nextRow.points.TOPLEFT[1] == row and nextRow.points.TOPLEFT[2] == "BOTTOMLEFT",
    "following rows move with the expanded row without being positioned again")
local opened
function addon:MenuOpen(...) opened = { ... } end
function addon:DatabaseClose() end
row.editBtn.scripts.OnClick()
assert(opened[1] == first.name and opened[4] == "Wailing Caverns", "Add Note passes the latest dungeon to the editor")
nextRow.editBtn.scripts.OnClick()
assert(opened[1] == "Outdoor Player" and opened[4] == nil, "outdoor entries keep the note blank")
local populate, visitFormatter = addon.PopulateGroupLog, addon.GetGroupLogVisitLines
local visitFormats = 0
addon.PopulateGroupLog = function() error("toggling a row must not repopulate the Group Log") end
addon.GetGroupLogVisitLines = function(self, entry)
    visitFormats = visitFormats + 1
    return visitFormatter(self, entry)
end
row.expand.scripts.OnClick()
local visitText = visitFormatter(addon, laterZone)
assert(row.visitContent.shown and row:GetHeight() > 34 and #row.visitLines == #laterZone.visits,
    "expansion creates a separate line for each retained visit")
for index, text in ipairs(visitText) do
    assert(row.visitLines[index].shown and row.visitLines[index].text == text,
        "each visit's zone and timestamp is rendered in its own visible line")
end
assert(row.visitLines[4].text:find("Wailing Caverns", 1, true), "the expanded history includes later dungeon visits")
env.glScrollFrame:SetVerticalScroll(50)
row.expand.scripts.OnClick()
assert(row:GetHeight() == 34 and not row.visitContent.shown and env.glScrollFrame:GetVerticalScroll() == 0,
    "collapse hides the visit block and clamps the scroll position")
row.expand.scripts.OnClick()
assert(visitFormats == 1, "reopening the same history reuses its formatted visit labels")
row.expand.scripts.OnClick()
addon.PopulateGroupLog, addon.GetGroupLogVisitLines = populate, visitFormatter
local sixVisits = env.CopyTable(first)
while #sixVisits.visits > 6 do table.remove(sixVisits.visits) end
entries[2] = sixVisits
addon:PopulateGroupLog()
row.expand.scripts.OnClick()
assert(row:GetHeight() == 34 + 6 * 18 + 10 and addon:GetGroupLogSummary(sixVisits) == "Wailing Caverns",
    "the six-visit history keeps the dungeon summary")
for index = 1, 6 do
    assert(row.visitLines[index].shown and row.visitLines[index].text == addon:GetGroupLogVisitLines(sixVisits)[index],
        "all six visits are individually visible")
end
assert(not row.visitLines[7].shown, "reusing a row with fewer visits hides the previous player's extra lines")
row.dismissBtn.scripts.OnClick()
assert(#entries == 1 and entries[1].name == "Outdoor Player", "dismiss removes the intended session row")
print("PASS: actual Group Log expand, collapse, and dismiss controls")

-- Repeated sync refreshes and expansions should never create another set
-- of history UI objects once the existing rows are large enough.
env.iWRDatabaseFrame, env.dbContainer, env.dbScrollFrame, env.dbEntryCount = widget(), widget(), widget(), widget()
env.dbScrollFrame.ScrollBar = widget()
env.DB_COL_NAME, env.DB_COL_LEVEL, env.DB_COL_NOTE, env.DB_COL_ACTIONS = 0.4, 0.16, 0.34, 0.1
env.dbActiveTab, env.dbSearchFilter, env.dbNoteFilter = 1, "", "all"
env.GetStoredClassToken = function(data) return data[12] end
env.UnitFactionGroup = function() return "Alliance" end
env.L.NotesCount, env.L.NotesHistory, env.L.EntriesCount = "(%d notes)", "History", "%d entries"
addon.Colors[-10], addon.Colors.Gray = "|cffff0000", "|cff808080"
function addon:GetNotePreview(text) return text or "" end
function addon:GetIcon() return "Interface\\Icons\\INV_Misc_Note_05" end
local dbStart = assert(source:find("local historyRows, historyHeaders", 1, true))
assert(load(source:sub(dbStart, assert(source:find("local glScrollFrame", dbStart, true)) - 1), "Database rows", "t", env))()
env.iWRDatabase = { ["History Player-Forever"] = { "current", -10, 999999, "History Player", "2026-12-01", "Author", "Forever", "Alliance",
    [10] = { {"older", -10, 999998, "2026-11-30", "Author"} } } }
addon.ExpandedEntries = { ["History Player-Forever"] = true }
env.iWRDatabaseFrame:Hide()
local beforeHidden = #widgets
addon:PopulateDatabase()
assert(#widgets == beforeHidden, "sync does not build the closed database")
env.iWRDatabaseFrame:Show()
addon:PopulateDatabase()
local expandedCount = #widgets
for _ = 1, 25 do
    addon.ExpandedEntries["History Player-Forever"] = false
    addon:PopulateDatabase()
    addon.ExpandedEntries["History Player-Forever"] = true
    addon:PopulateDatabase()
end
assert(#widgets == expandedCount, "expanded histories reuse frames, text and remove buttons")

env.gwScrollChild, env.gwEmptyText, env.gwListCount, env.gwScrollFrame = widget(), widget(), widget(), widget()
local guildStart = assert(source:find("local gwRows = {}", 1, true))
assert(load(source:sub(guildStart), "Guild Watchlist rows", "t", env))()
env.iWRSettings.GuildWatchlist = { First = -10, Second = -10 }
addon:RefreshGuildWatchlist()
local guildCount = #widgets
env.iWRSettings.GuildWatchlist = { Third = -10 }
for _ = 1, 25 do addon:RefreshGuildWatchlist() end
assert(#widgets == guildCount, "guild watchlist refresh does not recreate widgets")
print("PASS: closed database skips rendering, expanded note history and guild watchlist reuse widgets")

local battleground = fixture.client("Battleground Owner")
local bgEnv, bgAddon = battleground.env, battleground.addon
local inGroup, instanceType = true, "pvp"
local checks, leaves, groupReads, guildReads, friendReads = 0, 0, 0, 0, 0
bgEnv.IsInGroup = function() return inGroup end
bgEnv.IsInInstance = function() return instanceType ~= "none", instanceType end
bgEnv.GetNumGuildMembers = function() guildReads = guildReads + 1; return 0 end
bgEnv.BNGetNumFriends = function() friendReads = friendReads + 1; return 0 end
bgEnv.GetNumSubgroupMembers = function() groupReads = groupReads + 1; return 0 end
bgEnv.C_BattleNet = {}
bgEnv.hooksecurefunc = function() end
function bgAddon:HandleGroupRosterUpdate(wasGrouped, groupedNow)
    if groupedNow then checks = checks + 1
    elseif wasGrouped then leaves = leaves + 1 end
end
assert(loadfile("iWillRemember_EventHandler.lua", "t", bgEnv))()
for _ = 1, 40 do
    battleground:event("GROUP_ROSTER_UPDATE")
    battleground:event("RAID_ROSTER_UPDATE")
end
assert(checks == 0 and groupReads == 0 and guildReads == 0 and friendReads == 0,
    "a battleground burst queues the group check and keeps guild and friend lookups separate")
fixture.advance(2.1)
assert(checks == 1 and groupReads == 1 and guildReads == 0 and friendReads == 0,
    "one group check and one group sharing scan run for a full burst")
battleground:event("GUILD_ROSTER_UPDATE")
assert(guildReads == 1 and friendReads == 1, "guild and friend discovery can still refresh independently")
battleground:event("GROUP_ROSTER_UPDATE")
inGroup = false
battleground:event("GROUP_ROSTER_UPDATE")
assert(leaves == 1, "leaving the raid clears the active group without waiting for the batch")
fixture.advance(2.1)
assert(checks == 1 and leaves == 1, "a cancelled batch cannot revisit the departed roster")
inGroup, instanceType = true, "none"
battleground:event("GROUP_ROSTER_UPDATE")
assert(checks == 2, "ordinary party changes still run immediately")
print("PASS: battleground roster bursts coalesce, group leaves stay immediate, and sharing skips unrelated roster reads")
