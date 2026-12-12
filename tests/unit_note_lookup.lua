-- Exercise real tooltip and target frame paths with mocked Forever unit names.
local fixture = assert(loadfile("tests/sharing.lua"))()
local state = fixture.client("Test Viewer")
local env, addon = state.env, state.addon
local file = assert(io.open("iWillRemember_iWRFunctions.lua", "rb"))
local source = file:read("*a"):gsub("\r\n", "\n")
file:close()
for _, method in ipairs({ "AddNoteToGameTooltip", "AddNoteToTooltip", "GetPlainNoteText", "GetNotePreview", "ShowDetailWindow",
    "GetDatabaseEntry", "FormatNameAndRealm", "MenuOpen", "ModifyMenuForContext", "VerifyInputNote",
    "SetTargetingFrame", "SetTargetFrameForeverDragon", "VerifyTargetClassinDB" }) do
    local body = assert(source:match("(function iWR:" .. method .. "%b().-\nend)"), method)
    assert(load("local L = iWR.L\n" .. body, method, "t", env))()
end

setmetatable(addon.L, { __index = function(_, key) return key end })
addon.Colors[-10], addon.Colors.Classes = "|cffff0000", {}
addon.Colors.Gray, addon.Colors.iWR, addon.Colors.Reset = "|cff808080", "|cffff9716", "|r"
addon.AddonPath, addon.Types = "Interface\\AddOns\\iWillRemember\\", { [-10] = "Hated" }
function addon:GetTypeName(level) return self.Types[level] end
function addon:GetChatIcon() return nil end
function addon:GetLevelColor() return 1, 0, 0 end
local function noop() end
local function widget()
    return setmetatable({
        Show = function(self) self.shown = true end,
        Hide = function(self) self.shown = false end,
        SetText = function(self, text) self.text = text end,
        GetText = function(self) return self.text end,
        HasFocus = function(self) return self.focused end,
        IsVisible = function() return true end,
        GetName = function() return "TargetFrame" end,
        GetFrameLevel = function() return 3 end,
    }, { __index = function(_, key)
        if key:match("^Set") or key == "ClearAllPoints" then return noop end
    end })
end

env.TargetFrame, env.iWRPanel, env.iWRNameInput, env.iWRNoteInput = widget(), widget(), widget(), widget()
env.CreateFrame = function()
    local frame = widget()
    frame.CreateTexture = widget
    return frame
end
local first, surname, full = "Example", nil, "Example Surname"
local class, race, faction
env.UnitName = function() return first, surname end
env.GetUnitName = function(_, includeFullName)
    if includeFullName then return full end
    return first
end
env.UnitExists, env.UnitIsPlayer = function() return true end, function() return true end
env.UnitClass = function() return nil, class end
env.UnitRace = function() return nil, race end
env.UnitFactionGroup = function() return faction end
env.GetGuildInfo = function() return nil end
env.strsplit = function(_, value) return value:match("^([^-]+)%-?(.*)$") end
env.iWRSettings.UpdateTargetFrame = true
local key, note = "Example Surname-Forever", "Saved player note"
env.iWRDatabase[key] = { note, -10, [4] = "Example Surname", [7] = "Forever", [9] = true }
local editorPersonal = false
function addon:SetPersonalCheckbox(value) editorPersonal = value end

