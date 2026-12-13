-- ═════════════════════════
-- ██╗ ██╗    ██╗ ██████╗ 
-- ╚═╝ ██║    ██║ ██╔══██╗
-- ██║ ██║ █╗ ██║ ██████╔╝
-- ██║ ██║███╗██║ ██  ██╔
-- ██║ ╚███╔███╔╝ ██   ██╗ 
-- ╚═╝  ╚══╝╚══╝  ╚══════╝ 
-- ═════════════════════════

-- ╭────────────────────────────────────────────────────────────────────────────────╮
-- │                                     Colors                                     │
-- ╰────────────────────────────────────────────────────────────────────────────────╯
local Colors = {
    -- Standard Colors
    iWR = "|cffff9716",
    White = "|cFFFFFFFF",
    Black = "|cFF000000",
    Red = "|cFFFF0000",
    Green = "|cFF00FF00",
    Blue = "|cFF0000FF",
    Yellow = "|cFFFFFF00",
    Cyan = "|cFF00FFFF",
    Magenta = "|cFFFF00FF",
    Orange = "|cFFFFA500",
    Gray = "|cFF808080",

    -- WoW Class Colors
    Classes = {
        WARRIOR = "|cFFC79C6E",
        PALADIN = "|cFFF58CBA",
        HUNTER = "|cFFABD473",
        ROGUE = "|cFFFFF569",
        PRIEST = "|cFFFFFFFF",
        SHAMAN = "|cFF0070DE",
        MAGE = "|cFF40C7EB",
        WARLOCK = "|cFF8788EE",
        DRUID = "|cFFFF7D0A",
        DEATHKNIGHT = "|cFFC41F3B",
        MONK = "|cFF00FF98",
        DEMONHUNTER = "|cFFA330C9",
        EVOKER = "|cFF33937F"
    },

    -- Reset Color
    Reset = "|r"
}

local L = LibStub("AceLocale-3.0"):NewLocale("iWR", "enUS", true)
local DefaultMessageStart = Colors.iWR .. "[iWR]: "
local function Msg(message)
    return DefaultMessageStart .. message
end

