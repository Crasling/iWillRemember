-- ═════════════════════════
-- ██╗ ██╗    ██╗ ██████╗ 
-- ╚═╝ ██║    ██║ ██╔══██╗
-- ██║ ██║ █╗ ██║ ██████╔╝
-- ██║ ██║███╗██║ ██  ██╔ 
-- ██║ ╚███╔███╔╝ ██   ██╗
-- ╚═╝  ╚══╝╚══╝  ╚══════╝
-- ═════════════════════════

local L = iWR.L
local print = function(...) iWR:PrintToChat(...) end

----------------------------------------------------------------
-- COMBAT STATE HANDLING
----------------------------------------------------------------
local combatEventFrame = CreateFrame("Frame")
iWR.State.InCombat = false

combatEventFrame:RegisterEvent("PLAYER_REGEN_DISABLED")
combatEventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")

combatEventFrame:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_REGEN_DISABLED" then
        iWR.State.InCombat = true

        iWR.PendingCombatNoteDraft = iWR.CaptureCombatNoteDraft and iWR:CaptureCombatNoteDraft() or nil
        if iWRPanel then iWRPanel:Hide() end
        if iWRDatabaseFrame then iWRDatabaseFrame:Hide() end
        if iWR.SettingsFrame then iWR.SettingsFrame:Hide() end

        if StaticPopup_Visible("REMOVE_PLAYER_CONFIRM") then
            StaticPopup_Hide("REMOVE_PLAYER_CONFIRM")
        end

        iWR:DebugMsg("Entered combat, UI interaction disabled.", 3)

    elseif event == "PLAYER_REGEN_ENABLED" then
        iWR.State.InCombat = false
        local draft = iWR.PendingCombatNoteDraft
        iWR.PendingCombatNoteDraft = nil
        if draft and iWR.RestoreCombatNoteDraft then iWR:RestoreCombatNoteDraft(draft) end
        iWR:DebugMsg("Left combat, UI interaction enabled.", 3)
    end
end)

----------------------------------------------------------------
-- PLAYER LOGIN (DELAYED LOGIC)
----------------------------------------------------------------
local loginFrame = CreateFrame("Frame")
loginFrame:RegisterEvent("PLAYER_LOGIN")

loginFrame:SetScript("OnEvent", function()
    C_Timer.After(iWR.CONSTANTS.LOGIN_SYNC_DELAY, function()
        iWR:ActivateSharingRuleset()
        iWR:SaveRulesetStorage()
        iWR:SyncWhitelistAutomatically()
    end)
end)

----------------------------------------------------------------
-- GROUP / RAID ROSTER HANDLING
----------------------------------------------------------------
local groupFrame = CreateFrame("Frame")
groupFrame:RegisterEvent("GROUP_ROSTER_UPDATE")
groupFrame:RegisterEvent("RAID_ROSTER_UPDATE")

local wasInGroup = false
local pendingPvPRoster

local function refreshGroupRoster(inGroup)
    pendingPvPRoster = nil
    if iWR.HandleGroupRosterUpdate then
        iWR:HandleGroupRosterUpdate(wasInGroup, inGroup)
    end
    wasInGroup = inGroup
    if inGroup then iWR:RefreshSharingRoster(true) end
end

groupFrame:SetScript("OnEvent", function()
    local inGroup = iWR:SharingCall(IsInGroup)
    if type(inGroup) ~= "boolean" then return end
    if not inGroup then
        refreshGroupRoster(false)
        return
    end
    local inInstance, instanceType = iWR:SharingCall(IsInInstance)
    if inInstance and (instanceType == "pvp" or instanceType == "arena") then
        wasInGroup = true
        if pendingPvPRoster then return end
        local batch = {}
        pendingPvPRoster = batch
        C_Timer.After(2, function()
            if pendingPvPRoster ~= batch then return end
            pendingPvPRoster = nil
            local stillGrouped = iWR:SharingCall(IsInGroup)
            if type(stillGrouped) == "boolean" then refreshGroupRoster(stillGrouped) end
        end)
    else
        refreshGroupRoster(inGroup)
    end
end)

----------------------------------------------------------------
-- ZONE CHANGE HANDLING (UPDATE GROUP LOG ZONE)
----------------------------------------------------------------
local zoneFrame = CreateFrame("Frame")
zoneFrame:RegisterEvent("ZONE_CHANGED_NEW_AREA")
zoneFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
zoneFrame:RegisterEvent("PLAYER_LEAVING_WORLD")

