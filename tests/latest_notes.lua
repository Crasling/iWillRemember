-- Run from the addon directory. Exercise Latest with the saved note formats and real tab handlers.
local function read(path)
    local file = assert(io.open(path, "rb"))
    local source = file:read("*a"):gsub("\r\n", "\n")
    file:close()
    return source
end

local secret = {}
local addon = {
    L = setmetatable({ DefaultNameInput = "Enter name", DefaultNoteInput = "Enter note" },
        { __index = function(_, key) return key end }),
    IsSharingSecret = function(_, value) return rawequal(value, secret) end,
}
local env = setmetatable({ iWR = addon, iWRDatabase = {}, unpack = unpack or table.unpack }, { __index = _G })
env.StripColorCodes = function(text) return (text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local source = read("iWillRemember_iWRFunctions.lua")
addon.Theme = assert(load("return " .. assert(source:match("iWR%.Theme = iWR%.Theme or (%b{})"))))()
for _, method in ipairs({ "VerifyInputNote", "GetPlainNoteText", "GetNotePreview", "GetLatestNotes", "StyleDatabaseRow" }) do
    local body = assert(source:match("(function iWR:" .. method .. "%b().-\nend)"), method)
    assert(load("local L = iWR.L\n" .. body, method, "t", env))()
end

local database = env.iWRDatabase
local paladin = "Paladin One-Forever"
database[paladin] = { "Current paladin note", 5, 200, "Paladin One", "2026-02-01", "Note Author", [9] = true,
    [10] = { { "January note", -1, 223, "2026-01-31", "Earlier Author" },
        { "Previous paladin note", 1, 200, "2026-02-01", "Earlier Author" } } }
database["Mage One-Forever"] = { "", 1, 255, "Mage One", "2026-02-02", "Note Author",
    [10] = { { "Newest written note", 1, 201, "2026-02-01", "Note Author" }, secret } }
database["Priest One-Forever"] = { "  ", 1, 256, "Priest One", "2026-02-02", "Note Author" }
database["Restricted-Forever"] = { secret, 1, 257, "Restricted", "2026-02-02", "Note Author" }
for index = 1, 10 do
    database["Older Player " .. index] = { "Older note " .. index, 1, index, nil, "2026-01-01" }
end

local notes = addon:GetLatestNotes()
assert(#notes == 10 and notes[1].text == "Newest written note" and notes[1].historyIndex == 1,
    "the cap applies across players and history, and blank or restricted notes are skipped")
assert(notes[2].key == paladin and notes[2].historyIndex == nil and notes[2].personal)
assert(notes[3].key == paladin and notes[3].historyIndex == 2 and notes[3].author == "Earlier Author",
    "notes from the same player remain separate even when their saved timestamps match")
assert(notes[4].text == "January note" and notes[10].text == "Older note 5",
    "calendar dates order the month boundary and timestamps order notes on the same day")

local methods = {}
local function widget(kind, parent)
    local frame = setmetatable({ kind = kind, parent = parent, children = {}, shown = true }, { __index = function(_, key)
        return methods[key] or (key:match("^Set") and function() end or nil)
    end })
    if parent then parent.children[#parent.children + 1] = frame end
    return frame
end
function methods:SetScript(event, run) self[event] = run end
function methods:HookScript(event, run) self[event] = run end
function methods:CreateFontString() return widget("FontString", self) end
function methods:CreateTexture() return widget("Texture", self) end
function methods:GetWidth() return self.width or 760 end
function methods:GetHeight() return self.height or 420 end
function methods:SetHeight(height) self.height = height end
function methods:SetText(text) self.text = text end
function methods:GetText() return self.text end
function methods:GetStringHeight() return 12 end
function methods:SetShown(shown) self.shown = shown end
function methods:Hide() self.shown = false end
function methods:Show() self.shown = true end
function methods:SetScrollChild(child) self.scrollChild = child end
function methods:UpdateScrollChildRect() end
function methods:GetVerticalScrollRange() return math.max(0, self.scrollChild:GetHeight() - self:GetHeight()) end
function methods:SetVerticalScroll(offset) self.offset = offset end
function methods:GetVerticalScroll() return self.offset or 0 end
env.CreateFrame = function(kind, _, parent) return widget(kind, parent) end
env.GameTooltip = { IsOwned = function() return false end }
for _, name in ipairs({ "dbSidebar", "dbContentArea", "dbPageHeader", "dbPageTitle", "dbPageSubtitle",
    "notesContainer", "groupLogContainer", "guildWatchContainer" }) do
    env[name] = widget("Frame")
end
addon.StyleSettingsScroll = function() end
for _, name in ipairs({ "StyleSurface", "StylePanelNavigation", "UpdatePanelNavigation", "PopulateGroupLog", "RefreshGuildWatchlist" }) do
    addon[name] = function() end
end
function addon:GetIcon() return nil end
local openedKey, openedHistory
function addon:ShowDetailWindow(key, historyIndex) openedKey, openedHistory = key, historyIndex end

local frames = read("iWillRemember_Frames.lua")
local sidebar = assert(frames:find("local ShowDatabaseTab\n", 1, true))
local sidebarEnd = assert(frames:find("-- Notes container", sidebar, true))
local latestTab = assert(frames:find("local latestNotesContainer", sidebarEnd, true))
local latestTabEnd = assert(frames:find("-- Initialize first tab", latestTab, true))
local showTab, latestContainer, tabs = assert(load("local L = iWR.L; local dbSidebarWidth = 160; local dbSidebarButtons = {}\n"
    .. frames:sub(sidebar, sidebarEnd - 1) .. frames:sub(latestTab, latestTabEnd - 1)
    .. "\nreturn ShowDatabaseTab, latestNotesContainer, dbSidebarButtons", "Latest tab", "t", env))()
tabs[4]:OnClick()
assert(latestContainer.shown and not env.notesContainer.shown and env.dbPageTitle.text == "LatestNotesTab")
local scroll, empty = latestContainer.children[1], latestContainer.children[2]
assert(#scroll.scrollChild.children == 10 and not empty.shown)
scroll.scrollChild.children[3]:OnClick()
assert(openedKey == paladin and openedHistory == 2, "the row opens the matching archived note")
showTab(2)
assert(not latestContainer.shown and env.groupLogContainer.shown)
env.iWRDatabase = {}
tabs[4]:OnClick()
assert(empty.shown and not scroll.scrollChild.children[1].shown and scroll:GetVerticalScroll() == 0)
print("PASS: Latest ranks written notes across players and history, opens the selected note, and handles an empty database")