local function tooltipHasNote()
    local lines = {}
    env.GameTooltip = {
        GetUnit = function() return first, "target" end,
        AddLine = function(_, line) lines[#lines + 1] = line end,
    }
    addon:AddNoteToGameTooltip(env.GameTooltip)
    return table.concat(lines, "\n"):find(note, 1, true) ~= nil
end

assert(tooltipHasNote(), "tooltip finds the full Forever name with no class or faction")
addon:SetTargetingFrame()
assert(addon.customFrame and addon.customFrame.shown and env.iWRNoteInput.text == note,
    "target frame and editor find the same note with no class or faction")
assert(editorPersonal == true, "targeting a player with a personal note populates the editor with sharing disabled")
env.iWRNameInput.focused = true
env.iWRNameInput:SetText("")
addon:SetTargetingFrame()
assert(env.iWRNameInput.text == "Example Surname", "a focused empty editor still fills in the target name")
env.iWRNameInput:SetText("Other")
env.iWRNoteInput:SetText("Draft note")
addon:SetTargetingFrame()
assert(env.iWRNameInput.text == "Other" and env.iWRNoteInput.text == "Draft note",
    "a target refresh does not replace the autocomplete query or draft while typing")
env.iWRNameInput.focused = false
first, full = "Unknown", "Unknown Player"
addon:SetTargetingFrame()
assert(editorPersonal == false and env.iWRNoteInput.text == addon.L.DefaultNoteInput,
    "an unsaved target gets a fresh editor without the previous player's personal flag")
first, full = "Example", "Example Surname"
env.iWRDatabase["Example-Forever"] = { "Different player", -10, [4] = "Example" }
assert(tooltipHasNote(), "a first-name-only note cannot take precedence over a verified full name")

full = "Example Surname-Forever"
assert(tooltipHasNote(), "an explicit Forever suffix is removed from the full name")
full, surname = "Different Character", "Surname"
assert(tooltipHasNote(), "UnitName's explicit surname takes precedence over the fallback")
surname = nil
assert(not tooltipHasNote(), "the fallback must match the first name")

local secret = setmetatable({}, { __index = function() error("inspected restricted value") end,
    __concat = function() error("concatenated restricted value") end })
env.issecretvalue = function(value) return rawequal(value, secret) end
env.iWRDatabase["Example-Forever"] = nil
full = secret
assert(not tooltipHasNote(), "protected fallback cannot match the note")
addon:SetTargetingFrame()
assert(not addon.customFrame.shown, "failed identity clears the previous target overlay")
full, class, race, faction = "Example Surname", secret, secret, secret
addon:SetTargetingFrame()
assert(tooltipHasNote() and addon.customFrame.shown, "protected metadata does not block a readable identity")
for _, field in ipairs({ 8, 12, 13 }) do
    assert(not env.issecretvalue(env.iWRDatabase[key][field]), "protected metadata is never written")
end

surname = secret
env.iWRNameInput:SetText("")
addon:SetTargetingFrame()
assert(env.iWRNameInput.text == "Example Surname" and env.iWRNoteInput.text == note,
    "targeting can use a readable full name when UnitName's second return is protected")
addon:MenuOpen()
assert(env.iWRNameInput.text == "Example Surname" and env.iWRNoteInput.text == note and editorPersonal,
    "opening the editor with a live target uses the same full-name lookup")

local menus = {}
env.Menu = { ModifyMenu = function(tag, callback) menus[tag] = callback end }
addon.DatabaseClose = noop
local function portraitButton(tag, context)
    local button
    menus[tag](env.TargetFrame, {
        CreateDivider = noop,
        CreateTitle = noop,
        CreateButton = function(_, title, click)
            assert(title == addon.L.CreateNote)
            button = click
        end,
    }, context)
    return button
end
for _, tag in ipairs({ "MENU_UNIT_PLAYER", "MENU_UNIT_ENEMY_PLAYER", "MENU_UNIT_PARTY", "MENU_UNIT_RAID_PLAYER" }) do
    addon:ModifyMenuForContext(tag)
    local button = assert(portraitButton(tag, { unit = "target", name = secret, realm = secret, fullName = secret }),
        "protected menu fields do not suppress Create Note when the unit has a readable name")
    button()
    assert(env.iWRNameInput.text == "Example Surname" and env.iWRNoteInput.text == note)
end
first, full = "Example Surname", secret
assert(tooltipHasNote(), "a readable full UnitName is sufficient even with a protected second return")
first = secret
local openBlank = assert(portraitButton("MENU_UNIT_ENEMY_PLAYER", { fromTargetFrame = true, name = secret }),
    "a fully restricted portrait still offers Create Note")
first, surname, full = "Another", "Player", "Another Player"
openBlank()
assert(env.iWRNameInput.text == addon.L.DefaultNameInput and env.iWRNoteInput.text == addon.L.DefaultNoteInput,
    "a restricted portrait opens an empty editor even if the target has changed")
print("PASS: target-name autofill and portrait Create Note with readable and protected names")

addon.GameTocVersion = 110200
first, surname, full = "Example", "Otherrealm", "Example-Otherrealm"
env.iWRDatabase["Example-Otherrealm"] = { note, -10, [4] = "Example" }
assert(tooltipHasNote(), "native clients keep a readable cross-realm identity")
print("PASS: full Forever names in tooltips and target frames, optional metadata, rejected fallbacks, and native realms")

local longNote = "|cffff0000" .. string.rep("備", 299) .. "|r\nThe full note ends here."
local lines = {}
local tooltip = { AddLine = function(_, line) lines[#lines + 1] = line end }
addon:AddNoteToTooltip(tooltip, longNote)
assert(#lines == 2 and utf8.len(lines[1]) and utf8.len(lines[2]) and lines[2]:find("...", 1, true),
    "a tooltip displays two short UTF-8 lines with an ellipsis")
assert(not table.concat(lines):find("ends here", 1, true) and addon:GetNotePreview(secret, 40) == "")
lines = {}
env.iWRSettings.TooltipShowFullNote = true
addon:AddNoteToTooltip(tooltip, longNote .. "\r\n\r\nA final | character.", nil, "Note: ")
assert(#lines > 2 and lines[1]:find("Note: ", 1, true)
    and lines[#lines - 2]:find("The full note ends here.", 1, true)
    and lines[#lines - 1] == " |r" and lines[#lines] == "A final || character.|r",
    "full tooltips preserve the end, paragraph breaks, and literal pipes")
local rendered = table.concat(lines):gsub("|r", "")
assert(rendered:find(string.rep("備", 299), 1, true) and not rendered:find("...", 1, true),
    "wrapping a long UTF-8 word leaves every character intact")
local lineCount = #lines
addon:AddNoteToTooltip(tooltip, secret)
assert(#lines == lineCount, "full tooltips still skip protected values")
env.iWRSettings.TooltipShowFullNote = false

local function detailWidget(parent)
    return setmetatable({
        parent = parent,
        SetSize = function(self, width, height) self.width, self.height = width, height end,
        SetHeight = function(self, height) self.height = height end,
        GetWidth = function(self) return self.width end,
        GetHeight = function(self) return self.height end,
        SetScrollChild = function(self, child) self.scrollChild = child end,
        SetVerticalScroll = function(self, value) self.scroll = value end,
        SetText = function(self, value) self.text = value end,
        GetStringHeight = function(self) return math.ceil(utf8.len(self.text) / 30) * 15 end,
    }, { __index = function() return noop end })
end
env.UIParent = detailWidget()
env.UIParent.height = 600
env.CreateFrame = function(_, _, parent)
    local frame = detailWidget(parent)
    frame.CreateFontString = detailWidget
    return frame
end
function addon:CreateiWRStyleFrame(parent, width, height)
    local frame = env.CreateFrame("Frame", nil, parent)
    frame:SetSize(width, height)
    return frame
end
addon.StyleSettingsScroll, addon.StyleSurface, addon.StyleButton = noop, noop, noop
addon.Colors.Default, addon.Colors.Green = "", ""
local detailKey = "Example-Otherrealm"
env.iWRDatabase[detailKey][1] = longNote
env.iWRDatabase[detailKey][10] = {
    { longNote .. " Oldest", -10, 999998, "2026-12-01", "Note Author" },
    { longNote .. " Previous", -10, 999999, "2026-12-02", "Note Author" },
}
addon:ShowDetailWindow(detailKey, 1)
assert(addon.detailScroll.scrollChild == addon.detailContent and addon.detailScroll.scroll > 0
    and addon.detailFrame.height < env.UIParent.height and addon.detailContent.height > addon.detailFrame.height,
    "the window scrolls to the clicked history note and fits the screen")
assert(addon.detailEditBtn.parent == addon.detailFrame and addon.detailRemoveBtn.parent == addon.detailFrame,
    "note actions remain available while reading history")
local foundFullNote = false
for _, row in ipairs(addon.detailRows) do
    if row.text:find(longNote .. " Oldest", 1, true) then foundFullNote = true end
end
assert(foundFullNote, "the detail view has the complete historical text")
addon:ShowDetailWindow(detailKey)
assert(addon.detailScroll.scroll == 0, "opening details directly returns to the current note")
print("PASS: Compact UTF-8 tooltip excerpts and full, scrollable note history")
