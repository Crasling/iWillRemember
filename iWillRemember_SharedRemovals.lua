local iWR = iWR
local L = iWR.L
local REVIEW_WIDTH, ROW_HEIGHT = 660, 43

local function makeButton(parent, width, height, text, onClick, destructive)
    local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    iWR.StyleSettingsButton(button, destructive)
    button:SetSize(width, height)
    button:SetText(text)
    button:SetScript("OnClick", onClick)
    return button
end

local function displayText(text)
    return (StripColorCodes(text):gsub("|", "||"))
end

local function createReview()
    local frame = iWR:CreateiWRStyleFrame(UIParent, REVIEW_WIDTH, 425, { "CENTER", UIParent, "CENTER" })
    frame:SetFrameStrata("FULLSCREEN_DIALOG")
    frame:SetToplevel(true)
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    frame:Hide()

    local header = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    header:SetPoint("TOPLEFT", 1, -1)
    header:SetPoint("TOPRIGHT", -1, -1)
    header:SetHeight(40)
    iWR:StyleSurface(header, "header")
    local title = header:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
    title:SetPoint("LEFT", 19, 0)
    title:SetText(L["SharedRemovalsTitle"])
    local close = iWR:CreatePanelCloseButton(header, function() frame:Hide() end)
    close:SetPoint("RIGHT", -6, 0)
    local description = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    description:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 19, -8)
    description:SetWidth(REVIEW_WIDTH - 40)
    description:SetJustifyH("LEFT")
    description:SetText(L["SharedRemovalsHelp"])

    local list = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    list:SetPoint("TOPLEFT", 20, -113)
    list:SetPoint("BOTTOMRIGHT", -20, 54)
    iWR.StyleSettingsSurface(list)
    local scroll = CreateFrame("ScrollFrame", nil, list, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 7, -4)
    scroll:SetPoint("BOTTOMRIGHT", -20, 4)
    iWR.StyleSettingsScroll(scroll)
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(REVIEW_WIDTH - 67, 1)
    scroll:SetScrollChild(content)

    local function onWheel(_, delta)
        local offset = scroll:GetVerticalScroll() - delta * ROW_HEIGHT
        scroll:SetVerticalScroll(math.max(0, math.min(scroll:GetVerticalScrollRange(), offset)))
    end
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", onWheel)

    local rows, selected, entries = {}, {}, {}
    local count = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    count:SetPoint("TOPRIGHT", -22, -82)
    local all = makeButton(frame, 138, 26, L["SharedRemovalsSelectAll"], function()
        for _, item in ipairs(entries) do selected[item.id] = item.request end
        frame:RefreshSelection()
    end)
    all:SetPoint("TOPLEFT", 20, -75)
    local clear = makeButton(frame, 148, 26, L["SharedRemovalsClearSelection"], function()
        wipe(selected)
        frame:RefreshSelection()
    end)
    clear:SetPoint("LEFT", all, "RIGHT", 8, 0)

    local remove = makeButton(frame, 176, 28, L["SharedRemovalsRemove"], function()
        iWR:ApplySharedRemovals(selected, "remove")
    end, true)
    remove:SetPoint("BOTTOMRIGHT", -20, 14)
    local personal = makeButton(frame, 176, 28, L["KeepAsPersonal"], function()
        iWR:ApplySharedRemovals(selected, "personal")
    end)
    personal:SetPoint("RIGHT", remove, "LEFT", -8, 0)
    local keep = makeButton(frame, 176, 28, L["SharedRemovalsKeep"], function()
        iWR:ApplySharedRemovals(selected, "keep")
    end)
    keep:SetPoint("RIGHT", personal, "LEFT", -8, 0)

    function frame:RefreshSelection()
        local selectedCount = 0
        for index, item in ipairs(entries) do
            local checked = selected[item.id] == item.request
            rows[index].check:SetChecked(checked)
            if checked then selectedCount = selectedCount + 1 end
        end
        count:SetText(L["SharedRemovalsSelection"]:format(selectedCount, #entries))
        all:SetEnabled(selectedCount < #entries)
        clear:SetEnabled(selectedCount > 0)
        for _, action in ipairs({ keep, personal, remove }) do
            action:SetEnabled(selectedCount > 0)
        end
    end

    local function createRow(index)
        local row = CreateFrame("Frame", nil, content)
        row:SetPoint("TOPLEFT", 0, -(index - 1) * ROW_HEIGHT)
        row:SetPoint("TOPRIGHT", 0, -(index - 1) * ROW_HEIGHT)
        row:SetHeight(ROW_HEIGHT)
        row:EnableMouse(true)
        row:EnableMouseWheel(true)
        row:SetScript("OnMouseWheel", onWheel)
        local divider = row:CreateTexture(nil, "BACKGROUND")
        divider:SetPoint("BOTTOMLEFT", 0, 0)
        divider:SetPoint("BOTTOMRIGHT", 0, 0)
        divider:SetHeight(1)
        divider:SetColorTexture(0.35, 0.26, 0.15, 0.55)

        row.check = CreateFrame("CheckButton", nil, row, "UICheckButtonTemplate")
        row.check:SetSize(22, 22)
        row.check:SetPoint("LEFT", 8, 0)
        row.check:EnableMouseWheel(true)
        row.check:SetScript("OnMouseWheel", onWheel)
        row.check:SetScript("OnClick", function(self)
            local item = row.item
            selected[item.id] = self:GetChecked() and item.request or nil
            frame:RefreshSelection()
        end)

        row.sender = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        row.sender:SetPoint("TOPRIGHT", -10, -8)
        row.sender:SetWidth(280)
        row.sender:SetJustifyH("RIGHT")
        row.sender:SetWordWrap(false)
        row.name = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        row.name:SetPoint("TOPLEFT", 38, -7)
        row.name:SetPoint("TOPRIGHT", row.sender, "TOPLEFT", -10, 1)
        row.name:SetJustifyH("LEFT")
        row.name:SetWordWrap(false)
        row.note = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        row.note:SetPoint("BOTTOMLEFT", 38, 7)
        row.note:SetPoint("BOTTOMRIGHT", -10, 7)
        row.note:SetJustifyH("LEFT")
        row.note:SetWordWrap(false)

        row:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(displayText(self.item.name))
            GameTooltip:AddLine(self.item.senderText, 0.76, 0.72, 0.60, true)
            iWR:AddNoteToTooltip(GameTooltip, self.item.request.entry[1])
            GameTooltip:Show()
        end)
        local function hideTooltip(self)
            if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
        end
        row:SetScript("OnLeave", hideTooltip)
        row:SetScript("OnHide", hideTooltip)
        return row
    end

    function frame:SetRequests(requests)
        wipe(entries)
        for id, request in pairs(requests) do
            local senders = {}
            for _, sender in pairs(request.senders) do
                senders[#senders + 1] = displayText(sender)
            end
            table.sort(senders)
            entries[#entries + 1] = {
                id = id, request = request, name = StripColorCodes(request.entry[4] or id),
                senderText = L["SharedRemovalsFrom"]:format(table.concat(senders, ", ")),
            }
        end
        table.sort(entries, function(a, b) return a.id:lower() < b.id:lower() end)
        for id, request in pairs(selected) do
            if requests[id] ~= request then selected[id] = nil end
        end
        for index, item in ipairs(entries) do
            local row = rows[index] or createRow(index)
            rows[index], row.item = row, item
            row.name:SetText(displayText(item.name))
            row.sender:SetText(item.senderText)
            row.note:SetText((iWR:GetNotePreview(item.request.entry[1], 90):gsub("|", "||")))
            row:Show()
        end
        for index = #entries + 1, #rows do
            rows[index]:Hide()
            rows[index].item = nil
        end
        local offset = self:IsShown() and scroll:GetVerticalScroll() or 0
        content:SetHeight(math.max(1, #entries * ROW_HEIGHT))
        scroll:UpdateScrollChildRect()
        scroll:SetVerticalScroll(math.min(offset, scroll:GetVerticalScrollRange()))
        self:RefreshSelection()
    end

    frame:SetScript("OnHide", function() wipe(selected) end)
    return frame
end

function iWR:ShowSharedRemovalReview(requests)
    local frame = self.SharedRemovalReview or createReview()
    self.SharedRemovalReview = frame
    frame:SetRequests(requests)
    if not frame:IsShown() then
        frame:Show()
        frame:Raise()
    end
end
