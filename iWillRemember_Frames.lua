-- ═══════════════════════════════════════════════════════════════════════
-- ██╗ ██╗    ██╗ ██████╗     ███████╗ ██████╗   █████╗  ███╗   ███╗ ███████╗ ███████╗
-- ╚═╝ ██║    ██║ ██╔══██╗    ██╔════╝ ██╔══██╗ ██╔══██╗ ████╗ ████║ ██╔════╝ ██╔════╝
-- ██║ ██║ █╗ ██║ ██████╔╝    █████╗   ██████╔╝ ███████║ ██╔████╔██║ █████╗   ███████╗
-- ██║ ██║███╗██║ ██  ██╔     ██╔══╝   ██  ██╔  ██╔══██║ ██║╚██╔╝██║ ██╔══╝   ╚════██║
-- ██║ ╚███╔███╔╝ ██   ██╗    ██║      ██   ██  ██║  ██║ ██║ ╚═╝ ██║ ███████╗ ███████║
-- ╚═╝  ╚══╝╚══╝  ╚══════╝    ╚═╝      ╚═════╝  ╚═╝  ╚═╝ ╚═╝     ╚═╝ ╚══════╝ ╚══════╝
-- ═══════════════════════════════════════════════════════════════════════

-- ╭────────────────────────────────────────────────────────────────────────────────╮
-- │                                      Frames                                    │
-- ╰────────────────────────────────────────────────────────────────────────────────╯

local L = iWR.L
local print = function(...) iWR:PrintToChat(...) end

local IWR_RACE_ICONS = {
    HUMAN = "Interface\\Icons\\Achievement_Character_Human_Male",
    DWARF = "Interface\\Icons\\Achievement_Character_Dwarf_Male",
    NIGHTELF = "Interface\\Icons\\Achievement_Character_Nightelf_Male",
    GNOME = "Interface\\Icons\\Achievement_Character_Gnome_Male",
    DRAENEI = "Interface\\Icons\\Achievement_Character_Draenei_Male",
    ORC = "Interface\\Icons\\Achievement_Character_Orc_Male",
    SCOURGE = "Interface\\Icons\\Achievement_Character_Undead_Male",
    TAUREN = "Interface\\Icons\\Achievement_Character_Tauren_Male",
    TROLL = "Interface\\Icons\\Achievement_Character_Troll_Male",
    BLOODELF = "Interface\\Icons\\Achievement_Character_Bloodelf_Male",
}

local IWR_RACE_FACTIONS = {
    HUMAN = "Alliance", DWARF = "Alliance", NIGHTELF = "Alliance", GNOME = "Alliance", DRAENEI = "Alliance",
    ORC = "Horde", SCOURGE = "Horde", TAUREN = "Horde", TROLL = "Horde", BLOODELF = "Horde",
}

local function GetStoredClassToken(data)
    if data and data[12] and data[12] ~= "" then return data[12] end
    local colorCode = data and tostring(data[4] or ""):match("|c%x%x%x%x%x%x%x%x")
    if not colorCode then return nil end
    colorCode = colorCode:upper()
    for classToken, classColor in pairs(iWR.Colors.Classes or {}) do
        if tostring(classColor):sub(1, 10):upper() == colorCode then
            return classToken
        end
    end
end

-- Main Panel
local ADVANCED_MENU_HEIGHT = 335
local EDITOR_WIDTH, EDITOR_INSET = 370, 18
local EDITOR_FIELD_WIDTH = EDITOR_WIDTH - EDITOR_INSET * 2
iWRPanel = iWR:CreateiWRStyleFrame(UIParent, EDITOR_WIDTH, ADVANCED_MENU_HEIGHT, {"TOP", UIParent, "CENTER", 0, ADVANCED_MENU_HEIGHT / 2})
iWRPanel:Hide()
iWRPanel:EnableMouse(true)
iWRPanel:SetMovable(true)
iWRPanel:SetFrameStrata("MEDIUM")
iWRPanel:SetClampedToScreen(true)
iWRPanel:HookScript("OnHide", function() StaticPopup_Hide("IWR_KEEP_LAST_NOTE") end)

-- Drag
iWRPanel:SetScript("OnDragStart", function(self) self:StartMoving() end)
iWRPanel:SetScript("OnMouseDown", function(self) self:StartMoving() end)
iWRPanel:SetScript("OnMouseUp", function(self)
    self:StopMovingOrSizing()
    -- Keep the top edge fixed when the note field grows after moving the panel.
    local left, top = self:GetLeft(), self:GetTop()
    if left and top then
        self:ClearAllPoints()
        self:SetPoint("TOPLEFT", UIParent, "TOPLEFT", left - UIParent:GetLeft(), top - UIParent:GetTop())
    end
    self:SetUserPlaced(true)
end)
iWRPanel:RegisterForDrag("LeftButton", "RightButton")

-- ╭──────────────────────────────────╮
-- │             Title Bar            │
-- ╰──────────────────────────────────╯
local TITLE_BUTTON_SIZE, TITLE_BUTTON_GAP = 24, 6
local titleBar = iWR:CreatePanelTitleBar(iWRPanel, 40)

local titleText = titleBar:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
titleText:SetPoint("LEFT", titleBar, "LEFT", 49, 0)
titleText:SetJustifyH("LEFT")
titleText:SetWordWrap(false)
titleText:SetMaxLines(1)
titleText:SetText("|cFFF7D59AiWillRemember|r")

local closeButton = iWR:CreatePanelCloseButton(titleBar, function() iWR:MenuClose() end)
closeButton:SetSize(TITLE_BUTTON_SIZE, TITLE_BUTTON_SIZE)
closeButton:SetPoint("RIGHT", titleBar, "RIGHT", -10, 0)

-- ╭──────────────────────────────────╮
-- │          Content Area            │
-- ╰──────────────────────────────────╯
local menuContent = CreateFrame("Frame", nil, iWRPanel)
menuContent:SetPoint("TOPLEFT", iWRPanel, "TOPLEFT", EDITOR_INSET, -52)
menuContent:SetPoint("BOTTOMRIGHT", iWRPanel, "BOTTOMRIGHT", -EDITOR_INSET, 14)

local focusedEditorInput
local clickAwayFrame = CreateFrame("Frame", nil, UIParent)
clickAwayFrame:SetAllPoints(UIParent)
clickAwayFrame:EnableMouse(true)
clickAwayFrame:SetFrameStrata("BACKGROUND")
clickAwayFrame:Hide()
clickAwayFrame:SetScript("OnMouseDown", function()
    if focusedEditorInput then focusedEditorInput:ClearFocus() end
end)

local function SetupEditorInput(editBox, surface, placeholder, onCursorMoved)
    local function StyleIdleField()
        iWR.StyleSettingsSurface(surface)
        surface:SetBackdropColor(0.045, 0.037, 0.028, 1)
    end
    StyleIdleField()
    editBox:SetFontObject(GameFontHighlight)
    editBox:SetTextColor(0.97, 0.93, 0.86, 1)
    editBox:SetAutoFocus(false)
    editBox:EnableMouse(true)
    editBox:SetBlinkSpeed(0.6)
    editBox:SetAltArrowKeyMode(false)

    local caret = editBox:CreateTexture(nil, "OVERLAY", nil, 7)
    caret:SetColorTexture(1, 0.85, 0.48, 1)
    caret:SetWidth(2)
    caret:Hide()

    local x, lineTop, lineHeight
    local offsetX, offsetY = 0, 0
    local ticker, caretMovedAt
    local blinkInterval = 0.55
    local multiline = editBox:IsMultiLine()
    local function ShowCaret()
        local left, _, top = editBox:GetTextInsets()
        local _, fontHeight = editBox:GetFont()
        local cursorLeft = math.max(left, (x or 0) + offsetX)
        caret:ClearAllPoints()
        if multiline then
            caret:SetPoint("TOPLEFT", editBox, "TOPLEFT", cursorLeft, -math.max(top, (lineTop or 0) + offsetY))
        else
            caret:SetPoint("LEFT", editBox, "LEFT", cursorLeft, 0)
        end
        caret:SetHeight(lineHeight and lineHeight > 0 and lineHeight or fontHeight)
        caret:Show()
        caretMovedAt = GetTime()
    end

    editBox:SetScript("OnCursorChanged", function(self, cursorX, cursorY, _, height)
        x, lineTop, lineHeight = cursorX, -cursorY, height
        if self:GetCursorPosition() == 0 then
            local left, _, top = self:GetTextInsets()
            offsetX, offsetY = left - x, top - lineTop
        end
        if not self:HasFocus() then return end
        ShowCaret()
        if onCursorMoved then onCursorMoved(lineTop + offsetY, height) end
    end)
    editBox:SetScript("OnEditFocusGained", function(self)
        focusedEditorInput = self
        clickAwayFrame:Show()
        if self:GetText() == placeholder then self:SetText("") end
        surface:SetBackdropBorderColor(1, 0.73, 0.28, 1)
        surface:SetBackdropColor(0.055, 0.042, 0.022, 1)
        ShowCaret()
        ticker = C_Timer.NewTicker(blinkInterval, function()
            if GetTime() - caretMovedAt >= blinkInterval then
                caret:SetShown(not caret:IsShown())
            end
        end)
    end)
    editBox:SetScript("OnEditFocusLost", function(self)
        if ticker then
            ticker:Cancel()
            ticker = nil
        end
        caret:Hide()
        StyleIdleField()
        if focusedEditorInput == self then
            focusedEditorInput = nil
            clickAwayFrame:Hide()
        end
        if self:GetText() == "" then self:SetText(placeholder) end
    end)
    editBox:SetScript("OnHide", function(self)
        if self:HasFocus() then self:ClearFocus() end
    end)
    editBox:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    editBox:SetText(placeholder)
end

-- ╭───────────────────────────────────────────╮
-- │          Player Name Input                │
-- ╰───────────────────────────────────────────╯
local playerNameTitle = menuContent:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
playerNameTitle:SetPoint("TOPLEFT", menuContent, "TOPLEFT", 0, -8)
playerNameTitle:SetText("|cFFEBC77A" .. L["PlayerNameHeader"] .. "|r")

local playerIdentityRow = CreateFrame("Frame", nil, menuContent)
playerIdentityRow:SetSize(EDITOR_FIELD_WIDTH, 26)
playerIdentityRow:SetPoint("TOPLEFT", playerNameTitle, "BOTTOMLEFT", 0, -6)

local playerNameField = CreateFrame("Frame", nil, menuContent, "BackdropTemplate")
iWRNameInput = CreateFrame("EditBox", nil, menuContent, "InputBoxTemplate")
iWRNameInput:SetSize(EDITOR_FIELD_WIDTH, 26)
iWRNameInput:SetPoint("TOPLEFT", playerIdentityRow, "TOPLEFT", 0, 0)
iWRNameInput:SetFrameLevel(playerNameField:GetFrameLevel() + 1)
playerNameField:SetAllPoints(iWRNameInput)
for _, region in ipairs({ iWRNameInput:GetRegions() }) do
    if region:IsObjectType("Texture") then region:SetAlpha(0) end
end
iWRNameInput:SetMaxLetters(40)
iWRNameInput:SetTextInsets(9, 9, 4, 4)
iWRNameInput:SetJustifyH("LEFT")
iWRNameInput:SetJustifyV("MIDDLE")
SetupEditorInput(iWRNameInput, playerNameField, L["DefaultNameInput"])

local playerRaceIcon = playerIdentityRow:CreateTexture(nil, "ARTWORK")
playerRaceIcon:SetSize(24, 24)
playerRaceIcon:SetTexCoord(0, 1, 0, 1)
playerRaceIcon:Hide()

local playerFactionIcon = playerIdentityRow:CreateTexture(nil, "OVERLAY")
playerFactionIcon:SetSize(11, 11)
playerFactionIcon:Hide()

local playerClassIcon = playerIdentityRow:CreateTexture(nil, "ARTWORK")
playerClassIcon:SetSize(24, 24)
playerClassIcon:Hide()

local playerFactionStandalone = playerIdentityRow:CreateTexture(nil, "ARTWORK")
playerFactionStandalone:SetSize(22, 22)
playerFactionStandalone:Hide()

local function ResolvePlayerInputIdentity(name)
    if iWR:IsSharingSecret(name) or type(name) ~= "string" then return end
    name = StripColorCodes(name)
    if name == "" or name == L["DefaultNameInput"] then return end

    local function Known(value)
        return not iWR:IsSharingSecret(value) and type(value) == "string"
            and value ~= "" and value ~= "UNKNOWN" and value or nil
    end

    local classToken, raceToken, factionToken
    local databaseKey, _, _, targetMatches = iWR:ResolveNoteIdentity(name)
    local data = databaseKey and iWRDatabase[databaseKey]
    if data then
        classToken = Known(GetStoredClassToken(data))
        raceToken = Known(data[13])
        factionToken = Known(data[8])
    end

    local pending = iWR.PendingNoteIdentity
    if iWR:MatchesNoteMetadata(pending, databaseKey) then
        classToken = classToken or Known(pending.class)
        raceToken = raceToken or Known(pending.race)
        factionToken = factionToken or Known(pending.faction)
    end

    local groupLog = iWRMemory and iWRMemory.GroupLog or {}
    for index = #groupLog, 1, -1 do
        local entry = groupLog[index]
        local entryName = entry and Known(entry.name)
        if databaseKey and entryName and iWR:GetPlayerDatabaseKey(StripColorCodes(entryName), entry.realm) == databaseKey then
            classToken = classToken or Known(entry.class)
            raceToken = raceToken or Known(entry.race)
            factionToken = factionToken or Known(entry.faction)
            break
        end
    end

    if targetMatches and iWR:SharingCall(UnitExists, "target") and iWR:SharingCall(UnitIsPlayer, "target") then
        local _, targetClass = iWR:SharingCall(UnitClass, "target")
        local _, targetRace = iWR:SharingCall(UnitRace, "target")
        classToken = classToken or Known(targetClass)
        raceToken = raceToken or Known(targetRace)
        factionToken = factionToken or Known(iWR:SharingCall(UnitFactionGroup, "target"))
    end

    return classToken, raceToken, factionToken, databaseKey
end

local currentInputIdentity
local function UpdatePlayerInputIdentity()
    local classToken, raceToken, factionToken, key = ResolvePlayerInputIdentity(iWRNameInput:GetText())
    local raceIconKey = raceToken and raceToken:upper()
    classToken = classToken and classToken:upper()
    factionToken = factionToken or IWR_RACE_FACTIONS[raceIconKey]
    currentInputIdentity = { key = key, class = classToken, race = raceToken, faction = factionToken }

    playerRaceIcon:Hide()
    playerFactionIcon:Hide()
    playerClassIcon:Hide()
    playerFactionStandalone:Hide()

    local offset = 0
    local raceTexture = IWR_RACE_ICONS[raceIconKey]
    if raceTexture then
        playerRaceIcon:ClearAllPoints()
        playerRaceIcon:SetPoint("LEFT", playerIdentityRow, "LEFT", offset, 0)
        playerRaceIcon:SetTexture(raceTexture)
        playerRaceIcon:Show()
        offset = offset + 28

        if factionToken == "Horde" or factionToken == "Alliance" then
            playerFactionIcon:ClearAllPoints()
            playerFactionIcon:SetPoint("BOTTOMLEFT", playerRaceIcon, "BOTTOMLEFT", -2, -2)
            playerFactionIcon:SetTexture(factionToken == "Horde"
                and "Interface\\Icons\\INV_BannerPVP_01" or "Interface\\Icons\\INV_BannerPVP_02")
            playerFactionIcon:Show()
        end
    elseif factionToken == "Horde" or factionToken == "Alliance" then
        playerFactionStandalone:ClearAllPoints()
        playerFactionStandalone:SetPoint("LEFT", playerIdentityRow, "LEFT", offset, 0)
        playerFactionStandalone:SetTexture(factionToken == "Horde"
            and "Interface\\Icons\\INV_BannerPVP_01" or "Interface\\Icons\\INV_BannerPVP_02")
        playerFactionStandalone:Show()
        offset = offset + 26
    end

    local classCoords = CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[classToken]
    if classCoords then
        playerClassIcon:ClearAllPoints()
        playerClassIcon:SetPoint("LEFT", playerIdentityRow, "LEFT", offset, 0)
        playerClassIcon:SetTexture("Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES")
        playerClassIcon:SetTexCoord(unpack(classCoords))
        playerClassIcon:Show()
        offset = offset + 28
    end

    local width = playerIdentityRow:GetWidth() - offset
    if iWRNameInput:GetWidth() ~= width then
        iWRNameInput:SetPoint("TOPLEFT", playerIdentityRow, "TOPLEFT", offset, 0)
        iWRNameInput:SetWidth(width)
    end
end

iWRNameInput:SetScript("OnTextChanged", function(self, userInput)
    if userInput then
        local text = self:GetText()
        local cleanedText = StripColorCodes(text)
        if text ~= cleanedText then
            self:SetText(cleanedText)
            return
        end
    end
    UpdatePlayerInputIdentity()
end)

iWR:AttachAutocomplete(iWRNameInput, function()
    local suggestions = {}
    local seen = {}
    local function AddSuggestion(name, realm, class, race, faction, zone, date)
        local key, displayName, resolvedRealm = iWR:GetPlayerDatabaseKey(name, realm)
        if not key or seen[key] then return end
        seen[key] = true
        if not iWR:IsForeverClient() and resolvedRealm ~= iWR.CurrentRealm then displayName = key end
        local classColor = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
        local detail = zone and zone ~= "" and zone or nil
        if date and date ~= "" then detail = detail and (detail .. " - " .. date) or date end
        suggestions[#suggestions + 1] = {
            value = displayName,
            label = classColor and ("|c" .. classColor.colorStr .. displayName .. "|r") or displayName,
            detail = detail,
            identity = { key = key, class = class, race = race, faction = faction },
        }
    end

    -- Suggest current group members even when the Group Log is disabled or has yet to record the group.
    local raid = iWR:SharingCall(IsInRaid)
    if raid ~= nil then
        local count = iWR:SharingCall(raid and GetNumGroupMembers or GetNumSubgroupMembers) or 0
        for index = 1, math.min(raid and 40 or 4, count) do
            local unit = (raid and "raid" or "party") .. index
            if not raid or iWR:SharingCall(UnitIsUnit, unit, "player") == false then
                local name, realm = iWR:SharingCall(iWR.GetUnitPlayerIdentity, iWR, unit)
                if name then
                    local _, class = iWR:SharingCall(UnitClass, unit)
                    local _, race = iWR:SharingCall(UnitRace, unit)
                    AddSuggestion(name, realm, class, race, iWR:SharingCall(UnitFactionGroup, unit))
                end
            end
        end
    end

    local groupLog = iWRMemory and iWRMemory.GroupLog or {}
    for index = #groupLog, 1, -1 do
        local entry = groupLog[index]
        if entry then
            AddSuggestion(StripColorCodes(entry.name or ""), entry.realm, entry.class, entry.race,
                entry.faction, entry.zone, entry.date)
        end
    end
    return suggestions
end, { onSelect = function(entry)
    iWR.PendingNoteIdentity = entry.identity
    UpdatePlayerInputIdentity()
end })