-- ╭────────────────────────────────────────────────────────────────────────────────╮
-- │                                 Text Templates                                 │
-- ╰────────────────────────────────────────────────────────────────────────────────╯
L["NoteToolTip"] = Colors.iWR .. "[iWR]: "
L["ChatIconTooltipTitle"] = "iWR: %s"
L["ChatIconTooltipPlayer"] = "Player: %s"
L["ChatIconTooltipClick"] = "Click the icon to open the complete iWR note."
L["DefaultNameInput"] = "Enter player name..."
L["DefaultNoteInput"] = "Enter note..."
L["BindingToggleNoteEditor"] = "Toggle Note Editor"
L["BindingToggleDatabase"] = "Toggle Database"
L["NoteTooLong"] = Colors.iWR .. "This note exceeds the %d-byte limit. Shorten it before saving."
L["KeepNotePrompt"] = "Keep the last written note for %s?\n\n%s"
L["KeepNoteRatingChange"] = "%s → %s"
L["KeepPreviousNote"] = "Keep Note"
L["SaveRatingOnly"] = "Rating Only"
L["KeepNotePersonal"] = "Keeping this note will save the update as personal."
L["KeepNoteRetry"] = Msg("The note or player changed while the prompt was open. Review it and save again.")
L["MinimapButtonLeftClick"] = (Colors.Yellow .. "Left Click: " .. Colors.Orange .. "Open iWR Menu")
L["MinimapButtonShiftLeftClick"] = (Colors.Yellow .. "Shift-Left Click: " .. Colors.Orange .. "Open iWR Database")
L["MinimapButtonRightClick"] = (Colors.Yellow .. "Right Click: " .. Colors.Orange .. "Open Settings")
L["CharNoteCreated"] = Colors.iWR .."] saved.|r"
L["CharNoteUpdated"] = Colors.iWR .."] was updated in the iWR Database.|r"
L["CharNoteAppended"] = Colors.iWR .."] new note appended in the iWR Database.|r"
L["CharNoteRemoved"] = Colors.iWR .."] was removed from the iWR Database.|r"
L["CharNoteClassMissing"] = " Class missing. Target the player to fill it in."
L["CharNoteColorUpdate"] = Msg("[%s" .. Colors.iWR .. "] Class updated.")
L["CharNoteFactionMissing"] = " Faction missing. Target the player to fill it in."
L["CharNoteClassFactionMissing"] = " Class and faction missing. Target the player to fill them in."
L["CharNoteFactionUpdate"] = Msg("[%s" .. Colors.iWR .. "] Faction added.")
L["CharNoteClassFactionUpdate"] = Msg("[%s" .. Colors.iWR .. "] Class and faction updated.")
L["Translations"] = "Translations"
L["DiscordLinkMessage"] = "Copy this link to join our Discord for support and updates."
L["CreatedBy"] = "Created by: " 
L["AboutMessageInfo"] = Colors.iWR .. "iWillRemember " .. Colors.Reset .. "is an addon designed to help you track and easily share player notes with friends."
L["AboutMessageEarlyDev"] = Colors.iWR .. "iWR " .. Colors.Reset .. "is in early development. Join the Discord for help with issues, questions, or suggestions."
L["Tab1General"] = "General"
L["Tab2Sync"] = "Sync"
L["Tab3Backup"] = "Backup"
L["Tab4About"] = "About"
L["NoBackup"] = "No Backup Available"
L["LastBackup1"] = "Last Backup: "
L["at"] = " at "
L["BackupRestoreError"] = Colors.Red .. "[iWR]: No backup found to restore."
L["BackupRestore"] = Colors.iWR .. "[iWR]: Database restored from backup made on "
L["RestoreConfirm"] = Colors.Red .. "Are you sure you want to overwrite the current iWR Database with the backup data?|nThis is non-reversible.\n\nBackup made on "
L["UnknownDate"] = "Unknown Date"
L["UnknownTime"] = "Unknown Time"
L["Yes"] = "Yes"
L["No"] = "No"
L["KeepAsPersonal"] = "Keep as personal"
L["SharedRemovalsTitle"] = "Review Shared Removals"
L["SharedRemovalsHelp"] = "Your sync contacts removed these notes. Choose what to do with your copies."
L["SharedRemovalsFrom"] = "Removed by %s"
L["SharedRemovalsSelectAll"] = "Select all"
L["SharedRemovalsClearSelection"] = "Clear selection"
L["SharedRemovalsSelection"] = "%d of %d selected"
L["SharedRemovalsKeep"] = "Keep shared"
L["SharedRemovalsRemove"] = "Remove selected"
L["RestoreDatabase"] = "Restore Database"
L["EnableBackup"] = "Enable Automatic Backup"
L["WhiteListTitle"] = Colors.iWR .. "Whitelist"
L["AddtoWhitelist"] = Colors.iWR .. "Add friends to whitelist:"
L["Friends"] = "Friends"
L["AllFriends"] ="All Friends"
L["Whitelist"] = "Whitelist"
L["OnlyWhitelist"] = "Only Whitelist"
L["EnableWhitelistSharing"] = "Enable whitelist sharing"
L["WhitelistSharingDescription"] = "|cFF808080Automatically sync shared notes with whitelisted players when you log in, reload the UI, and every five minutes.|r"
L["WhitelistSharingHelp"] = "Both players must whitelist each other and use iWR 0.24.3 or newer. Friends are not required. Sharing combines your notes. Notes and sharing contacts stay separate for each server ruleset. Availability checks can take a moment."
L["WhitelistAddPlayer"] = "Add player"
L["WhitelistNameHint"] = "Enter a full character name, or choose a name suggestion."
L["WhitelistAdded"] = "Player added. Use Refresh status to check availability."
L["WhitelistRefreshStatus"] = "Refresh status"
L["WhitelistSyncNow"] = "Sync now"
L["WhitelistEmpty"] = "No players on this ruleset's whitelist."
L["WhitelistRuleset"] = "Server ruleset: "
L["WhitelistLastSeen"] = "Last iWR response: "
L["WhitelistNotSeen"] = "No iWR response recorded yet."
L["EnableSync"] = "Enable Sync with Friends"
L["SyncSettings"] = Colors.iWR .. "Sync Settings"
L["ShowAuthor"] = "Show Author on Tooltip"
L["ShowFullNoteInTooltips"] = "Show Full Notes in Tooltips"
L["ToolTipSettings"] = Colors.iWR .. "Tooltip Settings"
L["EnableSoundWarning"] = "Enable Sound Warnings"
L["EnableGroupWarning"] = "Enable Group Warnings"
L["WarningSettings"] = Colors.iWR .. "Warning Settings"
L["ShowChatIcons"] = "Show Chat Icons"
L["ShowGroupFinderNotes"] = "Show Notes in Group Finder"
L["ShowWhoNotes"] = "Show Notes in Who Search"
L["GroupFinderNoteTitle"] = "iWillRemember note"
L["GroupFinderNotedMembers"] = "iWillRemember: %d noted"
L["ShowPlatynatorIcons"] = "Show Icons on Platynator Nameplates"
L["TabPlatynator"] = "Platynator"
L["PlatynatorSettings"] = Colors.iWR .. "Platynator Nameplates"
L["PlatynatorSettingsInfo"] = "Configure how iWillRemember relationship icons appear on Platynator nameplates. Changes are shown immediately on visible nameplates."
L["PlatynatorIconOffsetX"] = "Horizontal position"
L["PlatynatorIconOffsetY"] = "Vertical position"
L["SimpleMenu"] = "Simple Menu"
L["MenuModeSimple"] = "Simple"
L["MenuModeAdvanced"] = "Advanced"
L["LevelColor"] = "Color"
L["LevelAppearanceHeader"] = "Icons and Drake Colors"
L["ResetLevelColor"] = "Reset color"
L["LevelColorHint"] = "Choose the drake color and button border for this level."
L["LevelColorsDesc"] = "Choose icons and drake colors for each level. The same colors appear on the rating buttons."
L["AppearanceRating"] = "Rating"
L["AppearanceIcon"] = "Icon"
L["AppearanceColor"] = "Drake & border"
L["AppearanceChooseColor"] = "Choose"
L["AppearanceResetIconHint"] = "Restore the default icon for this rating."
L["AppearanceResetColorHint"] = "Restore the default drake and button border color."
L["MenuModeToggleHint"] = "Switch between quick buttons and the detailed rating slider. Your current name and note are kept."
L["EnhancedFrame"] = "Show Enhanced TargetFrame"
L["DisplaySettings"] = Colors.iWR .. "Display Settings"
L["SettingsTitle"] = Colors.iWR .." Options"
L["SettingsSavedAutomatically"] = "Changes are saved automatically."
L["SettingsGeneralSummary"] = "Choose where notes appear and how you receive warnings."
L["SettingsSyncSummary"] = "Exchange notes with the players on your whitelist."
L["SettingsBackupSummary"] = "Keep a backup of your notes or restore an earlier copy."
L["SettingsCustomizeSummary"] = "Make your rating levels, icons and drake colors your own."
L["SettingsAboutSummary"] = "Addon information, support and debugging."
L["SettingsCompanionSummary"] = "Manage your installed addon or learn more about it."
L["SettingsNameplateSummary"] = "Choose how saved ratings appear above players."
L["SettingsMenuAndHistory"] = "Menu and History"
L["VersionWarning"] = Colors.iWR .. "[iWR]: " .. Colors.Yellow.. "WARNING" .. Colors.iWR .. ": This is an alpha version and can be unstable and cause issues with your database. If you do not want to run this version, please downgrade to the latest release."
L["DBNameNotFound1"] = Colors.iWR .. "[iWR]: Name [|r"
L["DBNameNotFound2"] = Colors.iWR .. "] does not exist in the database."

