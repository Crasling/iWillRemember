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
    function methods:SetText(text, userInput)
        self.text = text
        if self.OnTextChanged then self:OnTextChanged(userInput) end
        if self.multiline then self:UpdateEditBoxSize() end
    end
    function methods:GetText() return self.text end
    function methods:GetUnboundedStringWidth() return #self.text * 7 end
    function methods:SetSize(width, height) self.width, self.height = width, height end
    function methods:SetWidth(width) self.width = width end
    function methods:SetHeight(height)
        if self.multiline then
            self.manualHeightWrites = (self.manualHeightWrites or 0) + 1
            return
        end
        self.height = height
    end
    function methods:SetPoint(...) self.point = { ... } end
    function methods:SetAllPoints(target) self.allPointsTarget = target end
    function methods:CreateLine() return widget("Line", self) end
    function methods:SetClipsChildren(value) self.clipsChildren = value end
    function methods:SetHitRectInsets(...) self.hitRectInsets = { ... } end
    function methods:ClearAllPoints() self.point = nil end
    function methods:GetRegions() end
    function methods:SetBackdropBorderColor(...) self.borderColor = { ... } end
    function methods:GetWidth() return self.width end
    function methods:GetHeight()
        if self.multiline then return self.nativeHeight or 22 end
        return self.height or 86
    end
    function methods:SetMultiLine(value) self.multiline = value end
    function methods:IsMultiLine() return self.multiline == true end
    function methods:SetMaxBytes(value) self.maxBytes = value end
    function methods:SetBlinkSpeed(value) self.blinkSpeed = value end
    function methods:SetAltArrowKeyMode(value) self.altArrowKeyMode = value end
    function methods:EnableMouse(value) self.mouseEnabled = value end
    function methods:EnableMouseWheel(value) self.wheelEnabled = value end
    function methods:RegisterForClicks(click) self.registeredClick = click end
    function methods:RegisterForDrag() end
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
    function methods:UpdateEditBoxSize()
        local _, fontSize = self:GetFont()
        local _, _, top, bottom = self:GetTextInsets()
        local height = self:GetNumLines() * fontSize + top + bottom
        if height == self.nativeHeight then return end
        self.nativeHeight = height
        if self.OnSizeChanged then self:OnSizeChanged(self:GetWidth(), height) end
    end
    function methods:SetScrollChild(child) self.scrollChild = child end
    function methods:UpdateScrollChildRect()
        if self.OnScrollRangeChanged then self:OnScrollRangeChanged(0, self:GetVerticalScrollRange()) end
    end
    function methods:GetVerticalScrollRange() return math.max(0, self.scrollChild:GetHeight() - self:GetHeight()) end
    function methods:SetVerticalScroll(value)
        if self:GetVerticalScroll() == value then return end
        self.scroll = value
        if self.OnVerticalScroll then self:OnVerticalScroll(value) end
    end
    function methods:GetVerticalScroll() return self.scroll or 0 end
    function methods:SetMinMaxValues(min, max)
        self.minValue, self.maxValue = min, max
        self:SetValue(self.value or min)
    end
    function methods:SetValue(value)
        value = math.max(self.minValue, math.min(self.maxValue, value))
        if self.value == value then return end
        self.value = value
        if self.OnValueChanged then self:OnValueChanged(value) end
    end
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
    function methods:GetChecked() return self.checked end
    function methods:Disable() self.disabled = true end
    function methods:SetEnabled(value) self.disabled = not value end
    function methods:Raise() end
    function methods:IsShown() return self.shown end
    function methods:HasFocus() return self.focused end
    function methods:SetFocus() self.focused = true; if self.OnEditFocusGained then self:OnEditFocusGained() end end
    function methods:ClearFocus() self.focused = false; if self.OnEditFocusLost then self:OnEditFocusLost() end end
    function methods:CreateFontString() return widget("FontString", self) end
    function methods:CreateTexture() return widget("Texture", self) end
    function methods:GetStringHeight() return 14 end
    function methods:GetFontString()
        if not self.fontString then self.fontString = self:CreateFontString() end
        return self.fontString
    end
    function methods:SetTexture(texture) self.texture = texture end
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
env.contentWidth = 592
env.scrollFrames = { nil, widget("ScrollFrame") }
env.scrollFrames[2]:SetScrollChild(env.syncContent)
local functions = read("iWillRemember_iWRFunctions.lua")
addon.Theme = assert(load("return " .. assert(functions:match("iWR%.Theme%s*=%s*iWR%.Theme or (%b{})"))))()
local rule = assert(functions:match("(function iWR:AddPanelRule%b().-\nend)"))
assert(load(rule, "list divider", "t", env))()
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
assert(remove and remove.text:GetText() == "×" and remove.point[1] == "RIGHT" and remove.point[2] == remove.parent,
    "each whitelist row anchors its X in the same right-hand column")
