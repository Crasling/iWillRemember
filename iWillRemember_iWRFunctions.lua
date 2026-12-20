-- ═════════════════════════
-- ██╗ ██╗    ██╗ ██████╗ 
-- ╚═╝ ██║    ██║ ██╔══██╗
-- ██║ ██║ █╗ ██║ ██████╔╝
-- ██║ ██║███╗██║ ██  ██╔ 
-- ██║ ╚███╔███╔╝ ██   ██╗
-- ╚═╝  ╚══╝╚══╝  ╚══════╝
-- ═════════════════════════

-- ╭────────────────────────────────────────────────────────────────────────────────╮
-- │                                  iWR Functions                                 │
-- ╰────────────────────────────────────────────────────────────────────────────────╯

local L = iWR.L

-- ╭────────────────────────────────────────────────────────────────────────────────╮
-- │                          Chat Frame Output Routing                            │
-- ╰────────────────────────────────────────────────────────────────────────────────╯

function iWR:PrintToChat(...)
    local msg = table.concat({tostringall(...)}, " ")
    if ChatFrame1 then ChatFrame1:AddMessage(msg) end
    local frames = iWRSettings and iWRSettings.ChatFrames or {}
    for i = 2, NUM_CHAT_WINDOWS do
        if frames[i] then
            local cf = _G["ChatFrame" .. i]
            if cf then cf:AddMessage(msg) end
        end
    end
end

local print = function(...) iWR:PrintToChat(...) end

-- ╭────────────────────────────────────────────────────────────────────────────────╮
-- │                              UTF-8 Safe Helpers                                │
-- ╰────────────────────────────────────────────────────────────────────────────────╯
-- Returns byte length of the first UTF-8 character in a string
local function UTF8FirstCharLen(str)
    if not str or str == "" then return 0 end
    local byte = string.byte(str, 1)
    if byte < 128 then return 1
    elseif byte < 224 then return 2
    elseif byte < 240 then return 3
    else return 4
    end
end

-- Uppercase the first character of a string, UTF-8 safe
-- Only applies upper() to single-byte (ASCII) first chars; leaves multi-byte chars as-is
local function UTF8UcFirst(str)
    if not str or str == "" then return str end
    local len = UTF8FirstCharLen(str)
    if len == 1 then
        return str:sub(1, 1):upper() .. str:sub(2)
    end
    -- Multi-byte first char: return unchanged (WoW already provides correct casing)
    return str
end

-- Print debug message if Debug mode is active
function iWR:DebugMsg(message,level)
    if iWRSettings.DebugMode then
        if level == 3 then
            print(L["DebugInfo"] .. message)
        elseif level == 2 then
            print(L["DebugWarning"] .. message)
        else
            print(L["DebugError"] .. message)
        end
    end
end

function iWR:IsForeverClient()
    local toc = tonumber(iWR.GameTocVersion) or 0
    return toc >= 16000 and toc < 20000
end

local function TrimPlayerName(value)
    if (issecretvalue and issecretvalue(value)) or type(value) ~= "string" then return "" end
    return value:gsub("^%s+", ""):gsub("%s+$", ""):gsub("%s+", " ")
end

-- Forever has no realms. Blizzard may expose the same two-part character as
-- "Firstname Lastname" through unit APIs and "Firstname-Lastname" in chat/comms.
function iWR:ResolvePlayerIdentity(name, realm)
    if issecretvalue and (issecretvalue(name) or issecretvalue(realm)) then return nil end
    name = TrimPlayerName(name)
    realm = TrimPlayerName(realm)

    if self:IsForeverClient() then
        if realm ~= "" and realm ~= "Forever" and name ~= "" and not name:find("[%s%-]") then
            name = name .. " " .. realm
        end
        name = TrimPlayerName(name:gsub("%-", " "))
        name = name:gsub("(%S+)", UTF8UcFirst)
        return name, "Forever"
    end

    return UTF8UcFirst(name), UTF8UcFirst(realm ~= "" and realm or self.CurrentRealm)
end

function iWR:GetPlayerDatabaseKey(name, realm)
    local resolvedName, resolvedRealm = self:ResolvePlayerIdentity(name, realm)
    if not resolvedName or resolvedName == "" then return nil end
    return resolvedName .. "-" .. resolvedRealm, resolvedName, resolvedRealm
end

function iWR:GetUnitPlayerIdentity(unit)
    if self:IsSharingSecret(unit) or type(unit) ~= "string" then return nil end
    local name, secondName = UnitName(unit)
    if self:IsSharingSecret(name) or type(name) ~= "string" then return end
    local surnameRestricted = self:IsSharingSecret(secondName)
    if not self:IsForeverClient() then
        if surnameRestricted then return end
        name, secondName = self:ResolvePlayerIdentity(name, secondName)
        if name ~= "" then return name, secondName end
        return
    end

    if surnameRestricted then secondName = nil end
    name = TrimPlayerName(name):gsub("%s*%(%*%)$", ""):gsub("%-Forever$", "")
    name = self:ResolvePlayerIdentity(name, secondName)
    if name == "" then return end
    if not name:find(" ", 1, true) then
        local fullName = self:SharingCall(GetUnitName, unit, true)
        fullName = TrimPlayerName(fullName):gsub("%s*%(%*%)$", ""):gsub("%-Forever$", "")
        fullName = self:ResolvePlayerIdentity(fullName)
        if fullName:match("^(%S+) %S") == name then return fullName, "Forever" end
        -- A first name alone cannot identify a player when their surname is hidden.
        if surnameRestricted then return end
    end
    return name, "Forever"
end

function iWR:ResolveNoteIdentity(enteredName)
    if self:IsSharingSecret(enteredName) or type(enteredName) ~= "string" then return nil end
    local cleanName = StripColorCodes(enteredName)
    local enteredRealm
    if not self:IsForeverClient() then
        local plainName, explicitRealm = cleanName:match("^([^-]+)%-(.+)$")
        if plainName then cleanName, enteredRealm = plainName, explicitRealm end
    end
    local databaseKey, name, realm = self:GetPlayerDatabaseKey(cleanName, enteredRealm)
    if not databaseKey then return nil end

    -- The editor's name is sufficient. Only use target information when it is
    -- readable and belongs to that name; hostile target identities may be hidden.
    local targetName, targetRealm = self:SharingCall(self.GetUnitPlayerIdentity, self, "target")
    local targetKey = targetName and self:GetPlayerDatabaseKey(targetName, targetRealm)
    if targetKey and self:IsSamePlayerName(cleanName, targetName)
        and not enteredRealm then
        databaseKey, name, realm = self:GetPlayerDatabaseKey(targetName, targetRealm)
    end
    return databaseKey, name, realm, targetKey ~= nil and databaseKey == targetKey
end

function iWR:MatchesNoteMetadata(identity, databaseKey)
    if self:IsSharingSecret(identity) or type(identity) ~= "table" or not databaseKey then return false end
    local key = identity.key
    if self:IsSharingSecret(key) then return false end
    return (key or self:ResolveNoteIdentity(identity.name)) == databaseKey
end

function iWR:NormalizePlayerDatabaseKey(databaseKey, data)
    if issecretvalue and issecretvalue(databaseKey) then return nil end
    if type(databaseKey) ~= "string" then return databaseKey end
    if self:IsForeverClient() then
        local displayName = type(data) == "table" and StripColorCodes(data[4] or "") or ""
        local savedSecondName = type(data) == "table" and TrimPlayerName(data[7]) or ""
        if displayName ~= "" and not displayName:find("[%s%-]")
            and savedSecondName ~= "" and savedSecondName ~= "Forever" then
            return self:GetPlayerDatabaseKey(displayName, savedSecondName)
        end
        if displayName == "" then
            displayName = databaseKey:gsub("%-Forever$", ""):gsub("%-", " ")
        end
        return self:GetPlayerDatabaseKey(displayName)
    end
    local name, realm = databaseKey:match("^([^-]+)%-(.+)$")
    return self:GetPlayerDatabaseKey(name or databaseKey, realm)
end

function iWR:IsSamePlayerName(left, right)
    local leftKey = self:GetPlayerDatabaseKey(left)
    local rightKey = self:GetPlayerDatabaseKey(right)
    return leftKey ~= nil and leftKey == rightKey
end

function iWR:VerifyRealm(playerName)
    return self:GetPlayerDatabaseKey(playerName)
end

-- Get player data
function iWR:GetDatabaseEntry(databaseKey)
    databaseKey = self:NormalizePlayerDatabaseKey(databaseKey)
    return (databaseKey and iWRDatabase[databaseKey]) or {}
end

function iWR:VerifyInputNote(Note)
    return not self:IsSharingSecret(Note) and type(Note) == "string"
        and Note ~= L["DefaultNameInput"]
        and Note ~= L["DefaultNoteInput"]
        and Note:find("%S") ~= nil
end

iWR.Theme = iWR.Theme or {
    panel = { 0.023, 0.020, 0.017, 0.98 },
    header = { 0.048, 0.039, 0.030, 0.98 },
    sidebar = { 0.039, 0.033, 0.027, 0.98 },
    surface = { 0.027, 0.024, 0.021, 0.98 },
    surfaceRaised = { 0.057, 0.048, 0.038, 0.98 },
    control = { 0.075, 0.061, 0.044, 0.98 },
    controlBorder = { 0.36, 0.29, 0.20, 1 },
    selected = { 0.15, 0.10, 0.047, 1 },
    category = { 0.93, 0.75, 0.48 },
    text = { 0.97, 0.92, 0.83 },
    muted = { 0.77, 0.71, 0.62 },
    border = { 0.38, 0.29, 0.18, 1 },
    borderStrong = { 0.26, 0.21, 0.15, 0.90 },
    gold = { 1.00, 0.59, 0.09, 1 },
    danger = { 0.72, 0.20, 0.12, 1 },
    disabled = { 0.42, 0.42, 0.42, 1 },
}

local IWR_BACKDROP = {
    bgFile = "Interface\\Buttons\\WHITE8X8",
    edgeFile = "Interface\\Buttons\\WHITE8X8",
    edgeSize = 1,
}

function iWR:StyleSurface(frame, variant)
    if not frame or not frame.SetBackdrop then return frame end
    local color = self.Theme[variant or "surface"] or self.Theme.surface
    local border = variant == "header" and self.Theme.borderStrong or self.Theme.border
    frame:SetBackdrop(IWR_BACKDROP)
    frame:SetBackdropColor(unpack(color))
    if variant == "sidebar" then frame:SetBackdropBorderColor(0, 0, 0, 0)
    else frame:SetBackdropBorderColor(unpack(border)) end
    return frame
end

function iWR:AddPanelRule(parent, inset, y)
    local rule = parent:CreateTexture(nil, "ARTWORK")
    rule:SetPoint("BOTTOMLEFT", inset, y)
    rule:SetPoint("BOTTOMRIGHT", -inset, y)
    rule:SetHeight(1)
    rule:SetColorTexture(unpack(self.Theme.borderStrong))
end

function iWR:StyleDatabaseRow(row, variant, hoverLayer, inset)
    if not row.databaseFill then
        inset = inset or 0
        local fill = row:CreateTexture(nil, "BACKGROUND")
        fill:SetPoint("TOPLEFT", inset, 0)
        fill:SetPoint("BOTTOMRIGHT", 0, 0)
        row.databaseFill = fill

        local rule = row:CreateTexture(nil, "BORDER")
        rule:SetPoint("BOTTOMLEFT", fill, "BOTTOMLEFT", 0, 0)
        rule:SetPoint("BOTTOMRIGHT", fill, "BOTTOMRIGHT", 0, 0)
        rule:SetHeight(1)
        local r, g, b = unpack(self.Theme.borderStrong)
        rule:SetColorTexture(r, g, b, 0.62)

        if hoverLayer then
            local hover = row:CreateTexture(nil, hoverLayer)
            hover:SetPoint("TOPLEFT", fill, "TOPLEFT", 0, 0)
            hover:SetPoint("BOTTOMRIGHT", fill, "BOTTOMRIGHT", 0, 1)
            local goldR, goldG, goldB = unpack(self.Theme.category)
            hover:SetColorTexture(goldR, goldG, goldB, 0.09)
            if hoverLayer ~= "HIGHLIGHT" then hover:Hide() end
            row.databaseHover = hover
        end
    end
    row.databaseFill:SetColorTexture(unpack(self.Theme[variant]))
end

function iWR:CreatePanelTitleBar(parent, height, context)
    local header = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    header:SetPoint("TOPLEFT", 1, -1)
    header:SetPoint("TOPRIGHT", -1, -1)
    header:SetHeight(height)
    self:StyleSurface(header, "header")
    header:SetBackdropBorderColor(0, 0, 0, 0)
    self:AddPanelRule(header, 0, 0)
    local icon = header:CreateTexture(nil, "ARTWORK")
    local size = context and 30 or 25
    icon:SetSize(size, size)
    icon:SetPoint("LEFT", context and 17 or 14, 0)
    icon:SetTexture(self.Icons.iWRIcon)
    if context then
        local title = header:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        title:SetPoint("TOPLEFT", 57, -10)
        title:SetText("iWillRemember")
        local subtitle = header:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        subtitle:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -5)
        subtitle:SetTextColor(unpack(self.Theme.muted))
        subtitle:SetText(context .. " · v" .. self.Version)
    end
    return header
end

function iWR:CreatePanelCloseButton(parent, onClick)
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(28, 28)
    local hover = button:CreateTexture(nil, "HIGHLIGHT")
    hover:SetAllPoints(button)
    hover:SetColorTexture(1, 0.72, 0.35, 0.12)
    for _, direction in ipairs({ -1, 1 }) do
        local line = button:CreateLine(nil, "ARTWORK")
        line:SetStartPoint("CENTER", button, -4, direction * 4)
        line:SetEndPoint("CENTER", button, 4, -direction * 4)
        line:SetThickness(1.5)
        line:SetColorTexture(unpack(self.Theme.text))
    end
    button:SetScript("OnClick", onClick)
    parent.CloseButton = button
    return button
end

function iWR:StylePanelNavigation(button, horizontal)
    button.face = button:CreateTexture(nil, "BACKGROUND")
    button.face:SetAllPoints(button)
    button.face:SetColorTexture(unpack(self.Theme.control))
    button.selection = button:CreateTexture(nil, "BACKGROUND")
    button.selection:SetAllPoints(button)
    button.selection:SetColorTexture(unpack(self.Theme.selected))
    button.accent = button:CreateTexture(nil, "ARTWORK")
    if horizontal then
        button.accent:SetPoint("BOTTOMLEFT", 3, 0)
        button.accent:SetPoint("BOTTOMRIGHT", -3, 0)
        button.accent:SetHeight(2)
    else
        button.accent:SetPoint("TOPLEFT", 0, -4)
        button.accent:SetPoint("BOTTOMLEFT", 0, 4)
        button.accent:SetWidth(2)
    end
    button.accent:SetColorTexture(unpack(self.Theme.gold))
    local hover = button:CreateTexture(nil, "HIGHLIGHT")
    hover:SetAllPoints(button)
    hover:SetColorTexture(1, 0.78, 0.48, 0.08)
end

function iWR:UpdatePanelNavigation(button, selected)
    button.face:SetShown(not selected)
    button.selection:SetShown(selected)
    button.accent:SetShown(selected)
    button.text:SetTextColor(unpack(selected and self.Theme.text or self.Theme.muted))
end

local function setButtonVisual(button, active)
    if not button or not button.iWRButtonBg then return end
    local theme = iWR.Theme
    local destructive = button.iWRDestructive
    local enabled = button.IsEnabled == nil or button:IsEnabled()
    local hovered = enabled and button.iWRHovered
    local pressed = enabled and button.iWRPressed
    local background
    local border
    if destructive then
        background = pressed and { 0.22, 0.045, 0.025, 0.98 } or { 0.16, 0.035, 0.025, 0.98 }
        border = hovered and { 0.92, 0.28, 0.14, 1 } or { 0.72, 0.20, 0.12, 1 }
    elseif active then
        background = theme.selected
        border = hovered and theme.border or theme.controlBorder
    else
        background = (pressed or hovered) and theme.selected or theme.control
        border = hovered and theme.border or theme.controlBorder
    end
    if button.iWRButtonBorderColor then
        border = button.iWRButtonBorderColor
    elseif button.iWRRatingLevel ~= nil then
        local r, g, b = iWR:GetLevelColor(button.iWRRatingLevel)
        border = { r, g, b, 1 }
    end
    if button.iWRButtonBackdrop then
        button.iWRButtonBackdrop:SetBackdropColor(unpack(background))
        button.iWRButtonBackdrop:SetBackdropBorderColor(unpack(border))
    else
        button.iWRButtonBg:SetColorTexture(unpack(background))
        button.iWRBorderTop:SetColorTexture(unpack(border))
        button.iWRBorderBottom:SetColorTexture(unpack(border))
        button.iWRBorderLeft:SetColorTexture(unpack(border))
        button.iWRBorderRight:SetColorTexture(unpack(border))
    end
    if button.iWRButtonAccent then
        button.iWRButtonAccent:SetColorTexture(unpack(destructive and theme.danger or theme.gold))
        button.iWRButtonAccent:SetShown(active and not destructive and button.iWRRatingLevel == nil)
    end
    if button.iWRButtonShine then
        button.iWRButtonShine:Hide()
    end
    button:SetAlpha(enabled and 1 or 0.45)
    local font = (button.GetFontString and button:GetFontString()) or button.text
    if font then
        if destructive then font:SetTextColor(1, 0.55, 0.40)
        else font:SetTextColor(unpack(theme.text)) end
    end
end