L["HelpSync"] = Colors.Yellow .. "How to sync: " .. Colors.iWR .. "Add your friends in the social panel in-game, It will not share to Battle.Net friends(REAL ID), only the friends added to the World of Warcraft friendslist, and you both need to add each other for sync to go through."
L["HelpUse"] = Colors.Yellow .. "Player: " .. Colors.White .. "Target a player, use Create Note from their right-click menu, or enter their full name. Add an optional note."
L["HelpSave"] = Colors.Yellow .. "Save: " .. Colors.White .. "In Advanced mode, choose a nonzero relation level and click Save Note. In Simple mode, click a relation button to save."
L["HelpSharing"] = Colors.Yellow .. "Sharing: " .. Colors.White .. "Both players must whitelist each other. Keep as personal excludes a note from sharing."
L["HelpClear"] = Colors.Yellow .. "Clear: " .. Colors.White .. "Deletes the entered player's saved entry and note history. Open Database to review or edit saved notes."
L["HelpSettings"] = Colors.Yellow .. "Minimap: " .. Colors.White .. "Right-click for Settings. Shift-left-click for Database."
L["HelpDiscord"] = Colors.Yellow .. "Discord: " .. Colors.White .. "With the player field empty, click ? to place the support link in the note field for copying."

L["Russian"] = "Russian"