assert(remove.parent.status:GetText() ~= "" and remove.parent.statusDot and remove.parent.status.point[1] == "RIGHT",
    "the whitelist keeps an aligned status label and indicator")
local contactScroll = remove.parent.parent.parent
assert(not contactScroll.wheelEnabled and not contactScroll.ScrollBar:IsShown(),
    "a short contact list leaves scrolling to the settings page")
local sharingContacts = env.iWRSettings.SyncList
local longList = {}
for index = 1, 9 do longList[index] = { name = "Contact " .. string.char(64 + index), type = "wow" } end
env.iWRSettings.SyncList = longList
addon:RefreshSharingPanel()
assert(contactScroll.wheelEnabled and contactScroll.ScrollBar:IsShown() and contactScroll:GetVerticalScrollRange() > 0,
    "a long contact list scrolls within its card")
contactScroll:SetVerticalScroll(contactScroll:GetVerticalScrollRange())
env.iWRSettings.SyncList = sharingContacts
addon:RefreshSharingPanel()
assert(contactScroll:GetVerticalScroll() == 0 and not contactScroll.ScrollBar:IsShown(),
    "shrinking the list restores its compact size and resets its scroll offset")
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
refresh:OnClick()
assert(addon:GetSharingPeerStatus("Suggested Paladin") == "Unknown" and #state.sent == 0 and #state.who == 0,
    "refresh leaves an unknown Forever contact alone")
share:OnClick(); fixture.advance(1)
assert(#state.sent == 1 and state.sent[1].message:find("\tHELLO\t", 1, true) and #state.who == 0,
    "Sync Now can handshake immediately after refresh without Who or sending notes")

-- Use the actual DebugMsg gate to check both clicked buttons, including
-- no-op paths, while proving Debug Mode off stays silent.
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
assert(logged("whitelisted player(s), ruleset Normal (PvE)") and logged("availability was checked recently"),
    "debug output explains the contact count, ruleset, and a recent check")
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

for _, label in ipairs({ "SharedRemovalsTitle", "SharedRemovalsHelp", "SharedRemovalsSelectAll",
    "SharedRemovalsClearSelection", "SharedRemovalsKeep", "SharedRemovalsRemove" }) do
    addon.L[label] = env.L[label]
end
addon.L.SharedRemovalsSelection = "%d of %d selected"
addon.L.SharedRemovalsFrom = "Removed by %s"
addon.StyleSettingsButton, addon.StyleSettingsSurface, addon.StyleSettingsScroll =
    env.StyleSettingsButton, env.StyleSettingsSurface, env.StyleSettingsScroll
function addon:CreateiWRStyleFrame(parent, width, height)
    local frame = widget("Frame", parent)
    frame:SetSize(width, height)
    return frame
end
for _, method in ipairs({ "GetPlainNoteText", "GetNotePreview", "CreatePanelCloseButton", "AddPanelRule", "CreatePanelTitleBar" }) do
    local body = assert(functions:match("(function iWR:" .. method .. "%b().-\nend)"))
    assert(load(body, method, "t", env))()
end
assert(loadfile("iWillRemember_SharedRemovals.lua", "t", env))()
assert(addon:AddSharingContact("Review Contact"))
local function queueRemoval(name)
    local id = name .. "-Forever"
    local entry = { "Review note", -1, 999999, name }
    env.iWRDatabase[id] = entry
    addon.Queues.RemoveRequests[id] = {
        entry = entry, scope = addon:GetSharingScope(),
        senders = { [addon:GetSharingPlayerKey("Review Contact")] = "Review Contact" },
    }
    return id, entry
end
local firstID, firstEntry = queueRemoval("Alpha Reviewed")
local secondID, secondEntry = queueRemoval("Beta Reviewed")
addon:RefreshSharingPanel()
local launchReview
for _, item in ipairs(widgets) do
    if item.parent == env.syncContent and item.text == env.L.SharedRemovalsTitle then launchReview = item end