zoneFrame:SetScript("OnEvent", function(_, event, initialLogin, reloading)
    if event ~= "ZONE_CHANGED_NEW_AREA" then
        iWR:OnGroupLogWorldEvent(event, initialLogin, reloading)
    elseif iWR.UpdateGroupLogZone then
        iWR:UpdateGroupLogZone()
    end
end)

----------------------------------------------------------------
-- ADDON ENABLE (SAFE PHASE ONLY)
----------------------------------------------------------------
function iWR:OnEnable()
    iWR:ActivateSharingRuleset()
    iWR:InitializeChatIconTooltips()
    ----------------------------------------------------------------
    -- INFO OUTPUT
    ----------------------------------------------------------------
    iWR:DebugMsg(
        "Debug Mode is activated." .. iWR.Colors.Red ..
        " This is not recommended for common use and will cause message spam.",
        3
    )

    print(
        L["iWRLoaded"] .. " " ..
        iWR.Colors.iWR .. iWR.GameVersionName ..
        iWR.Colors.Green .. " v" .. iWR.Version ..
        iWR.Colors.Reset .. " Loaded."
    )

    ----------------------------------------------------------------
    -- TOOLTIP HOOK (SAFE AT ENABLE)
    ----------------------------------------------------------------
    local modernTooltipHooked = false
    if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall
        and Enum and Enum.TooltipDataType and Enum.TooltipDataType.Unit then
        modernTooltipHooked = pcall(function()
            TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, function(tooltip, ...)
                if tooltip == GameTooltip then
                    iWR:AddNoteToGameTooltip(tooltip, ...)
                end
            end)
        end)
    end

    if not modernTooltipHooked then
        -- Legacy fallback for clients that still expose OnTooltipSetUnit.
        local ok = pcall(function()
            self:SecureHookScript(GameTooltip, "OnTooltipSetUnit", "AddNoteToGameTooltip")
        end)
        if not ok then
            pcall(function()
                GameTooltip:HookScript("OnTooltipSetUnit", function(tooltip, ...)
                    iWR:AddNoteToGameTooltip(tooltip, ...)
                end)
            end)
        end
    end

    if GameTooltip and GameTooltip.HookScript then
        pcall(function()
            GameTooltip:HookScript("OnTooltipCleared", function(tooltip)
                tooltip.iWRNoteDatabaseKey = nil
            end)
        end)
    end

    ----------------------------------------------------------------
    -- DELAYED UI HOOKS
    ----------------------------------------------------------------
    self:RegisterEvent("PLAYER_LOGIN", "OnPlayerLogin")

    ----------------------------------------------------------------
    -- CORE INITIALIZATION
    ----------------------------------------------------------------
    -- Register current character for the Mine/Friends filter.
    if not iWRSettings.MyCharacters then iWRSettings.MyCharacters = {} end
    local currentCharacter = iWR:SharingCall(iWR.GetUnitPlayerIdentity, iWR, "player")
    if currentCharacter then
        iWRSettings.MyCharacters[currentCharacter] = true
    end

    iWR:InitializeSettings()

    iWR:InitializeDatabase()
    iWR:SaveRulesetStorage()
    iWR:CreateOptionsPanel()

    if iWRSettings.HourlyBackup then
        iWR:StartHourlyBackup()
    end

    ----------------------------------------------------------------
    -- COMM CHANNELS
    ----------------------------------------------------------------
    iWR:InitializeSharing()

    ----------------------------------------------------------------
    -- MINIMAP ICON
    ----------------------------------------------------------------
    if LDBIcon then
        LDBIcon.RegisterCallback(iWR, "LibDBIcon_Changed", "SaveMinimapPosition")
        iWR:RestoreMinimapPosition()
    end

    ----------------------------------------------------------------
    -- SLASH COMMANDS
    ----------------------------------------------------------------
    SLASH_IWR1 = "/iwr"
    SlashCmdList["IWR"] = function(msg)
        msg = strtrim(msg):lower()
        if msg == "settings" or msg == "options" or msg == "config" then
            iWR:SettingsToggle()
        elseif msg == "db" or msg == "database" then
            iWR:DatabaseToggle()
            iWR:PopulateDatabase()
        else
            iWR:MenuToggle()
        end
    end
end

----------------------------------------------------------------
-- PLAYER_LOGIN (SAFE UI HOOKS)
----------------------------------------------------------------