-- ╭────────────────────────────────────────────────────────────────────────────────╮
-- │                           Options Panel Descriptions                           │
-- ╰────────────────────────────────────────────────────────────────────────────────╯
L["OptionsPanelSubtitle"] = "|cFF808080Track and share player notes with friends.|r"
L["DescEnhancedFrame"] = "|cFF808080Displays a colored border overlay on target frames for tracked players.|r"
L["DescShowChatIcons"] = "|cFF808080Shows reputation icons next to tracked player names in chat messages.|r"
L["DescShowGroupFinderNotes"] = "|cFF808080Shows saved relationship icons beside tracked players in the Group Finder. Hover a result to read the note before contacting or inviting them.|r"
L["DescShowWhoNotes"] = "|cFF808080Shows saved relationship icons beside tracked players in Who search results.|r"
L["DescShowPlatynatorIcons"] = "|cFF808080Shows the saved relationship icon beside tracked players' nameplates when Platynator is loaded.|r"
L["DescPlatynatorIconOffsetX"] = "|cFF808080Move the icon left or right relative to the health bar.|r"
L["DescPlatynatorIconOffsetY"] = "|cFF808080Move the icon down or up relative to the health bar.|r"
L["DescSimpleMenu"] = "|cFF808080Use five quick buttons with names below the icons to save or clear a note. Customize their names and icons in the Customize tab.|r"
L["GoodLevels"] = "Positive Levels"
L["BadLevels"] = "Negative Levels"
L["SimpleLevelsHeader"] = Colors.iWR .. "Simple Menu Levels"
L["DescSimpleLevels"] = "|cFF808080Set the number of positive and negative levels for Simple Menu buttons. Icons and labels for each level can be customized below.|r"
L["RelationLevelsHeader"] = Colors.iWR .. "Relation Levels"
L["DescRelationLevels"] = "|cFF808080Set the number of positive and negative relation levels. The base levels (Superior, Respected, Liked, Disliked, Hated) are always present.|r"
L["DescEnableGroupWarning"] = "|cFF808080Alerts you when a group or raid contains players with negative ratings.|r"
L["DescEnableSoundWarning"] = "|cFF808080Plays an audible notification alongside group warning popups.|r"
L["DescShowAuthor"] = "|cFF808080Displays who created the note when hovering over a tracked player.|r"
L["DescShowFullNoteInTooltips"] = "|cFF808080Show the entire note when hovering. Long notes make the tooltip taller.|r"
L["MinimapSettings"] = Colors.iWR .. "Minimap Settings"
L["ShowMinimapButton"] = "Show Minimap Button"
L["DescShowMinimapButton"] = "|cFF808080Toggles visibility of the iWillRemember minimap button.|r"
L["DescEnableSync"] = "|cFF808080Shares your database with friends who also have iWillRemember installed. Both players must be on each other's friend list.|r"
L["DescEnableBackup"] = "|cFF808080Automatically creates a backup of your database every hour.|r"
L["DatabaseStats"] = Colors.iWR .. "Database Statistics"
L["ResetSettingsHeader"] = Colors.iWR .. "Reset"
L["ResetToDefaults"] = "Reset Settings to Defaults"
L["ResetConfirm"] = "Are you sure you want to reset all settings to their default values?\n\nYour player database will NOT be affected."
L["SettingsResetSuccess"] = Msg("Settings reset to defaults. Type /reload to apply.")
L["ButtonLabelsSettings"] = Colors.iWR .. "Button Labels"
L["DescButtonLabels"] = "|cFF808080Customize the text displayed for each rating. Changes apply to buttons, tooltips, warnings and all displays.|r"
L["ResetLabels"] = "Reset Labels to Defaults"
L["Tab5Customize"] = "Customize"
L["DescCustomizeInfo"] = "|cFF808080All changes on this page are local and visual only. They will not be synced to other players or affect your shared data.|r"
L["CustomIconsSettings"] = Colors.iWR .. "Custom Icons"
L["DescCustomIcons"] = "|cFF808080Choose custom icons for each rating. Changes apply to buttons, tooltips, and database displays.|r"
L["ChangeIcon"] = "Change"
L["ResetIcon"] = "Reset"
L["SelectIcon"] = "Select Icon"
L["IconPathHelpInline"] = "Enter icon path, e.g. Interface\\Icons\\Spell_Fire_Fire - find names at wowhead.com"
L["TabINIF"] = "iNIF Settings"
L["INIFSettingsHeader"] = Colors.iWR .. "iNeedIfYouNeed Settings"
L["INIFInstalledDesc1"] = Colors.iWR .. "iNeedIfYouNeed" .. Colors.Reset .. " is installed! You can access iNIF settings from here."
L["INIFInstalledDesc2"] = "|cFF808080Note: These settings are managed by iNIF and will affect the iNIF addon.|r"
L["INIFOpenSettingsButton"] = "Open iNIF Settings"
L["INIFPromoDesc"] = Colors.iWR .. "iNeedIfYouNeed" .. Colors.Reset .. " is a smart looting addon. It automatically rolls Need when party members need items, otherwise Greeds. Never miss the chance on random BoE loot that should have been greeded by all.\n\n" .. Colors.Reset .. "Simple checkbox on loot frames — check it and click Greed to enable monitoring."
L["INIFPromoLink"] = "Available on the CurseForge App and at curseforge.com/wow/addons/ineedifyouneed"
L["TabINIFPromo"] = "iNeedIfYouNeed"
L["TabIST"] = "iST Settings"
L["TabISTPromo"] = "iSealTwist"
L["ISTSettingsHeader"] = Colors.iWR .. "iSealTwist"
L["ISTInstalledDesc"] = Colors.iWR .. "iSealTwist" .. Colors.Reset .. " is installed. Open its settings to configure the swing timer and twist window."
L["ISTOpenSettingsButton"] = "Open iST Settings"
L["ISTPromoHeader"] = Colors.iWR .. "iSealTwist"
L["ISTPromoDesc"] = Colors.iWR .. "iSealTwist" .. Colors.Reset .. " is a seal twist timing helper for TBC Paladins. Visual swing timer with latency-compensated twist window indicator. Time your seals perfectly."
L["ISTPromoLink"] = "Available on the CurseForge App and at curseforge.com/wow/addons/isealtwist"
L["TabIRC"] = "iRC Settings"
L["TabIRCPromo"] = "iRC: Guild Connect"
L["IRCSettingsHeader"] = Colors.iWR .. "iRC: Guild Connect"
L["IRCInstalledDesc"] = Colors.iWR .. "iRC: Guild Connect" .. Colors.Reset .. " is installed. Open its settings to manage guild tools, shared rules and personal preferences."
L["IRCOpenSettingsButton"] = "Open iRC Settings"
L["IRCPromoDesc"] = Colors.iWR .. "iRC: Guild Connect" .. Colors.Reset .. " brings guild statistics, member professions, shared rules and management tools together. Supports everyday guilds and challenge guilds."
L["IRCPromoLink"] = "Available in the CurseForge app. Search for iRC: Guild Connect."
L["SidebarHeaderiWR"] = Colors.iWR .. "iWillRemember|r"
L["SidebarHeaderOtherAddons"] = Colors.iWR .. "Other Addons|r"
L["SetButton"] = "Set"
L["SyncModeLabel"] = "Sync Mode"
L["RemoveFromWhitelist"] = "Remove from Whitelist"
L["NoFriendsWhitelist"] = "|cFF808080No friends on the whitelist.|r"
L["BackupSettingsHeader"] = Colors.iWR .. "Backup Settings"
L["INIFPromoHeader"] = Colors.iWR .. "iNeedIfYouNeed"
L["AboutHeader"] = Colors.iWR .. "About"
L["DiscordHeader"] = Colors.iWR .. "Discord"
L["DeveloperHeader"] = Colors.iWR .. "Developer"
L["EnableDebugMode"] = "Enable Debug Mode"
L["DescEnableDebugMode"] = "|cFF808080Enables verbose debug messages in chat. Not recommended for normal use.|r"
L["ResetSettingsDesc"] = "|cFF808080Resets all addon settings to their default values. Your player database and whitelist will not be affected.|r"
L["SettingsPanelStubDesc"] = "Right-click the minimap button or type |cFFFFFF00/iwr settings|r to open the options panel."
L["GameVersionLabel"] = Colors.iWR .. "Game Version: |r"
L["TOCVersionLabel"] = Colors.iWR .. "TOC Version: |r"
L["BuildVersionLabel"] = Colors.iWR .. "Build Version: |r"
L["BuildDateLabel"] = Colors.iWR .. "Build Date: |r"