-- ╭───────────────────────────────────────────╮
-- │          Note Input                        │
-- ╰───────────────────────────────────────────╯
local noteTitle = menuContent:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
noteTitle:SetPoint("TOPLEFT", playerIdentityRow, "BOTTOMLEFT", 0, -10)
noteTitle:SetText("|cFFEBC77A" .. L["NoteHeader"] .. "|r")

local NOTE_FIELD_MIN_HEIGHT = 26
local NOTE_FIELD_MAX_HEIGHT = 90
local noteMenuHeight = ADVANCED_MENU_HEIGHT
local noteField = CreateFrame("Frame", nil, menuContent, "BackdropTemplate")
noteField:SetSize(EDITOR_FIELD_WIDTH, NOTE_FIELD_MIN_HEIGHT)
noteField:SetPoint("TOPLEFT", noteTitle, "BOTTOMLEFT", 0, -6)
local function ResizeNotePanel()
    iWRPanel:SetHeight(noteMenuHeight + noteField:GetHeight() - NOTE_FIELD_MIN_HEIGHT)
end

local noteViewport = CreateFrame("Frame", nil, noteField)
noteViewport:SetPoint("TOPLEFT", noteField, "TOPLEFT", 2, -2)
noteViewport:SetPoint("BOTTOMRIGHT", noteField, "BOTTOMRIGHT", -20, 2)
noteViewport:SetClipsChildren(true)
local noteScrollbar = CreateFrame("Slider", nil, noteField)
noteScrollbar:SetOrientation("VERTICAL")
noteScrollbar:SetMinMaxValues(0, 0)
noteScrollbar:EnableMouse(true)
noteScrollbar:Hide()
noteViewport.ScrollBar = noteScrollbar
iWR.StyleSettingsScroll(noteViewport)

iWRNoteInput = CreateFrame("EditBox", nil, noteViewport)
iWRNoteInput:SetPoint("TOPLEFT", noteViewport, "TOPLEFT", 0, 0)
iWRNoteInput:SetWidth(EDITOR_FIELD_WIDTH - 22)
iWRNoteInput:SetMultiLine(true)
iWRNoteInput:SetMaxBytes(iWR.CONSTANTS.MAX_NOTE_BYTES)
iWRNoteInput:SetTextInsets(7, 7, 4, 4)
iWRNoteInput:SetJustifyV("TOP")

-- Move the EditBox inside the clip frame so focus cannot reset a ScrollFrame's offset.
local noteOffset, noteScrollRange = 0, 0
local noteViewportHeight = NOTE_FIELD_MIN_HEIGHT - 4
local manualNoteScroll, updatingNoteScrollbar
local function SetNoteScroll(offset, layoutChanged)
    offset = math.max(0, math.min(noteScrollRange, offset))
    if offset ~= noteOffset then
        noteOffset = offset
        iWRNoteInput:SetPoint("TOPLEFT", noteViewport, "TOPLEFT", 0, noteOffset)
    elseif not layoutChanged then
        return
    end
    iWRNoteInput:SetHitRectInsets(0, 0, noteOffset, noteScrollRange - noteOffset)
    updatingNoteScrollbar = true
    if layoutChanged then noteScrollbar:SetMinMaxValues(0, noteScrollRange) end
    noteScrollbar:SetValue(noteOffset)
    updatingNoteScrollbar = false
end
noteScrollbar:SetScript("OnValueChanged", function(_, offset)
    if updatingNoteScrollbar then return end
    manualNoteScroll = true
    SetNoteScroll(offset)
end)

local function ScrollNoteWithWheel(_, delta)
    manualNoteScroll = true
    SetNoteScroll(noteOffset - delta * 30)
end
for _, frame in ipairs({ noteField, noteViewport, noteScrollbar, iWRNoteInput }) do
    frame:EnableMouseWheel(true)
    frame:SetScript("OnMouseWheel", ScrollNoteWithWheel)
end

local cursorTop, cursorHeight
local function ScrollNoteCursorIntoView()
    if manualNoteScroll or not cursorTop or not iWRNoteInput:HasFocus() then return end
    local scroll = math.max(cursorTop + cursorHeight - noteViewportHeight, math.min(noteOffset, cursorTop))
    SetNoteScroll(scroll)
end

local function UpdateNoteLayout(self, resetScroll)
    local contentHeight = self:GetHeight()
    local fieldHeight = math.max(NOTE_FIELD_MIN_HEIGHT, math.min(NOTE_FIELD_MAX_HEIGHT, math.ceil(contentHeight) + 4))
    noteViewportHeight = fieldHeight - 4
    noteScrollRange = math.max(0, contentHeight - noteViewportHeight)
    if fieldHeight ~= noteField:GetHeight() then
        noteField:SetHeight(fieldHeight)
        ResizeNotePanel()
    end
    SetNoteScroll(resetScroll and 0 or noteOffset, true)
    noteScrollbar:SetShown(noteScrollRange > 0)
    ScrollNoteCursorIntoView()
end

-- WoW lays out wrapped EditBox text after OnTextChanged.
iWRNoteInput:SetScript("OnSizeChanged", function(self) UpdateNoteLayout(self) end)
local previousNoteText
iWRNoteInput:SetScript("OnTextChanged", function(self, userInput)
    local text = self:GetText()
    local readable = not iWR:IsSharingSecret(text)
    local changed = readable and text ~= previousNoteText
    if changed then manualNoteScroll = not userInput end
    previousNoteText = readable and text or nil
    UpdateNoteLayout(self, changed and not userInput)
end)
iWRNoteInput:HookScript("OnMouseDown", function(_, button)
    if button == "LeftButton" then manualNoteScroll = false end
end)
local noteNavigationKeys = { UP = true, DOWN = true, LEFT = true, RIGHT = true,
    HOME = true, END = true, PAGEUP = true, PAGEDOWN = true }
iWRNoteInput:HookScript("OnKeyDown", function(self, key)
    if not manualNoteScroll or not self:HasFocus() or not noteNavigationKeys[key] then return end
    manualNoteScroll = false
    C_Timer.After(0, ScrollNoteCursorIntoView)
end)
SetupEditorInput(iWRNoteInput, noteField, L["DefaultNoteInput"], function(top, height)
    cursorTop, cursorHeight = top, height
    ScrollNoteCursorIntoView()
end)

-- Relation controls share one contained card in both slider and compact modes.
local relationCard = CreateFrame("Frame", nil, menuContent, "BackdropTemplate")
relationCard:SetPoint("TOPLEFT", noteField, "BOTTOMLEFT", 0, -12)
relationCard:SetPoint("TOPRIGHT", noteField, "BOTTOMRIGHT", 0, -12)
relationCard:SetHeight(112)
iWR.StyleSettingsSurface(relationCard)
relationCard:SetBackdropColor(0.043, 0.035, 0.025, 0.98)

-- ╭────────────────────╮
-- │     Help Icon      │
-- ╰────────────────────╯
local helpIcon = CreateFrame("Button", nil, titleBar)
iWR.StyleSettingsButton(helpIcon)
helpIcon:SetSize(TITLE_BUTTON_SIZE, TITLE_BUTTON_SIZE)
helpIcon:SetPoint("RIGHT", closeButton, "LEFT", -TITLE_BUTTON_GAP, 0)
local helpText = helpIcon:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
helpText:SetPoint("CENTER", helpIcon, "CENTER", 0, 0)
helpText:SetText("?")
helpText:SetTextColor(1, 0.59, 0.09)

helpIcon:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(L["HelpTooltipTitle"], 1, 0.85, 0.1)
    for _, key in ipairs({ "HelpUse", "HelpSave", "HelpSharing",
        "HelpClear", "HelpSettings", "HelpDiscord" }) do
        GameTooltip:AddLine(L[key], 1, 1, 1, true)
    end
    GameTooltip:Show()
end)
helpIcon:SetScript("OnLeave", function() GameTooltip:Hide() end)
helpIcon:SetScript("OnClick", function()
    if not iWR:VerifyInputName(iWRNameInput:GetText()) then
        iWRNoteInput:SetText("https://discord.gg/8nnt25aw8B")
        print(L["DiscordCopiedToNote"])
    end
end)

-- ╭──────────────────────────────────────────╮
-- │      Relation Level Slider               │
-- ╰──────────────────────────────────────────╯

-- Separator line below note input
local sliderSeparator = relationCard:CreateTexture(nil, "ARTWORK")
sliderSeparator:SetPoint("TOPLEFT", relationCard, "TOPLEFT", 12, -27)
sliderSeparator:SetPoint("TOPRIGHT", relationCard, "TOPRIGHT", -12, -27)
sliderSeparator:SetHeight(1)
sliderSeparator:SetColorTexture(0.78, 0.53, 0.18, 0.45)

-- "Relation Level" section header
local sliderHeader = relationCard:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
sliderHeader:SetPoint("TOPLEFT", relationCard, "TOPLEFT", 12, -9)
sliderHeader:SetText("|cFFEBC77A" .. L["RelationLevelHeader"] .. "|r")

local relationIconFrame = CreateFrame("Frame", nil, relationCard, "BackdropTemplate")
relationIconFrame:SetSize(40, 40)
relationIconFrame:SetPoint("TOPLEFT", relationCard, "TOPLEFT", 12, -36)
iWR.StyleSettingsSurface(relationIconFrame)

-- Type icon (left side, shows current relation level icon)
local sliderIcon = relationIconFrame:CreateTexture(nil, "ARTWORK")
sliderIcon:SetSize(30, 30)
sliderIcon:SetPoint("CENTER", relationIconFrame, "CENTER", 0, 0)
sliderIcon:SetTexture(iWR:GetIcon(0))

-- Custom slider track
local SLIDER_WIDTH = 250
local SLIDER_HEIGHT = 12

local sliderTrack = CreateFrame("Frame", nil, relationCard, "BackdropTemplate")
sliderTrack:SetSize(SLIDER_WIDTH, SLIDER_HEIGHT)
sliderTrack:SetPoint("TOPLEFT", relationCard, "TOPLEFT", 62, -39)
sliderTrack:SetBackdrop({
    bgFile = "Interface\\Buttons\\WHITE8x8",
    edgeFile = "Interface\\Buttons\\WHITE8x8",
    edgeSize = 1,
    insets = {left = 1, right = 1, top = 1, bottom = 1},
})
sliderTrack:SetBackdropColor(0.025, 0.022, 0.018, 0.95)
sliderTrack:SetBackdropBorderColor(0.42, 0.35, 0.19, 1)

-- Colored fill bar (fills from center outward based on value)
local sliderFill = sliderTrack:CreateTexture(nil, "ARTWORK")
sliderFill:SetHeight(SLIDER_HEIGHT - 2)
sliderFill:SetPoint("TOP", sliderTrack, "TOP", 0, -1)
sliderFill:SetTexture("Interface\\Buttons\\WHITE8x8")

-- Tick marks at relation level boundaries (dynamic)
local centerX = SLIDER_WIDTH / 2
local stepWidth = SLIDER_WIDTH / 20 -- 20 steps from -10 to +10
local sliderTicks = {}

