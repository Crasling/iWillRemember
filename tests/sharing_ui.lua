-- Exercise the actual sharing-page controls and the shared autocomplete.
local fixture = assert(loadfile("tests/sharing.lua"))()
local state = fixture.client("Interface Owner")
local env, addon = state.env, state.addon
local function read(path)
    local file = assert(io.open(path, "rb")); local value = file:read("*a"); file:close()
    return value:gsub("\r\n", "\n")
end
local widgets = {}
local function widget(kind, parent)
    local item = { kind = kind, parent = parent, shown = true, width = 480, text = "" }
    local methods = {}
    function methods:SetText(text) self.text = text; if self.OnTextChanged then self:OnTextChanged() end end
    function methods:GetText() return self.text end
    function methods:GetUnboundedStringWidth() return #self.text * 7 end
    function methods:SetSize(width, height) self.width, self.height = width, height end
    function methods:SetWidth(width) self.width = width end
    function methods:SetHeight(height) self.height = height end
    function methods:SetPoint(...) self.point = { ... } end
    function methods:SetAllPoints(target) self.allPointsTarget = target end
    function methods:ClearAllPoints() self.point = nil end
    function methods:GetRegions() end
    function methods:SetBackdropBorderColor(...) self.borderColor = { ... } end
    function methods:GetWidth() return self.width end
    function methods:GetHeight()
        if self.kind == "ScrollFrame" and self.scrollChild == env.iWRNoteInput and self.scrollChild then
            return self.parent:GetHeight() - 4
        end
        return self.height or 86
    end
    function methods:SetMultiLine(value) self.multiline = value end
    function methods:SetMaxBytes(value) self.maxBytes = value end
    function methods:SetBlinkSpeed(value) self.blinkSpeed = value end
    function methods:SetAltArrowKeyMode(value) self.altArrowKeyMode = value end
    function methods:EnableMouse(value) self.mouseEnabled = value end
    function methods:RegisterForClicks(click) self.registeredClick = click end
    function methods:GetFont() return "Test Font", 14 end
    function methods:GetSpacing() return 0 end
    function methods:SetTextInsets(left, right, top, bottom) self.textInsets = { left, right, top, bottom } end
    function methods:GetTextInsets() return table.unpack(self.textInsets) end
    function methods:GetCursorPosition() return self.cursorPosition or 0 end
    function methods:GetNumLines()
        local count = 0
        for line in (self.text .. "\n"):gmatch("(.-)\n") do count = count + math.max(1, math.ceil(#line / 28)) end
        return count
    end
    function methods:SetScrollChild(child) self.scrollChild = child end
    function methods:UpdateScrollChildRect()
        if self.OnScrollRangeChanged then self:OnScrollRangeChanged(0, self:GetVerticalScrollRange()) end
    end
    function methods:GetVerticalScrollRange() return math.max(0, self.scrollChild:GetHeight() - self:GetHeight()) end
    function methods:SetVerticalScroll(value) self.scroll = value end
    function methods:GetVerticalScroll() return self.scroll or 0 end
    function methods:GetFrameLevel() return 1 end
    function methods:GetParent() return self.parent end
    function methods:SetScript(event, callback) self[event] = callback end
    function methods:HookScript(event, callback)
        local previous = self[event]
        self[event] = function(self, ...) if previous then previous(self, ...) end; callback(self, ...) end
    end
    function methods:SetShown(value) self.shown = value end
    function methods:Hide() self.shown = false end
    function methods:Show()
        local wasShown = self.shown
        self.shown = true
        if not wasShown and self.OnShow then self:OnShow() end
    end
    function methods:SetChecked(value) self.checked = value end
    function methods:Disable() self.disabled = true end
    function methods:IsShown() return self.shown end
    function methods:HasFocus() return self.focused end
    function methods:SetFocus() self.focused = true; if self.OnEditFocusGained then self:OnEditFocusGained() end end
    function methods:ClearFocus() self.focused = false; if self.OnEditFocusLost then self:OnEditFocusLost() end end
    function methods:CreateFontString() return widget("FontString", self) end
    function methods:CreateTexture() return widget("Texture", self) end
    widgets[#widgets + 1] = item
    return setmetatable(item, { __index = function(_, name)
        if methods[name] then return methods[name] end
        if name:match("^Set") or name:match("^Enable") then return function() end end
    end })
end
env.CreateFrame = function(kind, _, parent, template)
    local frame = widget(kind, parent)
    frame.template = template
    if template == "UIPanelScrollFrameTemplate" then frame.ScrollBar = widget("Frame", frame) end
    return frame
end
env.CreateSectionHeader = function(_, _, y) return {}, y - 28 end
env.CreateSettingsCheckbox = function(_, _, _, y) return {}, y - 30 end
env.CreateInfoText = function(_, _, y) return {}, y - 40 end
env.CreateSettingsButton = function(parent, text, _, y, callback)
    local button = widget("Button", parent); button:SetText(text); button:SetScript("OnClick", callback)
    return button, y - 34
end
function addon:StyleButton() end
function addon:StyleEditBox() end
function addon:StyleSurface() end
env.StyleSettingsButton = function(button, destructive) addon:StyleButton(button, destructive) end
env.StyleSettingsSurface = function(frame) addon:StyleSurface(frame) end
env.StyleSettingsScroll = function() end
env.L = setmetatable({}, { __index = function(_, key) return key end })
env.L.MyCharsRemove = "Remove %s"
local tooltipText, tooltipOwner
env.GameTooltip = {
    SetOwner = function(_, owner) tooltipOwner = owner end,
    IsOwned = function(_, owner) return tooltipOwner == owner end,
    SetText = function(_, text) tooltipText = text end,
    AddLine = function() end,
    Show = function() end,
    Hide = function() tooltipText, tooltipOwner = nil, nil end,
}
env.syncContent, env.scrollChildren, env.checkboxRefs = widget("Frame"), { {}, widget("Frame") }, {}
local helper = assert(read("iWillRemember_iWRFunctions.lua"):match("(function iWR:AttachAutocomplete%b().-\nend)"))
assert(load("local IWR_BACKDROP = {}; local function IsMouseOverFrame() return false end\n" .. helper, "autocomplete", "t", env))()
local source = read("iWillRemember_OptionsPanel.lua")
local rowStyleStart = assert(source:find("local SETTINGS_NAME_ROW_HEIGHT", 1, true))
local rowStyleEnd = assert(source:find("local function CreateAppearanceReset", rowStyleStart, true))
local rowStyle = source:sub(rowStyleStart, rowStyleEnd - 1)
local start = assert(source:find('    y = -10\n\n    -- Sync Settings', 1, true))
local stop = assert(source:find('    -- Backup settings', start, true))
assert(load(rowStyle .. source:sub(start, stop - 1), "sharing page", "t", env))()
local input
for _, item in ipairs(widgets) do if item.kind == "EditBox" then input = item; break end end
assert(input, "the sharing page has a free-text character field")
input:SetFocus(); input:SetText("Manual Stranger"); input:OnEnterPressed()
assert(addon:GetWhitelistEntry("Manual Stranger"), "Enter adds a manually typed non-friend")
env.iWRMemory.GroupLog = { { name = "Suggested Paladin", realm = "Forever" } }
input:SetFocus(); input:SetText("Sugg")
assert(input.iWRAutocomplete:IsShown(), "typing a prefix opens recent-player suggestions")
input:OnEnterPressed()
assert(addon:GetWhitelistEntry("Suggested Paladin"), "Enter selects and adds a suggested full name")
local remove
for _, item in ipairs(widgets) do
    if item.kind == "Button" and item.parent and item.parent.contact
        and item.parent.contact.name == "Manual Stranger" and item.parent.remove == item then
        remove = item
    end
end
assert(remove and remove.text:GetText() == "×" and remove.point[2] == remove.parent.label,
    "each whitelist row places a plain X beside its name")
assert(remove.parent.status:GetText() ~= "" and remove.parent.status.point[1] == "RIGHT",
    "the whitelist keeps a separate status column")
remove:OnEnter()
assert(tooltipText == "Remove Manual Stranger")
local nameRowHeight = remove.parent:GetHeight()
remove:OnClick()
assert(not addon:GetWhitelistEntry("Manual Stranger"), "the row control removes the intended contact")
local refresh, share
for _, item in ipairs(widgets) do
    if item.text == "WhitelistRefreshStatus" then refresh = item end
    if item.text == "WhitelistSyncNow" then share = item end
end
assert(refresh and share, "availability and sharing have separate actions")
refresh:OnClick(); share:OnClick()
assert(#state.sent == 0, "UI actions do not bypass online checks for unknown players")

-- Use the actual DebugMsg gate to check both clicked buttons, including
-- no-op paths, while proving Debug Mode off stays silent.
local functions = read("iWillRemember_iWRFunctions.lua")
local debugMethod = assert(functions:match("(function iWR:DebugMsg%b().-\nend)"))
addon.L.DebugInfo, addon.L.DebugWarning, addon.L.DebugError = "INFO: ", "WARNING: ", "ERROR: "
local messages = {}
function addon:PrintToChat(message) messages[#messages + 1] = message end
assert(load("local L = iWR.L; local print = function(...) iWR:PrintToChat(...) end\n" .. debugMethod, "DebugMsg", "t", env))()
local function logged(fragment, since)
    for index = (since or 0) + 1, #messages do if messages[index]:find(fragment, 1, true) then return true end end
    return false
end
env.iWRSettings.DebugMode = true
refresh:OnClick(); share:OnClick()
assert(logged("Refresh status clicked.") and logged("Sync now clicked."), "both actual buttons log their activation")
assert(logged("whitelisted player(s), ruleset Normal (PvE)") and logged("already pending"),
    "debug output explains the contact count, ruleset, and a pending check")
local since = #messages
env.iWRSettings.DataSharing = false
refresh:OnClick(); share:OnClick()
assert(logged("Refresh status: sharing is disabled", since) and logged("Sync now: sharing is disabled", since),
    "both buttons explain when sharing is disabled")
env.iWRSettings.DataSharing = true
local contacts = env.iWRSettings.SyncList
env.iWRSettings.SyncList = {}
since = #messages; refresh:OnClick(); share:OnClick()
assert(logged("Refresh status: the whitelist is empty", since) and logged("Sync now: the whitelist is empty", since),
    "empty-whitelist clicks are visible in debug output")
env.iWRSettings.SyncList = contacts
state.scopeSecret = true
since = #messages; refresh:OnClick(); share:OnClick()
assert(logged("Refresh status: waiting for the server ruleset", since) and logged("Sync now: waiting for the server ruleset", since),
    "unreadable server rules explain why no request starts")
state.scopeSecret = false
env.iWRSettings.DebugMode = false
since = #messages; refresh:OnClick(); share:OnClick()
assert(#messages == since, "button diagnostics stay silent when Debug Mode is off")

-- Run the complete Settings OnShow callback, not just the sharing tab. The
-- old whitelist function must not survive in the parent window's lifecycle.
local onShowStart = assert(source:find('    settingsFrame:HookScript("OnShow", function()', 1, true))
local onShowStop = assert(source:find('    function iWR:RefreshSettingsPanel()', onShowStart, true))
env.settingsFrame = widget("Frame")
env.checkboxRefs = { DataSharing = widget("CheckButton") }
env.iconPreviewTextures, env.iconRowLabels, env.labelEditBoxes, env.sidebarButtons = {}, {}, {}, {}
env.RefreshLevelColorButtons = function() end
env.iNIFInstalledFrame, env.iNIFPromoFrame = widget("Frame"), widget("Frame")
env.iSTInstalledFrame, env.iSTPromoFrame = widget("Frame"), widget("Frame")
env.iRCInstalledFrame, env.iRCPromoFrame = widget("Frame"), widget("Frame")
local backupRefreshes, statRefreshes, sharingRefreshes = 0, 0, 0
env.UpdateBackupInfoDisplay = function() backupRefreshes = backupRefreshes + 1 end
env.UpdateDatabaseStats = function() statRefreshes = statRefreshes + 1 end
local refreshSharing = addon.RefreshSharingPanel
function addon:RefreshSharingPanel()
    sharingRefreshes = sharingRefreshes + 1
    return refreshSharing(self)
end
assert(load(source:sub(onShowStart, onShowStop - 1), "Settings OnShow", "t", env))()
for _ = 1, 2 do env.settingsFrame:Hide(); env.settingsFrame:Show() end
assert(sharingRefreshes == 2 and backupRefreshes == 2 and statRefreshes == 2,
    "opening and reopening Settings refreshes sharing, backups, and statistics")
assert(env.checkboxRefs.DataSharing.checked == true, "opening Settings also refreshes checkbox state")
print("PASS: sharing-page controls, Settings reopen, button diagnostics, skipped actions, and Debug Mode gating")

local charactersStart = assert(source:find("    -- My Characters (for Mine/Friends filter)", 1, true))
local charactersEnd = assert(source:find('    generalContainer:HookScript("OnShow", UpdateMyCharsDisplay)', charactersStart, true))
charactersEnd = assert(source:find("\n", charactersEnd, true))
local characters = { ["Zeta Paladin"] = true, ["Alpha Priest"] = true }
env.iWRSettings.MyCharacters = characters
env.generalContainer = widget("Frame")
env.generalContent = widget("Frame", env.generalContainer)
env.scrollFrames = { widget("ScrollFrame", env.generalContainer) }
env.scrollFrames[1]:SetScrollChild(env.generalContent)
env.contentWidth, env.y = 592, -110
env.StyleSettingsCheckbox = function() end
env.NUM_CHAT_WINDOWS = 2
env.GetChatWindowInfo = function() return "Guild" end
addon.Colors.Gray = "|cff808080"
local databaseRefreshes = 0
env.iWRDatabaseFrame = widget("Frame")
function addon:PopulateDatabase() databaseRefreshes = databaseRefreshes + 1 end
assert(load(rowStyle .. source:sub(charactersStart, charactersEnd), "My Characters settings", "t", env))()
local removeButtons = {}
for _, item in ipairs(widgets) do
    if item.kind == "Button" and type(item.text) == "table" and item.text:GetText() == "×" and not item.parent.contact then
        removeButtons[#removeButtons + 1] = item
    end
end
assert(#removeButtons == 2 and removeButtons[1].parent.label:GetText() == "Alpha Priest"
    and removeButtons[2].parent.label:GetText() == "Zeta Paladin", "alphabetical character rows each have a remove button")
assert(removeButtons[1].parent:GetHeight() == nameRowHeight and removeButtons[1].point[2] == removeButtons[1].parent.label,
    "both lists use the same row height and inline remove placement")
local fullHeight = env.generalContent:GetHeight()
env.scrollFrames[1]:SetVerticalScroll(env.scrollFrames[1]:GetVerticalScrollRange())
removeButtons[2]:OnEnter()
assert(tooltipText == "Remove Zeta Paladin")
removeButtons[2]:OnClick()
assert(characters["Alpha Priest"] and not characters["Zeta Paladin"] and databaseRefreshes == 1,
    "the button removes only the selected character and refreshes the open database")
assert(not removeButtons[2].parent:IsShown() and env.generalContent:GetHeight() == fullHeight - nameRowHeight
    and env.scrollFrames[1]:GetVerticalScroll() == env.scrollFrames[1]:GetVerticalScrollRange(),
    "removing a row compacts the page and clamps the scroll offset")
local savedCharacters = env.iWRRulesetStores.buckets[addon:GetSharingScope()].settings.MyCharacters
assert(savedCharacters["Alpha Priest"] and not savedCharacters["Zeta Paladin"], "the change is saved for the active ruleset")
env.iWRSettings.MyCharacters = { ["Alpha Priest"] = true }
removeButtons[1]:OnClick()
assert(env.iWRSettings.MyCharacters["Alpha Priest"] and databaseRefreshes == 1, "a stale row cannot remove a character from a different ruleset")
removeButtons[1]:OnClick()
assert(not next(env.iWRSettings.MyCharacters) and databaseRefreshes == 2 and not removeButtons[1].parent:IsShown(),
    "removing the final character replaces the rows with the empty state")
env.iWRSettings.MyCharacters["Returning Druid"] = true
env.generalContainer:Hide(); env.generalContainer:Show()
assert(removeButtons[1].parent:IsShown() and removeButtons[1].parent.label:GetText() == "Returning Druid",
    "reopening General refreshes and reuses the visible rows")
print("PASS: inline character removal, ruleset storage, database refresh, and General layout")

local editorSource = read("iWillRemember_Frames.lua")
for _, method in ipairs({ "CaptureCombatNoteDraft", "RestoreCombatNoteDraft", "HideNoteEditorForAddonMenu",
    "MenuOpen", "MenuClose", "FormatNameAndRealm", "VerifyInputNote" }) do
    local body = editorSource:match("(function iWR:" .. method .. "%b().-\nend)")
        or assert(functions:match("(function iWR:" .. method .. "%b().-\nend)"))
    assert(load("local L = iWR.L\n" .. body, method, "t", env))()
end
addon.L.DefaultNameInput, addon.L.DefaultNoteInput = "Enter name", "Enter note"
addon.L.MenuModeSimple, addon.L.MenuModeAdvanced = "Simple", "Advanced"
addon.L.NoteHeader = "Note"
addon.Colors.iWR = addon.Colors.iWR or "|cffff9716"
addon.Icons = { Database = "Test database icon" }
env.iWRPanel, env.iWRNameInput = widget("Frame"), widget("EditBox")
env.menuContent, env.noteTitle, env.ADVANCED_MENU_HEIGHT, env.L = env.iWRPanel, widget("FontString"), 335, addon.L
addon.StyleSettingsSurface, addon.StyleSettingsScroll = env.StyleSettingsSurface, env.StyleSettingsScroll
function addon.StyleSettingsSurface(frame) frame:SetBackdropBorderColor(0.32, 0.25, 0.14, 1) end
local noteEditorStart = assert(editorSource:find("local NOTE_FIELD_MIN_HEIGHT =", 1, true))
local noteEditorEnd = assert(editorSource:find("-- Relation controls", noteEditorStart, true))
local sharedInputStart = assert(editorSource:find("local focusedEditorInput", 1, true))
local sharedInputEnd = assert(editorSource:find("local playerNameTitle", sharedInputStart, true))
local nameInputStart = assert(editorSource:find("local playerIdentityRow", sharedInputEnd, true))
local nameInputEnd = assert(editorSource:find("local noteTitle", nameInputStart, true))
local titleBarStart = assert(editorSource:find("local TITLE_BUTTON_SIZE", 1, true))
local titleBarEnd = assert(editorSource:find("local menuContent", titleBarStart, true))
local titleHelpStart = assert(editorSource:find("local helpIcon", noteEditorEnd, true))
local titleHelpEnd = assert(editorSource:find("local sliderSeparator", titleHelpStart, true))
local titleDatabaseStart = assert(editorSource:find("local openDatabaseButton", titleHelpEnd, true))
local menuModeStart = assert(editorSource:find("local menuModeToggle = CreateFrame", noteEditorEnd, true))
local menuModeEnd = assert(editorSource:find("function iWR:SetSimpleMenu", menuModeStart, true))
for _, name in ipairs({ "sliderSeparator", "sliderHeader", "relationIconFrame", "sliderTrack",
    "sliderThumb", "sliderLowLabel", "sliderHighLabel", "sliderValueText", "saveNoteButton", "clearNoteButton",
    "simpleContainer", "relationCard" }) do
    env[name] = widget("Frame")
end
env.simpleContainer:SetHeight(130)
env.BuildSimpleMenu, env.UpdateSimpleHighlight = function() end, function() end
addon.StyleSettingsButton = env.StyleSettingsButton
env.UIParent, env.playerNameTitle = widget("Frame"), widget("FontString")
env.IWR_RACE_ICONS, env.IWR_RACE_FACTIONS, env.CLASS_ICON_TCOORDS = {}, {}, {}
env.GetStoredClassToken = function() end
local restrictedTarget = {}
local originalSecretCheck = env.issecretvalue
env.issecretvalue = function(value) return rawequal(value, restrictedTarget) or originalSecretCheck(value) end
env.UnitExists = function() return restrictedTarget end
env.UnitIsPlayer = function() error("the target is restricted") end
env.iWRMemory.GroupLog = {
    { name = "Matched Player", realm = "Forever", zone = "Wailing Caverns" },
    { name = "Matchbox Druid", realm = "Forever" },
}
local modeToggle, titleBar, titleText, closeButton, helpButton, databaseButton =
    assert(load(editorSource:sub(titleBarStart, titleBarEnd - 1)
    .. editorSource:sub(sharedInputStart, sharedInputEnd - 1)
    .. editorSource:sub(nameInputStart, nameInputEnd - 1)
    .. editorSource:sub(noteEditorStart, noteEditorEnd - 1)
    .. editorSource:sub(titleHelpStart, titleHelpEnd - 1)
    .. editorSource:sub(titleDatabaseStart, menuModeStart - 1)
    .. editorSource:sub(menuModeStart, menuModeEnd - 1)
    .. "\nreturn menuModeToggle, titleBar, titleText, closeButton, helpIcon, openDatabaseButton", "note editor inputs", "t", env))()
for _, button in ipairs({ closeButton, helpButton, databaseButton }) do
    assert(button.parent == titleBar and button:GetWidth() == 24 and button:GetHeight() == 24
        and button.point[1] == "RIGHT" and button.point[5] == 0,
        "title bar buttons share a fixed size and stay centered within the bar")
end
assert(closeButton.point[2] == titleBar and helpButton.point[2] == closeButton and databaseButton.point[2] == helpButton)
assert(titleText.point[1] == "RIGHT" and titleText.point[2] == databaseButton and titleText.point[4] < 0,
    "the title ends before the toolbar buttons")
local noteBox = env.iWRNoteInput
local noteScroll = noteBox:GetParent()
local noteField = noteScroll:GetParent()
local nameBox, nameField, caret, nameCaret = env.iWRNameInput
assert(modeToggle.point[1] == "BOTTOMRIGHT" and modeToggle.point[2] == nameBox.point[2]
    and modeToggle.point[3] == "TOPRIGHT" and modeToggle.point[5] == 6,
    "the Simple / Advanced toggle anchors above the player name row with a fixed gap")
for _, item in ipairs(widgets) do
    if item.allPointsTarget == nameBox then nameField = item end
    if item.kind == "Texture" and item:GetWidth() == 2 then
        if item.parent == noteBox then caret = item end
        if item.parent == nameBox then nameCaret = item end
    end
end
assert(caret and not caret:IsShown() and noteField.borderColor[1] == 0.32, "the note field is inactive at rest")
assert(nameCaret and not nameCaret:IsShown() and nameField.borderColor[1] == noteField.borderColor[1],
    "both editor fields share the inactive style")
local originalTime, originalTicker = env.GetTime, env.C_Timer.NewTicker
local caretTime, caretTimer = 0, nil
env.GetTime = function() return caretTime end
env.C_Timer.NewTicker = function(interval, callback)
    caretTimer = { interval = interval, callback = callback, Cancel = function(self) self.cancelled = true end }
    return caretTimer
end
nameBox:SetFocus()
assert(nameBox:GetText() == "" and nameCaret:IsShown() and nameField.borderColor[1] == 1,
    "the name placeholder clears and the name field uses the same focused appearance")
nameBox.text = "Matched"
nameBox:OnTextChanged(true)
assert(nameBox.iWRAutocomplete:IsShown() and nameBox.iWRAutocomplete:GetParent() == env.menuContent
    and nameBox.template == "InputBoxTemplate", "the real Group Log provider shows suggestions on the original input surface")
nameBox:OnEnterPressed()
assert(nameBox:GetText() == "Matched Player" and not nameCaret:IsShown() and caretTimer.cancelled,
    "accepting an autocomplete entry retains the name and clears focus feedback")
nameBox:SetFocus()
nameBox:SetText("Matchbox")
local suggestion
for _, item in ipairs(widgets) do
    if item.parent == nameBox.iWRAutocomplete and item.entry and item.entry.value == "Matchbox Druid" then
        suggestion = item
        break
    end
end
assert(suggestion and suggestion:IsShown())
local function ClickPhase(phase)
    if suggestion:IsShown() and suggestion:GetParent():IsShown()
        and (suggestion.registeredClick or "LeftButtonUp") == "LeftButton" .. phase then
        suggestion:OnClick("LeftButton", phase == "Down")
    end
end
local originalAfter, focusLossCallbacks = env.C_Timer.After, {}
env.C_Timer.After = function(_, callback) focusLossCallbacks[#focusLossCallbacks + 1] = callback end
nameBox:ClearFocus()
ClickPhase("Down")
for _, callback in ipairs(focusLossCallbacks) do callback() end
ClickPhase("Up")
env.C_Timer.After = originalAfter
assert(nameBox:GetText() == "Matchbox Druid" and not nameBox.iWRAutocomplete:IsShown() and not nameCaret:IsShown(),
    "pressing a suggestion fills the name even if the field loses focus before the mouse is released")
local originalUnitName, originalGroupCount = env.UnitName, env.GetNumSubgroupMembers
env.GetNumSubgroupMembers = function() return 2 end
env.UnitName = function(unit)
    if unit == "party1" then return "Current", "Paladin" end
    if unit == "party2" then return restrictedTarget end
    return originalUnitName(unit)
end
env.iWRMemory.GroupLog = {}
nameBox:SetFocus()
nameBox.text = "Current"
nameBox:OnTextChanged(true)
assert(nameBox.iWRAutocomplete:IsShown(), "a current party member is suggested before they are recorded in the Group Log")
nameBox.text = "No matching player"
nameBox:OnTextChanged(true)
assert(not nameBox.iWRAutocomplete:IsShown(), "typing a query with no matches closes the dropdown")
nameBox.text = "Current P"
nameBox:OnTextChanged(true)
nameBox:OnEnterPressed()
assert(nameBox:GetText() == "Current Paladin" and not nameBox.iWRAutocomplete:IsShown(),
    "selecting a current party member fills the full name and closes the dropdown")
env.UnitName, env.GetNumSubgroupMembers = originalUnitName, originalGroupCount
assert(noteBox.multiline and noteBox.maxBytes == 1024, "the real editor uses the shared note limit")
assert(noteBox.mouseEnabled and noteBox.blinkSpeed == 0.6 and noteBox.altArrowKeyMode == false,
    "the editor enables the native blinking caret and allows arrow-key navigation")
assert(noteField:GetHeight() == 26 and env.iWRPanel:GetHeight() == 335 and not noteScroll.ScrollBar:IsShown(),
    "the empty editor starts at one line without a scrollbar")
noteBox:SetText(string.rep("a", 29))
assert(noteField:GetHeight() == 40 and env.iWRPanel:GetHeight() == 349, "a wrapped line grows the field and the panel")
env.iWRSettings.SimpleMenu = true
addon.UpdateMenuMode()
assert(noteField:GetHeight() == 40 and env.iWRPanel:GetHeight() == 366, "simple mode keeps the extra note height")
env.iWRSettings.SimpleMenu = false
addon.UpdateMenuMode()
assert(env.iWRPanel:GetHeight() == 349, "advanced mode restores its base height without shrinking the note")
noteBox:SetText("First line\nSecond line\nThird line")
assert(noteField:GetHeight() == 54, "manual line breaks expand the field too")
local draftText = string.rep("Unfinished note.\n", 36)
noteBox:SetText(draftText)
assert(noteField:GetHeight() == 90 and noteScroll.ScrollBar:IsShown(), "long notes scroll at the height limit")
noteBox:OnCursorChanged(0, 0, 1, 14)
noteBox.cursorPosition = 40
noteBox:OnCursorChanged(0, -180, 1, 14)
assert(noteScroll:GetVerticalScroll() == 0, "an unfocused field keeps the top of a prefilled note visible")
noteBox:SetFocus()
assert(noteField.borderColor[1] == 1 and caret:IsShown(), "focus lights the border and shows the caret")
caretTime = caretTimer.interval
caretTimer.callback()
assert(not caret:IsShown() and noteField.borderColor[1] == 1, "the caret blinks while the border stays lit")
noteBox:OnCursorChanged(20, -180, 1, 14)
assert(caret:IsShown() and caret.point[4] == 27 and caret.point[5] == -184, "the caret follows the insertion point")
assert(noteScroll:GetVerticalScroll() > 0, "typing below the viewport scrolls the cursor into view")
noteBox.text = ""
noteBox:OnTextChanged(true)
assert(noteField:GetHeight() == 26 and env.iWRPanel:GetHeight() == 335 and noteScroll:GetVerticalScroll() == 0,
    "deleting the note collapses the field and clears the previous scroll offset")
noteBox.text = draftText
noteBox:OnCursorChanged(0, -180, 1, 14)
noteBox:OnTextChanged(true)
assert(noteScroll:GetVerticalScroll() > 0, "resizing after a paste brings the caret back into view")
noteBox:OnHide()
assert(not noteBox:HasFocus() and not caret:IsShown() and caretTimer.cancelled and noteField.borderColor[1] == 0.32,
    "hiding the editor clears focus, restores the border, and stops the blink")
env.GetTime, env.C_Timer.NewTicker = originalTime, originalTicker
noteBox:SetText(draftText)
print("PASS: the note editor grows with wrapped lines and line breaks, resizes both modes, and scrolls long drafts.")
env.currentInputIdentity = { class = "PALADIN", race = "HUMAN", faction = "Alliance" }
env.currentSliderValue, env.isPersonalNote = -10, true
env.UnitExists = function() return false end
function addon:SetSliderValue(value) env.currentSliderValue = value end
function addon:SetPersonalCheckbox(value) env.isPersonalNote = value end
env.iWRNameInput:SetText("Draft Player")
addon:HideNoteEditorForAddonMenu()
assert(not env.iWRPanel:IsShown() and addon.AddonMenuNoteDraft.note == draftText)
addon:MenuOpen("Another Player")
assert(env.iWRNameInput:GetText() == "Another Player" and addon.AddonMenuNoteDraft.name == "Draft Player",
    "opening a different player leaves the suspended draft available")
addon:MenuClose()
addon:MenuOpen()
assert(env.iWRPanel:IsShown() and not addon.AddonMenuNoteDraft and env.iWRNameInput:GetText() == "Draft Player"
    and env.iWRNoteInput:GetText() == draftText and env.currentSliderValue == -10 and env.isPersonalNote,
    "reopening the editor restores the draft once with its rating and personal setting")
assert(addon.PendingNoteIdentity.class == "PALADIN" and addon.PendingNoteIdentity.race == "HUMAN"
    and addon.PendingNoteIdentity.faction == "Alliance", "the restored draft keeps the known player details")
print("PASS: switching addon menus preserves a draft while opening a different player and restores its fields.")
addon:HideNoteEditorForAddonMenu()
addon:MenuOpen("Draft Player", nil, nil, "Wailing Caverns")
assert(noteBox:GetText() == draftText, "a dungeon prefill keeps an existing draft")
addon:MenuOpen("Dungeon Player", nil, nil, "Wailing Caverns")
assert(noteBox:GetText() == "Wailing Caverns" and env.currentSliderValue == 0,
    "the normal editor prefills a dungeon as editable note text without saving a rating")
env.iWRDatabase["Dungeon Player-Forever"] = { "Already written", -1 }
addon:MenuOpen("Dungeon Player", nil, nil, "Wailing Caverns")
assert(noteBox:GetText() == "Already written" and env.currentSliderValue == -1, "an existing note takes priority over the dungeon prefill")
addon:MenuOpen("Other Player")
assert(noteBox:GetText() == addon.L.DefaultNoteInput, "a later ordinary editor open does not carry the dungeon forward")
print("PASS: Group Log note prefills preserve drafts and previously saved notes.")