L["iWRLoaded"] = Msg("iWillRemember")
L["DiscordCopiedToNote"] = Msg("Discord link was copied to note field.")
L["DiscordLink"] = ("https://discord.gg/8nnt25aw8B")
L["InCombat"] = Msg("Cannot be used in combat.")
L["CharNoteStart"] = Msg("Character note [")
L["DebugError"] = Msg(Colors.Red .. "ERROR: " .. Colors.iWR)
L["DebugWarning"] = Msg(Colors.Yellow .. "WARNING: " .. Colors.iWR)
L["DebugInfo"] = Msg(Colors.White .. "INFO: " .. Colors.iWR)
L["NameInputError"] = Msg("Unable to add player: The name contains invalid characters or is empty. Please remove spaces, numbers, or special symbols and try again.")
L["ClearInputError"] = Msg("Unable to clear player: The name contains invalid characters or is empty. Please remove spaces, numbers, or special symbols and try again.")
L["RestrictedNoteInput"] = Msg("This name or note cannot be read right now. Enter it manually and try again.")
L["GroupWarning"] = Msg((Colors.Red .. "Warning: Database Matches in group.|r"))
L["NewVersionAvailable"] = Msg("A new version is available on CurseForge.")
L["FullDBSendSuccess"] = Msg("Database successfully sent to: ")
L["FullDBRetrieve"] = Msg("Estimated time for full database retrieval: ")
L["FullDBRetrieveSuccess"] = Msg("Successfully synced data from: ")
L["WhitelistFriendsAdded"] = Msg("Missing whitelisted friends on this realm were automatically added to friendslist.")