function iWR:StyleButton(button, destructive)
    if not button then return button end
    button.iWRDestructive = destructive == true
    if not button.iWRStyled then
        for _, region in ipairs({ button:GetRegions() }) do
            if region.IsObjectType and region:IsObjectType("Texture") then region:SetAlpha(0) end
        end
        local backdrop = button
        if not button.SetBackdrop then
            local parent = button:GetParent()
            local parentLevel = parent and parent:GetFrameLevel() or 0
            if button:GetFrameLevel() <= parentLevel then button:SetFrameLevel(parentLevel + 1) end
            backdrop = CreateFrame("Frame", nil, parent, "BackdropTemplate")
            backdrop:SetAllPoints(button)
            backdrop:SetFrameStrata(button:GetFrameStrata())
            backdrop:SetFrameLevel(math.max(0, button:GetFrameLevel() - 1))
            button:HookScript("OnShow", function() backdrop:Show() end)
            button:HookScript("OnHide", function() backdrop:Hide() end)
            backdrop:SetShown(button:IsShown())
        end
        backdrop:SetBackdrop(IWR_BACKDROP)
        button.iWRButtonBackdrop = backdrop
        local bg = button:CreateTexture(nil, "BACKGROUND")
        bg:SetPoint("TOPLEFT", 1, -1)
        bg:SetPoint("BOTTOMRIGHT", -1, 1)
        button.iWRButtonBg = bg
        local function borderTexture()
            return button:CreateTexture(nil, "BORDER")
        end
        button.iWRBorderTop = borderTexture()
        button.iWRBorderTop:SetPoint("TOPLEFT", 1, -1)
        button.iWRBorderTop:SetPoint("TOPRIGHT", -1, -1)
        button.iWRBorderTop:SetHeight(1)
        button.iWRBorderBottom = borderTexture()
        button.iWRBorderBottom:SetPoint("BOTTOMLEFT", 1, 1)
        button.iWRBorderBottom:SetPoint("BOTTOMRIGHT", -1, 1)
        button.iWRBorderBottom:SetHeight(1)
        button.iWRBorderLeft = borderTexture()
        button.iWRBorderLeft:SetPoint("TOPLEFT", 1, -1)
        button.iWRBorderLeft:SetPoint("BOTTOMLEFT", 1, 1)
        button.iWRBorderLeft:SetWidth(1)
        button.iWRBorderRight = borderTexture()
        button.iWRBorderRight:SetPoint("TOPRIGHT", -1, -1)
        button.iWRBorderRight:SetPoint("BOTTOMRIGHT", -1, 1)
        button.iWRBorderRight:SetWidth(1)

        local accent = button:CreateTexture(nil, "ARTWORK")
        accent:SetPoint("TOPLEFT", button, "TOPLEFT", 2, -2)
        accent:SetPoint("BOTTOMLEFT", button, "BOTTOMLEFT", 2, 2)
        accent:SetWidth(2)
        accent:Hide()
        button.iWRButtonAccent = accent

        local shine = button:CreateTexture(nil, "ARTWORK")
        shine:SetPoint("TOPLEFT", button, "TOPLEFT", 3, -3)
        shine:SetPoint("TOPRIGHT", button, "TOPRIGHT", -3, -3)
        shine:SetHeight(1)
        shine:SetColorTexture(1, 0.59, 0.09, 1)
        button.iWRButtonShine = shine

        bg:Hide()
        button.iWRBorderTop:Hide()
        button.iWRBorderBottom:Hide()
        button.iWRBorderLeft:Hide()
        button.iWRBorderRight:Hide()
        accent:Hide()
        shine:Hide()

        local highlight = button:CreateTexture(nil, "HIGHLIGHT")
        highlight:SetPoint("TOPLEFT", 2, -2)
        highlight:SetPoint("BOTTOMRIGHT", -2, 2)
        highlight:SetColorTexture(1, 0.59, 0.09, 0.15)
        button.iWRStyled = true
        if button.HookScript then
            button:HookScript("OnEnter", function(self)
                self.iWRHovered = true
                setButtonVisual(self, self.iWRActive)
            end)
            button:HookScript("OnLeave", function(self)
                self.iWRHovered = false
                self.iWRPressed = false
                setButtonVisual(self, self.iWRActive)
            end)
            button:HookScript("OnMouseDown", function(self)
                self.iWRPressed = true
                setButtonVisual(self, self.iWRActive)
            end)
            button:HookScript("OnMouseUp", function(self)
                self.iWRPressed = false
                setButtonVisual(self, self.iWRActive)
            end)
            button:HookScript("OnEnable", function(self) setButtonVisual(self, self.iWRActive) end)
            button:HookScript("OnDisable", function(self) setButtonVisual(self, self.iWRActive) end)
        end
    end
    setButtonVisual(button, button.iWRActive)
    return button
end

function iWR:SetButtonActive(button, active)
    if not button then return end
    button.iWRActive = active == true
    setButtonVisual(button, button.iWRActive)
end

function iWR:StyleEditBox(editBox)
    if not editBox or editBox.iWRStyled then return editBox end
    for _, region in ipairs({ editBox:GetRegions() }) do
        if region.IsObjectType and region:IsObjectType("Texture") then region:SetAlpha(0) end
    end
    local backdrop = editBox
    if not editBox.SetBackdrop then
        local parent = editBox:GetParent()
        local parentLevel = parent and parent:GetFrameLevel() or 0
        if editBox:GetFrameLevel() <= parentLevel then editBox:SetFrameLevel(parentLevel + 1) end
        backdrop = CreateFrame("Frame", nil, parent, "BackdropTemplate")
        backdrop:SetAllPoints(editBox)
        backdrop:SetFrameStrata(editBox:GetFrameStrata())
        backdrop:SetFrameLevel(math.max(0, editBox:GetFrameLevel() - 1))
        editBox:HookScript("OnShow", function() backdrop:Show() end)
        editBox:HookScript("OnHide", function() backdrop:Hide() end)
        backdrop:SetShown(editBox:IsShown())
    end
    backdrop:SetBackdrop(IWR_BACKDROP)
    backdrop:SetBackdropColor(0.025, 0.025, 0.025, 1)
    backdrop:SetBackdropBorderColor(0.48, 0.35, 0.16, 1)
    editBox.iWRInputBackdrop = backdrop
    editBox.iWRStyled = true
    if editBox.SetTextInsets then editBox:SetTextInsets(9, 9, 0, 0) end
    if editBox.SetHighlightColor then editBox:SetHighlightColor(1, 0.59, 0.09, 0.28) end
    editBox:HookScript("OnEditFocusGained", function(self)
        self.iWRInputBackdrop:SetBackdropColor(0.04, 0.035, 0.028, 1)
        self.iWRInputBackdrop:SetBackdropBorderColor(unpack(iWR.Theme.gold))
    end)
    editBox:HookScript("OnEditFocusLost", function(self)
        self.iWRInputBackdrop:SetBackdropColor(0.025, 0.025, 0.025, 1)
        self.iWRInputBackdrop:SetBackdropBorderColor(0.48, 0.35, 0.16, 1)
    end)
    return editBox
end

local function IsMouseOverFrame(frame)
    if not frame or not frame:IsShown() then return false end
    if frame.IsMouseOver then return frame:IsMouseOver() end
    return MouseIsOver and MouseIsOver(frame) or false
end