-- Check if TargetFrame_Update is reliable for this client
-- Classic Era, Anniversary (TBC) and MoP have the function but it never fires
local tocNumber = tonumber(iWR.GameTocVersion) or 0
local isClassicEra = (tocNumber >= 11500 and tocNumber < 20000)
local isAnniversary = (tocNumber >= 20500 and tocNumber < 30000)
local isMoP = (tocNumber >= 50500 and tocNumber < 60000)
iWR.UseTargetFrameHook = type(TargetFrame_Update) == "function" and not isClassicEra and not isAnniversary and not isMoP

function iWR:OnPlayerLogin()
    self:InitializeChatIconTooltips()
    ----------------------------------------------------------------
    -- TARGET FRAME HOOK (SAFE + GUARDED)
    ----------------------------------------------------------------
    if iWR.UseTargetFrameHook then
        self:SecureHook("TargetFrame_Update", "SetTargetingFrame")
    end
end

----------------------------------------------------------------
-- CHAT LINK HANDLING (VERSION SAFE)
----------------------------------------------------------------
hooksecurefunc("SetItemRef", function(link)
    local linkType, addonName, linkData = string.split(":", link, 3)

    if linkType == "addon" and addonName == "iWR" then
        if iWRDatabase[linkData] then
            iWR:ShowDetailWindow(linkData)
        end
    end
end)

----------------------------------------------------------------
-- TARGET CHANGES (ALL FRAMES)
----------------------------------------------------------------
local targetFrame = CreateFrame("Frame")
targetFrame:RegisterEvent("UNIT_TARGET")
targetFrame:RegisterEvent("PLAYER_TARGET_CHANGED")

targetFrame:SetScript("OnEvent", function(_, event, unit)
    if event == "PLAYER_TARGET_CHANGED" then
        -- Fires on every target change — used when SecureHook is not reliable
        if not iWR.UseTargetFrameHook then
            if iWR.SetTargetingFrame then
                iWR:SetTargetingFrame()
            end
        end
    elseif event == "UNIT_TARGET" then
        -- ShadowedUnitFrames needs UNIT_TARGET for proper updates
        if (unit == "player" or unit == "target") and iWR.ImagePath == "ShadowedUnitFrames" then
            if iWR.SetTargetingFrame then
                iWR:SetTargetingFrame()
            end
        end
    end
end)

----------------------------------------------------------------
-- PLATYNATOR NAMEPLATES
----------------------------------------------------------------
local nameplateFrame = CreateFrame("Frame")
nameplateFrame:RegisterEvent("NAME_PLATE_UNIT_ADDED")
nameplateFrame:RegisterEvent("NAME_PLATE_UNIT_REMOVED")
nameplateFrame:SetScript("OnEvent", function(_, event, unitToken)
    if event == "NAME_PLATE_UNIT_ADDED" then
        iWR:UpdatePlatynatorNameplate(unitToken)
        -- Platynator builds and assigns its display during the same event. Refresh
        -- once after the event stack so its widgets are available for anchoring.
        C_Timer.After(0, function()
            if UnitExists(unitToken) then
                iWR:UpdatePlatynatorNameplate(unitToken)
            end
        end)
    else
        local namePlate = C_NamePlate and C_NamePlate.GetNamePlateForUnit
            and C_NamePlate.GetNamePlateForUnit(unitToken)
        if namePlate and namePlate.iWRRelationshipIcon then
            namePlate.iWRRelationshipIcon:Hide()
        end
    end
end)

----------------------------------------------------------------
-- BLIZZARD GUILD ROSTER
----------------------------------------------------------------
local function InstallGuildRosterHook()
    iWR:HookGuildRosterButtons()
    if type(GuildRoster_Update) == "function" and not iWR.GuildRosterUpdateHooked then
        iWR.GuildRosterUpdateHooked = true
        hooksecurefunc("GuildRoster_Update", function()
            iWR:HookGuildRosterButtons()
        end)
    end
end

local guildRosterHookFrame = CreateFrame("Frame")
guildRosterHookFrame:RegisterEvent("ADDON_LOADED")
guildRosterHookFrame:SetScript("OnEvent", function(_, _, loadedAddon)
    if loadedAddon == "Blizzard_GuildUI" then
        InstallGuildRosterHook()
    end
end)

if C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded("Blizzard_GuildUI") then
    InstallGuildRosterHook()
end