-- ╭────────────────────────────────────────────────────────────────────────────────╮
-- │                                  Group Log                                     │
-- ╰────────────────────────────────────────────────────────────────────────────────╯
L["NotesTab"] = "Notes"
L["GroupLogTab"] = "Group Log"
L["GroupLogEmpty"] = "No players logged yet. Group up and they'll appear here!"
L["GroupLogDismiss"] = "Dismiss"
L["GroupLogAddNote"] = "Add Note"
L["GroupLogClearAll"] = "Clear Log"
L["GroupLogClearConfirm"] = Colors.iWR .. "Are you sure you want to clear the entire group log?"
L["GroupLogCleared"] = Msg("Group log cleared.")
L["EnableGroupLog"] = "Enable Group Log"
L["DescEnableGroupLog"] = "|cFF808080Automatically log players you group with. View them in the Database under the Group Log tab.|r"

-- Guild Watchlist
L["GuildsTab"] = "Guilds"
L["GuildWatchlistHeader"] = "Guild Watchlist"
L["GuildWatchlistDesc"] = "|cFF808080Add a guild name and a relation type. Players from watched guilds are auto-imported when targeted or grouped.|r"
L["GuildNameLabel"] = "Guild Name:"
L["GuildNoteLabel"] = "Default Note:"
L["GuildWatchlistAdd"] = "Add"
L["GuildWatchlistEmpty"] = "No guilds in watchlist."
L["GuildWatchlistAdded"] = Msg("Guild added: %s (%s)")
L["GuildWatchlistRemoved"] = Msg("Guild removed: %s")
L["GuildWatchlistAutoImport"] = Msg("Guild Watchlist: Auto-imported %s (Guild: %s)")
L["GuildWatchlistDefaultNote"] = "Auto-imported from guild: %s"