end
assert(launchReview and not launchReview.disabled, "the Sync page offers to reopen pending removals")
launchReview:OnClick()
local reviewFrame = assert(addon.SharedRemovalReview)
local reviewButtons = {}
local reviewClose
for _, item in ipairs(widgets) do
    if item.kind == "Button" and item.parent == reviewFrame then reviewButtons[item.text] = item end
    if item.kind == "Button" and item.parent and item.parent.parent == reviewFrame and item.parent.CloseButton == item then
        reviewClose = item
    end
end
local selectAll = reviewButtons[addon.L.SharedRemovalsSelectAll]
local clearSelection = reviewButtons[addon.L.SharedRemovalsClearSelection]
local keepPersonal = reviewButtons[addon.L.KeepAsPersonal]
local removeSelected = reviewButtons[addon.L.SharedRemovalsRemove]
assert(reviewFrame:IsShown() and keepPersonal.disabled and removeSelected.disabled,
    "nothing can be applied before the user selects rows")
selectAll:OnClick()
assert(not keepPersonal.disabled and not removeSelected.disabled, "Select all activates the batch choices")
clearSelection:OnClick()
assert(keepPersonal.disabled and removeSelected.disabled, "clearing selection disables the choices again")
selectAll:OnClick()
local lateID, lateEntry = queueRemoval("Gamma Reviewed")
addon:ProcessRemoveRequestQueue(true)
keepPersonal:OnClick()
assert(firstEntry[9] and secondEntry[9] and not lateEntry[9] and not addon.Queues.RemoveRequests[firstID]
    and not addon.Queues.RemoveRequests[secondID] and addon.Queues.RemoveRequests[lateID],
    "a batch applies to the selected rows without including a request that arrived later")
assert(reviewClose, "the review header has a close button"):OnClick()
assert(not reviewFrame:IsShown() and addon.Queues.RemoveRequests[lateID],
    "closing the review leaves unanswered requests pending")
launchReview:OnClick()
assert(reviewFrame:IsShown(), "the Sync button reopens the same review")
local lastCheck
for _, item in ipairs(widgets) do
    if item.kind == "CheckButton" and item.parent and item.parent.item and item.parent.item.id == lateID then
        lastCheck = item
    end
end
assert(lastCheck and not lastCheck:GetChecked(), "rows reopen without a previous selection")
lastCheck:SetChecked(true)
lastCheck:OnClick()
removeSelected:OnClick()
assert(not reviewFrame:IsShown() and not env.iWRDatabase[lateID] and launchReview.disabled,
    "an individually selected note can be removed and the empty review closes")