local function RebuildSliderTicks()
    -- Hide existing ticks
    for _, tick in ipairs(sliderTicks) do
        tick:Hide()
    end

    -- Get active level keys from settings
    local goodLevels = (iWRSettings and iWRSettings.GoodLevels) or iWR.SettingsDefault.GoodLevels
    local badLevels  = (iWRSettings and iWRSettings.BadLevels)  or iWR.SettingsDefault.BadLevels
    local posKeys, negKeys = iWR.GetLevelKeys(goodLevels, badLevels)

    -- Create ticks at each level key position
    local tickPositions = {}
    for _, key in ipairs(posKeys) do tickPositions[#tickPositions + 1] = key end
    for _, key in ipairs(negKeys) do tickPositions[#tickPositions + 1] = key end

    for index, value in ipairs(tickPositions) do
        local tick = sliderTicks[index]
        if not tick then
            tick = sliderTrack:CreateTexture(nil, "OVERLAY")
            sliderTicks[index] = tick
        end
        tick:ClearAllPoints()
        tick:SetSize(1, SLIDER_HEIGHT)
        tick:SetPoint("CENTER", sliderTrack, "LEFT", centerX + (value * stepWidth), 0)
        tick:SetColorTexture(0.5, 0.5, 0.5, 0.6)
        tick:Show()
    end
end

RebuildSliderTicks()
iWR.RebuildSliderTicks = RebuildSliderTicks

-- Thumb (draggable knob)
local sliderThumb = CreateFrame("Frame", nil, sliderTrack)
sliderThumb:SetSize(14, 18)
sliderThumb:SetPoint("CENTER", sliderTrack, "LEFT", centerX, 0)

local thumbTex = sliderThumb:CreateTexture(nil, "OVERLAY")
thumbTex:SetSize(5, 18)
thumbTex:SetPoint("CENTER")
thumbTex:SetColorTexture(1, 0.59, 0.09, 1)

local thumbGlow = sliderThumb:CreateTexture(nil, "ARTWORK")
thumbGlow:SetSize(11, 20)
thumbGlow:SetPoint("CENTER")
thumbGlow:SetColorTexture(1, 0.59, 0.09, 0.16)

-- Min/Max labels
local sliderLowLabel = relationCard:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
sliderLowLabel:SetPoint("TOPLEFT", sliderTrack, "BOTTOMLEFT", 0, -2)
sliderLowLabel:SetText("|cFF999999-10|r")

local sliderHighLabel = relationCard:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
sliderHighLabel:SetPoint("TOPRIGHT", sliderTrack, "BOTTOMRIGHT", 0, -2)
sliderHighLabel:SetText("|cFF999999+10|r")

-- Value label (centered under slider, shows "±N — TypeName")
local sliderValueText = relationCard:CreateFontString(nil, "OVERLAY", "GameFontNormal")
sliderValueText:SetPoint("TOP", sliderTrack, "BOTTOM", 0, -11)
sliderValueText:SetText(iWR.Colors.Default .. "0 — Clear")

-- Current slider value storage
local currentSliderValue = 0
local UpdateSimpleHighlight -- forward declaration

-- Update display: icon, fill bar, thumb position, label
local function UpdateSliderDisplay(value)
    value = math.floor(value + 0.5)
    if value < -10 then value = -10 end
    if value > 10 then value = 10 end
    currentSliderValue = value

    local typeName = iWR:GetTypeName(value)
    local typeColor = iWR.Colors[value] or iWR.Colors.Default

    -- Update icon
    sliderIcon:SetTexture(iWR:GetIcon(value))

    -- Update value label
    if value == 0 then
        sliderValueText:SetText(iWR.Colors.Default .. "0 — " .. typeName)
    else
        local sign = value > 0 and "+" or ""
        sliderValueText:SetText(typeColor .. sign .. value .. " — " .. typeName)
    end

    -- Update thumb position
    local thumbX = centerX + (value * stepWidth)
    sliderThumb:ClearAllPoints()
    sliderThumb:SetPoint("CENTER", sliderTrack, "LEFT", thumbX, 0)

    -- Update fill bar (from center to thumb)
    local r, g, b = 0.5, 0.8, 0.3 -- default green
    if value < 0 then
        if value <= -6 then
            r, g, b = 1.0, 0.13, 0.13  -- Hated red
        else
            r, g, b = 0.99, 0.44, 0.19 -- Disliked orange
        end
    elseif value == 10 then
        r, g, b = 0.30, 0.65, 1.0      -- Superior blue
    elseif value > 0 then
        r, g, b = 0.50, 0.96, 0.32     -- Liked/Respected green
    end

    if value == 0 then
        sliderFill:Hide()
    else
        sliderFill:Show()
        sliderFill:SetVertexColor(r, g, b, 0.7)
        sliderFill:ClearAllPoints()
        sliderFill:SetHeight(SLIDER_HEIGHT - 2)
        if value > 0 then
            sliderFill:SetPoint("LEFT", sliderTrack, "LEFT", centerX + 1, 0)
            sliderFill:SetWidth(value * stepWidth)
        else
            local fillWidth = math.abs(value) * stepWidth
            sliderFill:SetPoint("RIGHT", sliderTrack, "LEFT", centerX - 1, 0)
            sliderFill:SetWidth(fillWidth)
        end
    end
end

-- Expose so MenuOpen can set slider value from outside
function iWR:SetSliderValue(value)
    UpdateSliderDisplay(value)
    UpdateSimpleHighlight(value)
end

-- Click on track to set value
sliderTrack:EnableMouse(true)
sliderTrack:SetScript("OnMouseDown", function(self, button)
    if button == "LeftButton" then
        local x = select(1, GetCursorPosition()) / self:GetEffectiveScale()
        local left = self:GetLeft()
        local fraction = (x - left) / SLIDER_WIDTH
        local value = math.floor((-10 + fraction * 20) + 0.5)
        UpdateSliderDisplay(value)
    end
end)

-- Drag on thumb
sliderThumb:EnableMouse(true)
sliderThumb:SetScript("OnMouseDown", function(self, button)
    if button == "LeftButton" then
        self.dragging = true
    end
end)

sliderThumb:SetScript("OnMouseUp", function(self, button)
    if button == "LeftButton" then
        self.dragging = false
    end
end)

-- Global OnUpdate for drag handling
sliderTrack:SetScript("OnUpdate", function(self)
    if sliderThumb.dragging then
        local x = select(1, GetCursorPosition()) / self:GetEffectiveScale()
        local left = self:GetLeft()
        local fraction = (x - left) / SLIDER_WIDTH
        local value = math.floor((-10 + fraction * 20) + 0.5)
        if value < -10 then value = -10 end
        if value > 10 then value = 10 end
        UpdateSliderDisplay(value)
    end
end)

-- Scroll wheel on slider
sliderTrack:SetScript("OnMouseWheel", function(self, delta)
    local newValue = currentSliderValue + delta
    if newValue < -10 then newValue = -10 end
    if newValue > 10 then newValue = 10 end
    UpdateSliderDisplay(newValue)
end)
sliderTrack:EnableMouseWheel(true)

-- ╭──────────────────────────────────────────╮
-- │      Personal Note Checkbox               │
-- ╰──────────────────────────────────────────╯
local isPersonalNote = false

local personalCheckbox = CreateFrame("CheckButton", nil, relationCard, "InterfaceOptionsCheckButtonTemplate")
personalCheckbox:SetSize(20, 20)
personalCheckbox:SetPoint("BOTTOMLEFT", relationCard, "BOTTOMLEFT", 10, 5)
personalCheckbox:SetChecked(false)
personalCheckbox:SetScript("OnClick", function(self)
    isPersonalNote = self:GetChecked()
end)

local personalLabel = relationCard:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
personalLabel:SetPoint("LEFT", personalCheckbox, "RIGHT", 5, 0)
personalLabel:SetText("|cFFC8BEAA" .. L["PersonalCheckbox"] .. "|r")
do
    local rule = relationCard:CreateTexture(nil, "ARTWORK")
    rule:SetPoint("BOTTOMLEFT", 10, 30)
    rule:SetPoint("BOTTOMRIGHT", -10, 30)
    rule:SetHeight(1)
    rule:SetColorTexture(0.43, 0.33, 0.21, 0.5)
end

function iWR:SetPersonalCheckbox(state)
    isPersonalNote = state and true or false
    personalCheckbox:SetChecked(isPersonalNote)
end

-- Keep an unfinished editor entry while combat temporarily hides the popup.
function iWR:CaptureCombatNoteDraft()
    if not iWRPanel:IsShown() then return nil end
    local function enteredText(box, placeholder)
        local value = box:GetText()
        if self:IsSharingSecret(value) then return nil end
        if type(value) ~= "string" or value == placeholder then return nil end
        if not StripColorCodes(value):find("%S") then return nil end
        return value
    end
    local name = enteredText(iWRNameInput, L["DefaultNameInput"])
    local note = enteredText(iWRNoteInput, L["DefaultNoteInput"])
    if not name and not note then return nil end
    local identity = currentInputIdentity or {}
    return { name = name, note = note, key = identity.key, class = identity.class, race = identity.race,
        faction = identity.faction, rating = currentSliderValue, personal = isPersonalNote }
end

function iWR:RestoreCombatNoteDraft(draft)
    if type(draft) ~= "table" or self.State.InCombat then return end
    self.PendingNoteIdentity = draft.name and {
        key = draft.key, name = StripColorCodes(draft.name), class = draft.class, race = draft.race, faction = draft.faction,
    } or nil
    iWRPanel:Show()
    iWRNameInput:SetText(draft.name or L["DefaultNameInput"])
    iWRNoteInput:SetText(draft.note or L["DefaultNoteInput"])
    self:SetSliderValue(draft.rating or 0)
    self:SetPersonalCheckbox(draft.personal == true)
end

function iWR:HideNoteEditorForAddonMenu()
    if not iWRPanel:IsShown() then return end
    local draft = self:CaptureCombatNoteDraft()
    if draft then self.AddonMenuNoteDraft = draft end
    iWRPanel:Hide()
end

-- ╭──────────────────────────────────────────╮
-- │      Save Note Button                     │
-- ╰──────────────────────────────────────────╯
local saveNoteButton = CreateFrame("Button", nil, menuContent, "UIPanelButtonTemplate")
iWR.StyleSettingsButton(saveNoteButton)
iWR:SetButtonActive(saveNoteButton, true)
saveNoteButton:SetText(L["SaveNote"] or "Save Note")
saveNoteButton:SetSize((EDITOR_FIELD_WIDTH - 8) / 2, 28)
saveNoteButton:SetPoint("TOPRIGHT", relationCard, "BOTTOMRIGHT", 0, -10)
saveNoteButton:SetScript("OnClick", function()
    if currentSliderValue == 0 then
        -- Only clear if the entry already exists; level 0 with no entry does nothing
        local checkName = StripColorCodes(iWRNameInput:GetText() or "")
        local checkRealm = iWR.CurrentRealm
        if not iWR:IsForeverClient() and string.find(checkName, "-") then
            checkName, checkRealm = strsplit("-", checkName)
        end
        if checkName and checkName ~= "" then
            local cName, cRealm = iWR:FormatNameAndRealm(checkName, checkRealm)
            if iWRDatabase[cName .. "-" .. cRealm] then
                iWR:ClearNote(iWRNameInput:GetText())
            end
        end
    else
        iWR:AddNewNote(iWRNameInput:GetText(), iWRNoteInput:GetText(), currentSliderValue, isPersonalNote, currentInputIdentity)
    end
end)

local CLEAR_BUTTON_BORDER = { 0.52, 0.52, 0.52, 1 }
local clearNoteButton = CreateFrame("Button", nil, menuContent, "UIPanelButtonTemplate")
clearNoteButton.iWRButtonBorderColor = CLEAR_BUTTON_BORDER
iWR.StyleSettingsButton(clearNoteButton, true)
clearNoteButton:SetText(L["ClearButton"])
clearNoteButton:SetSize((EDITOR_FIELD_WIDTH - 8) / 2, 28)
clearNoteButton:SetPoint("TOPLEFT", relationCard, "BOTTOMLEFT", 0, -10)
clearNoteButton:SetScript("OnClick", function()
    iWR:ClearNote(iWRNameInput:GetText())
end)

-- ╭──────────────────────────────────────────╮
-- │      Simple Menu (button mode)           │
-- ╰──────────────────────────────────────────╯
local simpleContainer = CreateFrame("Frame", nil, relationCard)
simpleContainer:SetPoint("TOP", relationCard, "TOP", 0, -7)
simpleContainer:SetSize(320, 70)
simpleContainer:Hide()

local simpleButtons = {}

-- Build simple menu with classic fixed buttons: Hated, Disliked, Clear, Liked, Respected
local function BuildSimpleMenu()
    -- Use the lowest value for Hated so it stays distinct from Disliked
    -- even when only two negative levels are configured.
    local btnValues = { -10, -1, 0, 1, 6 }
    local spacing = simpleContainer:GetWidth() / #btnValues
    for idx, value in ipairs(btnValues) do
        local btn = simpleButtons[idx] or CreateFrame("Button", nil, simpleContainer, "UIPanelButtonTemplate")
        btn.iWRRatingLevel = value ~= 0 and value or nil
        btn.iWRButtonBorderColor = value == 0 and CLEAR_BUTTON_BORDER or nil
        iWR.StyleSettingsButton(btn, value == 0)
        btn:SetSize(spacing - 5, simpleContainer:GetHeight())
        btn:SetPoint("TOP", simpleContainer, "TOP", (idx - (#btnValues + 1) / 2) * spacing, 0)
        btn:SetText("")

        btn:SetScript("OnClick", function()
            if value == 0 then
                iWR:ClearNote(iWRNameInput:GetText())
            else
                iWR:AddNewNote(iWRNameInput:GetText(), iWRNoteInput:GetText(), value, isPersonalNote, currentInputIdentity)
            end
        end)

        local iconTex = btn.iconTexture or btn:CreateTexture(nil, "ARTWORK")
        iconTex:SetSize(33, 33)
        iconTex:SetPoint("TOP", btn, "TOP", 0, -7)
        iconTex:SetTexture(iWR:GetIcon(value))
        btn.iconTexture = iconTex

        local btnLabel = btn.label or btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        btnLabel:SetPoint("TOP", iconTex, "BOTTOM", 0, -3)
        btnLabel:SetWidth(btn:GetWidth() - 6)
        btnLabel:SetWordWrap(true)
        btnLabel:SetMaxLines(2)
        btnLabel:SetJustifyH("CENTER")
        btnLabel:SetText(value == 0 and L["ClearButton"] or iWR:GetTypeName(value))
        if value == 0 then btnLabel:SetTextColor(0.98, 0.65, 0.52)
        else btnLabel:SetTextColor(0.92, 0.85, 0.72) end
        btn.label = btnLabel

        -- Tooltip showing category name + value
        btn:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            local typeName = iWR:GetTypeName(value)
            local color = iWR.Colors[value] or iWR.Colors.Default
            if value == 0 then
                GameTooltip:SetText(color .. typeName .. "|r")
            else
                local sign = value > 0 and "+" or ""
                GameTooltip:SetText(color .. typeName .. " (" .. sign .. value .. ")|r")
            end
            GameTooltip:Show()
        end)
        btn:SetScript("OnLeave", function() GameTooltip:Hide() end)

        local activeMark = btn.activeMark or btn:CreateTexture(nil, "ARTWORK")
        activeMark:SetPoint("BOTTOMLEFT", btn, "BOTTOMLEFT", 9, 3)
        activeMark:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -9, 3)
        activeMark:SetHeight(2)
        activeMark:SetColorTexture(1, 0.70, 0.30, 0.95)
        activeMark:Hide()
        btn.activeMark = activeMark
        btn.typeValue = value

        simpleButtons[idx] = btn
        btn:Show()
    end
end

-- Highlight the matching simple button for current value (exact match)
UpdateSimpleHighlight = function(value)
    for _, btn in ipairs(simpleButtons) do
        local active = btn.typeValue == value and value ~= 0
        btn.activeMark:SetShown(active)
        iWR:SetButtonActive(btn, active)
    end
end

-- Open Database button
local openDatabaseButton = CreateFrame("Button", nil, titleBar)
iWR.StyleSettingsButton(openDatabaseButton)
openDatabaseButton:SetSize(TITLE_BUTTON_SIZE, TITLE_BUTTON_SIZE)
openDatabaseButton:SetPoint("RIGHT", helpIcon, "LEFT", -TITLE_BUTTON_GAP, 0)
titleText:SetPoint("RIGHT", openDatabaseButton, "LEFT", -12, 0)
openDatabaseButton:SetScript("OnClick", function()
    iWR:DatabaseToggle()
    iWR:MenuClose()
end)

local iconTextureDB = openDatabaseButton:CreateTexture(nil, "ARTWORK")
iconTextureDB:SetSize(16, 16)
iconTextureDB:SetPoint("CENTER", openDatabaseButton, "CENTER", 0, 0)
iconTextureDB:SetTexture(iWR.Icons.Database)

openDatabaseButton:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(L["OpenDatabase"], 1, 0.82, 0)
    GameTooltip:Show()
end)
openDatabaseButton:SetScript("OnLeave", function() GameTooltip:Hide() end)

local menuModeToggle = CreateFrame("Frame", nil, menuContent)
menuModeToggle:SetSize(172, 22)
menuModeToggle:SetPoint("BOTTOMRIGHT", playerIdentityRow, "TOPRIGHT", 0, 6)
menuModeToggle.buttons = {}
for index, text in ipairs({ L["MenuModeSimple"], L["MenuModeAdvanced"] }) do
    local mode = CreateFrame("Button", nil, menuModeToggle)
    iWR.StyleSettingsButton(mode)
    mode:SetSize(84, 22)
    mode:SetPoint("LEFT", menuModeToggle, "LEFT", (index - 1) * 88, 0)
    mode.label = mode:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    mode.label:SetPoint("CENTER")
    mode.label:SetText(text)
    mode:SetScript("OnClick", function() iWR:SetSimpleMenu(index == 1) end)
    mode:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(L["MenuModeToggleHint"], 1, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    mode:SetScript("OnLeave", function() GameTooltip:Hide() end)
    menuModeToggle.buttons[index] = mode
end

-- Changing modes keeps the current name, note, personal flag and slider value.
local function UpdateMenuMode()
    local simple = iWRSettings and iWRSettings.SimpleMenu == true
    for index, mode in ipairs(menuModeToggle.buttons) do
        local active = (index == 1) == simple
        iWR:SetButtonActive(mode, active)
        if active then mode.label:SetTextColor(1, 0.82, 0.46)
        else mode.label:SetTextColor(0.70, 0.65, 0.57) end
    end
    sliderThumb.dragging = false
    if simple then
        sliderSeparator:Hide()
        sliderHeader:Hide()
        relationIconFrame:Hide()
        sliderTrack:Hide()
        sliderThumb:Hide()
        sliderLowLabel:Hide()
        sliderHighLabel:Hide()
        sliderValueText:Hide()
        saveNoteButton:Hide()
        clearNoteButton:Hide()

        -- Build dynamic buttons and resize panel
        BuildSimpleMenu()
        UpdateSimpleHighlight(currentSliderValue)
        simpleContainer:Show()

        local relationHeight = math.max(112, simpleContainer:GetHeight() + 37)
        relationCard:SetHeight(relationHeight)
        noteMenuHeight = 185 + relationHeight
    else
        sliderSeparator:Show()
        sliderHeader:Show()
        relationIconFrame:Show()
        sliderTrack:Show()
        sliderThumb:Show()
        sliderLowLabel:Show()
        sliderHighLabel:Show()
        sliderValueText:Show()
        saveNoteButton:Show()
        clearNoteButton:Show()
        simpleContainer:Hide()
        relationCard:SetHeight(112)

        -- Restore the full compact form with footer actions.
        noteMenuHeight = ADVANCED_MENU_HEIGHT
    end
    ResizeNotePanel()
end

-- Expose for options panel to trigger rebuild when level counts change
iWR.UpdateMenuMode = UpdateMenuMode

function iWR:SetSimpleMenu(enabled)
    if not iWRSettings then return end
    iWRSettings.SimpleMenu = enabled == true
    UpdateMenuMode()
    if self.SettingsFrame and self.SettingsFrame:IsShown() and self.RefreshSettingsPanel then
        self:RefreshSettingsPanel()
    end
end

iWRPanel:HookScript("OnShow", function()
    iWR:CloseOtherAddonMenus()
    UpdateSliderDisplay(0)
    UpdateMenuMode()
end)

-- Create Tab
function iWR:CreateTab(panel, index, name, onClick)
    -- Create the tab
    local tab = CreateFrame("Button", "$parentTab" .. index, panel, "OptionsFrameTabButtonTemplate")
    tab:SetText(name)
    tab:SetID(index)

    -- Adjust the positioning of the tabs to the top of the panel
    if index == 1 then
        tab:SetPoint("TOPLEFT", panel, "TOPLEFT", 10, -20)
    else
        tab:SetPoint("LEFT", "$parentTab" .. (index - 1), "RIGHT", -5, 0)
    end

    -- Adjust the tab size
    tab:SetScale(1.3)
    tab:SetHeight(25)

    -- Ensure the font string (text) follows the tab movement
    local fontString = tab:GetFontString()
    if fontString then
        fontString:ClearAllPoints()
        fontString:SetPoint("CENTER", tab, "CENTER")
    end
    tab:SetScript("OnClick", function()
        PanelTemplates_SetTab(panel, index)
        if onClick then
        onClick()
        fontString:SetPoint("CENTER", tab, "CENTER", 0, -2)
        end
    end)
        PanelTemplates_TabResize(tab, 0)
    return tab
end

-- Create a new frame to display the database
iWRDatabaseFrame = iWR:CreateiWRStyleFrame(UIParent, 1000, 600, {"CENTER", UIParent, "CENTER"})
iWRDatabaseFrame:Hide()
iWRDatabaseFrame:HookScript("OnShow", iWR.CloseOtherAddonMenus)
iWRDatabaseFrame:EnableMouse(true)
iWRDatabaseFrame:SetMovable(true)
iWRDatabaseFrame:SetFrameStrata("HIGH")
iWRDatabaseFrame:SetClampedToScreen(true)
iWRDatabaseFrame:SetScale(math.max(0.6, math.min(2, tonumber(iWRSettings.DatabaseWindowScale) or 1)))

-- Drag and Drop functionality
iWRDatabaseFrame:SetScript("OnDragStart", function(self) self:StartMoving() end)
iWRDatabaseFrame:SetScript("OnMouseDown", function(self) self:StartMoving() end)
iWRDatabaseFrame:SetScript("OnMouseUp", function(self) self:StopMovingOrSizing(); self:SetUserPlaced(true) end)
iWRDatabaseFrame:RegisterForDrag("LeftButton", "RightButton")

-- iRC-style scale handle. Scaling preserves the database layout while allowing
-- the whole window to be made comfortably larger or smaller.
local dbResizeHandle = CreateFrame("Button", nil, iWRDatabaseFrame)
dbResizeHandle:SetSize(20, 20)
dbResizeHandle:SetPoint("BOTTOMRIGHT", iWRDatabaseFrame, "BOTTOMRIGHT", -3, 3)
dbResizeHandle:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
dbResizeHandle:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
dbResizeHandle:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
dbResizeHandle:SetFrameLevel(iWRDatabaseFrame:GetFrameLevel() + 20)
dbResizeHandle:SetScript("OnMouseDown", function(self, button)
    if button ~= "LeftButton" then return end
    local x, y = GetCursorPosition()
    self.dragging = true
    self.startX = x
    self.startY = y
    self.startScale = iWRDatabaseFrame:GetScale()
end)
dbResizeHandle:SetScript("OnUpdate", function(self)
    if not self.dragging then return end
    local x, y = GetCursorPosition()
    local uiScale = UIParent:GetEffectiveScale() or 1
    local delta = ((x - self.startX) - (y - self.startY)) / (2 * uiScale)
    iWRDatabaseFrame:SetScale(math.max(0.6, math.min(2, self.startScale + delta / 625)))
end)
dbResizeHandle:SetScript("OnMouseUp", function(self)
    if not self.dragging then return end
    self.dragging = false
    local scale = math.floor(iWRDatabaseFrame:GetScale() * 20 + 0.5) / 20
    iWRDatabaseFrame:SetScale(scale)
    iWRSettings.DatabaseWindowScale = scale
end)
dbResizeHandle:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT")
    GameTooltip:AddLine("Scale database window", 1, 0.82, 0)
    GameTooltip:AddLine("Drag to resize the entire panel", 0.65, 0.65, 0.65)
    GameTooltip:Show()
end)
dbResizeHandle:SetScript("OnLeave", function() GameTooltip:Hide() end)
iWRDatabaseFrame:HookScript("OnHide", function()
    dbResizeHandle.dragging = false
end)
iWRDatabaseFrame.resizeHandle = dbResizeHandle

-- Create the title bar for the database frame
local dbTitleBar = iWR:CreatePanelTitleBar(iWRDatabaseFrame, 57,
    strtrim((L["PersonalDatabaseTitle"]:gsub("iWillRemember", ""))))

-- Create a close button for the database frame
local dbCloseButton = iWR:CreatePanelCloseButton(dbTitleBar, function()
    iWR:DatabaseClose()
end)
dbCloseButton:SetPoint("RIGHT", -9, 0)

-- ╭──────────────────────────────────────────╮
-- │      Database Frame Sidebar + Content    │
-- ╰──────────────────────────────────────────╯
local dbActiveTab = 1
local dbSidebarWidth = 160
local dbSidebarButtons = {}

-- Sidebar (OptionsPanel style)
local dbSidebar = CreateFrame("Frame", nil, iWRDatabaseFrame, "BackdropTemplate")
dbSidebar:SetWidth(dbSidebarWidth)
dbSidebar:SetPoint("TOPLEFT", iWRDatabaseFrame, "TOPLEFT", 10, -68)
dbSidebar:SetPoint("BOTTOMLEFT", iWRDatabaseFrame, "BOTTOMLEFT", 10, 14)
iWR:StyleSurface(dbSidebar, "sidebar")

-- Content area (OptionsPanel style)
local dbContentArea = CreateFrame("Frame", nil, iWRDatabaseFrame, "BackdropTemplate")
dbContentArea:SetPoint("TOPLEFT", dbSidebar, "TOPRIGHT", 10, 0)
dbContentArea:SetPoint("BOTTOMRIGHT", iWRDatabaseFrame, "BOTTOMRIGHT", -10, 14)
iWR:StyleSurface(dbContentArea, "surface")
dbContentArea:SetBackdropBorderColor(0, 0, 0, 0)

local dbPageHeader = CreateFrame("Frame", nil, dbContentArea)
dbPageHeader:SetPoint("TOPLEFT", 1, -1)
dbPageHeader:SetPoint("TOPRIGHT", -1, -1)
dbPageHeader:SetHeight(46)
iWR:AddPanelRule(dbPageHeader, 15, 1)
local dbPageTitle = dbPageHeader:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
dbPageTitle:SetPoint("TOPLEFT", dbPageHeader, "TOPLEFT", 15, -7)
dbPageTitle:SetTextColor(unpack(iWR.Theme.text))
local dbPageSubtitle = dbPageHeader:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
dbPageSubtitle:SetPoint("TOPLEFT", dbPageHeader, "TOPLEFT", 15, -29)
dbPageSubtitle:SetPoint("TOPRIGHT", dbPageHeader, "TOPRIGHT", -15, -29)
dbPageSubtitle:SetJustifyH("LEFT")
dbPageSubtitle:SetWordWrap(true)
dbPageSubtitle:SetTextColor(unpack(iWR.Theme.muted))

local dbSidebarHeader = dbSidebar:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
dbSidebarHeader:SetPoint("TOPLEFT", dbSidebar, "TOPLEFT", 12, -12)
dbSidebarHeader:SetText(((L["SidebarHeaderiWR"] or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")))
dbSidebarHeader:SetTextColor(unpack(iWR.Theme.category))

-- Forward declaration (used in OnClick before definition)
local ShowDatabaseTab

-- Sidebar button creation helper
local function CreateSidebarButton(parent, label, index, yOffset)
    local btn = CreateFrame("Button", nil, parent)
    btn:SetSize(dbSidebarWidth - 12, 30)
    btn:SetPoint("TOPLEFT", parent, "TOPLEFT", 6, yOffset)

    local text = btn:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    text:SetPoint("LEFT", btn, "LEFT", 14, 0)
    text:SetText(label)
    btn.text = text

    iWR:StylePanelNavigation(btn)

    btn:SetScript("OnClick", function()
        ShowDatabaseTab(index)
    end)

    return btn
end

-- Sidebar buttons
local dbNotesBtn = CreateSidebarButton(dbSidebar, L["NotesTab"] or "Notes", 1, -32)
dbSidebarButtons[1] = dbNotesBtn

-- Entry count text (under Notes button)
local dbEntryCount = dbSidebar:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
dbEntryCount:SetPoint("TOPLEFT", dbNotesBtn, "BOTTOMLEFT", 14, -2)
dbEntryCount:SetText("|cFF808080" .. string.format(L["EntriesCount"], 0) .. "|r")

dbSidebarButtons[4] = CreateSidebarButton(dbSidebar, L["LatestNotesTab"], 4, -84)

local dbGroupLogBtn = CreateSidebarButton(dbSidebar, L["GroupLogTab"] or "Group Log", 2, -116)
dbSidebarButtons[2] = dbGroupLogBtn

local dbGuildsBtn = CreateSidebarButton(dbSidebar, L["GuildsTab"] or "Guilds", 3, -148)
dbSidebarButtons[3] = dbGuildsBtn

-- Notes container (inside content area)
local notesContainer = CreateFrame("Frame", nil, dbContentArea)
notesContainer:SetPoint("TOPLEFT", dbPageHeader, "BOTTOMLEFT", 4, -4)
notesContainer:SetPoint("BOTTOMRIGHT", dbContentArea, "BOTTOMRIGHT", -5, 5)
notesContainer:Show()

-- ╭──────────────────────────────────────────────╮
-- │      Database Filter & Search                 │
-- ╰──────────────────────────────────────────────╯
local dbSearchFilter = ""
local dbNoteFilter = "all" -- "all", "mine", "friends"

-- Filter buttons (left side): All | Mine | Friends
local filterButtons = {}
local filterValues = {"all", "mine", "friends"}
local filterLabels = {L["FilterAll"], L["FilterMine"], L["FilterFriends"]}

local function UpdateFilterButtons()
    for i, btn in ipairs(filterButtons) do
        iWR:UpdatePanelNavigation(btn, filterValues[i] == dbNoteFilter)
    end
end

for i = 1, 3 do
    local btn = CreateFrame("Button", nil, notesContainer)
    iWR:StylePanelNavigation(btn, true)
    if i == 1 then
        btn:SetPoint("TOPLEFT", notesContainer, "TOPLEFT", 4, -5)
    else
        btn:SetPoint("LEFT", filterButtons[i - 1], "RIGHT", 2, 0)
    end

    local text = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    text:SetPoint("CENTER", btn, "CENTER", 0, 0)
    text:SetText(filterLabels[i])
    btn:SetSize(math.max(46, math.ceil(text:GetStringWidth()) + 16), 20)
    btn.text = text

    btn:SetScript("OnClick", function()
        dbNoteFilter = filterValues[i]
        UpdateFilterButtons()
        iWR:PopulateDatabase()
    end)

    filterButtons[i] = btn
end

UpdateFilterButtons()

-- Search (right side): magnifying glass + edit box + X button
local dbSearchIcon = notesContainer:CreateTexture(nil, "ARTWORK")
dbSearchIcon:SetSize(15, 15)
dbSearchIcon:SetTexture("Interface\\Icons\\INV_Misc_Spyglass_03")
dbSearchIcon:SetDesaturated(true)
dbSearchIcon:SetVertexColor(0.78, 0.66, 0.43)

local dbSearchBox = CreateFrame("EditBox", nil, notesContainer, "InputBoxTemplate")
iWR:StyleEditBox(dbSearchBox)
dbSearchBox:SetSize(282, 24)
dbSearchBox:SetPoint("TOPRIGHT", notesContainer, "TOPRIGHT", -4, -3)
dbSearchBox:SetAutoFocus(false)
dbSearchBox:SetMaxLetters(40)
dbSearchBox:SetFontObject(GameFontHighlight)
dbSearchBox:SetTextInsets(31, 28, 0, 0)
dbSearchIcon:SetPoint("LEFT", dbSearchBox, "LEFT", 9, 0)

local dbSearchPlaceholder = dbSearchBox:CreateFontString(nil, "ARTWORK", "GameFontDisable")
dbSearchPlaceholder:SetPoint("LEFT", dbSearchBox, "LEFT", 31, 0)
dbSearchPlaceholder:SetPoint("RIGHT", dbSearchBox, "RIGHT", -28, 0)
dbSearchPlaceholder:SetJustifyH("LEFT")
dbSearchPlaceholder:SetText(L["SearchPlaceholder"])

-- Clear button (X) — appears when search has text
local dbSearchClearBtn = CreateFrame("Button", nil, dbSearchBox)
dbSearchClearBtn:SetSize(22, 20)
dbSearchClearBtn:SetPoint("RIGHT", dbSearchBox, "RIGHT", -2, 0)
local dbSearchClearText = dbSearchClearBtn:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
dbSearchClearText:SetPoint("CENTER", 0, 1)
dbSearchClearText:SetText("x")
dbSearchClearText:SetTextColor(0.72, 0.58, 0.36)
dbSearchClearBtn:SetScript("OnEnter", function()
    dbSearchClearText:SetTextColor(1, 0.59, 0.09)
end)
dbSearchClearBtn:SetScript("OnLeave", function()
    dbSearchClearText:SetTextColor(0.72, 0.58, 0.36)
end)
dbSearchClearBtn:Hide()
dbSearchClearBtn:SetScript("OnClick", function()
    dbSearchBox:SetText("")
    dbSearchBox:ClearFocus()
    dbSearchFilter = ""
    iWR:PopulateDatabase()
end)

dbSearchBox:SetScript("OnTextChanged", function(self, userInput)
    local text = self:GetText()
    dbSearchPlaceholder:SetShown(text == "")
    dbSearchClearBtn:SetShown(text ~= "")
    if userInput then
        dbSearchFilter = text:lower()
        iWR:PopulateDatabase()
    end
end)

dbSearchBox:SetScript("OnEscapePressed", function(self)
    self:SetText("")
    self:ClearFocus()
    dbSearchFilter = ""
    iWR:PopulateDatabase()
end)

dbSearchBox:SetScript("OnEnterPressed", function(self)
    self:ClearFocus()
end)

iWR:AttachAutocomplete(dbSearchBox, function()
    local suggestions = {}
    for databaseKey, data in pairs(iWRDatabase or {}) do
        local name = StripColorCodes((type(data) == "table" and data[4]) or databaseKey or "")
        if name ~= "" then
            suggestions[#suggestions + 1] = {
                value = name,
                label = name,
                detail = iWR:GetTypeName(type(data) == "table" and data[2] or 0),
                search = name,
            }
        end
    end
    table.sort(suggestions, function(left, right)
        return left.value:lower() < right.value:lower()
    end)
    return suggestions
end, {
    frameStrata = "DIALOG",
    onSelect = function(entry)
        dbSearchFilter = tostring(entry and entry.value or ""):lower()
        dbSearchPlaceholder:SetShown(dbSearchFilter == "")
        dbSearchClearBtn:SetShown(dbSearchFilter ~= "")
        iWR:PopulateDatabase()
    end,
})

-- Expose for clearing/resetting from DatabaseOpen
function iWR:ClearDatabaseSearch()
    dbSearchFilter = ""
    dbSearchBox:SetText("")
    dbSearchPlaceholder:Show()
    dbSearchClearBtn:Hide()
end

function iWR:ResetDatabaseFilter()
    dbNoteFilter = "all"
    UpdateFilterButtons()
end

-- Group Log container (inside content area)
local groupLogContainer = CreateFrame("Frame", nil, dbContentArea)
groupLogContainer:SetPoint("TOPLEFT", dbPageHeader, "BOTTOMLEFT", 4, -4)
groupLogContainer:SetPoint("BOTTOMRIGHT", dbContentArea, "BOTTOMRIGHT", -5, 5)
groupLogContainer:Hide()

-- Guild Watchlist container (inside content area)
local guildWatchContainer = CreateFrame("Frame", nil, dbContentArea)
guildWatchContainer:SetPoint("TOPLEFT", dbPageHeader, "BOTTOMLEFT", 4, -4)
guildWatchContainer:SetPoint("BOTTOMRIGHT", dbContentArea, "BOTTOMRIGHT", -5, 5)
guildWatchContainer:Hide()

local latestNotesContainer = CreateFrame("Frame", nil, dbContentArea)
latestNotesContainer:SetPoint("TOPLEFT", dbPageHeader, "BOTTOMLEFT", 4, -4)
latestNotesContainer:SetPoint("BOTTOMRIGHT", dbContentArea, "BOTTOMRIGHT", -5, 5)
latestNotesContainer:Hide()

local RefreshLatestNotes
do
    local scroll = CreateFrame("ScrollFrame", nil, latestNotesContainer, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 10, -5)
    scroll:SetPoint("BOTTOMRIGHT", -24, 9)
    iWR.StyleSettingsScroll(scroll)
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(math.max(1, scroll:GetWidth()), 1)
    scroll:SetScrollChild(content)
    scroll:HookScript("OnSizeChanged", function(_, width)
        content:SetWidth(math.max(1, width))
        scroll:UpdateScrollChildRect()
    end)

    local empty = latestNotesContainer:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    empty:SetPoint("TOPLEFT", 20, -14)
    empty:SetTextColor(unpack(iWR.Theme.muted))
    empty:SetText(L["DatabaseLatestNotesEmpty"])

    local rows, rowStep = {}, 44
    local function CreateLatestNoteRow(index)
        local row = CreateFrame("Button", nil, content)
        local y = -(index - 1) * rowStep
        row:SetPoint("TOPLEFT", content, "TOPLEFT", 0, y)
        row:SetPoint("TOPRIGHT", content, "TOPRIGHT", 0, y)
        row:SetHeight(rowStep - 2)
        iWR:StyleDatabaseRow(row, index % 2 == 0 and "header" or "surface", "HIGHLIGHT")

        row.icon = row:CreateTexture(nil, "ARTWORK")
        row.icon:SetSize(22, 22)
        row.icon:SetPoint("LEFT", 11, 0)
        row.metadata = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        row.metadata:SetPoint("TOPRIGHT", -12, -8)
        row.metadata:SetWidth(360)
        row.metadata:SetJustifyH("RIGHT")
        row.metadata:SetWordWrap(false)
        row.metadata:SetTextColor(unpack(iWR.Theme.muted))

        row.name = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        row.name:SetPoint("TOPLEFT", 43, -7)
        row.name:SetPoint("TOPRIGHT", row.metadata, "TOPLEFT", -12, 1)
        row.name:SetJustifyH("LEFT")
        row.name:SetWordWrap(false)
        row.name:SetTextColor(unpack(iWR.Theme.text))
        row.preview = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        row.preview:SetPoint("BOTTOMLEFT", 43, 7)
        row.preview:SetPoint("BOTTOMRIGHT", -12, 6)
        row.preview:SetJustifyH("LEFT")
        row.preview:SetWordWrap(false)
        row.preview:SetTextColor(unpack(iWR.Theme.muted))

        row:SetScript("OnClick", function(self)
            if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
            iWR:ShowDetailWindow(self.note.key, self.note.historyIndex)
        end)
        row:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(self.name:GetText())
            iWR:AddNoteToTooltip(GameTooltip, self.note.text, iWR.Colors[self.note.level] or iWR.Colors.Default)
            GameTooltip:AddLine(L["LeftClickFullNote"], unpack(iWR.Theme.muted))
            GameTooltip:Show()
        end)
        local function HideTooltip(self)
            if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
        end
        row:SetScript("OnLeave", HideTooltip)
        row:SetScript("OnHide", HideTooltip)
        return row
    end

    function RefreshLatestNotes(resetScroll)
        local notes = iWR:GetLatestNotes()
        empty:SetShown(#notes == 0)
        for index, note in ipairs(notes) do
            local row = rows[index]
            if not row then
                row = CreateLatestNoteRow(index)
                rows[index] = row
            end
            row.note = note
            row.icon:SetTexture(iWR:GetIcon(note.level))
            row.name:SetText((StripColorCodes(note.name):gsub("|", "||")))
            row.preview:SetText((iWR:GetNotePreview(note.text, 180):gsub("|", "||")))
            local metadata = {}
            if note.author ~= "" then metadata[#metadata + 1] = (StripColorCodes(note.author):gsub("|", "||")) end
            if note.date ~= "" then metadata[#metadata + 1] = (note.date:gsub("|", "||")) end
            if note.personal then metadata[#metadata + 1] = L["StatusPersonal"] end
            row.metadata:SetText(table.concat(metadata, "  ·  "))
            row:Show()
        end
        for index = #notes + 1, #rows do rows[index]:Hide() end
        content:SetHeight(math.max(1, #notes * rowStep - 2))
        scroll:UpdateScrollChildRect()
        local maxScroll = scroll:GetVerticalScrollRange()
        scroll:SetVerticalScroll(resetScroll and 0 or math.min(scroll:GetVerticalScroll(), maxScroll))
        if scroll.ScrollBar then scroll.ScrollBar:SetShown(maxScroll > 0) end
    end
end

-- ShowDatabaseTab: sidebar-based tab switching
ShowDatabaseTab = function(tabIndex)
    dbActiveTab = tabIndex
    dbPageTitle:SetText(dbSidebarButtons[tabIndex].text:GetText())
    dbPageSubtitle:SetText(({L["DatabaseNotesSummary"], L["DatabaseGroupLogSummary"], L["DatabaseGuildsSummary"], L["DatabaseLatestNotesSummary"]})[tabIndex])
    dbPageHeader:SetHeight(math.max(46, 34 + dbPageSubtitle:GetStringHeight()))
    notesContainer:SetShown(tabIndex == 1)
    groupLogContainer:SetShown(tabIndex == 2)
    guildWatchContainer:SetShown(tabIndex == 3)
    latestNotesContainer:SetShown(tabIndex == 4)
    if tabIndex == 1 then
        if iWR.PopulateDatabase and iWRDatabaseFrame:IsShown() then iWR:PopulateDatabase() end
    elseif tabIndex == 2 then
        iWR:PopulateGroupLog()
    elseif tabIndex == 3 then
        iWR:RefreshGuildWatchlist()
    elseif tabIndex == 4 then
        RefreshLatestNotes(true)
    end
    for i, btn in ipairs(dbSidebarButtons) do
        iWR:UpdatePanelNavigation(btn, i == tabIndex)
    end
end

-- Initialize first tab as active
ShowDatabaseTab(1)

-- Reset to Notes tab (called from DatabaseOpen to always start on Notes)
function iWR:ResetDatabaseTab()
    ShowDatabaseTab(1)
end

-- Notes tab: scrollable frame for database entries
local DB_COL_NAME = 0.40
local DB_COL_LEVEL = 0.16
local DB_COL_NOTE = 0.34
local DB_COL_ACTIONS = 0.10

local dbScrollFrame = CreateFrame("ScrollFrame", nil, notesContainer)
dbScrollFrame:SetPoint("TOPLEFT", notesContainer, "TOPLEFT", 0, -55)
dbScrollFrame:SetPoint("BOTTOMRIGHT", notesContainer, "BOTTOMRIGHT", -16, 45)

-- Create a container for the database entries (this will be scrollable)
local dbContainer = CreateFrame("Frame", nil, dbScrollFrame)
dbContainer:SetSize(dbScrollFrame:GetWidth(), dbScrollFrame:GetHeight())
dbScrollFrame:SetScrollChild(dbContainer)

do
    local bar = CreateFrame("Slider", nil, notesContainer)
    bar:SetOrientation("VERTICAL")
    bar:SetMinMaxValues(0, 0)
    bar:EnableMouse(true)
    bar:Hide()
    dbScrollFrame.ScrollBar = bar
    iWR.StyleSettingsScroll(dbScrollFrame)

    bar:SetScript("OnValueChanged", function(_, offset)
        if dbScrollFrame:GetVerticalScroll() ~= offset then
            dbScrollFrame:SetVerticalScroll(offset)
        end
    end)
    dbScrollFrame:SetScript("OnVerticalScroll", function(_, offset)
        bar:SetValue(offset)
    end)

    local function ScrollDatabase(_, delta)
        bar:SetValue(bar:GetValue() - delta * 68)
    end
    for _, widget in ipairs({ dbScrollFrame, dbContainer, bar }) do
        widget:EnableMouseWheel(true)
        widget:SetScript("OnMouseWheel", ScrollDatabase)
    end
end

local dbListHeader = CreateFrame("Frame", nil, notesContainer)
dbListHeader:SetPoint("BOTTOMLEFT", dbScrollFrame, "TOPLEFT", 0, 3)
dbListHeader:SetPoint("BOTTOMRIGHT", dbScrollFrame, "TOPRIGHT", 0, 3)
dbListHeader:SetHeight(23)
iWR:StyleDatabaseRow(dbListHeader, "header")

local headerWidth = dbContainer:GetWidth()
local function CreateDatabaseHeader(text, width, anchor, offset)
    local label = dbListHeader:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    label:SetPoint("LEFT", dbListHeader, "LEFT", offset + 10, 0)
    label:SetWidth(width - 20)
    label:SetJustifyH(anchor)
    label:SetWordWrap(false)
    label:SetText(text)
    label:SetTextColor(unpack(iWR.Theme.category))
end

local headerOffset = 0
CreateDatabaseHeader(L["PlayerNameHeader"], headerWidth * DB_COL_NAME, "LEFT", headerOffset)
headerOffset = headerOffset + headerWidth * DB_COL_NAME
CreateDatabaseHeader(L["DatabaseRelationshipHeader"] or "Relationship", headerWidth * DB_COL_LEVEL, "LEFT", headerOffset)
headerOffset = headerOffset + headerWidth * DB_COL_LEVEL
CreateDatabaseHeader(L["NoteHeader"], headerWidth * DB_COL_NOTE, "LEFT", headerOffset)
headerOffset = headerOffset + headerWidth * DB_COL_NOTE
CreateDatabaseHeader(L["ActionsHeader"] or "Actions", headerWidth * DB_COL_ACTIONS, "CENTER", headerOffset)

-- ╭──────────────────────────────────────────────────╮
-- │      Create the "Clear All" Database Button      │
-- ╰──────────────────────────────────────────────────╯
local clearDatabaseButton = CreateFrame("Button", nil, notesContainer, "UIPanelButtonTemplate")
iWR.StyleSettingsButton(clearDatabaseButton, true)
clearDatabaseButton:SetText(L["ClearAllButton"])
clearDatabaseButton:SetSize(math.max(100, clearDatabaseButton:GetTextWidth() + 24), 30)
clearDatabaseButton:SetPoint("BOTTOM", notesContainer, "BOTTOM", -60, 10)
clearDatabaseButton:SetScript("OnClick", function()
    -- Confirm before clearing the database
    StaticPopupDialogs["CLEAR_DATABASE_CONFIRM"] = {
        text = iWR.Colors.Red .. L["ClearDBConfirm"],
        button1 = L["Yes"],
        button2 = L["No"],
        OnAccept = function()
            iWRDatabase = {}
            iWR:SaveRulesetStorage()
            print(iWR.Colors.iWR .. L["ClearDBSuccess"])
            iWR:PopulateDatabase()
        end,
        timeout = 0,
        whileDead = true,
        hideOnEscape = true,
        preferredIndex = 3,
    }
    StaticPopup_Show("CLEAR_DATABASE_CONFIRM")
end)

-- ╭─────────────────────────────────────────────╮
-- │      Create the "Share Full DB" Button      │
-- ╰─────────────────────────────────────────────╯
local shareDatabaseButton = CreateFrame("Button", nil, notesContainer, "UIPanelButtonTemplate")
iWR.StyleSettingsButton(shareDatabaseButton)
shareDatabaseButton:SetText(L["WhitelistSyncNow"])
shareDatabaseButton:SetSize(math.max(100, shareDatabaseButton:GetTextWidth() + 24), 30)
shareDatabaseButton:SetPoint("BOTTOM", notesContainer, "BOTTOM", 60, 10)
shareDatabaseButton:SetScript("OnClick", function()
    -- An empty database can still receive notes from the whitelist.
    StaticPopupDialogs["SHARE_DATABASE_CONFIRM"] = {
        text = L["ShareDBConfirm"],
        button1 = L["Yes"],
        button2 = L["No"],
        OnAccept = function()
            -- Function to share the full database
            iWR:SyncWithWhitelist()
            print(iWR.Colors.iWR .. L["ShareDBInitiated"])
        end,
        timeout = 0,
        whileDead = true,
        hideOnEscape = true,
        preferredIndex = 3,
    }
    StaticPopup_Show("SHARE_DATABASE_CONFIRM")
end)

-- ╭─────────────────────────────────────────╮
-- │      Function to Populate Database      │
-- ╰─────────────────────────────────────────╯
local historyRows, historyHeaders = {}, {}

function iWR:PopulateDatabase()
    if not iWRDatabaseFrame:IsShown() then return end
    if dbActiveTab ~= 1 then
        local totalEntries = 0
        for _ in pairs(iWRDatabase) do totalEntries = totalEntries + 1 end
        dbEntryCount:SetText("|cFF808080" .. string.format(L["EntriesCount"], totalEntries) .. "|r")
    end
    if dbActiveTab == 4 then
        RefreshLatestNotes()
        return
    elseif dbActiveTab == 2 then
        self:PopulateGroupLog()
        return
    elseif dbActiveTab ~= 1 then
        return
    end
    local historyRowIndex, historyHeaderIndex = 0, 0

    -- Create sub-containers for columns if they don't already exist
    if not dbContainer.col1 then
        dbContainer.col1 = CreateFrame("Frame", nil, dbContainer)
        dbContainer.col1:SetSize(dbContainer:GetWidth() * DB_COL_NAME, dbContainer:GetHeight())
        dbContainer.col1:SetPoint("TOPLEFT", dbContainer, "TOPLEFT", 0, 0)
    end

    if not dbContainer.col1b then
        dbContainer.col1b = CreateFrame("Frame", nil, dbContainer)
        dbContainer.col1b:SetSize(dbContainer:GetWidth() * DB_COL_LEVEL, dbContainer:GetHeight())
        dbContainer.col1b:SetPoint("TOPLEFT", dbContainer.col1, "TOPRIGHT", 0, 0)
    end

    if not dbContainer.col2 then
        dbContainer.col2 = CreateFrame("Frame", nil, dbContainer)
        dbContainer.col2:SetSize(dbContainer:GetWidth() * DB_COL_NOTE, dbContainer:GetHeight())
        dbContainer.col2:SetPoint("TOPLEFT", dbContainer.col1b, "TOPRIGHT", 0, 0)
    end

    if not dbContainer.col3 then
        dbContainer.col3 = CreateFrame("Frame", nil, dbContainer)
        dbContainer.col3:SetSize(dbContainer:GetWidth() * DB_COL_ACTIONS, dbContainer:GetHeight())
        dbContainer.col3:SetPoint("TOPLEFT", dbContainer.col2, "TOPRIGHT", 0, 0)
    end

    -- Main cells and expanded history rows use separate pools.
    local reusedFrames = { col1 = {}, col1b = {}, col2 = {}, col3 = {} }
    local function resetColumn(column, pool)
        for _, child in ipairs({column:GetChildren()}) do
            child:Hide()
            if child.iWRDatabaseMainCell then
                if child.rowAppearance then child.rowAppearance:Hide() end
                table.insert(pool, child)
            end
        end
    end

    resetColumn(dbContainer.col1, reusedFrames.col1)
    resetColumn(dbContainer.col1b, reusedFrames.col1b)
    resetColumn(dbContainer.col2, reusedFrames.col2)
    resetColumn(dbContainer.col3, reusedFrames.col3)

    -- Categorize entries (with optional search and author filter)
    local categorizedData = {}
    local totalEntries = 0
    local filteredEntries = 0
    for playerName, data in pairs(iWRDatabase) do
        totalEntries = totalEntries + 1
        local includeEntry = true

        -- Apply author filter (Mine/Friends) — uses MyCharacters to include alts
        if dbNoteFilter == "mine" then
            includeEntry = iWR:GetNoteAuthorship(data)
        elseif dbNoteFilter == "friends" then
            local _, fromOthers = iWR:GetNoteAuthorship(data)
            includeEntry = fromOthers
        end

        -- Apply search filter: match player name or note
        if includeEntry and dbSearchFilter ~= "" then
            local nameMatch = playerName:lower():find(dbSearchFilter, 1, true)
            local noteMatch = data[1] and data[1]:lower():find(dbSearchFilter, 1, true)
            local displayMatch = data[4] and StripColorCodes(data[4]):lower():find(dbSearchFilter, 1, true)
            if not nameMatch and not noteMatch and not displayMatch then
                includeEntry = false
            end
        end

        if includeEntry then
            filteredEntries = filteredEntries + 1
            local category = data[2] or "Uncategorized"
            categorizedData[category] = categorizedData[category] or {}
            table.insert(categorizedData[category], { name = playerName, data = data })
        end
    end

    -- Sort categories in the correct order
    local sortedCategories = {}
    for category in pairs(categorizedData) do
        table.insert(sortedCategories, category)
    end
    table.sort(sortedCategories, function(a, b) return a > b end)

    for _, category in ipairs(sortedCategories) do
        table.sort(categorizedData[category], function(a, b)
            return a.name < b.name
        end)
    end

    -- Iterate over categorized data and create or reuse frames
    local yOffset = -2
    local rowIndex = 0
    local rowHeight = 44

    for _, category in ipairs(sortedCategories) do
        if #categorizedData[category] > 0 then
            for _, entry in ipairs(categorizedData[category]) do
                local playerName, data = entry.name, entry.data
                local historyCount = data[10] and #data[10] or 0
                rowIndex = rowIndex + 1
                local isExpanded = historyCount > 0 and iWR.ExpandedEntries[playerName]

                -- Reuse or create frame in Col1 (Type Icon and Player Name)
                local col1Frame = reusedFrames.col1[rowIndex] or CreateFrame("Frame", nil, dbContainer.col1)
                col1Frame.iWRDatabaseMainCell = true
                col1Frame:ClearAllPoints()
                col1Frame:SetSize(dbContainer.col1:GetWidth(), rowHeight)
                col1Frame:SetPoint("TOPLEFT", dbContainer.col1, "TOPLEFT", 0, yOffset)
                col1Frame:Show()
                -- Keep the background behind all four cells so hover spans the whole row.
                local row = col1Frame.rowAppearance
                if not row then
                    row = CreateFrame("Frame", nil, dbContainer)
                    row:SetHeight(rowHeight)
                    col1Frame.rowAppearance = row
                end
                row:ClearAllPoints()
                row:SetPoint("TOPLEFT", dbContainer, "TOPLEFT", 0, yOffset)
                row:SetPoint("TOPRIGHT", dbContainer, "TOPRIGHT", 0, yOffset)
                iWR:StyleDatabaseRow(row, isExpanded and "selected" or (rowIndex % 2 == 0 and "header" or "surface"), "ARTWORK")
                row.databaseHover:Hide()
                row:Show()

                local relationAccent = col1Frame.relationAccent or col1Frame:CreateTexture(nil, "ARTWORK")
                relationAccent:ClearAllPoints()
                relationAccent:SetPoint("LEFT", col1Frame, "LEFT", 1, 0)
                relationAccent:SetSize(2, 24)
                if data[2] > 0 then
                    relationAccent:SetColorTexture(0.32, 0.68, 0.41, 0.84)
                elseif data[2] < 0 then
                    relationAccent:SetColorTexture(0.84, 0.35, 0.27, 0.84)
                else
                    relationAccent:SetColorTexture(0.72, 0.58, 0.28, 0.72)
                end
                relationAccent:Show()
                col1Frame.relationAccent = relationAccent

                if col1Frame.statusDot then col1Frame.statusDot:Hide() end

                local raceToken = data[13] and tostring(data[13]):upper() or nil
                local raceIcon = col1Frame.raceIcon or col1Frame:CreateTexture(nil, "ARTWORK")
                raceIcon:ClearAllPoints()
                raceIcon:SetSize(24, 24)
                raceIcon:SetPoint("LEFT", col1Frame, "LEFT", 10, 0)
                raceIcon:SetTexture(IWR_RACE_ICONS[raceToken] or "Interface\\Icons\\Achievement_General")
                raceIcon:SetAlpha(IWR_RACE_ICONS[raceToken] and 1 or 0.32)
                raceIcon:Show()
                col1Frame.raceIcon = raceIcon

                -- The faction flag is a small badge so identity icons remain readable.
                local factionIcon = col1Frame.factionIcon or col1Frame:CreateTexture(nil, "OVERLAY")
                factionIcon:ClearAllPoints()
                factionIcon:SetSize(11, 11)
                factionIcon:SetPoint("BOTTOMLEFT", raceIcon, "BOTTOMLEFT", -3, -3)
                if data[8] == "Horde" then
                    factionIcon:SetTexture("Interface\\Icons\\INV_BannerPVP_01")
                    factionIcon:Show()
                elseif data[8] == "Alliance" then
                    factionIcon:SetTexture("Interface\\Icons\\INV_BannerPVP_02")
                    factionIcon:Show()
                else
                    factionIcon:Hide()
                end
                col1Frame.factionIcon = factionIcon

                local classToken = GetStoredClassToken(data)
                local classIcon = col1Frame.classIcon or col1Frame:CreateTexture(nil, "ARTWORK")
                classIcon:ClearAllPoints()
                classIcon:SetSize(24, 24)
                classIcon:SetPoint("LEFT", raceIcon, "RIGHT", 5, 0)
                local classCoords = classToken and CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[classToken]
                if classCoords then
                    classIcon:SetTexture("Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES")
                    classIcon:SetTexCoord(unpack(classCoords))
                    classIcon:SetAlpha(1)
                else
                    classIcon:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark")
                    classIcon:SetTexCoord(0, 1, 0, 1)
                    classIcon:SetAlpha(0.32)
                end
                classIcon:Show()
                col1Frame.classIcon = classIcon

                -- Older cached rows may still own the previous relationship icon cluster.
                if col1Frame.iconBorder then col1Frame.iconBorder:Hide() end
                if col1Frame.iconTexture then col1Frame.iconTexture:Hide() end
                if col1Frame.lockIcon then col1Frame.lockIcon:Hide() end

                local playerNameText = col1Frame.playerNameText or col1Frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
                playerNameText:SetFontObject(GameFontHighlight)
                playerNameText:ClearAllPoints()
                playerNameText:SetPoint("TOPLEFT", classIcon, "TOPRIGHT", 9, 1)
                playerNameText:SetPoint("RIGHT", col1Frame, "RIGHT", -8, 0)
                playerNameText:SetJustifyH("LEFT")
                playerNameText:SetWordWrap(false)
                local displayName = data[4]
                local listdisplayName = displayName
                if data[7] and data[7] ~= iWR.CurrentRealm then
                    listdisplayName = displayName .. " (*)"
                    displayName = displayName .. "-" .. data[7]
                end
                local databasekey = playerName

                -- Whisper helper for this row
                local playerFaction = UnitFactionGroup("player")
                local canWhisper = not data[8] or data[8] == "" or data[8] == playerFaction
                local function WhisperPlayer()
                    if not canWhisper then return end
                    local whisperName = StripColorCodes(data[4])
                    if data[7] and data[7] ~= iWR.CurrentRealm then
                        whisperName = whisperName .. "-" .. data[7]
                    end
                    ChatFrame_OpenChat("/w " .. whisperName .. " ")
                end

                playerNameText:SetText(listdisplayName)
                playerNameText:SetTextColor(unpack(iWR.Theme.text))
                col1Frame.playerNameText = playerNameText

                local identityMeta = col1Frame.identityMeta or col1Frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
                identityMeta:ClearAllPoints()
                identityMeta:SetPoint("BOTTOMLEFT", classIcon, "BOTTOMRIGHT", 9, -1)
                identityMeta:SetPoint("RIGHT", col1Frame, "RIGHT", -8, 0)
                identityMeta:SetJustifyH("LEFT")
                identityMeta:SetWordWrap(false)
                local privacyText
                if data[9] then
                    privacyText = "|TInterface\\Icons\\INV_Misc_Key_03:10:10:0:0|t |cFFC7A35A" .. (L["StatusPersonal"] or "Personal") .. "|r"
                else
                    privacyText = StripColorCodes(data[6] or "Shared")
                end
                identityMeta:SetText(privacyText)
                identityMeta:SetTextColor(unpack(iWR.Theme.muted))
                col1Frame.identityMeta = identityMeta

                -- Shared tooltip for all columns
                local function ShowEntryTooltip(owner)
                    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
                    GameTooltip:AddLine(listdisplayName, 1, 1, 1)
                    if data[7] then
                        GameTooltip:AddLine(L["DetailServer"] .. " " .. iWR.Colors.Reset .. data[7], 1, 0.82, 0)
                    end
                    if data[8] and data[8] ~= "" then
                        GameTooltip:AddLine(L["DetailFaction"] .. " " .. iWR.Colors.Reset .. data[8], 1, 0.82, 0)
                    end
                    if raceToken then
                        GameTooltip:AddLine("Race: " .. iWR.Colors.Reset .. raceToken, 1, 0.82, 0)
                    end
                    if classToken then
                        GameTooltip:AddLine("Class: " .. iWR.Colors.Reset .. classToken, 1, 0.82, 0)
                    end
                    local ttSign = data[2] > 0 and "+" or ""
                    local ttColor = iWR.Colors[data[2]] or iWR.Colors.Default
                    GameTooltip:AddLine(L["DetailType"] .. " " .. ttColor .. ttSign .. data[2] .. " — " .. iWR:GetTypeName(data[2]), 1, 0.82, 0)
                    iWR:AddNoteToTooltip(GameTooltip, data[1], ttColor, L["DetailNote"] .. " ")
                    if data[6] then
                        GameTooltip:AddLine(L["DetailAuthor"] .. " " .. data[6], 1, 0.82, 0)
                    end
                    if data[5] then
                        GameTooltip:AddLine(L["DetailDate"] .. " " .. data[5], 1, 0.82, 0)
                    end
                    if data[9] then
                        GameTooltip:AddLine(L["DetailStatus"] .. " " .. iWR.Colors.Gray .. L["StatusPersonal"], 1, 0.82, 0)
                    end
                    if data[10] and #data[10] > 0 then
                        GameTooltip:AddLine("|cFF808080" .. L["LeftClickNotes"] .. "|r", 0.5, 0.5, 0.5)
                        GameTooltip:AddLine(L["ShiftClickFullNote"], 0.5, 0.5, 0.5)
                    else
                        GameTooltip:AddLine(L["LeftClickFullNote"], 0.5, 0.5, 0.5)
                    end
                    if canWhisper then
                        GameTooltip:AddLine("|cFF808080" .. L["RightClickWhisper"] .. "|r", 0.5, 0.5, 0.5)
                    end
                    GameTooltip:Show()
                end

                local function OnEntryClick(_, button)
                    if button == "RightButton" then
                        WhisperPlayer()
                    elseif historyCount > 0 and not IsShiftKeyDown() then
                        iWR.ExpandedEntries[databasekey] = not iWR.ExpandedEntries[databasekey]
                        iWR:PopulateDatabase()
                    else
                        GameTooltip:Hide()
                        iWR:ShowDetailWindow(databasekey)
                    end
                end

                -- Reuse or create frame in Col1b (Level)
                local col1bFrame = reusedFrames.col1b[rowIndex] or CreateFrame("Frame", nil, dbContainer.col1b)
                col1bFrame.iWRDatabaseMainCell = true
                col1bFrame:ClearAllPoints()
                col1bFrame:SetSize(dbContainer.col1b:GetWidth(), rowHeight)
                col1bFrame:SetPoint("TOPLEFT", dbContainer.col1b, "TOPLEFT", 0, yOffset)
                col1bFrame:Show()
                local levelText = col1bFrame.levelText or col1bFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
                levelText:SetFontObject(GameFontHighlight)

                local relationIcon = col1bFrame.relationIcon or col1bFrame:CreateTexture(nil, "OVERLAY")
                relationIcon:ClearAllPoints()
                relationIcon:SetSize(22, 22)
                relationIcon:SetPoint("LEFT", col1bFrame, "LEFT", 11, 0)
                relationIcon:SetTexture(iWR:GetIcon(data[2]) or "Interface\\Icons\\INV_Misc_QuestionMark")
                col1bFrame.relationIcon = relationIcon

                levelText:ClearAllPoints()
                levelText:SetPoint("TOPLEFT", relationIcon, "TOPRIGHT", 7, 2)
                levelText:SetPoint("RIGHT", col1bFrame, "RIGHT", -8, 0)
                levelText:SetJustifyH("LEFT")
                local levelColor = iWR.Colors[data[2]] or iWR.Colors.Default
                local levelSign = data[2] > 0 and "+" or ""
                levelText:SetText(levelColor .. iWR:GetTypeName(data[2]))
                col1bFrame.levelText = levelText

                local scoreText = col1bFrame.scoreText or col1bFrame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
                scoreText:ClearAllPoints()
                scoreText:SetPoint("BOTTOMLEFT", relationIcon, "BOTTOMRIGHT", 7, -1)
                scoreText:SetPoint("RIGHT", col1bFrame, "RIGHT", -8, 0)
                scoreText:SetJustifyH("LEFT")
                scoreText:SetText(levelSign .. data[2])
                scoreText:SetTextColor(unpack(iWR.Theme.muted))
                col1bFrame.scoreText = scoreText

                -- Reuse or create frame in Col2 (Notes)
                local col2Frame = reusedFrames.col2[rowIndex] or CreateFrame("Frame", nil, dbContainer.col2)
                col2Frame.iWRDatabaseMainCell = true
                col2Frame:ClearAllPoints()
                col2Frame:SetSize(dbContainer.col2:GetWidth(), rowHeight)
                col2Frame:SetPoint("TOPLEFT", dbContainer.col2, "TOPLEFT", 0, yOffset)
                col2Frame:Show()

                local noteText = col2Frame.noteText or col2Frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
                noteText:ClearAllPoints()
                noteText:SetPoint("TOPLEFT", col2Frame, "TOPLEFT", 10, -9)
                noteText:SetPoint("RIGHT", col2Frame, "RIGHT", -8, 0)
                noteText:SetJustifyH("LEFT")
                noteText:SetWordWrap(false)
                local maxNoteLen = math.max(24, math.floor((dbContainer.col2:GetWidth() - 20) / 6))
                local truncatedNote = iWR:GetNotePreview(data[1], maxNoteLen):gsub("|", "||")
                noteText:SetText(truncatedNote ~= "" and truncatedNote or (L["DatabaseNoteEmpty"] or "No written note"))
                noteText:SetTextColor(unpack(truncatedNote ~= "" and iWR.Theme.text or iWR.Theme.muted))
                col2Frame.noteText = noteText

                local noteMeta = col2Frame.noteMeta or col2Frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
                noteMeta:ClearAllPoints()
                noteMeta:SetPoint("BOTTOMLEFT", col2Frame, "BOTTOMLEFT", 10, 8)
                noteMeta:SetPoint("RIGHT", col2Frame, "RIGHT", -8, 0)
                noteMeta:SetJustifyH("LEFT")
                noteMeta:SetWordWrap(false)
                local historyText = historyCount > 0 and string.format(L["NotesCount"], historyCount + 1)
                    or (L["DatabaseSingleNote"] or "1 note")
                local dateText = data[5] and data[5] ~= "" and ("  ·  " .. data[5]) or ""
                noteMeta:SetText(historyText .. dateText)
                noteMeta:SetTextColor(unpack(iWR.Theme.muted))
                col2Frame.noteMeta = noteMeta

                -- Reuse or create frame in Col3 (Buttons)
                local col3Frame = reusedFrames.col3[rowIndex] or CreateFrame("Frame", nil, dbContainer.col3)
                col3Frame.iWRDatabaseMainCell = true
                col3Frame:ClearAllPoints()
                col3Frame:SetSize(dbContainer.col3:GetWidth(), rowHeight)
                col3Frame:SetPoint("TOPLEFT", dbContainer.col3, "TOPLEFT", 0, yOffset)
                col3Frame:Show()

                local editButton = col3Frame.editButton or CreateFrame("Button", nil, col3Frame)
                iWR.StyleSettingsButton(editButton)
                editButton:ClearAllPoints()
                editButton:SetSize(24, 24)
                editButton:SetPoint("CENTER", col3Frame, "CENTER", -14, 0)
                local editIcon = editButton.icon or editButton:CreateTexture(nil, "ARTWORK")
                editIcon:ClearAllPoints()
                editIcon:SetSize(16, 16)
                editIcon:SetPoint("CENTER")
                editIcon:SetTexture("Interface\\Icons\\INV_Misc_Note_05")
                editButton.icon = editIcon
                editButton:SetScript("OnEnter", function(self)
                    row.databaseHover:Show()
                    GameTooltip:SetOwner(self, "ANCHOR_TOP")
                    GameTooltip:AddLine(L["EditButton"] or "Edit", 1, 0.82, 0)
                    GameTooltip:AddLine(listdisplayName, 0.75, 0.75, 0.75)
                    GameTooltip:Show()
                end)
                editButton:SetScript("OnLeave", function()
                    row.databaseHover:Hide()
                    GameTooltip:Hide()
                end)
                editButton:SetScript("OnClick", function()
                    -- Check if databaseKey[7] matches the current realm
                    if data[7] == iWR.CurrentRealm then
                        -- Open with data[4]
                        iWR:MenuOpen(data[4])
                        if data[1] ~= "" or data[1] ~= nil then
                            iWRNoteInput:SetText(data[1])
                        end
                    else
                        -- Open with data[4] concatenated with "-" and data[7]
                        iWR:MenuOpen(data[4] .. "-" .. data[7])
                        if data[1] ~= "" or data[1] ~= nil then
                            iWRNoteInput:SetText(data[1])
                        end
                    end
                    -- Close the database menu
                    iWR:DatabaseClose()
                end)
                col3Frame.editButton = editButton

                local removeButton = col3Frame.removeButton or CreateFrame("Button", nil, col3Frame)
                iWR.StyleSettingsButton(removeButton, true)
                removeButton:ClearAllPoints()
                removeButton:SetSize(24, 24)
                removeButton:SetPoint("CENTER", col3Frame, "CENTER", 14, 0)
                local removeIcon = removeButton.icon or removeButton:CreateTexture(nil, "ARTWORK")
                removeIcon:ClearAllPoints()
                removeIcon:SetSize(16, 16)
                removeIcon:SetPoint("CENTER")
                removeIcon:SetTexture("Interface\\Buttons\\UI-GroupLoot-Pass-Up")
                removeButton.icon = removeIcon
                removeButton:SetScript("OnEnter", function(self)
                    row.databaseHover:Show()
                    GameTooltip:SetOwner(self, "ANCHOR_TOP")
                    GameTooltip:AddLine(L["RemoveButton"] or "Remove", 1, 0.35, 0.25)
                    GameTooltip:AddLine(listdisplayName, 0.75, 0.75, 0.75)
                    GameTooltip:Show()
                end)
                removeButton:SetScript("OnLeave", function()
                    row.databaseHover:Hide()
                    GameTooltip:Hide()
                end)
                removeButton:SetScript("OnClick", function()
                    local removeText
                    if iWRDatabase[databasekey][7] ~= iWR.CurrentRealm then
                        removeText = iWR.Colors.iWR .. string.format(L["RemoveConfirmCrossRealm"], iWRDatabase[databasekey][4], iWRDatabase[databasekey][7])
                    else
                        removeText = iWR.Colors.iWR .. string.format(L["RemoveConfirmSameRealm"], iWRDatabase[databasekey][4])
                    end
                    StaticPopupDialogs["REMOVE_PLAYER_CONFIRM"] = {
                        text = removeText,
                        button1 = L["Yes"],
                        button2 = L["No"],
                        OnAccept = function()
                            local entry = iWRDatabase[databasekey]
                            local wasPersonal = entry and entry[9]
                            -- Tombstone all note timestamps so they don't return via sync
                            if entry then
                                iWR:TombstoneEntireEntry(databasekey, entry)
                            end
                            print(L["CharNoteStart"] .. entry[4] .. L["CharNoteRemoved"])
                            iWRDatabase[databasekey] = nil
                            iWR.ExpandedEntries[databasekey] = nil
                            iWR:PopulateDatabase()
                            if not wasPersonal then
                                iWR:SendRemoveRequestToWhitelist(databasekey)
                            end
                        end,
                        timeout = 0,
                        whileDead = true,
                        hideOnEscape = true,
                        preferredIndex = 3,
                    }
                    StaticPopup_Show("REMOVE_PLAYER_CONFIRM")
                end)
                col3Frame.removeButton = removeButton

                local function OnCellEnter(cell)
                    row.databaseHover:Show()
                    ShowEntryTooltip(cell)
                end
                local function OnCellLeave()
                    row.databaseHover:Hide()
                    GameTooltip:Hide()
                end
                for _, cell in ipairs({ col1Frame, col1bFrame, col2Frame, col3Frame }) do
                    cell:EnableMouse(true)
                    cell:SetScript("OnEnter", OnCellEnter)
                    cell:SetScript("OnLeave", OnCellLeave)
                    cell:SetScript("OnMouseDown", OnEntryClick)
                end
                col3Frame:SetScript("OnMouseDown", function(self, button)
                    if button == "RightButton" then
                        WhisperPlayer()
                    end
                end)

                yOffset = yOffset - rowHeight - 2

                -- Expand/collapse sub-rows for note history
                if isExpanded then
                    local fullWidth = dbContainer:GetWidth()
                    local capturedDbKey = databasekey

                    -- Helper to create a history sub-row
                    local function CreateHistoryRow(noteText, noteLevel, noteDate, noteAuthor, notePersonal, historyIndex, removeFunc)
                        historyRowIndex = historyRowIndex + 1
                        local subRow = historyRows[historyRowIndex]
                        if not subRow then
                            subRow = CreateFrame("Frame", nil, dbContainer.col1)
                            historyRows[historyRowIndex] = subRow
                            subRow.authorFs = subRow:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
                            subRow.levelFs = subRow:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
                            subRow.noteFs = subRow:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
                            subRow.dateFs = subRow:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
                            subRow.removeButton = CreateFrame("Button", nil, subRow)
                            iWR.StyleSettingsButton(subRow.removeButton, true)
                            subRow.removeButton.caption = subRow.removeButton:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
                            subRow.removeButton.caption:SetPoint("CENTER")
                        end
                        subRow:SetSize(fullWidth, 26)
                        subRow:ClearAllPoints()
                        subRow:SetPoint("TOPLEFT", dbContainer.col1, "TOPLEFT", 0, yOffset)
                        subRow:Show()

                        iWR:StyleDatabaseRow(subRow, "surfaceRaised", "ARTWORK", 14)
                        subRow.databaseHover:Hide()

                        -- Author
                        local authorFs = subRow.authorFs
                        authorFs:ClearAllPoints()
                        authorFs:SetPoint("LEFT", subRow, "LEFT", 25, 0)
                        authorFs:SetWidth(dbContainer.col1:GetWidth() - 32)
                        authorFs:SetTextColor(unpack(iWR.Theme.muted))
                        authorFs:SetJustifyH("LEFT")
                        authorFs:SetWordWrap(false)
                        local authorText = noteAuthor or ""
                        if notePersonal == true then
                            authorText = authorText .. "  |TInterface\\Icons\\INV_Misc_Key_03:10:10:0:0|t |cFFC7A35A"
                                .. (L["StatusPersonal"] or "Personal") .. "|r"
                        end
                        authorFs:SetText(authorText)

                        -- Level
                        local lvlSign = noteLevel > 0 and "+" or ""
                        local lvlColor = iWR.Colors[noteLevel] or iWR.Colors.Default
                        local levelFs = subRow.levelFs
                        levelFs:ClearAllPoints()
                        levelFs:SetPoint("LEFT", subRow, "LEFT", dbContainer.col1:GetWidth() + 11, 0)
                        levelFs:SetText(lvlColor .. lvlSign .. noteLevel .. "|r")

                        -- Note
                        local noteFs = subRow.noteFs
                        noteFs:ClearAllPoints()
                        noteFs:SetPoint("LEFT", subRow, "LEFT", dbContainer.col1:GetWidth() + dbContainer.col1b:GetWidth() + 10, 0)
                        noteFs:SetJustifyH("LEFT")
                        noteFs:SetWordWrap(false)
                        noteFs:SetText((iWR:GetNotePreview(noteText, 80):gsub("|", "||")))
                        noteFs:SetTextColor(unpack(iWR.Theme.text))

                        -- Date
                        local dateFs = subRow.dateFs
                        dateFs:ClearAllPoints()
                        dateFs:SetPoint("RIGHT", subRow, "RIGHT", -33, 0)
                        dateFs:SetWidth(78)
                        dateFs:SetJustifyH("RIGHT")
                        dateFs:SetWordWrap(false)
                        dateFs:SetTextColor(unpack(iWR.Theme.muted))
                        dateFs:SetText(noteDate or "")
                        noteFs:SetPoint("RIGHT", dateFs, "LEFT", -9, 0)

                        subRow:EnableMouse(true)
                        subRow:SetScript("OnEnter", function(self)
                            self.databaseHover:Show()
                            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                            local typeName = iWR:GetTypeName(noteLevel) or ""
                            GameTooltip:AddLine(lvlColor .. lvlSign .. noteLevel .. " - " .. typeName, 1, 1, 1)
                            iWR:AddNoteToTooltip(GameTooltip, noteText, lvlColor)
                            if noteAuthor and noteAuthor ~= "" then
                                GameTooltip:AddLine(L["DetailAuthor"] .. " " .. noteAuthor, 0.5, 0.5, 0.5)
                            end
                            if noteDate and noteDate ~= "" then
                                GameTooltip:AddLine(L["DetailDate"] .. " " .. noteDate, 0.5, 0.5, 0.5)
                            end
                            if notePersonal == true then
                                GameTooltip:AddLine(L["DetailStatus"] .. " |cFFC7A35A"
                                    .. (L["StatusPersonal"] or "Personal") .. "|r", 1, 0.82, 0)
                            end
                            GameTooltip:AddLine(L["LeftClickFullNote"], 0.5, 0.5, 0.5)
                            GameTooltip:Show()
                        end)
                        subRow:SetScript("OnLeave", function(self)
                            self.databaseHover:Hide()
                            GameTooltip:Hide()
                        end)
                        subRow:SetScript("OnMouseUp", function(_, button)
                            if button == "LeftButton" then
                                GameTooltip:Hide()
                                iWR:ShowDetailWindow(capturedDbKey, historyIndex)
                            end
                        end)

                        -- Remove "x" button (far right)
                        local xBtn = subRow.removeButton
                        xBtn:SetSize(18, 18)
                        xBtn:ClearAllPoints()
                        xBtn:SetPoint("RIGHT", subRow, "RIGHT", -8, 0)
                        local xFs = xBtn.caption
                        xFs:SetText(iWR.Colors.Gray .. "x")
                        xBtn:SetScript("OnEnter", function() xFs:SetText("|cFFFF4444x") end)
                        xBtn:SetScript("OnLeave", function() xFs:SetText(iWR.Colors.Gray .. "x") end)
                        xBtn:SetScript("OnClick", function()
                            StaticPopupDialogs["IWR_REMOVE_HISTORY_NOTE"] = {
                                text = iWR.Colors.iWR .. L["RemoveNoteConfirm"],
                                button1 = L["Yes"],
                                button2 = L["No"],
                                OnAccept = removeFunc,
                                timeout = 0,
                                whileDead = true,
                                hideOnEscape = true,
                                preferredIndex = 3,
                            }
                            StaticPopup_Show("IWR_REMOVE_HISTORY_NOTE")
                        end)

                        yOffset = yOffset - 26
                    end

                    -- Header row: "Notes for [PlayerName]"
                    historyHeaderIndex = historyHeaderIndex + 1
                    local headerRow = historyHeaders[historyHeaderIndex]
                    if not headerRow then
                        headerRow = CreateFrame("Frame", nil, dbContainer.col1)
                        historyHeaders[historyHeaderIndex] = headerRow
                        headerRow.caption = headerRow:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
                    end
                    headerRow:SetSize(fullWidth, 23)
                    headerRow:ClearAllPoints()
                    headerRow:SetPoint("TOPLEFT", dbContainer.col1, "TOPLEFT", 0, yOffset)
                    headerRow:Show()

                    iWR:StyleDatabaseRow(headerRow, "control", nil, 14)

                    local headerText = headerRow.caption
                    headerText:SetPoint("LEFT", headerRow, "LEFT", 25, 0)
                    headerText:SetPoint("RIGHT", headerRow, "RIGHT", -10, 0)
                    headerText:SetJustifyH("LEFT")
                    headerText:SetWordWrap(false)
                    headerText:SetTextColor(unpack(iWR.Theme.category))
                    headerText:SetText(L["NotesHistory"] .. "  ·  " .. StripColorCodes(data[4] or "") .. " " .. string.format(L["NotesCount"], historyCount + 1))
                    yOffset = yOffset - 23

                    -- Latest note (current, from fields [1]-[6]) — with remove that promotes next
                    CreateHistoryRow(data[1] or "", data[2] or 0, data[5] or "", data[6] or "", data[9] == true, nil, function()
                        local entry = iWRDatabase[capturedDbKey]
                        if entry then
                            -- Tombstone the deleted note's timestamp
                            if entry[3] then
                                entry[11] = entry[11] or {}
                                entry[11][entry[3]] = true
                            end
                            if entry[10] and #entry[10] > 0 then
                                -- Promote the most recent history entry to current
                                local promoted = table.remove(entry[10], #entry[10])
                                entry[1] = promoted[1] -- note
                                entry[2] = promoted[2] -- level
                                entry[3] = promoted[3] -- timestamp
                                entry[5] = promoted[4] -- date
                                entry[6] = promoted[5] -- author
                                entry[9] = promoted[6] == true and true or nil -- personal flag
                                if #entry[10] == 0 then entry[10] = nil end
                            else
                                -- Only one note left, remove entire entry
                                iWRDatabase[capturedDbKey] = nil
                                iWR.ExpandedEntries[capturedDbKey] = nil
                            end
                            iWR:PopulateDatabase()
                            iWR:UpdateTargetFrame()
                        end
                    end)

                    -- History entries (oldest to newest = bottom to top)
                    for hi = #data[10], 1, -1 do
                        local h = data[10][hi]
                        local capturedHi = hi
                        local capturedTimestamp = h[3]
                        CreateHistoryRow(h[1] or "", h[2] or 0, h[4] or "", h[5] or "", h[6] == true, capturedHi, function()
                            local entry = iWRDatabase[capturedDbKey]
                            if entry and entry[10] then
                                -- Tombstone the deleted note's timestamp
                                if capturedTimestamp then
                                    entry[11] = entry[11] or {}
                                    entry[11][capturedTimestamp] = true
                                end
                                table.remove(entry[10], capturedHi)
                                if #entry[10] == 0 then entry[10] = nil end
                            end
                            iWR:PopulateDatabase()
                        end)
                    end
                    yOffset = yOffset - 4
                end
            end
        end
    end
    for index = historyRowIndex + 1, #historyRows do
        local row = historyRows[index]
        row:SetScript("OnEnter", nil)
        row:SetScript("OnLeave", nil)
        row:SetScript("OnMouseUp", nil)
        row.removeButton:SetScript("OnClick", nil)
        row.authorFs:SetText("")
        row.levelFs:SetText("")
        row.noteFs:SetText("")
        row.dateFs:SetText("")
    end
    for index = historyHeaderIndex + 1, #historyHeaders do
        historyHeaders[index].caption:SetText("")
    end
    dbContainer:SetHeight(math.abs(yOffset))
    local maxScroll = math.max(0, dbContainer:GetHeight() - dbScrollFrame:GetHeight())
    local bar = dbScrollFrame.ScrollBar
    bar:SetMinMaxValues(0, maxScroll)
    if dbScrollFrame:GetVerticalScroll() > maxScroll then
        dbScrollFrame:SetVerticalScroll(maxScroll)
    end
    bar:SetValue(dbScrollFrame:GetVerticalScroll())
    bar:SetShown(maxScroll > 0)

    -- Update entry count in sidebar
    if dbSearchFilter ~= "" or dbNoteFilter ~= "all" then
        dbEntryCount:SetText("|cFF808080" .. string.format(L["EntriesFiltered"], filteredEntries, totalEntries) .. "|r")
    else
        dbEntryCount:SetText("|cFF808080" .. string.format(L["EntriesCount"], totalEntries) .. "|r")
    end
end

-- ╭─────────────────────────────────────────────────╮
-- │      Group Log Tab: UI & PopulateGroupLog       │
-- ╰─────────────────────────────────────────────────╯

-- Scroll frame for group log entries (mouse-wheel only; no visual scrollbar).
local glScrollFrame = CreateFrame("ScrollFrame", nil, groupLogContainer)
glScrollFrame:SetPoint("TOPLEFT", groupLogContainer, "TOPLEFT", 0, 0)
glScrollFrame:SetPoint("BOTTOMRIGHT", groupLogContainer, "BOTTOMRIGHT", 0, 45)

local glContainer = CreateFrame("Frame", nil, glScrollFrame)
glContainer:SetSize(glScrollFrame:GetWidth(), glScrollFrame:GetHeight())
glScrollFrame:SetScrollChild(glContainer)

local function ScrollGroupLog(delta)
    local current = glScrollFrame:GetVerticalScroll()
    local maximum = math.max(0, glContainer:GetHeight() - glScrollFrame:GetHeight())
    glScrollFrame:SetVerticalScroll(math.max(0, math.min(maximum, current - (delta * 68))))
end

glScrollFrame:EnableMouseWheel(true)
glScrollFrame:SetScript("OnMouseWheel", function(_, delta) ScrollGroupLog(delta) end)
glContainer:EnableMouseWheel(true)
glContainer:SetScript("OnMouseWheel", function(_, delta) ScrollGroupLog(delta) end)

-- Empty state text
local glEmptyText = groupLogContainer:CreateFontString(nil, "OVERLAY", "GameFontDisable")
glEmptyText:SetPoint("CENTER", groupLogContainer, "CENTER", 0, 20)
glEmptyText:SetText(L["GroupLogEmpty"] or "No players logged yet. Group up and they'll appear here!")
glEmptyText:SetWidth(400)
glEmptyText:Hide()

-- Clear Log button
local clearLogButton = CreateFrame("Button", nil, groupLogContainer, "UIPanelButtonTemplate")
iWR.StyleSettingsButton(clearLogButton, true)
clearLogButton:SetSize(100, 30)
clearLogButton:SetPoint("BOTTOM", groupLogContainer, "BOTTOM", 0, 10)
clearLogButton:SetText(L["GroupLogClearAll"] or "Clear Log")
clearLogButton:SetScript("OnClick", function()
    StaticPopupDialogs["IWR_CLEAR_GROUP_LOG"] = {
        text = L["GroupLogClearConfirm"] or "Are you sure you want to clear the entire group log?",
        button1 = "Yes",
        button2 = "No",
        OnAccept = function()
            iWR:ClearGroupLog()
            iWR:PopulateGroupLog()
            print(iWR.Colors.iWR .. (L["GroupLogCleared"] or "[iWR]: Group log cleared."))
        end,
        timeout = 0,
        whileDead = true,
        hideOnEscape = true,
        preferredIndex = 3,
    }
    StaticPopup_Show("IWR_CLEAR_GROUP_LOG")
end)

-- Reusable row frames for group log
local glRowCache = {}
local glExpanded = setmetatable({}, { __mode = "k" })
local GROUP_LOG_ROW_HEIGHT = 34
local GROUP_LOG_VISIT_HEIGHT = 18

local function SetGroupLogHeight(height)
    glContainer:SetHeight(math.max(1, height))
    local maxScroll = math.max(0, glContainer:GetHeight() - glScrollFrame:GetHeight())
    if glScrollFrame:GetVerticalScroll() > maxScroll then
        glScrollFrame:SetVerticalScroll(maxScroll)
    end
end

local function LayoutGroupLogRow(row)
    local entry = row.groupEntry
    local expanded = glExpanded[entry] == true
    local height = GROUP_LOG_ROW_HEIGHT
    if expanded then
        if not row.visitContent then
            row.visitContent = CreateFrame("Frame", nil, row)
            row.visitContent:SetAllPoints(row)
            local guide = row.visitContent:CreateTexture(nil, "ARTWORK")
            guide:SetPoint("TOPLEFT", row, "TOPLEFT", 15, -39)
            guide:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 15, 6)
            guide:SetWidth(1)
            guide:SetColorTexture(unpack(iWR.Theme.borderStrong))
        end
        local visits = entry.visits
        local visitCount = visits and #visits or 0
        if row.renderedVisits ~= visits or row.renderedCount ~= visitCount then
            local lines = iWR:GetGroupLogVisitLines(entry)
            for index, text in ipairs(lines) do
                local line = row.visitLines[index]
                if not line then
                    line = row.visitContent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                    local top = -38 - (index - 1) * GROUP_LOG_VISIT_HEIGHT
                    line:SetPoint("TOPLEFT", row, "TOPLEFT", 34, top)
                    line:SetPoint("TOPRIGHT", row, "TOPRIGHT", -12, top)
                    line:SetHeight(GROUP_LOG_VISIT_HEIGHT)
                    line:SetJustifyH("LEFT")
                    line:SetJustifyV("MIDDLE")
                    line:SetWordWrap(false)
                    line:SetMaxLines(1)
                    line:SetTextColor(unpack(iWR.Theme.muted))
                    row.visitLines[index] = line
                end
                line:SetText(text)
                line:Show()
            end
            for index = #lines + 1, #row.visitLines do row.visitLines[index]:Hide() end
            row.renderedVisits, row.renderedCount = visits, visitCount
        end
        height = height + visitCount * GROUP_LOG_VISIT_HEIGHT + 10
    end
    if row.visitContent then row.visitContent:SetShown(expanded) end
    row.expandText:SetText(expanded and "-" or "+")
    iWR:StyleDatabaseRow(row, expanded and "surfaceRaised" or row.listTone, "ARTWORK")
    if row:GetHeight() ~= height then row:SetHeight(height) end
    return height
end

function iWR:PopulateGroupLog()
    if not iWRMemory or not iWRMemory.GroupLog then return end
    self:PruneGroupLog()

    local entries = iWRMemory.GroupLog
    local totalEntries = #entries

    local contentHeight = 5
    local displayIndex = 0

    -- Display in reverse order (newest first), skip players already in database
    for i = totalEntries, 1, -1 do
        local entry = entries[i]
        if not entry then break end

        -- Skip players that already have a note in the database
        local databaseKey = iWR:GetPlayerDatabaseKey(entry.name, entry.realm)
        if iWRDatabase[databaseKey] then
            -- Player already has a note, don't show in Group Log
        else

        displayIndex = displayIndex + 1

        -- Reuse or create row frame
        local row = glRowCache[displayIndex]
        if not row then
            row = CreateFrame("Frame", nil, glContainer)
            -- The following rows move with this one when its height changes.
            local previous = glRowCache[displayIndex - 1]
            row:SetPoint("TOPLEFT", previous or glContainer, previous and "BOTTOMLEFT" or "TOPLEFT", 0, previous and 0 or -5)
            row:SetPoint("TOPRIGHT", previous or glContainer, previous and "BOTTOMRIGHT" or "TOPRIGHT", 0, previous and 0 or -5)
            row:EnableMouse(true)

            local expand = CreateFrame("Button", nil, row)
            iWR.StyleSettingsButton(expand)
            expand:SetSize(20, 20)
            expand:SetPoint("TOPLEFT", row, "TOPLEFT", 6, -7)
            local expandText = expand:CreateFontString(nil, "OVERLAY", "GameFontNormal")
            expandText:SetPoint("CENTER")
            row.expand, row.expandText = expand, expandText
            expand:SetScript("OnClick", function()
                local current = row.groupEntry
                if not current then return end
                glExpanded[current] = not glExpanded[current] or nil
                local oldHeight = row:GetHeight()
                local newHeight = LayoutGroupLogRow(row)
                SetGroupLogHeight(glContainer:GetHeight() + newHeight - oldHeight)
            end)

            row.visitLines = {}

            -- Race and class icons
            local raceIcon = row:CreateTexture(nil, "ARTWORK")
            raceIcon:SetSize(20, 20)
            raceIcon:SetPoint("TOPLEFT", row, "TOPLEFT", 34, -7)
            row.raceIcon = raceIcon

            local classIcon = row:CreateTexture(nil, "ARTWORK")
            classIcon:SetSize(20, 20)
            classIcon:SetPoint("LEFT", raceIcon, "RIGHT", 4, 0)
            classIcon:SetTexture("Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES")
            row.classIcon = classIcon

            -- Player name
            local nameText = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
            nameText:SetPoint("LEFT", classIcon, "RIGHT", 8, 0)
            nameText:SetWidth(180)
            nameText:SetJustifyH("LEFT")
            nameText:SetWordWrap(false)
            row.nameText = nameText

            -- Show the latest dungeon, or the latest zone if no dungeon was visited.
            local zoneText = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
            zoneText:SetPoint("LEFT", nameText, "RIGHT", 12, 0)
            zoneText:SetJustifyH("LEFT")
            zoneText:SetWordWrap(false)
            zoneText:SetTextColor(unpack(iWR.Theme.text))
            row.zoneText = zoneText

            -- Date
            local dateText = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
            dateText:SetWidth(90)
            dateText:SetJustifyH("RIGHT")
            dateText:SetWordWrap(false)
            dateText:SetTextColor(unpack(iWR.Theme.muted))
            row.dateText = dateText

            -- Add Note button
            local editBtn = CreateFrame("Button", nil, row)
            iWR.StyleSettingsButton(editBtn)
            editBtn:SetSize(24, 24)
            local editIcon = editBtn:CreateTexture(nil, "ARTWORK")
            editIcon:SetSize(16, 16)
            editIcon:SetPoint("CENTER")
            editIcon:SetTexture("Interface\\Icons\\INV_Misc_Note_05")
            row.editBtn = editBtn

            -- Dismiss button
            local dismissBtn = CreateFrame("Button", nil, row)
            iWR.StyleSettingsButton(dismissBtn, true)
            dismissBtn:SetSize(24, 24)
            local dismissIcon = dismissBtn:CreateTexture(nil, "ARTWORK")
            dismissIcon:SetSize(16, 16)
            dismissIcon:SetPoint("CENTER")
            dismissIcon:SetTexture("Interface\\Buttons\\UI-GroupLoot-Pass-Up")

            -- Anchor from the right: dismiss first, then editBtn to its left
            dismissBtn:SetPoint("TOPRIGHT", row, "TOPRIGHT", -8, -5)
            editBtn:SetPoint("RIGHT", dismissBtn, "LEFT", -4, 0)
            dateText:SetPoint("RIGHT", editBtn, "LEFT", -12, 0)
            zoneText:SetPoint("RIGHT", dateText, "LEFT", -12, 0)
            row.dismissBtn = dismissBtn

            glRowCache[displayIndex] = row
        end

        row.groupEntry = entry
        row.listTone = displayIndex % 2 == 0 and "header" or "surface"
        contentHeight = contentHeight + LayoutGroupLogRow(row)
        row.databaseHover:Hide()

        local raceToken = entry.race and tostring(entry.race):upper() or nil
        row.raceIcon:SetTexture(IWR_RACE_ICONS[raceToken] or "Interface\\Icons\\Achievement_General")
        row.raceIcon:SetAlpha(IWR_RACE_ICONS[raceToken] and 1 or 0.32)

        -- Set class icon using CLASS_ICON_TCOORDS
        local classToken = entry.class or "UNKNOWN"
        local tcoords = CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[classToken]
        if tcoords then
            row.classIcon:SetTexture("Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES")
            row.classIcon:SetTexCoord(unpack(tcoords))
            row.classIcon:SetAlpha(1)
            row.classIcon:Show()
        else
            row.classIcon:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark")
            row.classIcon:SetTexCoord(0, 1, 0, 1)
            row.classIcon:SetAlpha(0.32)
            row.classIcon:Show()
        end

        -- Player name with class color
        local classColor = RAID_CLASS_COLORS and RAID_CLASS_COLORS[classToken]
        local nameColor = classColor and ("|c" .. classColor.colorStr) or iWR.Colors.Default
        row.nameText:SetText(nameColor .. entry.name)

        local summaryLocation = iWR:GetGroupLogSummary(entry)
        row.zoneText:SetText(summaryLocation)

        -- Date
        row.dateText:SetText(entry.date or "")

        -- Tooltip on hover
        local capturedEntry = entry
        row:SetScript("OnEnter", function(self)
            self.databaseHover:Show()
            GameTooltip:SetOwner(self, "ANCHOR_CURSOR")
            GameTooltip:AddLine(nameColor .. capturedEntry.name .. "-" .. capturedEntry.realm, 1, 1, 1)
            if capturedEntry.race and capturedEntry.race ~= "" then
                local raceName = capturedEntry.race:upper() == "SCOURGE" and "Undead" or capturedEntry.race
                GameTooltip:AddLine("Race: " .. raceName, 0.75, 0.75, 0.75)
            end
            if capturedEntry.class and capturedEntry.class ~= "" then
                GameTooltip:AddLine("Class: " .. capturedEntry.class, 0.75, 0.75, 0.75)
            end
            GameTooltip:AddLine(L["DetailZone"] .. " " .. (summaryLocation ~= "" and summaryLocation or L["UnknownDate"]), 1, 0.82, 0)
            if capturedEntry.isInstance then
                GameTooltip:AddLine(L["DetailInstanceType"] .. " " .. (capturedEntry.instanceType or "none"), 1, 0.82, 0)
            end
            GameTooltip:AddLine(L["DetailDate"] .. " " .. (capturedEntry.date or ""), 1, 0.82, 0)
            GameTooltip:AddLine("Expand to see this group session's zones and dungeon visits.", 0.75, 0.75, 0.75, true)
            GameTooltip:Show()
        end)
        row:SetScript("OnLeave", function(self)
            self.databaseHover:Hide()
            GameTooltip:Hide()
        end)

        -- Add Note opens the editor with this player's latest dungeon or raid.
        local capturedName = entry.name
        local capturedRealm = entry.realm
        local capturedClass = entry.class
        local capturedRace = entry.race
        row.editBtn:SetScript("OnClick", function()
            local menuName
            if capturedRealm == iWR.CurrentRealm then
                menuName = capturedName
            else
                menuName = capturedName .. "-" .. capturedRealm
            end
            local _, instance = iWR:GetGroupLogSummary(capturedEntry)
            iWR:MenuOpen(menuName, capturedClass, capturedRace, instance, capturedEntry.faction)
            iWR:DatabaseClose()
        end)
        row.editBtn:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_LEFT")
            GameTooltip:AddLine(L["GroupLogAddNote"] or "Add Note", 1, 0.82, 0)
            GameTooltip:AddLine(capturedName, 0.75, 0.75, 0.75)
            GameTooltip:Show()
        end)
        row.editBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

        -- Dismiss button: remove this entry from the log
        row.dismissBtn:SetScript("OnClick", function()
            for index, logged in ipairs(iWRMemory.GroupLog) do
                if logged == capturedEntry then table.remove(iWRMemory.GroupLog, index); break end
            end
            iWR:PopulateGroupLog()
        end)
        row.dismissBtn:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_LEFT")
            GameTooltip:AddLine(L["GroupLogDismiss"] or "Dismiss", 1, 0.35, 0.25)
            GameTooltip:AddLine(capturedName, 0.75, 0.75, 0.75)
            GameTooltip:Show()
        end)
        row.dismissBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

        row:Show()
        end -- end of else (skip players already in DB)
    end

    for index = displayIndex + 1, #glRowCache do
        local row = glRowCache[index]
        row:Hide()
        row.groupEntry, row.renderedVisits, row.renderedCount = nil, nil, nil
    end
    glEmptyText:SetShown(displayIndex == 0)
    SetGroupLogHeight(displayIndex > 0 and contentHeight or 1)
end

-- ╭───────────────────────────────────────────────────────╮
-- │      Guild Watchlist Tab: UI & RefreshGuildWatchlist   │
-- ╰───────────────────────────────────────────────────────╯

local gwFormCard = CreateFrame("Frame", nil, guildWatchContainer, "BackdropTemplate")
gwFormCard:SetPoint("TOPLEFT", guildWatchContainer, "TOPLEFT", 8, -8)
gwFormCard:SetPoint("TOPRIGHT", guildWatchContainer, "TOPRIGHT", -8, -8)
gwFormCard:SetHeight(154)
iWR.StyleSettingsSurface(gwFormCard, true)

-- Header
local gwHeader = gwFormCard:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
gwHeader:SetPoint("TOPLEFT", gwFormCard, "TOPLEFT", 14, -10)
gwHeader:SetText(L["GuildWatchlistHeader"] or "Guild Watchlist")
gwHeader:SetTextColor(1, 0.59, 0.09)

-- Description
local gwDesc = gwFormCard:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
gwDesc:SetPoint("TOPLEFT", gwHeader, "BOTTOMLEFT", 0, -4)
gwDesc:SetPoint("RIGHT", gwFormCard, "RIGHT", -14, 0)
gwDesc:SetJustifyH("LEFT")
gwDesc:SetText(L["GuildWatchlistDesc"] or "Add a guild name and relation type. Players from watched guilds are auto-imported when targeted or grouped.")

-- Input row: Guild name EditBox
local gwInputLabel = gwFormCard:CreateFontString(nil, "OVERLAY", "GameFontNormal")
gwInputLabel:SetPoint("TOPLEFT", gwFormCard, "TOPLEFT", 14, -58)
gwInputLabel:SetText(L["GuildNameLabel"] or "Guild Name:")
gwInputLabel:SetTextColor(0.92, 0.78, 0.48)

local gwInput = CreateFrame("EditBox", nil, gwFormCard, "InputBoxTemplate")
iWR:StyleEditBox(gwInput)
gwInput:SetSize(300, 22)
gwInput:SetPoint("LEFT", gwInputLabel, "RIGHT", 8, 0)
gwInput:SetAutoFocus(false)
gwInput:SetMaxLetters(60)

-- Add button (same row as guild name input)
local gwAddBtn = CreateFrame("Button", nil, gwFormCard, "UIPanelButtonTemplate")
iWR.StyleSettingsButton(gwAddBtn)
gwAddBtn:SetSize(74, 24)
gwAddBtn:SetPoint("LEFT", gwInput, "RIGHT", 8, 0)

-- ╭──────────────────────────────────────────────╮
-- │      Guild Watchlist Relation Slider          │
-- ╰──────────────────────────────────────────────╯
local gwTypeValue = 1 -- default to Liked +1

local gwRelationLabel = gwFormCard:CreateFontString(nil, "OVERLAY", "GameFontNormal")
gwRelationLabel:SetPoint("TOPLEFT", gwFormCard, "TOPLEFT", 14, -91)
gwRelationLabel:SetText(L["RelationLevelHeader"] or "Relation Level")
gwRelationLabel:SetTextColor(0.92, 0.78, 0.48)

local gwRelationIconFrame = CreateFrame("Frame", nil, gwFormCard, "BackdropTemplate")
gwRelationIconFrame:SetSize(28, 28)
gwRelationIconFrame:SetPoint("LEFT", gwRelationLabel, "RIGHT", 10, 0)
iWR.StyleSettingsSurface(gwRelationIconFrame)

-- Type icon (left side)
local gwSliderIcon = gwRelationIconFrame:CreateTexture(nil, "ARTWORK")
gwSliderIcon:SetSize(20, 20)
gwSliderIcon:SetPoint("CENTER", gwRelationIconFrame, "CENTER", 0, 0)
gwSliderIcon:SetTexture(iWR:GetIcon(1))

-- Slider track
local GW_SLIDER_WIDTH = 330
local GW_SLIDER_HEIGHT = 10
local gwCenterX = GW_SLIDER_WIDTH / 2
local gwStepWidth = GW_SLIDER_WIDTH / 20

local gwSliderTrack = CreateFrame("Frame", nil, gwFormCard, "BackdropTemplate")
gwSliderTrack:SetSize(GW_SLIDER_WIDTH, GW_SLIDER_HEIGHT)
gwSliderTrack:SetPoint("LEFT", gwRelationIconFrame, "RIGHT", 10, 0)
gwSliderTrack:SetBackdrop({
    bgFile = "Interface\\Buttons\\WHITE8x8",
    edgeFile = "Interface\\Buttons\\WHITE8x8",
    edgeSize = 1,
    insets = {left = 1, right = 1, top = 1, bottom = 1},
})
gwSliderTrack:SetBackdropColor(0.025, 0.022, 0.018, 0.95)
gwSliderTrack:SetBackdropBorderColor(0.42, 0.35, 0.19, 1)

-- Fill bar
local gwSliderFill = gwSliderTrack:CreateTexture(nil, "ARTWORK")
gwSliderFill:SetHeight(GW_SLIDER_HEIGHT - 2)
gwSliderFill:SetPoint("TOP", gwSliderTrack, "TOP", 0, -1)
gwSliderFill:SetTexture("Interface\\Buttons\\WHITE8x8")

-- Thumb
local gwSliderThumb = CreateFrame("Frame", nil, gwSliderTrack)
gwSliderThumb:SetSize(12, 16)
gwSliderThumb:SetPoint("CENTER", gwSliderTrack, "LEFT", gwCenterX + gwStepWidth, 0)

local gwThumbTex = gwSliderThumb:CreateTexture(nil, "OVERLAY")
gwThumbTex:SetSize(5, 16)
gwThumbTex:SetPoint("CENTER")
gwThumbTex:SetColorTexture(1, 0.59, 0.09, 1)

local gwThumbGlow = gwSliderThumb:CreateTexture(nil, "ARTWORK")
gwThumbGlow:SetSize(11, 18)
gwThumbGlow:SetPoint("CENTER")
gwThumbGlow:SetColorTexture(1, 0.59, 0.09, 0.16)

-- Min/Max labels
local gwSliderLow = gwFormCard:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
gwSliderLow:SetPoint("TOPLEFT", gwSliderTrack, "BOTTOMLEFT", 0, -1)
gwSliderLow:SetText("|cFF999999-10|r")

local gwSliderHigh = gwFormCard:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
gwSliderHigh:SetPoint("TOPRIGHT", gwSliderTrack, "BOTTOMRIGHT", 0, -1)
gwSliderHigh:SetText("|cFF999999+10|r")

-- Value label
local gwSliderValueText = gwFormCard:CreateFontString(nil, "OVERLAY", "GameFontNormal")
gwSliderValueText:SetPoint("LEFT", gwSliderTrack, "RIGHT", 10, 0)

-- Update slider display
local function UpdateGWSlider(value)
    value = math.floor(value + 0.5)
    if value < -10 then value = -10 end
    if value > 10 then value = 10 end
    if value == 0 then value = 1 end -- skip Clear (0) for guild watchlist
    gwTypeValue = value

    local typeName = iWR:GetTypeName(value)
    local typeColor = iWR.Colors[value] or iWR.Colors.Default

    -- Icon
    gwSliderIcon:SetTexture(iWR:GetIcon(value))

    -- Value label
    local sign = value > 0 and "+" or ""
    gwSliderValueText:SetText(typeColor .. sign .. value .. " — " .. typeName)

    -- Thumb position
    local thumbX = gwCenterX + (value * gwStepWidth)
    gwSliderThumb:ClearAllPoints()
    gwSliderThumb:SetPoint("CENTER", gwSliderTrack, "LEFT", thumbX, 0)

    -- Fill bar
    local r, g, b = 0.5, 0.8, 0.3
    if value < 0 then
        if value <= -6 then
            r, g, b = 1.0, 0.13, 0.13
        else
            r, g, b = 0.99, 0.44, 0.19
        end
    elseif value == 10 then
        r, g, b = 0.30, 0.65, 1.0
    elseif value > 0 then
        r, g, b = 0.50, 0.96, 0.32
    end

    gwSliderFill:Show()
    gwSliderFill:SetVertexColor(r, g, b, 0.7)
    gwSliderFill:ClearAllPoints()
    gwSliderFill:SetHeight(GW_SLIDER_HEIGHT - 2)
    if value > 0 then
        gwSliderFill:SetPoint("LEFT", gwSliderTrack, "LEFT", gwCenterX + 1, 0)
        gwSliderFill:SetWidth(value * gwStepWidth)
    else
        local fillWidth = math.abs(value) * gwStepWidth
        gwSliderFill:SetPoint("RIGHT", gwSliderTrack, "LEFT", gwCenterX - 1, 0)
        gwSliderFill:SetWidth(fillWidth)
    end
end
UpdateGWSlider(1) -- initialize to +1 Liked

-- Click on track
gwSliderTrack:EnableMouse(true)
gwSliderTrack:SetScript("OnMouseDown", function(self, button)
    if button == "LeftButton" then
        local x = select(1, GetCursorPosition()) / self:GetEffectiveScale()
        local left = self:GetLeft()
        local fraction = (x - left) / GW_SLIDER_WIDTH
        local value = math.floor((-10 + fraction * 20) + 0.5)
        if value == 0 then value = 1 end
        UpdateGWSlider(value)
    end
end)

-- Drag thumb
gwSliderThumb:EnableMouse(true)
gwSliderThumb:SetScript("OnMouseDown", function(self, button)
    if button == "LeftButton" then self.dragging = true end
end)
gwSliderThumb:SetScript("OnMouseUp", function(self, button)
    if button == "LeftButton" then self.dragging = false end
end)

gwSliderTrack:SetScript("OnUpdate", function(self)
    if gwSliderThumb.dragging then
        local x = select(1, GetCursorPosition()) / self:GetEffectiveScale()
        local left = self:GetLeft()
        local fraction = (x - left) / GW_SLIDER_WIDTH
        local value = math.floor((-10 + fraction * 20) + 0.5)
        if value < -10 then value = -10 end
        if value > 10 then value = 10 end
        if value == 0 then value = 1 end
        UpdateGWSlider(value)
    end
end)

-- Scroll wheel
gwSliderTrack:EnableMouseWheel(true)
gwSliderTrack:SetScript("OnMouseWheel", function(self, delta)
    local newValue = gwTypeValue + delta
    if newValue == 0 then newValue = newValue + delta end -- skip 0
    if newValue < -10 then newValue = -10 end
    if newValue > 10 then newValue = 10 end
    UpdateGWSlider(newValue)
end)

-- Default note input
local gwNoteLabel = gwFormCard:CreateFontString(nil, "OVERLAY", "GameFontNormal")
gwNoteLabel:SetPoint("TOPLEFT", gwFormCard, "TOPLEFT", 14, -126)
gwNoteLabel:SetText(L["GuildNoteLabel"] or "Default Note:")
gwNoteLabel:SetTextColor(0.92, 0.78, 0.48)

local gwNoteInput = CreateFrame("EditBox", nil, gwFormCard, "InputBoxTemplate")
iWR:StyleEditBox(gwNoteInput)
gwNoteInput:SetSize(310, 22)
gwNoteInput:SetPoint("LEFT", gwNoteLabel, "RIGHT", 8, 0)
gwNoteInput:SetAutoFocus(false)
gwNoteInput:SetMaxLetters(120)
gwAddBtn:SetText(L["GuildWatchlistAdd"] or "Add")

gwAddBtn:SetScript("OnClick", function()
    local guildName = strtrim(gwInput:GetText())
    if guildName == "" then return end
    if not iWRSettings.GuildWatchlist then iWRSettings.GuildWatchlist = {} end
    local authorName = iWR:ColorizePlayerNameByClass(iWR:GetUnitPlayerIdentity("player"), select(2, UnitClass("player")))
    local noteText = strtrim(gwNoteInput:GetText())
    iWRSettings.GuildWatchlist[guildName] = { type = gwTypeValue, author = authorName, note = noteText }
    gwInput:SetText("")
    gwNoteInput:SetText("")
    gwInput:ClearFocus()
    gwNoteInput:ClearFocus()
    iWR:RefreshGuildWatchlist()
    print(string.format(L["GuildWatchlistAdded"], guildName, iWR:GetTypeName(gwTypeValue)))
end)

gwInput:SetScript("OnEnterPressed", function()
    gwNoteInput:SetFocus()
end)

gwNoteInput:SetScript("OnEnterPressed", function()
    gwAddBtn:Click()
end)

-- Scrollable list area
local gwListBorder = CreateFrame("Frame", nil, guildWatchContainer, "BackdropTemplate")
gwListBorder:SetPoint("TOPLEFT", gwFormCard, "BOTTOMLEFT", 0, -10)
gwListBorder:SetPoint("BOTTOMRIGHT", guildWatchContainer, "BOTTOMRIGHT", -8, 8)
iWR:StyleSurface(gwListBorder, "surface")
gwListBorder:SetBackdropBorderColor(0, 0, 0, 0)

local gwListHeader = CreateFrame("Frame", nil, gwListBorder)
gwListHeader:SetPoint("TOPLEFT", gwListBorder, "TOPLEFT", 5, -5)
gwListHeader:SetPoint("TOPRIGHT", gwListBorder, "TOPRIGHT", -5, -5)
gwListHeader:SetHeight(26)
iWR:StyleDatabaseRow(gwListHeader, "header")

local gwListTitle = gwListHeader:CreateFontString(nil, "OVERLAY", "GameFontNormal")
gwListTitle:SetPoint("LEFT", gwListHeader, "LEFT", 10, 0)
gwListTitle:SetText(L["GuildsTab"] or "Guilds")
gwListTitle:SetTextColor(unpack(iWR.Theme.category))

local gwListCount = gwListHeader:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
gwListCount:SetPoint("RIGHT", gwListHeader, "RIGHT", -10, 0)
gwListCount:SetText("0")
gwListCount:SetTextColor(unpack(iWR.Theme.muted))

local gwScrollFrame = CreateFrame("ScrollFrame", nil, gwListBorder)
gwScrollFrame:SetPoint("TOPLEFT", gwListHeader, "BOTTOMLEFT", 0, -4)
gwScrollFrame:SetPoint("BOTTOMRIGHT", gwListBorder, "BOTTOMRIGHT", -5, 5)

local gwScrollChild = CreateFrame("Frame", nil, gwScrollFrame)
gwScrollChild:SetSize(gwScrollFrame:GetWidth(), 1)
gwScrollFrame:SetScrollChild(gwScrollChild)

local function ScrollGuildWatchlist(delta)
    local current = gwScrollFrame:GetVerticalScroll()
    local maximum = math.max(0, gwScrollChild:GetHeight() - gwScrollFrame:GetHeight())
    gwScrollFrame:SetVerticalScroll(math.max(0, math.min(maximum, current - (delta * 64))))
end

gwScrollFrame:EnableMouseWheel(true)
gwScrollFrame:SetScript("OnMouseWheel", function(_, delta) ScrollGuildWatchlist(delta) end)
gwScrollChild:EnableMouseWheel(true)
gwScrollChild:SetScript("OnMouseWheel", function(_, delta) ScrollGuildWatchlist(delta) end)

local gwEmptyText = gwListBorder:CreateFontString(nil, "OVERLAY", "GameFontDisable")
gwEmptyText:SetPoint("CENTER", gwScrollFrame, "CENTER", 0, 8)
gwEmptyText:SetText(L["GuildWatchlistEmpty"] or "No guilds in watchlist.")

-- Refresh function
local gwRows = {}
function iWR:RefreshGuildWatchlist()
    for _, row in ipairs(gwRows) do
        row:Hide()
        row.guildName = nil
        row.nameText:SetText("")
        row.noteText:SetText("")
        row.typeLabel:SetText("")
    end

    if not iWRSettings.GuildWatchlist or not next(iWRSettings.GuildWatchlist) then
        gwEmptyText:Show()
        gwListCount:SetText("0")
        gwScrollChild:SetHeight(1)
        gwScrollFrame:SetVerticalScroll(0)
        return
    end

    gwEmptyText:Hide()

    -- Sort alphabetically
    local sorted = {}
    for guildName, data in pairs(iWRSettings.GuildWatchlist) do
        local typeVal, author, note
        if type(data) == "table" then
            typeVal = data.type
            author = data.author
            note = data.note or ""
        else
            typeVal = data
            author = ""
            note = ""
            iWRSettings.GuildWatchlist[guildName] = { type = typeVal, author = "", note = "" }
        end
        table.insert(sorted, {name = guildName, typeVal = typeVal, author = author, note = note})
    end
    table.sort(sorted, function(a, b) return a.name:lower() < b.name:lower() end)
    gwListCount:SetText(tostring(#sorted))

    local ROW_HEIGHT = 40
    local yOffset = 0

    for i, entry in ipairs(sorted) do
        local row = gwRows[i]
        if not row then
            row = CreateFrame("Frame", nil, gwScrollChild)
            gwRows[i] = row
            row.relationIcon = row:CreateTexture(nil, "ARTWORK")
            row.typeLabel = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
            row.nameText = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
            row.noteText = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
            row.removeBtn = CreateFrame("Button", nil, row)
            iWR.StyleSettingsButton(row.removeBtn, true)
            row.removeBtn.icon = row.removeBtn:CreateTexture(nil, "ARTWORK")
        end
        row.guildName = entry.name
        row:SetSize(gwScrollChild:GetWidth(), ROW_HEIGHT)
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", gwScrollChild, "TOPLEFT", 0, yOffset)

        iWR:StyleDatabaseRow(row, i % 2 == 0 and "header" or "surface")

        local typeColor = iWR.Colors[entry.typeVal] or iWR.Colors.Gray
        local relationIcon = row.relationIcon
        relationIcon:SetSize(22, 22)
        relationIcon:SetPoint("LEFT", row, "LEFT", 11, 0)
        relationIcon:SetTexture(iWR:GetIcon(entry.typeVal) or "Interface\\Icons\\INV_Misc_QuestionMark")

        local typeLabel = row.typeLabel
        typeLabel:SetPoint("RIGHT", row, "RIGHT", -40, 0)
        typeLabel:SetWidth(116)
        typeLabel:SetJustifyH("RIGHT")
        typeLabel:SetWordWrap(false)
        local sign = entry.typeVal > 0 and "+" or ""
        typeLabel:SetText(typeColor .. iWR:GetTypeName(entry.typeVal) .. "  " .. sign .. entry.typeVal .. "|r")

        -- Guild name and optional default note
        local nameText = row.nameText
        nameText:SetPoint("TOPLEFT", row, "TOPLEFT", 43, -6)
        nameText:SetPoint("TOPRIGHT", row, "TOPRIGHT", -166, -6)
        nameText:SetJustifyH("LEFT")
        nameText:SetWordWrap(false)
        nameText:SetTextColor(unpack(iWR.Theme.text))
        nameText:SetText(entry.name)

        local noteText = row.noteText
        noteText:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 43, 6)
        noteText:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", -166, 6)
        noteText:SetJustifyH("LEFT")
        noteText:SetWordWrap(false)
        local displayNote = entry.note and entry.note ~= "" and entry.note or (L["GuildWatchlistDefaultNote"] and string.format(L["GuildWatchlistDefaultNote"], entry.name) or "")
        noteText:SetTextColor(unpack(iWR.Theme.muted))
        noteText:SetText(displayNote)

        local removeBtn = row.removeBtn
        removeBtn:SetSize(24, 24)
        removeBtn:SetPoint("RIGHT", row, "RIGHT", -6, 0)
        local removeIcon = removeBtn.icon
        removeIcon:SetSize(16, 16)
        removeIcon:SetPoint("CENTER")
        removeIcon:SetTexture("Interface\\Buttons\\UI-GroupLoot-Pass-Up")
        removeBtn:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_LEFT")
            GameTooltip:AddLine(L["RemoveButton"] or "Remove", 1, 0.35, 0.25)
            GameTooltip:AddLine(row.guildName or "", 0.75, 0.75, 0.75)
            GameTooltip:Show()
        end)
        removeBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
        removeBtn:SetScript("OnClick", function()
            local capturedName = row.guildName
            if not capturedName then return end
            if iWRSettings.GuildWatchlist then
                iWRSettings.GuildWatchlist[capturedName] = nil
            end
            iWR:RefreshGuildWatchlist()
            print(string.format(L["GuildWatchlistRemoved"], capturedName))
        end)

        row:Show()
        yOffset = yOffset - ROW_HEIGHT
    end

    gwScrollChild:SetHeight(math.max(math.abs(yOffset), 1))
    local maxScroll = math.max(0, gwScrollChild:GetHeight() - gwScrollFrame:GetHeight())
    if gwScrollFrame:GetVerticalScroll() > maxScroll then
        gwScrollFrame:SetVerticalScroll(maxScroll)
    end
end