function iWR:AttachAutocomplete(editBox, provider, options)
    if not editBox or editBox.iWRAutocomplete or type(provider) ~= "function" then return end
    options = options or {}

    local dropdown = CreateFrame("Frame", nil, editBox:GetParent(), "BackdropTemplate")
    dropdown:SetPoint("TOPLEFT", editBox, "BOTTOMLEFT", 0, -3)
    dropdown:SetPoint("TOPRIGHT", editBox, "BOTTOMRIGHT", 0, -3)
    dropdown:SetHeight(128)
    dropdown:SetFrameStrata(options.frameStrata or "FULLSCREEN_DIALOG")
    dropdown:SetFrameLevel(math.max(editBox:GetFrameLevel() + 20, editBox:GetParent():GetFrameLevel() + 20))
    dropdown:SetClampedToScreen(true)
    dropdown:SetBackdrop(IWR_BACKDROP)
    dropdown:SetBackdropColor(0.025, 0.022, 0.018, 1)
    dropdown:SetBackdropBorderColor(1, 0.59, 0.09, 0.90)
    dropdown:EnableMouse(true)
    dropdown:Hide()

    local buttons = {}
    local function SelectEntry(entry)
        if not entry then return end
        editBox.iWRSettingAutocomplete = true
        editBox:SetText(entry.value or entry.label or "")
        editBox.iWRSettingAutocomplete = nil
        editBox:SetCursorPosition(#(editBox:GetText() or ""))
        editBox:ClearFocus()
        dropdown:Hide()
        if options.onSelect then options.onSelect(entry, editBox) end
    end

    for index = 1, (options.maxResults or 5) do
        local button = CreateFrame("Button", nil, dropdown)
        button:EnableMouse(true)
        -- Accept before focus loss can hide the dropdown during a click.
        button:RegisterForClicks("LeftButtonDown")
        button:SetPoint("TOPLEFT", dropdown, "TOPLEFT", 7, -6 - (index - 1) * 23)
        button:SetPoint("TOPRIGHT", dropdown, "TOPRIGHT", -7, -6 - (index - 1) * 23)
        button:SetHeight(23)
        button.text = button:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        button.text:SetPoint("LEFT", button, "LEFT", 7, 0)
        button.text:SetPoint("RIGHT", button, "RIGHT", -7, 0)
        button.text:SetJustifyH("LEFT")
        button.highlight = button:CreateTexture(nil, "HIGHLIGHT")
        button.highlight:SetAllPoints()
        button.highlight:SetColorTexture(1, 0.59, 0.09, 0.18)
        button:SetScript("OnClick", function(self) SelectEntry(self.entry) end)
        buttons[index] = button
    end

    local function UpdateSuggestions()
        if not editBox:HasFocus() then
            dropdown:Hide()
            return
        end
        local query = StripColorCodes(editBox:GetText() or ""):lower():match("^%s*(.-)%s*$") or ""
        local matches = {}
        if query ~= "" then
            for order, candidate in ipairs(provider() or {}) do
                local entry = type(candidate) == "table" and candidate or { value = tostring(candidate), label = tostring(candidate) }
                local searchText = tostring(entry.search or entry.value or entry.label or ""):lower()
                local position = searchText:find(query, 1, true)
                if position then
                    entry.iWRStarts = position == 1
                    entry.iWROrder = entry.order or order
                    matches[#matches + 1] = entry
                end
            end
            table.sort(matches, function(left, right)
                if left.iWRStarts ~= right.iWRStarts then return left.iWRStarts end
                if left.iWROrder ~= right.iWROrder then return left.iWROrder < right.iWROrder end
                return tostring(left.label or left.value) < tostring(right.label or right.value)
            end)
        end

        for index, button in ipairs(buttons) do
            local entry = matches[index]
            button.entry = entry
            button:SetShown(entry ~= nil)
            if entry then
                local label = entry.label or entry.value or ""
                if entry.detail and entry.detail ~= "" then label = label .. "  |cFF888888" .. entry.detail .. "|r" end
                button.text:SetText(label)
            end
        end
        dropdown:SetShown(matches[1] ~= nil)
    end

    editBox:HookScript("OnTextChanged", function(self)
        if not self.iWRSettingAutocomplete then UpdateSuggestions() end
    end)
    editBox:HookScript("OnEditFocusGained", UpdateSuggestions)
    editBox:HookScript("OnEditFocusLost", function(self)
        C_Timer.After(0, function()
            if not self:HasFocus() and not IsMouseOverFrame(dropdown) then dropdown:Hide() end
        end)
    end)
    editBox:HookScript("OnHide", function() dropdown:Hide() end)
    editBox:SetScript("OnEscapePressed", function(self)
        dropdown:Hide()
        self:ClearFocus()
    end)
    editBox:SetScript("OnEnterPressed", function(self)
        local first = buttons[1]
        if dropdown:IsShown() and first.entry then SelectEntry(first.entry)
        elseif options.onAccept then options.onAccept(self)
        else self:ClearFocus() end
    end)

    editBox.iWRAutocomplete = dropdown
    editBox.iWRUpdateAutocomplete = UpdateSuggestions
end

function iWR:CreateiWRStyleFrame(parent, width, height, point, backdrop)
    local frameName = "iWRFrame_" .. tostring(math.random(1, 100000))
    local frame = CreateFrame("Frame", frameName, parent, "BackdropTemplate")
    frame:SetSize(width, height)
    frame:SetPoint(unpack(point))
    if backdrop then frame:SetBackdrop(backdrop) else self:StyleSurface(frame, "panel") end
    -- Add to UISpecialFrames for ESC functionality
    if not tContains(UISpecialFrames, frame:GetName()) then
        tinsert(UISpecialFrames, frame:GetName())
    end
    return frame
end

-- Resolve a type value to its effective configured level key
-- E.g., with keys {-1, -6, -10}: -4 resolves to -1, -7 resolves to -6
function iWR:ResolveLevel(typeIndex)
    typeIndex = tonumber(typeIndex)
    if not typeIndex or typeIndex == 0 then return typeIndex end

    local goodLevels = iWRSettings and iWRSettings.GoodLevels or iWR.SettingsDefault.GoodLevels
    local badLevels  = iWRSettings and iWRSettings.BadLevels  or iWR.SettingsDefault.BadLevels
    local posKeys, negKeys = iWR.GetLevelKeys(goodLevels, badLevels)

    if typeIndex > 0 then
        -- posKeys sorted descending: {10, 6, 1}
        -- Find first (largest) configured key <= typeIndex
        for _, k in ipairs(posKeys) do
            if k <= typeIndex then
                return k
            end
        end
        return posKeys[#posKeys]
    else
        -- negKeys sorted ascending in abs: {-1, -6, -10}
        -- Find most negative configured key that's still >= typeIndex
        local resolved = negKeys[1]
        for _, k in ipairs(negKeys) do
            if k >= typeIndex then
                resolved = k
            end
        end
        return resolved
    end
end

function iWR:GetTypeName(typeIndex)
    typeIndex = tonumber(typeIndex)
    if not typeIndex then return "" end

    local resolved = iWR:ResolveLevel(typeIndex)
    if not resolved then resolved = typeIndex end

    -- Check custom label for resolved key
    if iWRSettings and iWRSettings.ButtonLabels and iWRSettings.ButtonLabels[resolved]
       and iWRSettings.ButtonLabels[resolved] ~= "" then
        return iWRSettings.ButtonLabels[resolved]
    end

    -- Fall back to default type name for resolved key
    return iWR.Types[resolved] or iWR.Types[typeIndex] or ""
end

local DEFAULT_LEVEL_COLORS = {
    Superior = { 0.3, 0.65, 1 }, Respected = { 0, 0.9, 0 }, Liked = { 0, 0.7, 0 },
    Disliked = { 0.7, 0, 0 }, Hated = { 0.9, 0, 0 }, Clear = { 0.52, 0.38, 0.17 },
}

local function validLevelColor(r, g, b)
    for _, value in ipairs({ r, g, b }) do
        if issecretvalue and issecretvalue(value) then return false end
        if type(value) ~= "number" or value ~= value or value < 0 or value > 1 then return false end
    end
    return r ~= nil and g ~= nil and b ~= nil
end

function iWR:GetLevelColor(typeIndex, useDefault)
    local level = self:ResolveLevel(typeIndex) or tonumber(typeIndex)
    local colors = iWRSettings and iWRSettings.LevelColors
    local saved = not useDefault and type(colors) == "table" and colors[level]
    if type(saved) == "table" and validLevelColor(saved[1], saved[2], saved[3]) then
        return saved[1], saved[2], saved[3]
    end
    local color = DEFAULT_LEVEL_COLORS[self.Types[level]] or DEFAULT_LEVEL_COLORS.Clear
    return color[1], color[2], color[3]
end

function iWR:RefreshLevelColors()
    if self.UpdateMenuMode then self.UpdateMenuMode() end
    if self.UpdateTargetFrame then self:UpdateTargetFrame() end
end

function iWR:SetLevelColor(typeIndex, r, g, b)
    local level = self:ResolveLevel(typeIndex)
    if not iWRSettings or type(level) ~= "number" or level < -10 or level > 10 or level ~= math.floor(level) then return false end
    if r ~= nil or g ~= nil or b ~= nil then
        if not validLevelColor(r, g, b) then return false end
    end
    if type(iWRSettings.LevelColors) ~= "table" or iWRSettings.LevelColors == self.SettingsDefault.LevelColors then
        iWRSettings.LevelColors = {}
    end
    iWRSettings.LevelColors[level] = r ~= nil and { r, g, b } or nil
    self:RefreshLevelColors()
    return true
end

function iWR:GetIcon(typeIndex)
    typeIndex = tonumber(typeIndex)
    if not typeIndex then return nil end

    local resolved = iWR:ResolveLevel(typeIndex)
    if not resolved then resolved = typeIndex end

    -- Check custom icon for resolved key
    if iWRSettings and iWRSettings.CustomIcons and iWRSettings.CustomIcons[resolved] then
        return iWRSettings.CustomIcons[resolved]
    end

    -- Fall back to default icon for resolved key
    return iWR.Icons[resolved] or iWR.Icons[typeIndex]
end

function iWR:GetChatIcon(typeIndex)
    typeIndex = tonumber(typeIndex)
    if not typeIndex then return "Interface\\Icons\\INV_Misc_QuestionMark" end

    local resolved = iWR:ResolveLevel(typeIndex)
    if not resolved then resolved = typeIndex end

    -- Check custom icon for resolved key
    if iWRSettings and iWRSettings.CustomIcons and iWRSettings.CustomIcons[resolved] then
        return iWRSettings.CustomIcons[resolved]
    end

    -- Fall back to default chat icon for resolved key
    return iWR.ChatIcons[resolved] or iWR.ChatIcons[typeIndex] or "Interface\\Icons\\INV_Misc_QuestionMark"
end

function iWR:VerifyInputName(Name)
    if self:IsSharingSecret(Name) or type(Name) ~= "string" then return false end
    local verifyName = StripColorCodes(Name)
    if verifyName ~= L["DefaultNameInput"]
        and verifyName ~= L["DefaultNoteInput"]
        and verifyName ~= ""
        and verifyName ~= nil
        and not string.find(verifyName, "^%s+$")
        and not string.find(verifyName, "%d")
        and #verifyName >= 3
        and #verifyName <= 80
    then
        return true
    end
    return false
end

function iWR:SaveMinimapPosition(event, buttonName)
    iWRSettings.MinimapButton.minimapPos = LDBIcon.db.iWillRemember.minimapPos
end

-- Hook into LibDBIcon updates
LDBIcon.RegisterCallback(iWR, "LibDBIcon_Changed", "SaveMinimapPosition")

-- Restore position on load
function iWR:RestoreMinimapPosition()
    if iWRSettings.MinimapButton then
        LDBIcon:Refresh("iWillRemember", iWRSettings.MinimapButton)
    end
end

-- ╭────────────────────────────────────────╮
-- │      Function: Add note to Tooltip     │
-- ╰────────────────────────────────────────╯
function iWR:AddNoteToGameTooltip(self, ...)
    local _, unit = self:GetUnit()

    if iWR:IsSharingSecret(unit) or not unit or not iWR:SharingCall(UnitIsPlayer, unit) then return end
    local databaseKey = iWR:GetPlayerDatabaseKey(iWR:GetUnitPlayerIdentity(unit))
    if not databaseKey then return end

    -- Get player data from the database
    local data = iWR:GetDatabaseEntry(databaseKey)
    if not data or next(data) == nil then
        return
    end

    -- Modern tooltip post-calls may run more than once for the same unit.
    if self.iWRNoteDatabaseKey == databaseKey then return end
    self.iWRNoteDatabaseKey = databaseKey

    local typeIndex = tonumber(data[2])
    local note = data[1]
    local author = data[6]
    local date = data[5]
    local typeText = iWR:GetTypeName(typeIndex)
    local iconPath = iWR:GetChatIcon(typeIndex)

    -- Add the note details to the tooltip
    if typeText then
        local icon = iconPath and "|T" .. iconPath .. ":16:16:0:0|t" or ""
        GameTooltip:AddLine(L["NoteToolTip"] .. icon .. iWR.Colors[typeIndex] .. " " .. typeText .. "|r " .. icon)
    end

    iWR:AddNoteToTooltip(self, note, iWR.Colors[typeIndex], L["DetailNote"] .. " ")

    if author and date and iWRSettings.TooltipShowAuthor then
        GameTooltip:AddLine(iWR.Colors.Default .. L["DetailAuthor"] .. " " .. iWR.Colors[typeIndex] .. author .. iWR.Colors.Default .. " (" .. date .. ")")
    end

    -- Show note count if there is history
    local historyCount = data[10] and #data[10] or 0
    if historyCount > 0 then
        GameTooltip:AddLine(iWR.Colors.Gray .. string.format(L["NotesCount"], historyCount + 1) .. "|r")
    end
end

-- ╭─────────────────────────────────────╮
-- │      Function: Timestamp Compare    │
-- ╰─────────────────────────────────────╯
function iWR:IsNeedToUpdate(CurrDataTime, CompDataTime)
    if tonumber(CurrDataTime) < tonumber(CompDataTime) then
        return true
    end
end

function iWR:ExtractDataBase(Entry)
    local data = iWRDatabase[tostring(Entry)]
    if not data then return end

    local note = data[1]
    local type = tonumber(data[2])
    local name = data[4]
    local date = data[5]
    local author = data[6]
    return note, type, name, date, author
end

-- ╭──────────────────────────────────────╮
-- │      Function: Get Current Time      │
-- ╰──────────────────────────────────────╯
function iWR:GetCurrentTimeByHours()
    -- Extract current time components
    ---@diagnostic disable-next-line: param-type-mismatch
    local CurrHour, CurrMinute, CurrSecond, CurrDay, CurrMonth, CurrYear = strsplit("/", date("%H/%M/%S/%d/%m/%y"), 6)
    -- Calculate the current time in hours
    local CurrentTime = tonumber(CurrHour) + tonumber(CurrDay) * 24 + tonumber(CurrMonth) * 720 + tonumber(CurrYear) * 8640
    -- Keep old saved timestamps comparable while ordering edits within an hour.
    CurrentTime = CurrentTime + tonumber(CurrMinute) / 60 + tonumber(CurrSecond) / 3600
    -- Format the current date as YYYY-MM-DD
    local CurrentDate = string.format("20".."%02d-%02d-%02d", tonumber(CurrYear), tonumber(CurrMonth), tonumber(CurrDay))
    -- Return both the current time in hours and the formatted current date
    return tonumber(CurrentTime), CurrentDate
end

function iWR:PlayNotificationSound()
    PlaySound(SOUNDKIT.RAID_WARNING, "Master")
end

function iWR:ShowNotificationPopup(matches)
    if iWRSettings.GroupWarnings and #matches > 0 then
        self.notificationPool = self.notificationPool or {}
        local notificationFrame
        for _, frame in ipairs(self.notificationPool) do
            if not frame:IsShown() then
                notificationFrame = frame
                break
            end
        end
        if not notificationFrame then
            notificationFrame = CreateFrame("Frame", nil, UIParent)
            notificationFrame.rows = {}
            notificationFrame.title = notificationFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
            notificationFrame.title:SetPoint("TOP", notificationFrame, "TOP", 0, -10)
            notificationFrame.title:SetFont("Fonts\\FRIZQT__.TTF", 20, "OUTLINE")
            notificationFrame:SetScript("OnUpdate", function(frame, elapsed)
                frame.elapsed = frame.elapsed + elapsed
                if frame.elapsed >= 10 then
                    frame:Hide()
                    for _, row in ipairs(frame.rows) do
                        row.playerInfo:SetText("")
                        row.noteText:SetText("")
                    end
                elseif frame.elapsed > 2 then
                    frame:SetAlpha(1 - (frame.elapsed - 2) / 8)
                end
            end)
            self.notificationPool[#self.notificationPool + 1] = notificationFrame
        end
        notificationFrame.elapsed = 0
        notificationFrame:SetAlpha(1)
        notificationFrame:SetSize(300, 100 + (#matches - 1) * 20)
        notificationFrame:ClearAllPoints()
        notificationFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 300)

        local title = notificationFrame.title
        title:SetText(L["GroupWarning"])

        -- Add information for each match
        local lastElement = title
        for index, match in ipairs(matches) do
            local row = notificationFrame.rows[index]
            if not row then
                row = {
                    playerInfo = notificationFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal"),
                    noteText = notificationFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal"),
                }
                notificationFrame.rows[index] = row
            end
            local playerInfo = row.playerInfo
            playerInfo:ClearAllPoints()
            playerInfo:SetPoint("TOP", lastElement, "BOTTOM", 0, -10)
            playerInfo:SetText(iWR.Colors.iWR .. match.name .. "|r" .. iWR.Colors.iWR .. " (" .. iWR.Colors[match.relation] .. iWR:GetTypeName(match.relation) .. iWR.Colors.iWR .. ")")
            playerInfo:SetFont("Fonts\\FRIZQT__.TTF", 16, "OUTLINE")

            -- Add note text
            local noteText = row.noteText
            noteText:ClearAllPoints()
            noteText:SetPoint("TOP", playerInfo, "BOTTOM", 0, -5)
            local preview = self:GetNotePreview(match.note, self.CONSTANTS.TOOLTIP_MAX_LINE_LENGTH * 2):gsub("|", "||")
            noteText:SetWidth(500)
            noteText:SetWordWrap(true)
            noteText:SetText(L["DetailNote"] .. " " .. iWR.Colors.Yellow .. preview .. "|r")
            noteText:SetFont("Fonts\\FRIZQT__.TTF", 14, "OUTLINE")
            playerInfo:Show()
            noteText:Show()

            lastElement = noteText
        end

        for index = #matches + 1, #notificationFrame.rows do
            local row = notificationFrame.rows[index]
            row.playerInfo:Hide()
            row.noteText:Hide()
        end

        if iWRSettings.SoundWarnings then
            iWR:PlayNotificationSound()
            iWR:DebugMsg("Warning sound was played.",3)
        end

        notificationFrame:Show()
    end
end

-- ╭──────────────────────────────────────────────╮
-- │      Guild Watchlist: Auto-Import Check     │
-- ╰──────────────────────────────────────────────╯
function iWR:CheckGuildWatchlist(databaseKey, guildName, playerName, playerRealm, classToken, raceToken, factionToken)
    if not iWRSettings.GuildWatchlist or not next(iWRSettings.GuildWatchlist) then return end
    if not guildName or guildName == "" then return end
    if iWRDatabase[databaseKey] then return end
    if iWR:IsSamePlayerName(playerName, iWR:GetUnitPlayerIdentity("player")) then return end

    local watchEntry = iWRSettings.GuildWatchlist[guildName]
    if not watchEntry then return end
    local relationType, noteAuthorOverride, customNote
    if type(watchEntry) == "table" then
        relationType = watchEntry.type
        noteAuthorOverride = watchEntry.author
        customNote = watchEntry.note
    else
        relationType = watchEntry
        noteAuthorOverride = ""
        customNote = ""
        iWRSettings.GuildWatchlist[guildName] = { type = relationType, author = "", note = "" }
    end

    local currentTime, currentDate = iWR:GetCurrentTimeByHours()
    local noteAuthor = (noteAuthorOverride and noteAuthorOverride ~= "") and noteAuthorOverride or iWR:ColorizePlayerNameByClass(iWR:GetUnitPlayerIdentity("player"), select(2, UnitClass("player")))
    local capitalizedName, capitalizedRealm = iWR:FormatNameAndRealm(playerName, playerRealm)
    local dbName = classToken and iWR.Colors.Classes[classToken] and (iWR.Colors.Classes[classToken] .. capitalizedName) or (iWR.Colors.Gray .. capitalizedName)

    local importNote = (customNote and customNote ~= "") and customNote or string.format(L["GuildWatchlistDefaultNote"], guildName)

    iWRDatabase[databaseKey] = {
        importNote,             -- [1] Note (custom or auto guild note)
        relationType,       -- [2] Type
        currentTime,        -- [3] Timestamp
        dbName,             -- [4] Display name (colored)
        currentDate,        -- [5] Date
        noteAuthor,         -- [6] Author
        capitalizedRealm,   -- [7] Realm
        factionToken or UnitFactionGroup("target") or "",  -- [8] Faction
        [12] = classToken or "",            -- [12] Class token
        [13] = raceToken or select(2, UnitRace("target")) or "", -- [13] Race token
    }

    print(string.format(L["GuildWatchlistAutoImport"], dbName .. iWR.Colors.Reset, guildName))
    iWR:DebugMsg("Guild Watchlist: Auto-imported " .. capitalizedName .. "-" .. capitalizedRealm .. " (Guild: " .. guildName .. ", Type: " .. relationType .. ")", 3)

    -- Update target frame if we just imported the current target
    iWR:UpdateTargetFrame()
end

function iWR:HandleGroupRosterUpdate(wasInGroup, isInGroup)
    if isInGroup == nil then isInGroup = iWR:SharingCall(IsInGroup) end
    if isInGroup == false and wasInGroup then
        -- Player has left the group, wipe warned players and session log tracker
        wipe(iWR.WarnedPlayers)
        iWR:EndGroupLogSession()
        iWR:DebugMsg("Player has left the group. Warned players list wiped.", 3)
    elseif isInGroup == true then
        iWR:CheckGroupMembersAgainstDatabase()
        iWR:LogGroupMembers()
    end
end


function iWR:CheckGroupMembersAgainstDatabase()
    local numGroupMembers = iWR:SharingCall(GetNumGroupMembers)
    local isInRaid = iWR:SharingCall(IsInRaid)
    if type(numGroupMembers) ~= "number" or type(isInRaid) ~= "boolean" then return end
    local matches = {}
    local playerKey = iWR:GetPlayerDatabaseKey(iWR:SharingCall(iWR.GetUnitPlayerIdentity, iWR, "player"))

    local maxPartyIndex = isInRaid and numGroupMembers or (numGroupMembers - 1)

    for i = 1, math.min(40, maxPartyIndex) do
        local unitID = isInRaid and "raid" .. i or "party" .. i
        local targetName, targetRealm = iWR:SharingCall(iWR.GetUnitPlayerIdentity, iWR, unitID)
        local databaseKey, capitalizedName, capitalizedRealm
        if type(targetName) == "string" and targetName ~= UNKNOWNOBJECT and targetName ~= "Unknown" then
            databaseKey, capitalizedName, capitalizedRealm = iWR:GetPlayerDatabaseKey(targetName, targetRealm)
        end

        if databaseKey and not iWR.WarnedPlayers[databaseKey] then
            iWR.WarnedPlayers[databaseKey] = true
            if playerKey ~= databaseKey then
                if iWRDatabase[databaseKey] then
                    local data = iWR:GetDatabaseEntry(databaseKey)
                    if data and next(data) ~= nil then
                        local relationValue = data[2]
                        if relationValue and relationValue < 0 then
                            local note = data[1] or ""
                            table.insert(matches, { name = data[4], relation = relationValue, note = note })
                        end
                    end
                else
                    -- Guild Watchlist: auto-import if group member's guild is watched
                    local watchlist = iWRSettings.GuildWatchlist
                    local guildName = watchlist and next(watchlist) and iWR:SharingCall(GetGuildInfo, unitID)
                    if guildName and watchlist[guildName] then
                        local _, classToken = iWR:SharingCall(UnitClass, unitID)
                        local _, raceToken = iWR:SharingCall(UnitRace, unitID)
                        iWR:CheckGuildWatchlist(databaseKey, guildName, capitalizedName, capitalizedRealm, classToken, raceToken or "",
                            iWR:SharingCall(UnitFactionGroup, unitID) or "")
                        -- Check if auto-imported with negative type for warning
                        if iWRDatabase[databaseKey] then
                            local data = iWR:GetDatabaseEntry(databaseKey)
                            if data and next(data) ~= nil then
                                local relationValue = data[2]
                                if relationValue and relationValue < 0 then
                                    local note = data[1] or ""
                                    table.insert(matches, { name = data[4], relation = relationValue, note = note })
                                end
                            end
                        end
                    end
                end
            end
        end
    end

    -- Show a notification popup and print a message if any matches were found
    if #matches > 0 then
        iWR:ShowNotificationPopup(matches)

        -- Construct chat message
        local chatMessage = L["GroupWarning"]
        for _, match in ipairs(matches) do
            chatMessage = chatMessage .. " " .. match.name .. " (" .. iWR.Colors[match.relation] .. iWR:GetTypeName(match.relation) .. iWR.Colors.Reset .. "), "
        end

        -- Print message to chat
        print(chatMessage:sub(1, -3)) -- Remove the trailing comma
    end
end

-- ╭────────────────────────────────────────────────╮
-- │      Group Log: Automatic Member Logging      │
-- ╰────────────────────────────────────────────────╯
-- Session history and dungeon visits are managed in iWillRemember_GroupLog.lua.

-- ╭────────────────────────────────────────╮
-- │      Function: Update the Tooltip      │
-- ╰────────────────────────────────────────╯
function iWR:UpdateTooltip()
    local tooltip = GameTooltip
    if tooltip:IsVisible() then
        tooltip:Hide()
    end
end

-- Function to create a button
function iWR:CreateRelationButton(parent, size, position, texture, label, onClick)
    -- Create the button
    local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    self:StyleButton(button)
    button:SetSize(size[1], size[2])
    button:SetPoint(unpack(position))
    button:SetScript("OnClick", onClick)

    -- Add an icon to the button
    local iconTexture = button:CreateTexture(nil, "ARTWORK")
    iconTexture:SetSize(size[1] - 8, size[2] - 8)
    iconTexture:SetPoint("CENTER", button, "CENTER", 0, 0)
    iconTexture:SetTexture(texture)
    button.iconTexture = iconTexture

    -- Add a label below the button
    local buttonLabel = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    buttonLabel:SetPoint("TOP", button, "BOTTOM", 0, -3)
    buttonLabel:SetWidth(size[1] + 4)
    buttonLabel:SetWordWrap(false)
    buttonLabel:SetText(label)

    return button, buttonLabel
end

function iWR:FormatNameAndRealm(name, realm)
    -- Ensure the inputs are strings to prevent errors
    if not name or type(name) ~= "string" then
        iWR:DebugMsg("Format name not string: " .. name or nil,3)
        name = ""
    end
    if not realm or type(realm) ~= "string" then
        iWR:DebugMsg("Format realm not string: " .. realm or nil,3)
        realm = ""
    end
    return self:ResolvePlayerIdentity(name, realm)
end

function iWR:SetTargetFrameShadowedUnitFrames()
    local portraitParent = _G["SUFUnittarget"]
    local shadowunitframes = true;
    if shadowunitframes then
        iWR:DebugMsg("Using Portrait Parent: " .. portraitParent:GetName(), 3)

        local databaseKey = iWR:GetPlayerDatabaseKey(iWR:GetUnitPlayerIdentity("target"))
        if not databaseKey then return end

        -- Ensure the database entry exists
        if not iWRDatabase[databaseKey] then
            iWR:DebugMsg("Target [" .. databaseKey .. "] not found in the database. [SetTargetFrameShadowedUnitFrames]", 1)
            return
        end

        -- Create or update the custom frame
        if not iWR.customFrame then
            iWR.customFrame = CreateFrame("Frame", nil, portraitParent)
            iWR.customFrame.texture = iWR.customFrame:CreateTexture(nil, "OVERLAY")
        end

        local dragonFrame = iWR.customFrame
        dragonFrame:SetFrameLevel(6)
        dragonFrame:Show()

        local dragonTexture = dragonFrame.texture
        dragonTexture:SetDrawLayer('ARTWORK', 3)

        local targetRelation = iWRDatabase[databaseKey][2]
        local typeName = iWR.Types[targetRelation]

        if typeName == "Superior" then
            dragonTexture:SetTexture('Interface\\Addons\\iWillRemember\\Images\\TargetFrames\\ShadowedUnitFrames\\winged-dragon-elite.blp')
            dragonTexture:SetSize(77, 75)
            dragonTexture:SetPoint('CENTER', portraitParent, 'CENTER', 81, -12)
            dragonTexture:SetVertexColor(0.3, 0.65, 1, 1)
        elseif typeName == "Respected" then
            dragonTexture:SetTexture('Interface\\Addons\\iWillRemember\\Images\\TargetFrames\\ShadowedUnitFrames\\winged-dragon-elite.blp')
            dragonTexture:SetSize(77, 75)
            dragonTexture:SetPoint('CENTER', portraitParent, 'CENTER', 81, -12)
            dragonTexture:SetVertexColor(0, 0.9, 0, 1)
        elseif typeName == "Liked" then
            dragonTexture:SetTexture('Interface\\Addons\\iWillRemember\\Images\\TargetFrames\\ShadowedUnitFrames\\dragon-elite.blp')
            dragonTexture:SetSize(77, 75)
            dragonTexture:SetPoint('CENTER', portraitParent, 'CENTER', 81, -12)
            dragonTexture:SetVertexColor(0, 0.7, 0, 1)
        elseif typeName == "Disliked" then
            dragonTexture:SetTexture('Interface\\Addons\\iWillRemember\\Images\\TargetFrames\\ShadowedUnitFrames\\dragon-elite.blp')
            dragonTexture:SetSize(77, 75)
            dragonTexture:SetPoint('CENTER', portraitParent, 'CENTER', 81, -12)
            dragonTexture:SetVertexColor(0.7, 0, 0, 1)
        elseif typeName == "Hated" then
            dragonTexture:SetTexture('Interface\\Addons\\iWillRemember\\Images\\TargetFrames\\ShadowedUnitFrames\\winged-dragon-elite.blp')
            dragonTexture:SetSize(77, 75)
            dragonTexture:SetPoint('CENTER', portraitParent, 'CENTER', 81, -12)
            dragonTexture:SetVertexColor(0.9, 0, 0, 1)
        else
            iWR:DebugMsg("Relationship type is missing. [SetTargetFrameShadowedUnitFrames]", 1)
            dragonFrame:Hide()
        end
        local r, g, b = iWR:GetLevelColor(targetRelation)
        dragonTexture:SetVertexColor(r, g, b, 1)

        iWR:DebugMsg("Custom frame successfully anchored to:" .. portraitParent:GetName() .. ".", 3)
    else
        iWR:DebugMsg("ShadowedUnitFrames portrait frame not found.", 1)
    end
end

function iWR:SetTargetFrameForeverDragon(databaseKey)
    local portraitParent = _G["TargetFrame"]
    if portraitParent then
        local dragonOffsetX, dragonOffsetY = 6, 0
        local largeDragonOffsetX = 15
        local container = portraitParent.TargetFrameContainer
        local content = portraitParent.TargetFrameContent
        local contentMain = content and content.TargetFrameContentMain
        local portraitAnchor = _G["TargetFramePortrait"]
            or (container and (container.Portrait or container.TargetFramePortrait))
            or (contentMain and (contentMain.Portrait or contentMain.TargetFramePortrait))
            or portraitParent.Portrait
            or portraitParent.portrait
            or portraitParent
        iWR:DebugMsg("Using Portrait Parent: " .. portraitParent:GetName(), 3)

        databaseKey = databaseKey or iWR:GetPlayerDatabaseKey(iWR:GetUnitPlayerIdentity("target"))
        if not databaseKey then return end

        -- Ensure the database entry exists
        if not iWRDatabase[databaseKey] then
            iWR:DebugMsg("Target [" .. databaseKey .. "] not found in the database. [SetTargetFrameForeverDragon]", 1)
            return
        end

        -- Create or update the custom frame
        if not iWR.customFrame then
            iWR.customFrame = CreateFrame("Frame", nil, portraitParent)
            iWR.customFrame.texture = iWR.customFrame:CreateTexture(nil, "OVERLAY")
        end

        local dragonFrame = iWR.customFrame
        dragonFrame:SetParent(portraitParent)
        dragonFrame:SetFrameLevel(portraitParent:GetFrameLevel() + 2)
        dragonFrame:Show()

        local dragonTexture = dragonFrame.texture
        -- Bundled Dragonflight-style atlas; DragonFlightUI is not required.
        dragonTexture:SetTexture(iWR.AddonPath .. "Images\\TargetFrames\\Forever\\uiunitframeboss2x.blp")
        dragonTexture:SetDrawLayer('ARTWORK', 3)
        dragonTexture:ClearAllPoints()

        local targetRelation = iWRDatabase[databaseKey][2]
        local typeName = iWR.Types[targetRelation]

        if typeName == "Superior" then
            dragonTexture:SetTexCoord(0.001953125, 0.388671875, 0.001953125, 0.31835937)
            dragonTexture:SetSize(99, 81)
            dragonTexture:SetPoint('CENTER', portraitAnchor, 'CENTER', largeDragonOffsetX, dragonOffsetY)
            dragonTexture:SetVertexColor(0.3, 0.65, 1, 1)
        elseif typeName == "Respected" then
            dragonTexture:SetTexCoord(0.001953125, 0.388671875, 0.001953125, 0.31835937)
            dragonTexture:SetSize(99, 81)
            dragonTexture:SetPoint('CENTER', portraitAnchor, 'CENTER', largeDragonOffsetX, dragonOffsetY)
            dragonTexture:SetVertexColor(0, 0.9, 0, 1)
        elseif typeName == "Liked" then
            dragonTexture:SetTexCoord(0.001953125, 0.314453125, 0.322265625, 0.630859375)
            dragonTexture:SetSize(80, 79)
            dragonTexture:SetPoint('CENTER', portraitAnchor, 'CENTER', dragonOffsetX, dragonOffsetY)
            dragonTexture:SetVertexColor(0, 0.7, 0, 1)
        elseif typeName == "Disliked" then
            dragonTexture:SetTexCoord(0.001953125, 0.314453125, 0.322265625, 0.630859375)
            dragonTexture:SetSize(80, 79)
            dragonTexture:SetPoint('CENTER', portraitAnchor, 'CENTER', dragonOffsetX, dragonOffsetY)
            dragonTexture:SetVertexColor(0.7, 0, 0, 1)
        elseif typeName == "Hated" then
            dragonTexture:SetTexCoord(0.001953125, 0.388671875, 0.001953125, 0.31835937)
            dragonTexture:SetSize(99, 81)
            dragonTexture:SetPoint('CENTER', portraitAnchor, 'CENTER', largeDragonOffsetX, dragonOffsetY)
            dragonTexture:SetVertexColor(0.9, 0, 0, 1)
        else
            iWR:DebugMsg("Relationship type is missing. [SetTargetFrameForeverDragon]", 1)
            dragonFrame:Hide()
        end
        local r, g, b = iWR:GetLevelColor(targetRelation)
        dragonTexture:SetVertexColor(r, g, b, 1)

        iWR:DebugMsg("Custom frame successfully anchored to:" .. portraitParent:GetName() .. ".", 3)
    else
        iWR:DebugMsg("Default TargetFrame was not found for the dragon overlay.", 1)
    end
end

function iWR:SetTargetFrameDefault()
    -- Validate target existence and ensure it's a player
    if not UnitExists("target") or not UnitIsPlayer("target") then
        iWR:DebugMsg("No valid target found or target is not a player.", 1)
        if iWR.customFrame then iWR.customFrame:Hide() end
        return
    end

    local databaseKey = iWR:GetPlayerDatabaseKey(iWR:GetUnitPlayerIdentity("target"))
    if not databaseKey then
        if iWR.customFrame then iWR.customFrame:Hide() end
        return
    end

    -- Ensure the database entry exists
    if not iWRDatabase[databaseKey] then
        iWR:DebugMsg("Target [" .. databaseKey .. "] not found in the database. [SetTargetFrameDefault]", 1)
        if iWR.customFrame then iWR.customFrame:Hide() end
        return
    end

    -- Get the target type (index 2 in database entry) and validate
    local targetType = iWRDatabase[databaseKey][2]
    if not targetType or not iWR.TargetFrames[targetType] then
        iWR:DebugMsg("Invalid target type or no texture defined for target type: " .. tostring(targetType), 1)
        if iWR.customFrame then iWR.customFrame:Hide() end
        return
    end

    -- Classic Era has TargetFrameTextureFrameTexture — set it directly
    if TargetFrameTextureFrameTexture then
        TargetFrameTextureFrameTexture:SetTexture(iWR.TargetFrames[targetType])
        iWR.modifiedTargetTexture = true
        iWR:DebugMsg("Default frame updated for target [" .. databaseKey .. "] with type [" .. iWR.Colors[targetType] .. iWR:GetTypeName(targetType) .. "].", 3)
    else
        -- Fallback: use custom overlay frame on TargetFrame
        local portraitParent = _G["TargetFrame"]
        if not portraitParent then
            iWR:DebugMsg("TargetFrame not found for overlay. [SetTargetFrameDefault]", 1)
            return
        end

        if not iWR.customFrame then
            iWR.customFrame = CreateFrame("Frame", nil, portraitParent)
            iWR.customFrame.texture = iWR.customFrame:CreateTexture(nil, "OVERLAY")
        end

        local overlayFrame = iWR.customFrame
        overlayFrame:SetParent(portraitParent)
        overlayFrame:SetFrameLevel(portraitParent:GetFrameLevel() + 2)
        overlayFrame:Show()

        local overlayTexture = overlayFrame.texture
        overlayTexture:ClearAllPoints()
        overlayTexture:SetTexture(iWR.TargetFrames[targetType])
        overlayTexture:SetDrawLayer("ARTWORK", 3)
        overlayTexture:SetAllPoints(portraitParent)
        overlayTexture:Show()

        iWR:DebugMsg("Overlay frame updated for target [" .. databaseKey .. "] with type [" .. iWR.Colors[targetType] .. iWR:GetTypeName(targetType) .. "].", 3)
    end
end

-- ╭────────────────────────────────────────╮
-- │      Function: Add new line if long    │
-- ╰────────────────────────────────────────╯
function iWR:GetPlainNoteText(note)
    if self:IsSharingSecret(note) or type(note) ~= "string" then return "" end
    return (StripColorCodes(note):gsub("|H.-|h(.-)|h", "%1"):gsub("|T.-|t", ""):gsub("|A.-|a", ""))
end

function iWR:GetNotePreview(note, maxLength)
    local text = self:GetPlainNoteText(note):gsub("%s+", " "):match("^%s*(.-)%s*$")
    local count, cutoff = 0, 1
    for position in text:gmatch("()[^\128-\191]") do
        count = count + 1
        if count == maxLength - 2 then cutoff = position end
        if count > maxLength then return text:sub(1, cutoff - 1):gsub("%s+$", "") .. "..." end
    end
    return text
end

function iWR:GetLatestNotes()
    local latest = {}
    local function include(key, entry, note, historyIndex)
        if self:IsSharingSecret(note) or type(note) ~= "table" or not self:VerifyInputNote(note[1]) then return end

        local noteDate = note[historyIndex and 4 or 5]
        if self:IsSharingSecret(noteDate) or type(noteDate) ~= "string" then noteDate = "" end
        local timestamp = note[3]
        timestamp = not self:IsSharingSecret(timestamp) and tonumber(timestamp) or 0
        if timestamp ~= timestamp then timestamp = 0 end
        -- Dates break ties at month boundaries in the saved hour-based timestamps.
        local day = noteDate:match("^%d%d%d%d%-%d%d%-%d%d$") or ""
        local sequence = historyIndex or math.huge
        local position = #latest + 1
        while position > 1 do
            local previous = latest[position - 1]
            local newer = day > previous.day or (day == previous.day and (timestamp > previous.timestamp
                or (timestamp == previous.timestamp and (key < previous.key
                    or (key == previous.key and sequence > previous.sequence)))))
            if not newer then break end
            position = position - 1
        end
        if position > 10 then return end

        local name, author = entry[4], note[historyIndex and 5 or 6]
        local level, personal = note[2], note[historyIndex and 6 or 9]
        table.insert(latest, position, {
            key = key,
            historyIndex = historyIndex,
            name = not self:IsSharingSecret(name) and type(name) == "string" and name ~= "" and name or key,
            author = not self:IsSharingSecret(author) and type(author) == "string" and author or "",
            level = not self:IsSharingSecret(level) and type(level) == "number" and level or 0,
            personal = not self:IsSharingSecret(personal) and personal == true,
            text = note[1],
            date = noteDate,
            day = day,
            timestamp = timestamp,
            sequence = sequence,
        })
        latest[11] = nil
    end

    for key, entry in pairs(iWRDatabase or {}) do
        if not self:IsSharingSecret(key) and type(key) == "string"
            and not self:IsSharingSecret(entry) and type(entry) == "table" then
            include(key, entry, entry)
            local history = entry[10]
            if not self:IsSharingSecret(history) and type(history) == "table" then
                for index, note in ipairs(history) do include(key, entry, note, index) end
            end
        end
    end
    return latest
end
function iWR:AddNoteToTooltip(tooltip, note, color, prefix)
    local lineLength = self.CONSTANTS.TOOLTIP_MAX_LINE_LENGTH
    local text
    if iWRSettings and iWRSettings.TooltipShowFullNote then
        text = self:GetPlainNoteText(note):gsub("\r\n", "\n"):gsub("\r", "\n"):match("^%s*(.-)%s*$")
    else
        text = self:GetNotePreview(note, lineLength * 2 - 5)
    end
    if text == "" then return end

    color = color or self.Colors.Default or ""
    prefix = prefix or ""
    for line in (text .. "\n"):gmatch("(.-)\n") do
        local remaining = line
        repeat
            local count, split = 0, #remaining + 1
            for position in remaining:gmatch("()[^\128-\191]") do
                count = count + 1
                if count > lineLength then
                    split = position
                    break
                end
            end
            local part = remaining:sub(1, split - 1)
            if split <= #remaining then
                local space = part:match(".*() ")
                if space and space > 1 and #part - space < 5 then
                    split, part = space + 1, part:sub(1, space - 1)
                end
            end
            tooltip:AddLine(prefix .. color .. (part ~= "" and part:gsub("|", "||") or " ") .. "|r", 1, 0.82, 0)
            remaining = remaining:sub(split):gsub("^%s+", "")
            prefix = ""
        until remaining == ""
    end
end

-- ╭──────────────────────────────────────────────╮
-- │      Function: Strip Color Codes Function    │
-- ╰──────────────────────────────────────────────╯
function StripColorCodes(input)
    if type(input) ~= "string" then return "" end
    return input:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
end

-- ╭────────────────────────────────────────╮
-- │      Colorize Player Name by Class     │
-- ╰────────────────────────────────────────╯
function iWR:ColorizePlayerNameByClass(playerName, class)
    if self:IsSharingSecret(playerName) or type(playerName) ~= "string" then return "" end
    if self:IsSharingSecret(class) then class = nil end
    if iWR.Colors.Classes[class] then
        return iWR.Colors.Classes[class] .. playerName .. iWR.Colors.Reset
    else
        return iWR.Colors.iWR .. playerName .. iWR.Colors.Reset
    end
end

-- ╭──────────────────────────────────╮
-- │      Set New Targeting Frame     │
-- ╰──────────────────────────────────╯
function iWR:SetTargetingFrame()
    -- Always clear iWR's decoration before reading the new target. Modern
    -- clients can protect hostile target data, and that guard must not leave
    -- the previous friendly target's dragon visible.
    if iWR.customFrame then
        iWR.customFrame:Hide()
    end

    -- Reset Classic texture only if iWR modified it
    if iWR.modifiedTargetTexture and TargetFrameTextureFrameTexture then
        -- Restore correct texture based on target classification (elite/rare/boss/normal)
        local classification = iWR:SharingCall(UnitExists, "target")
            and iWR:SharingCall(UnitClassification, "target") or "normal"
        if classification == "worldboss" or classification == "boss" then
            TargetFrameTextureFrameTexture:SetTexture("Interface\\TargetingFrame\\UI-TargetingFrame-Elite")
        elseif classification == "rareelite" then
            TargetFrameTextureFrameTexture:SetTexture("Interface\\TargetingFrame\\UI-TargetingFrame-Rare-Elite")
        elseif classification == "elite" then
            TargetFrameTextureFrameTexture:SetTexture("Interface\\TargetingFrame\\UI-TargetingFrame-Elite")
        elseif classification == "rare" then
            TargetFrameTextureFrameTexture:SetTexture("Interface\\TargetingFrame\\UI-TargetingFrame-Rare")
        else
            TargetFrameTextureFrameTexture:SetTexture("Interface\\TargetingFrame\\UI-TargetingFrame")
        end
        iWR:DebugMsg("Restored target frame texture for classification: " .. classification, 3)
        iWR.modifiedTargetTexture = false
    end
    -- Only proceed for players
    if not iWR:SharingCall(UnitIsPlayer, "target") then return end

    local databaseKey, targetName, targetRealm = iWR:GetPlayerDatabaseKey(iWR:GetUnitPlayerIdentity("target"))
    if not databaseKey then return end

    local typingName = false
    if iWRNameInput and iWRNameInput:HasFocus() then
        local text = iWRNameInput:GetText()
        typingName = iWR:IsSharingSecret(text)
            or (type(text) == "string" and text ~= "" and text ~= L["DefaultNameInput"])
    end

    -- Reset note input if Discord link is set (guard for panel not yet created)
    if not typingName and iWRNoteInput and iWRNoteInput:GetText() == L["DiscordLink"] then
        iWRNoteInput:SetText(L["DefaultNoteInput"])
    end

    local _, class = iWR:SharingCall(UnitClass, "target")
    local _, race = iWR:SharingCall(UnitRace, "target")
    local faction = iWR:SharingCall(UnitFactionGroup, "target")

    -- Check if the target is in the database
    if not iWRDatabase[databaseKey] then
        -- Guild Watchlist: auto-import if target's guild is watched
        local guildName = iWR:SharingCall(GetGuildInfo, "target")
        if guildName and iWRSettings.GuildWatchlist and iWRSettings.GuildWatchlist[guildName] then
            iWR:CheckGuildWatchlist(databaseKey, guildName, targetName, targetRealm, class, race, faction)
        end

        -- Re-check after potential guild import
        if not iWRDatabase[databaseKey] then
            -- Easter egg: auto-add addon author (Anniversary TBC only)
            local toc = tonumber(iWR.GameTocVersion) or 0
            if databaseKey == "Baldvin-Spineshatter" and toc >= 20500 and toc < 30000 and UnitName("player") ~= "Baldvin" then
                local currentTime, currentDate = iWR:GetCurrentTimeByHours()
                local dbName = class and (iWR.Colors.Classes[class] .. "Baldvin") or (iWR.Colors.Gray .. "Baldvin")
                iWRDatabase[databaseKey] = {
                    "iWR Author",                           -- [1] Note
                    10,                                     -- [2] Type (Superior)
                    currentTime,                            -- [3] Timestamp
                    dbName,                                 -- [4] Display name
                    currentDate,                            -- [5] Date
                    iWR.Colors.iWR .. "iWillRemember",      -- [6] Author
                    "Spineshatter",                         -- [7] Realm
                    faction or "",                          -- [8] Faction
                    [12] = class or "",                     -- [12] Class token
                    [13] = race or "",                      -- [13] Race token
                }
            else
                if not typingName and iWRNameInput then
                    iWRNameInput:SetText(class and iWR:ColorizePlayerNameByClass(targetName, class) or targetName)
                end
                -- Reset menu fields if open (target not in database)
                if not typingName and iWRPanel and iWRPanel:IsVisible() then
                    if iWRNoteInput then iWRNoteInput:SetText(L["DefaultNoteInput"]) end
                    if iWR.SetSliderValue then iWR:SetSliderValue(0) end
                    if iWR.SetPersonalCheckbox then iWR:SetPersonalCheckbox(false) end
                end
                if targetRealm == iWR.CurrentRealm then
                    iWR:DebugMsg("Target [|r" .. (iWR.Colors.Classes[class] or iWR.Colors.Gray) .. targetName .. iWR.Colors.iWR .. "] was not found in Database. [SetTargetingFrame]", 3)
                else
                    iWR:DebugMsg("Target [|r" .. (iWR.Colors.Classes[class] or iWR.Colors.Gray) .. targetName .. iWR.Colors.iWR .. "] from realm [" .. iWR.Colors.Reset .. (targetRealm or "Unknown Realm") .. iWR.Colors.iWR .. "] was not found in Database.", 3)
                end
                return
            end
        end
    end

    -- If the target is in the database and has a valid type
    local data = iWRDatabase[databaseKey]
    if data[2] ~= 0 then
        -- Verify and update the class in the database if necessary
        local classUpdated = iWR:VerifyTargetClassinDB(databaseKey, class, targetName)
        data[12] = class or data[12] or ""
        data[13] = race or data[13] or ""

        -- Update faction if available and missing
        local factionAdded = faction and (not data[8] or data[8] == "")
        if factionAdded then data[8] = faction end
        if classUpdated or factionAdded then
            local message = classUpdated and (factionAdded and "CharNoteClassFactionUpdate" or "CharNoteColorUpdate")
                or "CharNoteFactionUpdate"
            print(L[message]:format(data[4] or targetName))
        end
        if faction then
            iWR:DebugMsg("Target faction: " .. faction, 3)
        end

        -- Set the input box to the colored player name (guard for panel not yet created)
        if not typingName and iWRNameInput then
            iWRNameInput:SetText(class and iWR:ColorizePlayerNameByClass(targetName, class) or targetName)
        end

        -- Auto-fill menu fields if open (target found in database)
        if not typingName and iWRPanel and iWRPanel:IsVisible() then
            if iWRNoteInput and data[1] and data[1] ~= "" then
                iWRNoteInput:SetText(data[1])
            elseif iWRNoteInput then
                iWRNoteInput:SetText(L["DefaultNoteInput"])
            end
            if iWR.SetSliderValue then
                iWR:SetSliderValue(data[2] or 0)
            end
            if iWR.SetPersonalCheckbox then iWR:SetPersonalCheckbox(data[9]) end
        end

        -- Update the target frame based on settings
        if iWRSettings.UpdateTargetFrame then
            iWR:DebugMsg("TargetFrameType = " .. (iWR.ImagePath or "nil"), 3)
            iWR:SetTargetFrameForeverDragon(databaseKey)
        end

        if targetRealm == iWR.CurrentRealm then
            iWR:DebugMsg("Target [|r" .. (iWR.Colors.Classes[class] or iWR.Colors.Gray) .. targetName .. iWR.Colors.iWR .. "] was found in Database.", 3)
        else
            iWR:DebugMsg("Target [|r" .. (iWR.Colors.Classes[class] or iWR.Colors.Gray) .. targetName .. iWR.Colors.iWR .. "] from realm [" .. iWR.Colors.Reset .. (targetRealm or "Unknown Realm") .. iWR.Colors.iWR .. "] was found in Database.", 3)
        end
    end
end
-- Function to normalize realm names (Handles both spaced and non-spaced versions)
local function NormalizeRealmName(realm)
    if not realm or realm == "" then return iWR.CurrentRealm end

    -- Ensure space is added before capital letters if missing (e.g., "LoneWolf" → "Lone Wolf")
    local formattedRealm = realm:gsub("(%l)(%u)", "%1 %2")

    -- Ensure correct casing (capitalize first letter of each word, UTF-8 safe)
    formattedRealm = formattedRealm:gsub("(%a)([%w]*)", function(first, rest)
        return first:upper() .. rest:lower()  -- Realm names are ASCII, safe to use upper/lower
    end)

    -- Check if either format exists in the database
    if iWRDatabase[realm] then
        return realm
    elseif iWRDatabase[formattedRealm] then
        return formattedRealm
    end

    -- Default to formatted realm if nothing is found
    return formattedRealm
end

local chatIconTooltipEventsRegistered = false
local chatIconTooltipEventsUnavailable = false
local activeChatIconTooltipFrame
local chatIconTooltipMouseWasEnabled

local function HideChatIconTooltip(chatFrame)
    if activeChatIconTooltipFrame ~= chatFrame then return end
    activeChatIconTooltipFrame = nil
    if GameTooltip and GameTooltip.iWRChatIconOwner == chatFrame then
        GameTooltip.iWRChatIconOwner = nil
        GameTooltip:Hide()
        if chatIconTooltipMouseWasEnabled ~= nil then
            GameTooltip:EnableMouse(chatIconTooltipMouseWasEnabled)
        end
    end
    chatIconTooltipMouseWasEnabled = nil
end

local function ShowChatIconTooltip(self, link)
    if not iWRSettings or not iWRSettings.ShowChatIcons or issecretvalue and issecretvalue(link) then
        HideChatIconTooltip(self)
        return
    end
    local databaseKey = type(link) == "string" and link:match("^addon:iWR:(.+)$")
    databaseKey = databaseKey and iWR:NormalizePlayerDatabaseKey(databaseKey)
    local data = databaseKey and iWRDatabase[databaseKey]
    if not data or not GameTooltip then
        HideChatIconTooltip(self)
        return
    end

    activeChatIconTooltipFrame = self
    GameTooltip.iWRChatIconOwner = self
    if chatIconTooltipMouseWasEnabled == nil and GameTooltip.IsMouseEnabled then
        chatIconTooltipMouseWasEnabled = GameTooltip:IsMouseEnabled()
    end
    GameTooltip:EnableMouse(false)
    GameTooltip:SetOwner(self, "ANCHOR_CURSOR")

    local typeIndex = tonumber(data[2]) or 0
    local typeName = iWR:GetTypeName(typeIndex)
    local displayName = StripColorCodes(data[4] or databaseKey)
    GameTooltip:SetText(string.format(L["ChatIconTooltipTitle"], typeName or "iWR"), 1, 0.59, 0.09)
    GameTooltip:AddLine(string.format(L["ChatIconTooltipPlayer"], displayName), 1, 1, 1)
    iWR:AddNoteToTooltip(GameTooltip, data[1])
    if iWRSettings.TooltipShowAuthor and data[6] and data[6] ~= "" then
        local author = StripColorCodes(data[6])
        local savedDate = data[5] and data[5] ~= "" and (" (" .. data[5] .. ")") or ""
        GameTooltip:AddLine((L["DetailAuthor"] or "Author:") .. " " .. author .. savedDate, 0.75, 0.75, 0.75, true)
    end
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine(L["ChatIconTooltipClick"], 1, 0.82, 0, true)
    GameTooltip:Show()
end

function iWR:InitializeChatIconTooltips()
    if chatIconTooltipEventsRegistered then return true end
    if not EventRegistry or type(EventRegistry.RegisterCallback) ~= "function" then
        if not chatIconTooltipEventsUnavailable then
            self:DebugMsg("Chat icon tooltips: chat hover events are not available yet.", 3)
            chatIconTooltipEventsUnavailable = true
        end
        return false
    end
    -- Register outside chat-message filters. Blizzard dispatches these events
    -- for every chat window, including temporary whisper windows.
    EventRegistry:RegisterCallback("ChatFrame.OnHyperlinkEnter", function(_, chatFrame, link)
        ShowChatIconTooltip(chatFrame, link)
    end, self)
    EventRegistry:RegisterCallback("ChatFrame.OnHyperlinkLeave", function(_, chatFrame)
        HideChatIconTooltip(chatFrame)
    end, self)
    chatIconTooltipEventsRegistered = true
    self:DebugMsg("Chat icon tooltips: registered chat hover events.", 3)
    return true
end

-- Function to add relationship icons to chat messages
local function AddRelationshipIconToChat(self, event, message, author, flags, ...)
    if issecretvalue and (issecretvalue(message) or issecretvalue(author)) then return false, message, author, flags, ... end
    if type(message) ~= "string" then return false, message, author, flags, ... end
    if iWRSettings.ShowChatIcons then
        if not author or author == "" then
            return false, message, author, flags, ...
        end

        local databaseKey, authorName, authorRealm = iWR:GetPlayerDatabaseKey(author)
        if not iWR:IsForeverClient() then
            local parsedName, parsedRealm = string.match(author, "^([^-]+)-?(.*)$")
            authorName = parsedName
            authorRealm = NormalizeRealmName(parsedRealm)
            databaseKey = authorName and (authorName .. "-" .. authorRealm) or nil
        end

        if not authorName or authorName == "" or not databaseKey then
            return false, message, author, flags, ...
        end

        -- Check the database using the constructed key
        if iWRDatabase[databaseKey] and not message:find("|Haddon:iWR:") then
            local iconPath = iWR:GetChatIcon(iWRDatabase[databaseKey][2])

            -- Zero dimensions make WoW scale the inline texture to this chat line's font.
            local iconString = string.format("|T%s:0:0|t", iconPath)
            local clickableLink = string.format("|cFFFFFF00|Haddon:iWR:%s|h%s|h|r", databaseKey, iconString)

            -- Prepend the clickable link to the message
            message = clickableLink .. " " .. message
        end
    end

    -- Ensure the message is returned unchanged if no modifications were made
    return false, message, author, flags, ...
end

function iWR:HandleHyperlink(link, text, button, chatFrame)
    local linkType, playerName = string.split(":", link)
    if linkType == "iWRPlayer" and playerName then
        local databaseKey = iWR:NormalizePlayerDatabaseKey(playerName)
        if databaseKey and iWRDatabase[databaseKey] then
            self:ShowDetailWindow(databaseKey)
        else
            iWR:DebugMsg("No data found for player: [" .. playerName .. "]",3)
        end
        return
    end
end

function iWR:ShowDetailWindow(playerName, historyIndex)
    -- Store row elements for easy updates
    self.detailRows = self.detailRows or {}
    self.detailRowPools = self.detailRowPools or {}

    -- Get player data
    local data = iWR:GetDatabaseEntry(playerName)
    if next(data) == nil then
        iWR:DebugMsg("No data found for player: [" .. playerName .. "]",3)
        return
    end

    -- Create the detail frame if it doesn't exist
    if not self.detailFrame then
        self.detailFrame = iWR:CreateiWRStyleFrame(UIParent, 420, 250, {"TOP", UIParent, "TOP", 0, -100})
        self.detailFrame:SetFrameStrata("DIALOG")
        self.detailFrame:EnableMouse(true)
        self.detailFrame:SetMovable(true)
        self.detailFrame:SetClampedToScreen(true)
        self.detailFrame:SetScript("OnDragStart", function(self) self:StartMoving() end)
        self.detailFrame:SetScript("OnMouseDown", function(self) self:StartMoving() end)
        self.detailFrame:SetScript("OnMouseUp", function(self) self:StopMovingOrSizing(); self:SetUserPlaced(true) end)
        self.detailFrame:RegisterForDrag("LeftButton", "RightButton")

        -- Add a title bar
        local titleBar = CreateFrame("Frame", nil, self.detailFrame, "BackdropTemplate")
        titleBar:SetHeight(31)
        titleBar:SetPoint("TOP", self.detailFrame, "TOP", 0, 0)
        titleBar:SetWidth(self.detailFrame:GetWidth())
        self:StyleSurface(titleBar, "header")
        local closeButton = self:CreatePanelCloseButton(titleBar, function() self.detailFrame:Hide() end)
        closeButton:SetPoint("RIGHT", -4, 0)

        -- Add a title text
        local titleText = titleBar:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
        titleText:SetPoint("LEFT", titleBar, "LEFT", 12, 0)
        titleText:SetText(iWR.Colors.iWR .. L["DetailPlayerDetails"])
        titleText:SetTextColor(0.9, 0.9, 1, 1)

        self.detailScroll = CreateFrame("ScrollFrame", nil, self.detailFrame, "UIPanelScrollFrameTemplate")
        self.detailScroll:SetPoint("TOPLEFT", self.detailFrame, "TOPLEFT", 8, -38)
        self.detailScroll:SetPoint("BOTTOMRIGHT", self.detailFrame, "BOTTOMRIGHT", -22, 38)
        self.StyleSettingsScroll(self.detailScroll)
        self.detailContent = CreateFrame("Frame", nil, self.detailScroll)
        self.detailContent:SetSize(390, 1)
        self.detailScroll:SetScrollChild(self.detailContent)
    end

    -- Clear and reset rows
    for _, row in ipairs(self.detailRows) do
        row:Hide()
        row:SetText("")
    end
    wipe(self.detailRows)

    local usedRows = {}
    local function AcquireRow(font)
        local pool = self.detailRowPools[font]
        if not pool then
            pool = {}
            self.detailRowPools[font] = pool
        end
        local index = (usedRows[font] or 0) + 1
        usedRows[font] = index
        local row = pool[index]
        if not row then
            row = self.detailContent:CreateFontString(nil, "OVERLAY", font)
            pool[index] = row
        end
        row:ClearAllPoints()
        self.detailRows[#self.detailRows + 1] = row
        return row
    end

    -- Populate new content
    local yOffset, scrollTo = -5, 0
    local detailsContent = {}
    local detailSign = data[2] > 0 and "+" or ""
    local detailTypeValue = detailSign .. data[2] .. " — " .. iWR:GetTypeName(data[2])
    local statusValue = data[9] and (iWR.Colors.Gray .. L["StatusPersonal"]) or (iWR.Colors.Green .. L["StatusShared"])
    if data[7] and data[7] ~= iWR.CurrentRealm then
        detailsContent = {
            {label = iWR.Colors.Default .. L["DetailName"] .. iWR.Colors.Reset, value = data[4]..iWR.Colors.Reset.."-"..data[7]},
            {label = iWR.Colors.Default .. L["DetailType"] .. iWR.Colors[data[2]], value = detailTypeValue},
            {label = iWR.Colors.Default .. L["DetailNote"] .. iWR.Colors[data[2]], value = data[1], isNote = true},
            {label = iWR.Colors.Default .. L["DetailAuthor"] .. iWR.Colors.Reset, value = data[6]},
            {label = iWR.Colors.Default .. L["DetailDate"], value = data[5]},
            {label = iWR.Colors.Default .. L["DetailStatus"], value = statusValue},
        }
    else
        detailsContent = {
            {label = iWR.Colors.Default .. L["DetailName"] .. iWR.Colors.Reset, value = data[4]},
            {label = iWR.Colors.Default .. L["DetailType"] .. iWR.Colors[data[2]], value = detailTypeValue},
            {label = iWR.Colors.Default .. L["DetailNote"] .. iWR.Colors[data[2]], value = data[1], isNote = true},
            {label = iWR.Colors.Default .. L["DetailAuthor"] .. iWR.Colors.Reset, value = data[6]},
            {label = iWR.Colors.Default .. L["DetailDate"], value = data[5]},
            {label = iWR.Colors.Default .. L["DetailStatus"], value = statusValue},
        }
    end
    for _, item in ipairs(detailsContent) do
        local row = AcquireRow("GameFontHighlight")
        row:SetPoint("TOPLEFT", self.detailContent, "TOPLEFT", 10, yOffset)
        row:SetWidth(370)
        row:SetWordWrap(true)
        row:SetNonSpaceWrap(true)
        row:SetText(item.label .. " " .. (item.value or "N/A"))
        row:Show()
        yOffset = yOffset - math.max(20, row:GetStringHeight() + (item.isNote and 10 or 6))
    end

    -- Note History section
    if data[10] and #data[10] > 0 then
        yOffset = yOffset - 5
        -- Separator line
        local separator = AcquireRow("GameFontHighlight")
        separator:SetPoint("TOPLEFT", self.detailContent, "TOPLEFT", 10, yOffset)
        separator:SetWidth(370)
        separator:SetText(iWR.Colors.iWR .. "--- " .. L["NotesHistory"] .. " " .. iWR.Colors.Gray .. string.format(L["NotesCount"], #data[10] + 1) .. iWR.Colors.iWR .. " ---")
        separator:Show()
        yOffset = yOffset - 18

        -- Iterate history from newest to oldest
        for i = #data[10], 1, -1 do
            if historyIndex == i then scrollTo = -yOffset end
            local h = data[10][i]
            local hNote = h[1] or ""
            local hLevel = h[2] or 0
            local hDate = h[4] or ""
            local hAuthor = h[5] or ""
            local hSign = hLevel > 0 and "+" or ""
            local hTypeName = iWR:GetTypeName(hLevel)

            -- Date + relation level header
            local headerRow = AcquireRow("GameFontNormalSmall")
            headerRow:SetPoint("TOPLEFT", self.detailContent, "TOPLEFT", 15, yOffset)
            headerRow:SetWidth(365)
            headerRow:SetText(iWR.Colors.Gray .. hDate .. "  " .. iWR.Colors[hLevel] .. hSign .. hLevel .. " — " .. hTypeName .. "  " .. iWR.Colors.Gray .. hAuthor)
            headerRow:Show()
            yOffset = yOffset - 14

            -- Note text
            if hNote ~= "" then
                local noteRow = AcquireRow("GameFontHighlightSmall")
                noteRow:SetPoint("TOPLEFT", self.detailContent, "TOPLEFT", 20, yOffset)
                noteRow:SetWidth(360)
                noteRow:SetWordWrap(true)
                noteRow:SetNonSpaceWrap(true)
                noteRow:SetText(iWR.Colors[hLevel] .. hNote)
                noteRow:Show()
                local noteHeight = noteRow:GetStringHeight()
                yOffset = yOffset - noteHeight - 6
            else
                yOffset = yOffset - 4
            end
        end
    end

    -- Edit & Remove buttons
    if not self.detailEditBtn then
        self.detailEditBtn = CreateFrame("Button", nil, self.detailFrame, "UIPanelButtonTemplate")
        self:StyleButton(self.detailEditBtn)
        self.detailEditBtn:SetSize(80, 22)
        self.detailEditBtn:SetText("Edit")
        self.detailEditBtn:SetNormalFontObject(GameFontNormal)
        self.detailEditBtn:SetPoint("BOTTOM", self.detailFrame, "BOTTOM", -50, 8)
    end
    if not self.detailRemoveBtn then
        self.detailRemoveBtn = CreateFrame("Button", nil, self.detailFrame, "UIPanelButtonTemplate")
        self:StyleButton(self.detailRemoveBtn, true)
        self.detailRemoveBtn:SetSize(80, 22)
        self.detailRemoveBtn:SetText("Remove")
        self.detailRemoveBtn:SetNormalFontObject(GameFontNormal)
        self.detailRemoveBtn:SetPoint("BOTTOM", self.detailFrame, "BOTTOM", 50, 8)
    end

    self.detailEditBtn:Show()
    self.detailRemoveBtn:Show()

    local capturedKey = playerName
    self.detailEditBtn:SetScript("OnClick", function()
        self.detailFrame:Hide()
        iWR:MenuOpen(data[4])
    end)
    self.detailRemoveBtn:SetScript("OnClick", function()
        StaticPopupDialogs["IWR_DETAIL_REMOVE"] = {
            text = iWR.Colors.iWR .. "Remove " .. (data[4] or capturedKey) .. iWR.Colors.iWR .. " from database?",
            button1 = "Yes",
            button2 = "No",
            OnAccept = function()
                local entry = iWRDatabase[capturedKey]
                if entry then
                    iWR:TombstoneEntireEntry(capturedKey, entry)
                end
                iWRDatabase[capturedKey] = nil
                iWR.ExpandedEntries[capturedKey] = nil
                self.detailFrame:Hide()
                iWR:PopulateDatabase()
                iWR:UpdateTargetFrame()
                print(L["CharNoteStart"] .. (data[4] or capturedKey) .. L["CharNoteRemoved"])
            end,
            timeout = 0,
            whileDead = true,
            hideOnEscape = true,
            preferredIndex = 3,
        }
        StaticPopup_Show("IWR_DETAIL_REMOVE")
    end)

    local contentHeight = -yOffset + 6
    local viewportHeight = math.min(contentHeight, math.max(120, UIParent:GetHeight() * 0.72 - 76))
    self.detailContent:SetHeight(contentHeight)
    self.detailFrame:SetHeight(viewportHeight + 76)
    self.detailFrame:Show()
    self.detailScroll:UpdateScrollChildRect()
    self.detailScroll:SetVerticalScroll(math.min(scrollTo, contentHeight - viewportHeight))
end

function iWR:UpdateDetailWindow(updatedData)
    -- Update rows dynamically if the detail frame is visible
    if self.detailFrame and self.detailFrame:IsVisible() and self.detailRows then
        for index, row in ipairs(self.detailRows) do
            local item = updatedData[index]
            if item then
                row:SetText(item.label .. " " .. (item.value or "N/A"))
            end
        end
    end
end

function iWR:InitializeSettings()
    for key, value in pairs(iWR.SettingsDefault) do
        if iWRSettings[key] == nil then
            iWRSettings[key] = value
        end
    end

    -- Initialize Group Log in iWRMemory
    if not iWRMemory.GroupLog then
        iWRMemory.GroupLog = {}
    end

    -- Forever identity migration for character lists and sync contacts.
    local normalizedCharacters = {}
    for characterName, enabled in pairs(iWRSettings.MyCharacters or {}) do
        local _, resolvedName = iWR:GetPlayerDatabaseKey(characterName)
        if enabled and resolvedName then normalizedCharacters[resolvedName] = true end
    end
    iWRSettings.MyCharacters = normalizedCharacters

    self:NormalizeSharingWhitelist()

    -- Prune old entries if over limit
    iWR:PruneGroupLog()
end

function iWR:InitializeDatabase()
    local updatedDatabase = {}
    -- Iterate through the existing database keys
    for databaseKey, data in pairs(iWRDatabase) do
        -- Clone the data to avoid reference issues
        local clonedData = {}
        for index, value in pairs(data) do
            clonedData[index] = value
        end
        if iWR:IsForeverClient() then
            local newKey = iWR:NormalizePlayerDatabaseKey(databaseKey, clonedData)
            if newKey then
                local _, resolvedName = iWR:GetPlayerDatabaseKey(newKey:gsub("%-Forever$", ""))
                if resolvedName then
                    local colorCode = type(clonedData[4]) == "string" and clonedData[4]:match("|c%x%x%x%x%x%x%x%x") or nil
                    clonedData[4] = colorCode and (colorCode .. resolvedName .. iWR.Colors.Reset) or resolvedName
                end
                if updatedDatabase[newKey] then
                    local existing = updatedDatabase[newKey]
                    if (tonumber(clonedData[3]) or 0) > (tonumber(existing[3]) or 0) then
                        iWR:MergeNoteHistory(existing, clonedData)
                        updatedDatabase[newKey] = clonedData
                    else
                        iWR:MergeNoteHistory(clonedData, existing)
                    end
                else
                    updatedDatabase[newKey] = clonedData
                end
                clonedData[7] = "Forever"
            end
        -- Check if the key already has a realm (contains "-")
        elseif not strfind(databaseKey, "-") then
            local newKey = databaseKey .. "-" .. iWR.CurrentRealm
            -- Check if the newKey already exists in updatedDatabase
            if not updatedDatabase[newKey] then
                -- Add the new key to updatedDatabase
                updatedDatabase[newKey] = clonedData
                iWR:DebugMsg("New key created: " .. newKey, 3)
            else
                -- If newKey already exists, remove the old key (without realm) from updatedDatabase
                if updatedDatabase[databaseKey] then
                    updatedDatabase[databaseKey] = nil
                    iWR:DebugMsg("Old key removed: " .. databaseKey .. ". New key [" .. newKey .. "] already exists.", 3)
                else
                    iWR:DebugMsg("Conflict detected: Old key [" .. databaseKey .. "] does not exist. Skipping.", 2)
                end
            end
        else
            -- If the key already has a realm, check for duplicates in updatedDatabase
            if not updatedDatabase[databaseKey] then
                updatedDatabase[databaseKey] = clonedData
            else
                -- Remove the duplicate if it exists
                for oldKey, _ in pairs(updatedDatabase) do
                    if oldKey:find(databaseKey .. "$") and oldKey ~= databaseKey then
                        updatedDatabase[oldKey] = nil
                        iWR:DebugMsg("Duplicate key removed: " .. oldKey, 3)
                    end
                end
                iWR:DebugMsg("Key already exists in updated database: " .. databaseKey .. ". Skipping duplicate.", 2)
            end
        end
    end

    -- Replace the original database with the updated one
    iWRDatabase = updatedDatabase

    -- Ensure all entries have default values and set realm in data[7]
    for playerKey, data in pairs(iWRDatabase) do
        -- Ensure data is a table
        if type(data) ~= "table" then
            iWR:DebugMsg("Unexpected data type for key: " .. playerKey .. ". Setting data to default.", 2)
            data = {}
            iWRDatabase[playerKey] = data
        end

        -- Populate missing default values
        for index, defaultValue in ipairs(iWR.DatabaseDefault) do
            if data[index] == nil then
                data[index] = defaultValue
                iWR:DebugMsg("Default value set for index " .. index .. " in key: " .. playerKey, 3)
            end
        end

        -- Extract the realm from the key and assign only if data[7] is not already set and valid
        local _, keyRealm = strsplit("-", playerKey)
        if not data[7] or data[7] == "" or data[7] == iWR.CurrentRealm then
            if keyRealm and keyRealm ~= "" then
                data[7] = keyRealm
            else
                data[7] = iWR:IsForeverClient() and "Forever" or iWR.CurrentRealm
            end
        end

    end

    -- One-time migration: old type values to new slider range
    if not iWRSettings.SliderMigrationDone then
        for playerKey, data in pairs(iWRDatabase) do
            local oldType = data[2]
            if oldType == 3 then
                data[2] = 4         -- Old Liked (3) → mid Liked range
            elseif oldType == 5 then
                data[2] = 9         -- Old Respected (5) → upper Respected range
            elseif oldType == 10 then
                data[2] = 10        -- Old Superior (10) → stays Superior
            elseif oldType == -3 then
                data[2] = -4        -- Old Disliked (-3) → mid Disliked range
            elseif oldType == -5 then
                data[2] = -9        -- Old Hated (-5) → upper Hated range
            end
            -- oldType 1 (Neutral) stays at 1 = now Liked range
            -- oldType 0 (Clear) stays at 0
        end
        iWRSettings.SliderMigrationDone = true
        iWR:DebugMsg("Database migrated to new slider range.", 3)
    end

    -- One-time migration: reset ButtonLabels to match new group boundaries
    if not iWRSettings.ButtonLabelsMigrated then
        iWRSettings.ButtonLabels = {
            [10]  = "Superior",
            [6]   = "Respected",
            [1]   = "Liked",
            [-1]  = "Disliked",
            [-6]  = "Hated",
        }
        iWRSettings.ButtonLabelsMigrated = true
        iWR:DebugMsg("ButtonLabels migrated to new group boundaries.", 3)
    end

    -- Clamp GoodLevels/BadLevels to new minimums (3 positive, 2 negative)
    if iWRSettings.GoodLevels and iWRSettings.GoodLevels < 3 then
        iWRSettings.GoodLevels = 3
    end
    if iWRSettings.BadLevels and iWRSettings.BadLevels < 2 then
        iWRSettings.BadLevels = 2
    end
end

function iWR:RegisterChatFilters()
    local chatEvents = {
        "CHAT_MSG_CHANNEL",
        "CHAT_MSG_SAY",
        "CHAT_MSG_YELL",
        "CHAT_MSG_GUILD",
        "CHAT_MSG_OFFICER",
        "CHAT_MSG_PARTY",
        "CHAT_MSG_PARTY_LEADER",
        "CHAT_MSG_RAID",
        "CHAT_MSG_RAID_LEADER",
        "CHAT_MSG_RAID_WARNING",
        "CHAT_MSG_WHISPER",
        "CHAT_MSG_WHISPER_INFORM",
        "CHAT_MSG_INSTANCE_CHAT",
        "CHAT_MSG_INSTANCE_CHAT_LEADER",
        "CHAT_MSG_IGNORED",
        "CHAT_MSG_DND",
        "CHAT_MSG_AFK",
    }

    for _, event in ipairs(chatEvents) do
        ChatFrame_AddMessageEventFilter(event, AddRelationshipIconToChat)
    end
end

function iWR:VerifyTargetClassinDB(databasekey, targetClass, resolvedTargetName)
    if iWRDatabase[databasekey][2] ~= 0 and targetClass then
        resolvedTargetName = resolvedTargetName or iWR:GetUnitPlayerIdentity("target")
        if not resolvedTargetName then return end
        local storedValue = iWRDatabase[databasekey][4] or ""
        local storedName = StripColorCodes(storedValue)
        local coloredTargetName = iWR:ColorizePlayerNameByClass(resolvedTargetName, targetClass)
        local storedColor = storedValue:match("|c%x%x%x%x%x%x%x%x")
        local targetColor = coloredTargetName:match("|c%x%x%x%x%x%x%x%x")
        if iWR:IsSamePlayerName(resolvedTargetName, storedName)
            and storedColor ~= targetColor then
            iWRDatabase[databasekey][4] = coloredTargetName
            iWR:PopulateDatabase()
            if iWRSettings.DataSharing ~= false and not iWRDatabase[databasekey][9] then
                wipe(iWR.Cache.DataTable)
                iWR.Cache.DataTable[tostring(databasekey)] = {
                    iWRDatabase[databasekey][1],     --Data[1]
                    iWRDatabase[databasekey][2],     --Data[2]
                    iWRDatabase[databasekey][3],     --Data[3]
                    iWRDatabase[databasekey][4],     --Data[4]
                    iWRDatabase[databasekey][5],     --Data[5]
                    iWRDatabase[databasekey][6],     --Data[6]
                }
                iWR.Cache.Data = iWR:Serialize(iWR.Cache.DataTable)
                iWR:SendNewDBUpdateToWhitelist()
            end
            return true
        end
    end
end

function iWR:UpdateTargetFrame()
    if iWRSettings.UpdateTargetFrame then
        if iWR.UseTargetFrameHook and type(TargetFrame_Update) == "function" then
            TargetFrame_Update(TargetFrame)
        else
            iWR:SetTargetingFrame()
        end
    end
    if iWR.RefreshPlatynatorNameplates then
        iWR:RefreshPlatynatorNameplates()
    end
end

-- Platynator keeps Blizzard's nameplate as the stable owner while replacing its
-- presentation. Anchoring iWR here avoids depending on Platynator's private frames.
function iWR:IsPlatynatorLoaded()
    return C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded("Platynator")
end

local function GetPlatynatorDisplay(namePlate)
    if not namePlate or not namePlate.GetChildren then return nil end
    for _, child in ipairs({namePlate:GetChildren()}) do
        -- Platynator's live display is an unnamed child with its active widget list.
        if type(child.widgets) == "table" and child.InitializeWidgets and child.SetUnit then
            return child
        end
    end
end

local function GetPlatynatorHealthWidget(display)
    for _, widget in ipairs(display.widgets or {}) do
        if widget.kind == "bars" and widget.details and widget.details.kind == "health" then
            return widget
        end
    end
end

function iWR:UpdatePlatynatorNameplate(unitToken)
    if not C_NamePlate or not C_NamePlate.GetNamePlateForUnit or not unitToken then return end

    local namePlate = C_NamePlate.GetNamePlateForUnit(unitToken)
    if not namePlate then return end

    local iconFrame = namePlate.iWRRelationshipIcon
    local shouldShow = iWRSettings.ShowPlatynatorIcons and self:IsPlatynatorLoaded()
    if not shouldShow or not UnitExists(unitToken) or not UnitIsPlayer(unitToken) then
        if iconFrame then iconFrame:Hide() end
        return
    end

    local display = GetPlatynatorDisplay(namePlate)
    if not display then
        if iconFrame then iconFrame:Hide() end
        return
    end

    local playerName, secondName = UnitName(unitToken)
    local issv = _G.issecretvalue
    if not playerName or (issv and (issv(playerName) or (secondName and issv(secondName)))) then
        if iconFrame then iconFrame:Hide() end
        return
    end

    local databaseKey = self:GetPlayerDatabaseKey(playerName, secondName)
    local data = databaseKey and iWRDatabase[databaseKey]
    local texture = data and data[2] and data[2] ~= 0 and self:GetIcon(data[2])
    if not texture then
        if iconFrame then iconFrame:Hide() end
        return
    end

    if not iconFrame then
        iconFrame = CreateFrame("Frame", nil, display)
        iconFrame:SetSize(20, 20)
        iconFrame:SetFrameStrata("HIGH")
        iconFrame:SetFrameLevel(1100)
        iconFrame.texture = iconFrame:CreateTexture(nil, "OVERLAY", nil, 7)
        iconFrame.texture:SetAllPoints()
        namePlate.iWRRelationshipIcon = iconFrame
    end

    iconFrame:SetParent(display)
    iconFrame:ClearAllPoints()
    local offsetX = tonumber(iWRSettings.PlatynatorIconOffsetX)
        or self.SettingsDefault.PlatynatorIconOffsetX
    local offsetY = tonumber(iWRSettings.PlatynatorIconOffsetY)
        or self.SettingsDefault.PlatynatorIconOffsetY
    local healthWidget = GetPlatynatorHealthWidget(display)
    if healthWidget then
        iconFrame:SetPoint("RIGHT", healthWidget, "LEFT", offsetX, offsetY)
    else
        iconFrame:SetPoint("RIGHT", display, "CENTER", -66 + offsetX, offsetY - 4)
    end
    iconFrame.texture:SetTexture(texture)
    iconFrame:Show()
end

function iWR:RefreshPlatynatorNameplates()
    if not C_NamePlate or not C_NamePlate.GetNamePlates then return end
    for _, namePlate in ipairs(C_NamePlate.GetNamePlates() or {}) do
        local unitToken = namePlate.namePlateUnitToken
        if unitToken then
            self:UpdatePlatynatorNameplate(unitToken)
        elseif namePlate.iWRRelationshipIcon then
            namePlate.iWRRelationshipIcon:Hide()
        end
    end
end

-- The Forever guild roster can pass only the first half of a character name to
-- MENU_UNIT_FRIEND. Capture the clicked roster row before Blizzard opens it.
function iWR:HookGuildRosterButtons()
    local container = _G.GuildRosterContainer
    if not container or not container.buttons then return end

    for _, button in ipairs(container.buttons) do
        if not button.iWRGuildRosterHooked then
            button.iWRGuildRosterHooked = true
            button:HookScript("OnMouseDown", function(row, mouseButton)
                if mouseButton ~= "RightButton" or not row.guildIndex then return end
                local name, _, _, _, _, _, _, _, _, _, classToken = GetGuildRosterInfo(row.guildIndex)
                if not name then return end
                local resolvedName = iWR:ResolvePlayerIdentity(name)
                iWR.PendingGuildRosterMenu = {
                    name = resolvedName,
                    classToken = classToken,
                    openedAt = GetTime(),
                }
            end)
        end
    end
end

-- ╭──────────────────────────────╮
-- │      Toggle Menu Window      │
-- ╰──────────────────────────────╯
function iWR:MenuToggle()
    if not iWR.State.InCombat then
        if iWRPanel:IsVisible() then
            iWR:MenuClose()
        else
            iWR:MenuOpen()
        end
    else
        print(L["InCombat"])
        iWR:MenuClose()
    end
end

-- ╭────────────────────────────╮
-- │      Open Menu Window      │
-- ╰────────────────────────────╯
function iWR:MenuOpen(menuName, classToken, raceToken, initialNote, factionToken)
    if not iWR.State.InCombat then
        if self:IsSharingSecret(menuName) or type(menuName) ~= "string" or menuName == "" then menuName = nil end
        local draft = self.AddonMenuNoteDraft
        if draft and (not menuName or self:IsSamePlayerName(menuName, draft.name)) then
            self.AddonMenuNoteDraft = nil
            self:RestoreCombatNoteDraft(draft)
            return
        end
        iWRPanel:Show()
        local databaseKey, name, realm, targetMatches
        local noteText = self:VerifyInputNote(initialNote) and initialNote or L["DefaultNoteInput"]

        -- Preserve identity details supplied by places such as the group log.
        -- The compact editor only contains text fields, so this lets CreateNote
        -- retain the race/class icons after the note is saved.
        iWR.PendingNoteIdentity = nil

        if menuName and menuName ~= L["DefaultNameInput"] then
            databaseKey, name, realm, targetMatches = self:ResolveNoteIdentity(menuName)
        elseif not menuName and self:SharingCall(UnitIsPlayer, "target") then
            databaseKey, name, realm = self:GetPlayerDatabaseKey(self:GetUnitPlayerIdentity("target"))
            targetMatches = databaseKey ~= nil
        end
        if targetMatches then
            local _, targetClass = self:SharingCall(UnitClass, "target")
            local _, targetRace = self:SharingCall(UnitRace, "target")
            classToken = targetClass or classToken
            raceToken = targetRace or raceToken
            factionToken = self:SharingCall(UnitFactionGroup, "target") or factionToken
        end
        if databaseKey then
            iWR.PendingNoteIdentity = {
                key = databaseKey,
                class = classToken,
                race = raceToken,
                faction = factionToken,
            }
            local showRealm = not self:IsForeverClient() and realm ~= self.CurrentRealm
            local inputName = showRealm and databaseKey or name
            if not self:IsSharingSecret(classToken) and type(classToken) == "string" then
                inputName = self:ColorizePlayerNameByClass(inputName, classToken)
            end
            iWRNameInput:SetText(inputName)
        else
            iWRNameInput:SetText(L["DefaultNameInput"])
        end

        -- Set slider to existing note's type value, or 0 if no note exists
        local sliderValue = 0
        local isPersonal = false
        if databaseKey then
            local data = iWRDatabase[databaseKey]
            if data and data[2] and data[2] ~= 0 then
                sliderValue = data[2]
                if self:VerifyInputNote(data[1]) then noteText = data[1] end
                isPersonal = data[9] or false
            end
        end
        iWRNoteInput:SetText(noteText)
        if iWR.SetSliderValue then
            iWR:SetSliderValue(sliderValue)
        end
        if iWR.SetPersonalCheckbox then
            iWR:SetPersonalCheckbox(isPersonal)
        end
    else
        print(L["InCombat"])
    end
end

-- ╭─────────────────────────────╮
-- │      Close Menu Window      │
-- ╰─────────────────────────────╯
function iWR:MenuClose()
    self.PendingCombatNoteDraft = nil
    self.PendingNoteIdentity = nil
    iWRNameInput:SetText(L["DefaultNameInput"])
    iWRNoteInput:SetText(L["DefaultNoteInput"])
    if iWR.SetPersonalCheckbox then iWR:SetPersonalCheckbox(false) end
    iWRPanel:Hide()
end

-- ╭──────────────────────────────────╮
-- │      Toggle Database Window      │
-- ╰──────────────────────────────────╯
function iWR:DatabaseToggle()
    if not iWR.State.InCombat then
        if iWRDatabaseFrame:IsVisible() then
            iWR:DatabaseClose()
        else
            iWR:DatabaseOpen()
        end
    else
        print(L["InCombat"])
        iWR:DatabaseClose()
    end
end

-- ╭────────────────────────────────╮
-- │      Open Database Window      │
-- ╰────────────────────────────────╯
function iWR:DatabaseOpen()
    if not iWR.State.InCombat then
        iWRDatabaseFrame:Show()
        if iWR.ClearDatabaseSearch then iWR:ClearDatabaseSearch() end
        if iWR.ResetDatabaseFilter then iWR:ResetDatabaseFilter() end
        iWR:ResetDatabaseTab()
        iWRNameInput:SetText(L["DefaultNameInput"])
        iWRNoteInput:SetText(L["DefaultNoteInput"])
        if UnitExists("target") and UnitIsPlayer("target") then
            local playerName, playerSecondName = UnitName("target")
            local issv = _G.issecretvalue
            if not (issv and playerName and issv(playerName)) then
                playerName = iWR:ResolvePlayerIdentity(playerName, playerSecondName)
                local _, class = UnitClass("target")
                if class then
                    iWRNameInput:SetText(iWR:ColorizePlayerNameByClass(playerName, class))
                else
                    iWRNameInput:SetText(playerName)
                end
            end
        end
    else
        print(L["InCombat"])
        iWR:DatabaseClose()
    end
end

-- ╭─────────────────────────────────╮
-- │      Close Database Window      │
-- ╰─────────────────────────────────╯
function iWR:DatabaseClose()
    iWRDatabaseFrame:Hide()
end

-- ╭────────────────────────╮
-- │      Add New Note      │
-- ╰────────────────────────╯
function iWR:GetLastWrittenNote(entry)
    local function fields(note, personalIndex)
        local rating, personal = note[2], note[personalIndex]
        if self:IsSharingSecret(rating) or type(rating) ~= "number" then rating = nil end
        return note[1], rating, self:IsSharingSecret(personal) or personal == true
    end
    if self:VerifyInputNote(entry[1]) then return fields(entry, 9) end
    local history = entry[10] or {}
    for index = #history, 1, -1 do
        local saved = history[index]
        if self:VerifyInputNote(saved[1]) then return fields(saved, 6) end
    end
end

function iWR:AddNewNote(Name, Note, Type, personal, identity)
    iWRNameInput:ClearFocus()
    iWRNoteInput:ClearFocus()
    if self:IsSharingSecret(Name) or self:IsSharingSecret(Note) or self:IsSharingSecret(Type)
        or self:IsSharingSecret(personal) then
        print(L["RestrictedNoteInput"])
        self:DebugMsg("Note not saved: the entered name or note text is restricted.", 2)
        return false
    end
    if not self:VerifyInputName(Name) then
        print(L["NameInputError"])
        self:DebugMsg("NameInput error: [|r" .. (Name or "nil") .. self.Colors.iWR .. "].")
        return false
    end

    local function save(text, personalFlag)
        if self:CreateNote(Name, text, Type, personalFlag, identity) == false then return false end
        self:PopulateDatabase()
        return true
    end

    local text = self:VerifyInputNote(Note) and Note or ""
    local databaseKey = self:ResolveNoteIdentity(Name)
    if not databaseKey then return false end
    local entry = self:GetDatabaseEntry(databaseKey)
    local lastText, lastRating, lastPersonal = self:GetLastWrittenNote(entry)
    -- If the editor prefilled the previous note, ask before attaching it to the opposite rating.
    local changedSide = text == lastText and self:VerifyInputNote(entry[1]) and lastRating
        and type(Type) == "number" and (Type < 0) ~= (lastRating < 0)
    if not lastText or (text ~= "" and not changedSide) then
        save(text, personal)
        return
    end

    local database, before = iWRDatabase, self:CaptureCombatNoteDraft()
    local function confirm(keep)
        if self.State.InCombat or self:SharingCall(InCombatLockdown) then return end

        local draft = self:CaptureCombatNoteDraft()
        if not (before and draft) then return end
        local current = self:GetDatabaseEntry(databaseKey)
        local currentText, currentRating, currentPersonal = self:GetLastWrittenNote(current)
        if iWRDatabase ~= database or draft.name ~= Name or draft.note ~= before.note
            or draft.rating ~= before.rating or draft.personal ~= before.personal
            or self:ResolveNoteIdentity(Name) ~= databaseKey or current ~= entry
            or currentText ~= lastText or currentRating ~= lastRating or currentPersonal ~= lastPersonal then
            print(L["KeepNoteRetry"])
            return
        end

        -- Carrying forward a personal note must keep its text private.
        local personalFlag = personal
        if keep and lastPersonal then personalFlag = true end
        if save(keep and lastText or "", personalFlag)
            and self:ResolveNoteIdentity(iWRNameInput:GetText()) == databaseKey then
            iWRNoteInput:SetText(keep and lastText or L["DefaultNoteInput"])
            if keep and lastPersonal then self:SetPersonalCheckbox(true) end
        end
    end

    local oldType = self:GetTypeName(lastRating)
    local newType = self:GetTypeName(Type)
    local preview = self:GetNotePreview(lastText, self.CONSTANTS.TOOLTIP_MAX_LINE_LENGTH * 2):gsub("|", "||")
    local details = L["KeepNoteRatingChange"]:format(oldType, newType) .. "\n" .. preview
    if lastPersonal then details = details .. "\n\n" .. L["KeepNotePersonal"] end

    StaticPopupDialogs["IWR_KEEP_LAST_NOTE"] = {
        text = L["KeepNotePrompt"],
        button1 = L["KeepPreviousNote"],
        button2 = CANCEL,
        button3 = L["SaveRatingOnly"],
        selectCallbackByIndex = true,
        OnAccept = function() confirm(true) end,
        OnButton3 = function() confirm(false) end,
        whileDead = true,
        hideOnEscape = true,
        timeout = 0,
        preferredIndex = 3,
    }
    StaticPopup_Show("IWR_KEEP_LAST_NOTE", StripColorCodes(Name), details)
end

-- ╭──────────────────────╮
-- │      Clear Note      │
-- ╰──────────────────────╯
function iWR:ClearNote(Name)
    if self:IsSharingSecret(Name) then
        print(L["RestrictedNoteInput"])
        return false
    end
    -- Validate input name
    if not iWR:VerifyInputName(Name) then
        print(L["ClearInputError"])
        iWR:DebugMsg("NameInput error: [|r" .. (Name or "nil") .. iWR.Colors.iWR .. "].")
        return
    end

    local databaseKey = self:ResolveNoteIdentity(Name)
    if not databaseKey then return false end

    -- Check if the key exists in the database
    if iWRDatabase[databaseKey] then
        -- Capture personal flag before deletion
        local wasPersonal = iWRDatabase[databaseKey][9]

        -- Tombstone all note timestamps so they don't return via sync
        iWR:TombstoneEntireEntry(databaseKey, iWRDatabase[databaseKey])

        -- Remove the entry from the iWR database
        print(L["CharNoteStart"] .. iWRDatabase[databaseKey][4] .. L["CharNoteRemoved"])
        iWRDatabase[databaseKey] = nil
        iWR.ExpandedEntries[databaseKey] = nil

        -- Repopulate and update the target frame
        iWR:PopulateDatabase()
        iWR:UpdateTargetFrame()

        -- Notify friends if data sharing is enabled (skip personal notes)
        if iWRSettings.DataSharing ~= false and not wasPersonal then
            iWR:SendRemoveRequestToWhitelist(databaseKey)
        end
    else
        -- Notify that the name was not found in the database
        print(L["DBNameNotFound1"] .. databaseKey .. L["DBNameNotFound2"])
        iWR:DebugMsg("Deletion failed, key not found: " .. databaseKey, 1)
    end
end

-- ╭──────────────────────────────────────╮
-- │   Function: Tombstone Entire Entry  │
-- ╰──────────────────────────────────────╯
-- When a player is fully removed, tombstone all their note timestamps
-- in iWRSettings.DeletedEntries so sync doesn't resurrect them.
function iWR:TombstoneEntireEntry(databaseKey, entry)
    if not entry then return end
    iWRSettings.DeletedEntries = iWRSettings.DeletedEntries or {}
    if iWRMemory and iWRMemory.KeptSharedRemovals then iWRMemory.KeptSharedRemovals[databaseKey] = nil end

    local deletedAt = iWR:GetCurrentTimeByHours()
    local timestamps = {}

    -- Tombstone the current note
    if entry[3] then
        timestamps[entry[3]] = true
    end

    -- Tombstone all history notes
    if entry[10] then
        for _, h in ipairs(entry[10]) do
            if h[3] then timestamps[h[3]] = true end
        end
    end

    -- Also include any existing per-entry tombstones
    if entry[11] then
        for ts in pairs(entry[11]) do
            timestamps[ts] = true
        end
    end

    if next(timestamps) then
        iWRSettings.DeletedEntries[databaseKey] = {
            timestamps = timestamps,
            deletedAt = deletedAt,
        }
    end
end

-- Check if an incoming sync entry has all notes tombstoned (fully deleted locally)
function iWR:IsEntryFullyTombstoned(databaseKey, entry)
    if not iWRSettings.DeletedEntries or not iWRSettings.DeletedEntries[databaseKey] then
        return false
    end
    local tombData = iWRSettings.DeletedEntries[databaseKey]
    local deletedAt = tombData.deletedAt or 0
    local timestamps = tombData.timestamps or {}

    -- If any note in the incoming entry is NEWER than our deletion, accept it entirely
    if entry[3] and entry[3] > deletedAt then
        -- Sender created a note after we deleted — clear tombstones and accept
        iWRSettings.DeletedEntries[databaseKey] = nil
        return false
    end
    if entry[10] then
        for _, h in ipairs(entry[10]) do
            if h[3] and h[3] > deletedAt then
                iWRSettings.DeletedEntries[databaseKey] = nil
                return false
            end
        end
    end

    -- All notes are older than our deletion — check if they're tombstoned
    if entry[3] and not timestamps[entry[3]] then
        return false -- has a note we haven't specifically tombstoned
    end
    if entry[10] then
        for _, h in ipairs(entry[10]) do
            if h[3] and not timestamps[h[3]] then
                return false
            end
        end
    end

    return true -- all notes are tombstoned or older than deletion
end

-- Apply global tombstones to an incoming entry, removing tombstoned notes
function iWR:ApplyGlobalTombstones(databaseKey, entry)
    if not iWRSettings.DeletedEntries or not iWRSettings.DeletedEntries[databaseKey] then
        return entry
    end
    local tombData = iWRSettings.DeletedEntries[databaseKey]
    local deletedAt = tombData.deletedAt or 0
    local timestamps = tombData.timestamps or {}

    -- If any note is newer than our deletion time, clear tombstones and accept fully
    local hasNewerNote = false
    if entry[3] and entry[3] > deletedAt then hasNewerNote = true end
    if not hasNewerNote and entry[10] then
        for _, h in ipairs(entry[10]) do
            if h[3] and h[3] > deletedAt then hasNewerNote = true; break end
        end
    end
    if hasNewerNote then
        iWRSettings.DeletedEntries[databaseKey] = nil
        return entry
    end

    -- Merge global tombstones into the entry's [11]
    entry[11] = entry[11] or {}
    for ts in pairs(timestamps) do
        entry[11][ts] = true
    end

    -- Filter out tombstoned history notes
    if entry[10] then
        local filtered = {}
        for _, h in ipairs(entry[10]) do
            if not (h[3] and timestamps[h[3]]) then
                table.insert(filtered, h)
            end
        end
        entry[10] = #filtered > 0 and filtered or nil
    end

    -- If the current note is tombstoned, promote from history or return nil
    if entry[3] and timestamps[entry[3]] then
        if entry[10] and #entry[10] > 0 then
            local promoted = table.remove(entry[10], #entry[10])
            entry[1] = promoted[1]
            entry[2] = promoted[2]
            entry[3] = promoted[3]
            entry[5] = promoted[4]
            entry[6] = promoted[5]
            entry[9] = promoted[6] == true and true or nil
            if #entry[10] == 0 then entry[10] = nil end
        else
            return nil -- all notes tombstoned, don't add to DB
        end
    end

    return entry
end

-- ╭──────────────────────────────────────╮
-- │   Function: Merge Note History      │
-- ╰──────────────────────────────────────╯
-- Merges note histories from two entries for the same player (used in sync).
-- The destination keeps its current note when timestamps tie. Different
-- authors or note contents must survive even with old hour-only timestamps.
function iWR:MergeNoteHistory(olderEntry, newerEntry)
    if not olderEntry or not newerEntry then return end

    -- Merge tombstones from both entries: [11] = { [timestamp] = true }
    local tombstones = {}
    if olderEntry[11] then
        for ts in pairs(olderEntry[11]) do tombstones[ts] = true end
    end
    if newerEntry[11] then
        for ts in pairs(newerEntry[11]) do tombstones[ts] = true end
    end

    -- Collect all notes from both entries: {note, relation, timestamp, date, author, personal}
    local allNotes = {}
    local seen, priority = {}, {}

    -- Helper to add a note if not duplicate and not tombstoned
    local function addNote(note, relation, timestamp, date, author, personal)
        if not timestamp then return end
        local authorKey = self:GetPlayerDatabaseKey(StripColorCodes(author or "")) or ""
        local parts = { tostring(timestamp), authorKey:lower(), tostring(relation or 0), note or "", date or "", personal == true and "1" or "0" }
        for index, value in ipairs(parts) do parts[index] = #value .. ":" .. value end
        local key = table.concat(parts)
        if not seen[key] and not tombstones[timestamp] then
            seen[key] = true
            local record = { note or "", relation or 0, timestamp, date or "", author or "", personal == true }
            allNotes[#allNotes + 1] = record
            priority[record] = #allNotes
        end
    end

    -- Add current notes from both entries
    addNote(newerEntry[1], newerEntry[2], newerEntry[3], newerEntry[5], newerEntry[6], newerEntry[9])
    addNote(olderEntry[1], olderEntry[2], olderEntry[3], olderEntry[5], olderEntry[6], olderEntry[9])

    -- Add history from both entries
    if olderEntry[10] then
        for _, h in ipairs(olderEntry[10]) do
            addNote(h[1], h[2], h[3], h[4], h[5], h[6])
        end
    end
    if newerEntry[10] then
        for _, h in ipairs(newerEntry[10]) do
            addNote(h[1], h[2], h[3], h[4], h[5], h[6])
        end
    end

    -- Sort by timestamp ascending (oldest first)
    table.sort(allNotes, function(a, b)
        if a[3] ~= b[3] then return a[3] < b[3] end
        return priority[a] > priority[b]
    end)

    -- Cap at MAX_NOTES_PER_PLAYER
    local maxNotes = iWR.CONSTANTS.MAX_NOTES_PER_PLAYER
    while #allNotes > maxNotes do
        table.remove(allNotes, 1) -- remove oldest
    end

    -- Latest note goes into [1]-[6], rest into [10]
    local latest = table.remove(allNotes) -- pop the newest
    if latest then
        newerEntry[1] = latest[1]
        newerEntry[2] = latest[2]
        newerEntry[3] = latest[3]
        newerEntry[5] = latest[4]
        newerEntry[6] = latest[5]
        newerEntry[9] = latest[6] == true and true or nil
    end

    -- Remaining notes become history
    if #allNotes > 0 then
        newerEntry[10] = allNotes
    else
        newerEntry[10] = nil
    end

    -- Store merged tombstones, clean up stale ones (only keep tombstones for timestamps that matter)
    if next(tombstones) then
        newerEntry[11] = tombstones
    else
        newerEntry[11] = nil
    end
    for _, field in ipairs({ 4, 7, 8, 12, 13 }) do
        if newerEntry[field] == nil or newerEntry[field] == "" then newerEntry[field] = olderEntry[field] end
    end
end

function iWR:CreateShareableEntry(entry)
    if type(entry) ~= "table" or entry[9] == true then return nil end
    local shared = {}
    for key, value in pairs(entry) do
        if key ~= 10 and key ~= 11 then shared[key] = value end
    end
    if entry[10] then
        local history = {}
        for _, note in ipairs(entry[10]) do
            if note[6] ~= true then history[#history + 1] = note end
        end
        if history[1] then shared[10] = history end
    end
    return shared
end

function iWR:GetNoteAuthorship(entry)
    local mine, others = false, false
    local characters = iWRSettings and iWRSettings.MyCharacters or {}
    local function include(author)
        local _, name = self:GetPlayerDatabaseKey(StripColorCodes(author or ""))
        if name and characters[name] then mine = true else others = true end
    end
    include(entry[6])
    for _, history in ipairs(entry[10] or {}) do include(history[5]) end
    return mine, others
end

-- ╭─────────────────────────────────╮
-- │      Function: Create Note      │
-- ╰─────────────────────────────────╯
function iWR:CreateNote(Name, Note, Type, personal, identity)
    if self:IsSharingSecret(Name) or self:IsSharingSecret(Note) or self:IsSharingSecret(Type)
        or self:IsSharingSecret(personal) then
        print(L["RestrictedNoteInput"])
        self:DebugMsg("Note not saved: an editor value is restricted.", 2)
        return false
    end
    if type(Name) ~= "string" or type(Note) ~= "string" or type(Type) ~= "number"
        or type(self.Colors[Type]) ~= "string" then
        self:DebugMsg("Note not saved: invalid editor input.", 2)
        return false
    end
    if #Note > self.CONSTANTS.MAX_NOTE_BYTES then
        print(string.format(L["NoteTooLong"], self.CONSTANTS.MAX_NOTE_BYTES))
        return false
    end
    -- Debug logging
    iWR:DebugMsg("New note Name: [|r" .. Name .. iWR.Colors.iWR .. "].", 3)
    iWR:DebugMsg("New note Note: [" .. (Note ~= "" and ("|r" .. Note .. iWR.Colors.iWR) or iWR.Colors.Reset .. "Nothing" .. iWR.Colors.iWR) .. "].", 3)
    iWR:DebugMsg("New note Type: [|r" .. iWR.Colors[Type] .. iWR:GetTypeName(Type) .. iWR.Colors.iWR .. "].", 3)

    local playerName = self:SharingCall(self.GetUnitPlayerIdentity, self, "player")
    if not playerName or playerName == "" then
        print(L["RestrictedNoteInput"])
        self:DebugMsg("Note not saved: the current character's name is unavailable.", 2)
        return false
    end
    local currentTime, currentDate = iWR:GetCurrentTimeByHours()
    local playerUpdate = false

    local databaseKey, capitalizedName, capitalizedRealm, targetMatches = self:ResolveNoteIdentity(Name)
    if not databaseKey then return false end
    iWR:DebugMsg("Formatted database key: " .. databaseKey, 3)

    local _, targetClass
    if targetMatches then _, targetClass = self:SharingCall(UnitClass, "target") end

    -- Clear global tombstones if user is intentionally creating a note for this player
    if iWRSettings.DeletedEntries and iWRSettings.DeletedEntries[databaseKey] then
        iWRSettings.DeletedEntries[databaseKey] = nil
        iWR:DebugMsg("Cleared tombstones for " .. databaseKey .. " (user created new note).", 3)
    end

    local colorCode = string.match(Name, "|c%x%x%x%x%x%x%x%x")

    -- Note author
    local _, playerClass = self:SharingCall(UnitClass, "player")
    local noteAuthor = iWR:ColorizePlayerNameByClass(playerName, playerClass)

    -- Check if player exists in the database
    local existingData = iWR:GetDatabaseEntry(databaseKey)
    if next(existingData) ~= nil then
        playerUpdate = true
    end

    local function readableText(value)
        return not self:IsSharingSecret(value) and type(value) == "string"
            and value ~= "" and value ~= "UNKNOWN" and value or nil
    end
    local noteFaction = readableText(existingData[8]) or ""
    local noteClass = readableText(existingData[12]) or ""
    local noteRace = readableText(existingData[13]) or ""
    local function useMetadata(metadata)
        if not self:MatchesNoteMetadata(metadata, databaseKey) then return end
        noteClass = readableText(metadata.class) or noteClass
        noteRace = readableText(metadata.race) or noteRace
        noteFaction = readableText(metadata.faction) or noteFaction
    end
    useMetadata(self.PendingNoteIdentity)
    useMetadata(identity)
    if targetMatches then
        local _, targetRace = self:SharingCall(UnitRace, "target")
        noteFaction = readableText(self:SharingCall(UnitFactionGroup, "target")) or noteFaction
        noteClass = readableText(targetClass) or noteClass
        noteRace = readableText(targetRace) or noteRace
    end
    if noteClass == "" and colorCode then
        local normalizedColor = colorCode:upper()
        for classToken, classColor in pairs(iWR.Colors.Classes or {}) do
            if tostring(classColor):sub(1, 10):upper() == normalizedColor then
                noteClass = classToken
                break
            end
        end
    end
    local nameColor = colorCode or (iWR.Colors.Classes and iWR.Colors.Classes[noteClass])
    local dbName = (nameColor or iWR.Colors.Gray) .. capitalizedName

    -- Determine personal flag (preserve existing if not explicitly set)
    local personalFlag = personal
    if personalFlag == nil and existingData and next(existingData) ~= nil then
        personalFlag = existingData[9]
    end

    -- Archive existing note into history before overwriting
    local history = nil
    if playerUpdate and existingData[1] then
        history = existingData[10] or {}
        -- Push current note into history: {note, relation, timestamp, date, author, personal}
        table.insert(history, {
            existingData[1],  -- note text
            existingData[2],  -- relation level at that time
            existingData[3],  -- timestamp
            existingData[5],  -- date
            existingData[6],  -- author
            existingData[9] == true, -- personal flag
        })
        -- Enforce max history size (MAX_NOTES_PER_PLAYER - 1, since current note is separate)
        local maxHistory = iWR.CONSTANTS.MAX_NOTES_PER_PLAYER - 1
        while #history > maxHistory do
            table.remove(history, 1) -- remove oldest
        end
        if #history == 0 then history = nil end
    end

    -- Save to the database
    iWRDatabase[databaseKey] = {
        Note,               -- [1]: Note text
        Type,               -- [2]: Note type
        currentTime,        -- [3]: Timestamp
        dbName,             -- [4]: Display name
        currentDate,        -- [5]: Date
        noteAuthor,         -- [6]: Author
        capitalizedRealm,   -- [7]: Realm
        noteFaction,        -- [8]: Faction (preserve readable existing data)
        personalFlag or nil, -- [9]: Personal flag (true = not shared)
        history,            -- [10]: Notes history (nil if single note)
        existingData[11] or nil, -- [11]: Tombstones (preserved from existing entry)
        [12] = noteClass,   -- [12]: Class token
        [13] = noteRace,    -- [13]: Race token
    }
    iWR.PendingNoteIdentity = nil

    -- Update target frame
    iWR:UpdateTargetFrame()

    -- Send sync update if sharing is enabled (skip personal notes)
    if iWRSettings.DataSharing ~= false and not personalFlag then
        wipe(iWR.Cache.DataTable)
        iWR.Cache.DataTable[databaseKey] = iWR:CreateShareableEntry(iWRDatabase[databaseKey])
        iWR.Cache.Data = iWR:Serialize(iWR.Cache.DataTable)
        iWR:SendNewDBUpdateToWhitelist()
    end

    -- Print confirmation message
    local updateMessage
    if playerUpdate and history then
        updateMessage = L["CharNoteAppended"]
    elseif playerUpdate then
        updateMessage = L["CharNoteUpdated"]
    else
        updateMessage = L["CharNoteCreated"]
    end
    local missingInfo
    if not nameColor and noteFaction == "" then
        missingInfo = L["CharNoteClassFactionMissing"]
    elseif not nameColor then
        missingInfo = L["CharNoteClassMissing"]
    elseif noteFaction == "" then
        missingInfo = L["CharNoteFactionMissing"]
    end
    missingInfo = missingInfo and iWR.Colors.iWR .. missingInfo or ""
    if capitalizedRealm ~= iWR.CurrentRealm then
        print(L["CharNoteStart"] .. dbName .. iWR.Colors.Reset .. "-" .. capitalizedRealm .. updateMessage .. missingInfo)
    else
        print(L["CharNoteStart"] .. dbName .. updateMessage .. missingInfo)
    end
end

function iWR:ModifyMenuForContext(menuType)
    local portraitMenu = menuType == "MENU_UNIT_PLAYER" or menuType == "MENU_UNIT_ENEMY_PLAYER"
        or menuType == "MENU_UNIT_PARTY" or menuType == "MENU_UNIT_RAID_PLAYER"
    local function readableString(value)
        if not iWR:IsSharingSecret(value) and type(value) == "string" and value ~= "" then return value end
    end
    Menu.ModifyMenu(menuType, function(ownerRegion, rootDescription, contextData)
        if iWR:IsSharingSecret(ownerRegion) or iWR:IsSharingSecret(rootDescription)
            or iWR:IsSharingSecret(contextData) then return end
        if type(contextData) ~= "table" then contextData = nil end
        if contextData and (iWR:IsSharingSecret(contextData.name) or iWR:IsSharingSecret(contextData.realm)
            or iWR:IsSharingSecret(contextData.fullName) or iWR:IsSharingSecret(contextData.guid)
            or iWR:IsSharingSecret(contextData.unit) or iWR:IsSharingSecret(contextData.unitToken)
            or iWR:IsSharingSecret(contextData.fromTargetFrame)) then return end
        if ownerRegion and ownerRegion.IsForbidden
            and iWR:SharingCall(ownerRegion.IsForbidden, ownerRegion) ~= false then return end
        if portraitMenu then
            -- Blizzard lays out the menu after this callback. A readable name
            -- from another API does not make protected menu geometry safe.
            if iWR.State.InCombat or iWR:SharingCall(InCombatLockdown) then return end
            if ownerRegion and ownerRegion.GetRect then
                local ok, left, bottom, width, height = pcall(ownerRegion.GetRect, ownerRegion)
                if not ok or iWR:IsSharingSecret(left) or iWR:IsSharingSecret(bottom)
                    or iWR:IsSharingSecret(width) or iWR:IsSharingSecret(height) then return end
                -- Click-casting proxies may have no rectangle. Mouse menus
                -- anchor to the cursor; gamepad menus need the owner's frame.
                if left == nil and bottom == nil and width == nil and height == nil then
                    local gamepad = InputUtil and InputUtil.IsGamepadUIEnabled
                    if gamepad and iWR:SharingCall(gamepad) ~= false then return end
                elseif type(left) ~= "number" or type(bottom) ~= "number"
                    or type(width) ~= "number" or type(height) ~= "number" then return end
            end
        end

        -- Exit early if the LFG browser is open
        if LFGBrowseFrame and LFGBrowseFrame:IsVisible() and menuType == "MENU_UNIT_FRIEND" then
            iWR:DebugMsg("Skipping menu modification because LFG browser is visible.", 2)
            return
        end

        local playerName = contextData and readableString(contextData.name)
        local playerRealm = contextData and readableString(contextData.realm)
        local playerClass, playerRace, playerFaction
        local usingGuildRosterIdentity = false

        -- The modern Communities guild window supplies the complete member
        -- record here for both its compact chat list and expanded roster.
        local clubMemberInfo = contextData and contextData.clubMemberInfo
        if not iWR:IsSharingSecret(clubMemberInfo) and type(clubMemberInfo) == "table" then
            playerName = readableString(clubMemberInfo.name) or playerName
            local classID = clubMemberInfo.classID
            if not iWR:IsSharingSecret(classID) and type(classID) == "number"
                and C_CreatureInfo and C_CreatureInfo.GetClassInfo then
                local classInfo = C_CreatureInfo.GetClassInfo(classID)
                playerClass = classInfo and classInfo.classFile or nil
            end
        end

        local rosterMenu = iWR.PendingGuildRosterMenu
        if menuType == "MENU_UNIT_FRIEND" and rosterMenu
            and GetTime() - (rosterMenu.openedAt or 0) < 1
            and _G.GuildRosterFrame and GuildRosterFrame:IsShown() then
            playerName = rosterMenu.name
            playerRealm = nil
            playerClass = rosterMenu.classToken
            usingGuildRosterIdentity = true
            iWR.PendingGuildRosterMenu = nil
        end

        -- Forever's fullName contains both character-name parts (often First-Last).
        local contextName = not usingGuildRosterIdentity and contextData and readableString(contextData.fullName)
        if contextName then
            if iWR:IsForeverClient() then
                playerName = contextName
                playerRealm = nil
            elseif not playerRealm then
                local extractedName, extractedRealm = contextName:match("^([^-]+)%-(.+)$")
                if extractedName and extractedRealm then
                    playerName = extractedName
                    playerRealm = extractedRealm
                end
            end
        end

        -- Forever's menu may only provide a first name. Prefer the full unit identity.
        local unitToken
        if not usingGuildRosterIdentity then
            unitToken = contextData and (readableString(contextData.unit) or readableString(contextData.unitToken))
            unitToken = unitToken or (ownerRegion and (readableString(ownerRegion.unit) or readableString(ownerRegion.unitToken)))
            if not unitToken and ownerRegion and ownerRegion.GetAttribute then
                unitToken = readableString(iWR:SharingCall(ownerRegion.GetAttribute, ownerRegion, "unit"))
            end
            if not unitToken and contextData and contextData.fromTargetFrame == true then unitToken = "target" end
        end

        local menuGUID = contextData and readableString(contextData.guid)
        if not usingGuildRosterIdentity and not unitToken and menuGUID then
            local raid = iWR:SharingCall(IsInRaid)
            local prefix = raid and "raid" or "party"
            local count = iWR:SharingCall(raid and GetNumGroupMembers or GetNumSubgroupMembers) or 0
            for index = 1, count do
                local candidate = prefix .. index
                if iWR:SharingCall(UnitGUID, candidate) == menuGUID then
                    unitToken = candidate
                    break
                end
            end
        end

        if unitToken then
            if portraitMenu then
                local identityRestricted = C_Secrets and C_Secrets.ShouldUnitIdentityBeSecret
                if type(identityRestricted) == "function" and iWR:SharingCall(identityRestricted, unitToken) ~= false then
                    return
                end
                if not iWR:SharingCall(UnitName, unitToken) then return end
            end
            local unitName, unitRealm = iWR:SharingCall(iWR.GetUnitPlayerIdentity, iWR, unitToken)
            if unitName and unitName ~= "" then
                playerName = unitName
                playerRealm = unitRealm
                local _, unitClass = iWR:SharingCall(UnitClass, unitToken)
                local _, unitRace = iWR:SharingCall(UnitRace, unitToken)
                playerClass = unitClass or playerClass
                playerRace = unitRace
                playerFaction = iWR:SharingCall(UnitFactionGroup, unitToken)
            elseif portraitMenu and iWR:IsForeverClient() and playerName and not playerName:find("[%s%-]")
                and (not playerRealm or playerRealm == "Forever") then
                playerName = nil
            end
        end

        local databaseKey, resolvedName, resolvedRealm = iWR:GetPlayerDatabaseKey(playerName, playerRealm)
        if not databaseKey then return end
        local menuName = not iWR:IsForeverClient() and resolvedRealm ~= iWR.CurrentRealm and databaseKey or resolvedName
        iWR:DebugMsg("Right-click menu opened for: [" .. databaseKey .. "].", 3)

        -- Create UI elements
        rootDescription:CreateDivider()
        rootDescription:CreateTitle("iWillRemember")
        rootDescription:CreateButton(L["CreateNote"], function()
            iWR:MenuOpen(menuName, playerClass, playerRace, nil, playerFaction)
            iWR:DatabaseClose()
        end)
    end)
end

-- ╭────────────────────────────────────────────────────────────────────────────────╮
-- │                                 Function calls                                 │
-- ╰────────────────────────────────────────────────────────────────────────────────╯
-- Call to register filters
iWR:RegisterChatFilters()

-- Modify the right-click menu for players
iWR:ModifyMenuForContext("MENU_UNIT_PLAYER")
iWR:ModifyMenuForContext("MENU_UNIT_PARTY")
iWR:ModifyMenuForContext("MENU_UNIT_RAID_PLAYER")
iWR:ModifyMenuForContext("MENU_UNIT_ENEMY_PLAYER")
iWR:ModifyMenuForContext("MENU_UNIT_FRIEND") -- Chat and Social Panel (fyrye)
iWR:ModifyMenuForContext("MENU_UNIT_GUILD_MEMBER")
iWR:ModifyMenuForContext("MENU_UNIT_CHAT_ROSTER")
iWR:ModifyMenuForContext("MENU_UNIT_COMMUNITIES_GUILD_MEMBER")
iWR:ModifyMenuForContext("MENU_UNIT_COMMUNITIES_WOW_MEMBER")