print("PASS: shared removal list, Select all, late arrivals, individual selection, and reopening from Sync")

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
assert(removeButtons[1].parent:GetHeight() == nameRowHeight and removeButtons[1].point[1] == "RIGHT"
    and removeButtons[1].point[2] == removeButtons[1].parent,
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
addon.L.PlayerNameHeader, addon.L.NoteHeader, addon.L.ClearButton = "Player Name", "Note", "Clear"
addon.Colors.iWR = addon.Colors.iWR or "|cffff9716"
addon.Icons = { Database = "Test database icon", iWRIcon = "Test addon logo" }
env.iWRPanel, env.iWRNameInput = widget("Frame"), widget("EditBox")
env.EDITOR_FIELD_WIDTH, env.EDITOR_INSET, env.ADVANCED_MENU_HEIGHT, env.L = 334, 18, 335, addon.L
env.iWRPanel:SetHeight(env.ADVANCED_MENU_HEIGHT)
addon.StyleSettingsSurface, addon.StyleSettingsScroll = env.StyleSettingsSurface, env.StyleSettingsScroll
function addon.StyleSettingsSurface(frame) frame:SetBackdropBorderColor(0.32, 0.25, 0.14, 1) end
local noteEditorStart = assert(editorSource:find("local noteTitle = ", 1, true))
local noteEditorEnd = assert(editorSource:find("-- Relation controls", noteEditorStart, true))
local sharedInputStart = assert(editorSource:find("local focusedEditorInput", 1, true))
local titleBarStart = assert(editorSource:find("local TITLE_BUTTON_SIZE", 1, true))
local titleHelpStart = assert(editorSource:find("local helpIcon", noteEditorEnd, true))
local titleHelpEnd = assert(editorSource:find("local sliderSeparator", titleHelpStart, true))
local menuModeStart = assert(editorSource:find("local menuModeToggle = CreateFrame", noteEditorEnd, true))
local menuModeEnd = assert(editorSource:find('iWRPanel:HookScript("OnShow"', menuModeStart, true))
for _, name in ipairs({ "sliderSeparator", "sliderHeader", "relationIconFrame", "sliderTrack",
    "sliderThumb", "sliderLowLabel", "sliderHighLabel", "sliderValueText" }) do
    env[name] = widget("Frame")
end
addon.StyleSettingsButton = env.StyleSettingsButton
function addon:SetButtonActive(button, active) button.iWRActive = active end
function addon:GetIcon(value) return "Test rating icon " .. value end
function addon:GetTypeName(value) return "Rating " .. value end
env.UIParent = widget("Frame")
env.IWR_RACE_ICONS, env.IWR_RACE_FACTIONS, env.CLASS_ICON_TCOORDS = {}, { TAUREN = "Horde" }, {}
env.GetStoredClassToken = function() end
local restrictedTarget = {}
local originalSecretCheck = env.issecretvalue
env.issecretvalue = function(value) return rawequal(value, restrictedTarget) or originalSecretCheck(value) end
env.UnitExists = function() return restrictedTarget end
env.UnitIsPlayer = function() error("the target is restricted") end
env.iWRMemory.GroupLog = {
    { name = "Matched Player", realm = "Forever", zone = "Wailing Caverns", class = "MAGE", race = "Gnome", faction = "Alliance" },
    { name = "Matchbox Druid", realm = "Forever", class = "DRUID", race = "Tauren" },
}
local saveButtonStart = assert(editorSource:find("local saveNoteButton = CreateFrame", noteEditorEnd, true))
local modeToggle, titleBar, titleText, closeButton, helpButton, databaseButton, noteSaveButton,
    noteClearButton, simpleContainer, simpleButtons, relationCard =
    assert(load(editorSource:sub(titleBarStart, titleHelpEnd - 1)
    .. editorSource:sub(saveButtonStart, menuModeEnd - 1)
    .. "\nreturn menuModeToggle, titleBar, titleText, closeButton, helpIcon, openDatabaseButton, saveNoteButton,"
    .. " clearNoteButton, simpleContainer, simpleButtons, relationCard", "note editor inputs", "t", env))()
for _, button in ipairs({ closeButton, helpButton, databaseButton }) do
    assert(button.parent == titleBar and button:GetWidth() == 24 and button:GetHeight() == 24
        and button.point[1] == "RIGHT" and button.point[5] == 0,
        "title bar buttons share a fixed size and stay centered within the bar")
end
assert(closeButton.point[2] == titleBar and helpButton.point[2] == closeButton and databaseButton.point[2] == helpButton)
assert(titleText.point[1] == "RIGHT" and titleText.point[2] == databaseButton and titleText.point[4] < 0,
    "the title ends before the toolbar buttons")
assert(noteSaveButton.point[1] == "TOPRIGHT" and noteClearButton.point[1] == "TOPLEFT"
    and noteSaveButton.point[2] == relationCard and noteClearButton.point[2] == relationCard
    and noteSaveButton:GetWidth() + noteClearButton:GetWidth() + 8 == env.EDITOR_FIELD_WIDTH,
    "advanced actions align to the rating card with an eight-pixel gap")
local noteBox = env.iWRNoteInput
local noteViewport = noteBox:GetParent()
local noteField = noteViewport:GetParent()
local scrollbar = noteViewport.ScrollBar
local function noteOffset() return noteBox.point[5] end
local nameBox, nameField, caret, nameCaret = env.iWRNameInput
assert(modeToggle.point[1] == "BOTTOMRIGHT" and modeToggle.point[2] == nameBox.point[2]
    and modeToggle.point[3] == "TOPRIGHT" and modeToggle.point[5] == 6,
    "the Simple / Advanced toggle anchors above the player name row with a fixed gap")
assert(noteField:GetWidth() == nameBox:GetWidth() and noteBox:GetWidth() == noteField:GetWidth() - 22,
    "the name and note fields align and keep room for the scrollbar")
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
nameBox:OnCursorChanged(0, -6, 2, 14)
assert(nameCaret.point[1] == "LEFT" and nameCaret.point[3] == "LEFT" and nameCaret.point[5] == 0,
    "the name caret is vertically centered even when the cursor event sits below the top inset")
nameBox.cursorPosition = 3
nameBox:OnCursorChanged(20, -6, 2, 14)
assert(nameCaret.point[4] == 29 and nameCaret.point[5] == 0 and nameCaret:GetHeight() == 14,
    "typing moves the centered caret horizontally and keeps its line height")
nameBox.text = "Matched"
nameBox:OnTextChanged(true)
assert(nameBox.iWRAutocomplete:IsShown() and nameBox.iWRAutocomplete:GetParent() == nameBox:GetParent()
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
local savedEditorIdentity
function addon:AddNewNote(_, _, _, _, identity) savedEditorIdentity = identity end
env.currentSliderValue = 6
noteSaveButton:OnClick()
assert(savedEditorIdentity.key == "Matchbox Druid-Forever" and savedEditorIdentity.race == "Tauren"
    and savedEditorIdentity.faction == "Horde", "saving keeps the selected name's race and inferred faction")
nameBox:SetText("Matched Player")
noteSaveButton:OnClick()
assert(savedEditorIdentity.key == "Matched Player-Forever" and savedEditorIdentity.race == "Gnome"
    and savedEditorIdentity.faction == "Alliance", "a typed name saves the editor's visible Group Log identity")
local originalUnitName, originalGroupCount = env.UnitName, env.GetNumSubgroupMembers
env.GetNumSubgroupMembers = function() return 2 end
env.UnitName = function(unit)
    if unit == "party1" then return "Current", "Paladin" end
    if unit == "party2" then return restrictedTarget end
    return originalUnitName(unit)
end
env.UnitClass = function() return "Paladin", "PALADIN" end
env.UnitRace = function() return "Human", "Human" end
env.UnitFactionGroup = function() return "Alliance" end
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
noteSaveButton:OnClick()
assert(savedEditorIdentity.key == "Current Paladin-Forever" and savedEditorIdentity.race == "Human"
    and savedEditorIdentity.faction == "Alliance", "party selection carries identity even with Group Log empty")
env.UnitName, env.GetNumSubgroupMembers = originalUnitName, originalGroupCount
assert(noteBox.multiline and noteBox.maxBytes == 1024, "the real editor uses the shared note limit")
assert(noteBox.mouseEnabled and noteBox.blinkSpeed == 0.6 and noteBox.altArrowKeyMode == false,
    "the editor enables the native blinking caret and allows arrow-key navigation")
assert(noteField:GetHeight() == 26 and env.iWRPanel:GetHeight() == 335 and not scrollbar:IsShown(),
    "the empty editor starts at one line without a scrollbar")
noteBox:SetText(string.rep("a", 29))
assert(noteField:GetHeight() == 40 and env.iWRPanel:GetHeight() == 349, "a wrapped line grows the field and the panel")
local draftName, editorText = nameBox:GetText(), noteBox:GetText()
modeToggle.buttons[1]:OnClick()
assert(env.iWRSettings.SimpleMenu and modeToggle.buttons[1].iWRActive and not modeToggle.buttons[2].iWRActive
    and noteField:GetHeight() == 40 and env.iWRPanel:GetHeight() == 311,
    "the Simple segment selects quick ratings and keeps the extra note height")
assert(simpleContainer:IsShown() and #simpleButtons == 5 and not noteSaveButton:IsShown(),
    "Simple shows five quick actions in place of the Advanced footer")
for index, button in ipairs(simpleButtons) do
    local left = button.point[4] + simpleContainer:GetWidth() / 2 - button:GetWidth() / 2
    assert(left >= 0 and left + button:GetWidth() <= simpleContainer:GetWidth()
        and button.label.parent == button and button.label:GetWidth() < button:GetWidth(),
        "rating tile " .. index .. " and its caption fit inside the aligned row")
end
modeToggle.buttons[2]:OnClick()
assert(not env.iWRSettings.SimpleMenu and modeToggle.buttons[2].iWRActive
    and noteSaveButton:IsShown() and not simpleContainer:IsShown(),
    "the Advanced segment restores the footer actions")
assert(env.iWRPanel:GetHeight() == 349, "advanced mode restores its base height without shrinking the note")
assert(nameBox:GetText() == draftName and noteBox:GetText() == editorText, "switching modes preserves both draft fields")
noteBox:SetText("First line\nSecond line\nThird line")
assert(noteField:GetHeight() == 54, "manual line breaks expand the field too")
local draftText = string.rep("Unfinished note.\n", 36)
noteBox:SetText(draftText)
assert(noteField:GetHeight() == 90 and scrollbar:IsShown(), "long notes scroll at the height limit")
assert(not noteBox.manualHeightWrites and noteViewport.kind == "Frame" and noteViewport.clipsChildren
    and noteBox.point[2] == noteViewport, "the native edit box moves inside a clipped viewport")
noteBox:OnCursorChanged(0, 0, 1, 14)
noteBox.cursorPosition = 40
noteBox:OnCursorChanged(0, -180, 1, 14)
assert(noteOffset() == 0, "an unfocused field keeps the top of a prefilled note visible")
local range = noteBox:GetHeight() - (noteField:GetHeight() - 4)
assert(scrollbar.mouseEnabled and noteBox.wheelEnabled and scrollbar.maxValue == range,
    "the note field accepts wheel input and the thumb can move over the whole note")
noteBox:OnMouseWheel(-1)
assert(noteOffset() == 30 and scrollbar.value == 30, "the mouse wheel moves the note and thumb together")
assert(noteBox.hitRectInsets[3] == 30 and noteBox.hitRectInsets[4] == range - 30,
    "off-screen text cannot pick up clicks outside the note field")
scrollbar:SetValue(range)
assert(noteOffset() == range, "dragging the thumb can reach the last line")
scrollbar:OnMouseWheel(1)
assert(noteOffset() == range - 30, "the wheel works over the scrollbar too")
noteBox:SetFocus()
assert(noteField.borderColor[1] == 1 and caret:IsShown(), "focus lights the border and shows the caret")
caretTime = caretTimer.interval
caretTimer.callback()
assert(not caret:IsShown() and noteField.borderColor[1] == 1, "the caret blinks while the border stays lit")
noteBox:OnMouseDown("LeftButton")
noteBox:OnCursorChanged(20, -180, 1, 14)
assert(caret:IsShown() and caret.point[4] == 27 and caret.point[5] == -184, "the caret follows the insertion point")
assert(noteOffset() > 0, "typing below the viewport scrolls the cursor into view")
assert(scrollbar.value == noteOffset(), "following the caret also moves the scrollbar")
scrollbar:SetValue(range)
noteBox.cursorPosition = 41
noteBox:OnCursorChanged(20, -180, 1, 14)
assert(noteOffset() == range, "a caret update cannot undo a scrollbar drag")
noteBox:OnMouseWheel(1)
noteBox.cursorPosition = 42
noteBox:OnCursorChanged(20, -180, 1, 14)
assert(noteOffset() == range - 30, "the wheel can scroll up with the field focused")
noteBox:OnMouseWheel(-1)
noteBox.cursorPosition = 43
noteBox:OnCursorChanged(20, -180, 1, 14)
noteBox:OnTextChanged(false)
noteBox:OnTextChanged(true)
noteBox:OnSizeChanged(noteBox:GetWidth(), noteBox:GetHeight())
assert(noteOffset() == range and scrollbar.value == range and noteBox:HasFocus(),
    "scrolling down holds position through caret, text, and layout callbacks without clearing focus")
local refreshAfterNavigation
env.C_Timer.After = function(_, callback) refreshAfterNavigation = callback end
noteBox:OnKeyDown("UP")
env.C_Timer.After = originalAfter
noteBox:OnCursorChanged(21, -180, 1, 14)
refreshAfterNavigation()
assert(noteOffset() < range - 30, "pressing an arrow key resumes following the caret")
noteBox:SetText("", true)
assert(noteField:GetHeight() == 26 and env.iWRPanel:GetHeight() == 335 and noteOffset() == 0,
    "deleting the note collapses the field and clears the previous scroll offset")
assert(not scrollbar:IsShown() and scrollbar.maxValue == 0, "shortening the note clears its scrollbar range")
noteBox.cursorPosition = 44
noteBox:OnCursorChanged(0, -180, 1, 14)
noteBox:SetText(draftText, true)
assert(noteOffset() > 0, "resizing after a paste brings the caret back into view")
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

local main = read("iWillRemember_Main.lua")
local mapsStart = assert(main:find("iWR.PositiveKeyMap =", 1, true))
local mapsEnd = assert(main:find("\nend", assert(main:find("function iWR.GetLevelKeys", mapsStart, true)), true)) + 3
assert(load(main:sub(mapsStart, mapsEnd), "rating keys", "t", env))()
addon.Types = assert(load("return " .. assert(main:match("iWR%.Types%s*=%s*(%b{})"))))()
setmetatable(env.L, { __index = function(_, key) return key end })
addon.Colors.iWR, addon.Icons, addon.IconPickerList = "|cffff9716", {}, { "FirstIcon", "SecondIcon" }
addon.SettingsDefault.GoodLevels, addon.SettingsDefault.BadLevels = 3, 2
env.iWRSettings.GoodLevels, env.iWRSettings.BadLevels = 3, 2
function addon:GetTypeName(key) return self.Types[key] end
function addon:GetIcon(key) return env.iWRSettings.CustomIcons and env.iWRSettings.CustomIcons[key] or "DefaultIcon" end
function addon:GetLevelColor() return 1, 1, 1 end
env.customizeContent, env.scrollChildren[4] = widget("Frame"), widget("Frame")
env.CreateSectionHeader = function(parent, _, y) return widget("Frame", parent), y - 34 end
env.CreateSettingsDropdown = function(parent, _, _, getValue, setValue)
    local dropdown = widget("Button", parent)
    function dropdown:Refresh() self:SetText(tostring(getValue())) end
    dropdown.select = setValue
    return dropdown
end
env.CreateAppearanceReset = function(parent, _, callback)
    local button = widget("Button", parent)
    button:SetScript("OnClick", callback)
    return button
end
local editBoxSource = assert(source:match("(local function CreateSettingsEditBox%b().-\nend)"))
env.CreateSettingsEditBox = assert(load(editBoxSource .. "\nreturn CreateSettingsEditBox", "rating labels", "t", env))()
local pickerStart = assert(source:find("local iconPickerFrame = nil", 1, true))
local pickerEnd = assert(source:find("\nend", assert(source:find("local function ShowIconPicker", pickerStart, true)), true)) + 3
env.ShowIconPicker = assert(load(source:sub(pickerStart, pickerEnd) .. "\nreturn ShowIconPicker", "icon picker", "t", env))()
local customizeStart = assert(source:find("    local customizeWidgets = {}", 1, true))
local customizeEnd = assert(source:find("    -- Build on first load", customizeStart, true))
local build, appearanceRows, labelRows, customizeWidgets = assert(load(source:sub(customizeStart, customizeEnd - 1)
    .. "\nreturn BuildCustomizeContent, appearanceRows, labelRows, customizeWidgets", "customization reuse", "t", env))()
build()
customizeWidgets.levelRow.goodDropdown.select(10)
customizeWidgets.levelRow.badDropdown.select(10)
local fullCount = #widgets
for _ = 1, 15 do
    customizeWidgets.levelRow.goodDropdown.select(3)
    customizeWidgets.levelRow.badDropdown.select(2)
    assert(not appearanceRows[9].frame.shown and not labelRows[-9].edit.shown)
    customizeWidgets.levelRow.goodDropdown.select(10)
    customizeWidgets.levelRow.badDropdown.select(10)
    assert(appearanceRows[9].frame.shown and labelRows[-9].edit.shown)
end
assert(#widgets == fullCount, "changing rating counts reuses existing controls")
local firstPreview, secondPreview = appearanceRows[10].preview, appearanceRows[-10].preview
local beforePicker = #widgets
env.ShowIconPicker(10, firstPreview)
local pickerCount = #widgets
local picker, iconChoice
for index = beforePicker + 1, #widgets do
    local item = widgets[index]
    if item.manualBox then picker = item end
    if item.kind == "Button" and item.parent == picker and item.OnClick then iconChoice = iconChoice or item end
end
assert(picker and iconChoice)
iconChoice:OnClick()
picker:OnHide()
assert(env.iWRSettings.CustomIcons[10] == "FirstIcon" and firstPreview.texture == "FirstIcon")
env.ShowIconPicker(-10, secondPreview)
iconChoice:OnClick()
picker:OnHide()
assert(env.iWRSettings.CustomIcons[-10] == "FirstIcon" and secondPreview.texture == "FirstIcon")
assert(#widgets == pickerCount, "icon picker reuses its frame and applies the selection to the current rating")
print("PASS: repeated level changes and icon selection reuse settings UI objects")