-- ╭────────────────────────────────────────────────────────────────────────────────╮
-- │                                  Menu Slider                                   │
-- ╰────────────────────────────────────────────────────────────────────────────────╯
L["SaveNote"] = "Save Note"
L["ClearButton"] = "Clear"
L["EditButton"] = "Edit"
L["RemoveButton"] = "Remove"
L["PlayerNameHeader"] = "Player Name"
L["NoteHeader"] = "Note"
L["RelationLevelHeader"] = "Relation Level"
L["ActionsHeader"] = "Actions"
L["DatabaseRelationshipHeader"] = "Relationship"
L["DatabaseNoteEmpty"] = "No written note"
L["DatabaseSingleNote"] = "1 note"
L["PersonalCheckbox"] = "Personal (not shared)"
L["PersonalDatabaseTitle"] = "iWillRemember Personal Database"
L["DatabaseNotesSummary"] = "Search and manage the player notes you've saved."
L["LatestNotesTab"] = "Latest"
L["DatabaseLatestNotesSummary"] = "The 10 most recent notes in this database."
L["DatabaseLatestNotesEmpty"] = "No written notes yet."
L["DatabaseGroupLogSummary"] = "Players you've met in groups, organized by session."
L["DatabaseGuildsSummary"] = "Guilds you've chosen to watch."
L["CreateNote"] = "Create Note"
L["OpenDatabase"] = "Open Database"
L["FilterAll"] = "All"
L["FilterMine"] = "Mine"
L["FilterFriends"] = "Friends"
L["EntriesCount"] = "%d entries"
L["EntriesFiltered"] = "%d of %d entries"
L["SearchPlaceholder"] = "Search..."
L["HelpTooltipTitle"] = "iWillRemember Quick Help"
L["RightClickWhisper"] = "Right-click to whisper"
L["LeftClickNotes"] = "Left-click note to expand history"
L["LeftClickFullNote"] = "Left-click to read the full note"
L["ShiftClickFullNote"] = "Shift-click to read full notes"

-- Detail labels
L["DetailName"] = "Name:"
L["DetailType"] = "Type:"
L["DetailNote"] = "Note:"
L["DetailAuthor"] = "Author:"
L["DetailDate"] = "Date:"
L["DetailStatus"] = "Status:"
L["DetailFaction"] = "Faction:"
L["DetailServer"] = "Server:"
L["DetailZone"] = "Zone:"
L["DetailInstanceType"] = "Instance Type:"
L["DetailPlayerDetails"] = "iWR: Player Details"
L["DatabaseEntriesLabel"] = "Database Entries:"
L["BackupEntriesLabel"] = "Backup Entries:"
L["AITranslationNote"] = "Some texts have been AI translated and may not be fully accurate."
L["MyCharsHeader"] = "My Characters"
L["MyCharsDescription"] = "These characters are used by the Mine/Friends database filter."
L["MyCharsEmpty"] = "No characters registered."
L["MyCharsRemove"] = "Remove %s"
L["StatusPersonal"] = "Personal"
L["StatusShared"] = "Shared"
L["NotesHistory"] = "Note History"
L["NotesCount"] = "(%d notes)"
L["RemoveNoteConfirm"] = "Remove this note from history?"

-- Buttons
L["ClearAllButton"] = "Clear All"

-- Popups
L["ClearDBConfirm"] = "Are you sure you want to clear the current iWR Database?|nThis is non-reversible."
L["ClearDBSuccess"] = "[iWR]: Database cleared."
L["ShareDBConfirm"] = "Sync notes with your whitelist? Both players' notes will be combined."
L["ShareDBInitiated"] = "[iWR]: Full database sync process initiated. This can take up to a few minutes."
L["RemoveConfirmCrossRealm"] = "Are you sure you want to remove |n|n[%s-%s" .. Colors.iWR .. "] |n|n from the iWR database?"
L["RemoveConfirmSameRealm"] = "Are you sure you want to remove |n|n[%s" .. Colors.iWR .. "] |n|n from the iWR database?"

-- ╭────────────────────────────────────────────────────────────────────────────────╮
-- │                                Chat Output                                    │
-- ╰────────────────────────────────────────────────────────────────────────────────╯
L["SectionChatOutput"] = "Chat Output"
L["ChatFrameAlwaysOn"] = "(always on)"
L["LanguageSettings"] = Colors.iWR .. "Language Settings"
L["ForceEnglish"] = "Force English"
L["DescForceEnglish"] = "|cFF808080Forces the addon to use English text regardless of your game client language. Requires /reload to apply.|r"
