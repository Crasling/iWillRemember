-- ═════════════════════════
-- ██╗ ██╗    ██╗ ██████╗ 
-- ╚═╝ ██║    ██║ ██╔══██╗
-- ██║ ██║ █╗ ██║ ██████╔╝
-- ██║ ██║███╗██║ ██  ██╔
-- ██║ ╚███╔███╔╝ ██   ██╗ 
-- ╚═╝  ╚══╝╚══╝  ╚══════╝ 
-- ═════════════════════════

-- Translator 7peanuts
if type(iWRSettings) == "table" and iWRSettings.ForceEnglish then return end

local L = LibStub("AceLocale-3.0"):NewLocale("iWR", "zhCN")
if not L then return end

-- ╭────────────────────────────────────────────────────────────────────────────────╮
-- │                                     颜色配置                                     │
-- ╰────────────────────────────────────────────────────────────────────────────────╯
local Colors = {
    -- 标准颜色
    iWR = "|cffff9716",  -- 插件主色调
    White = "|cFFFFFFFF", -- 白色
    Black = "|cFF000000", -- 黑色
    Red = "|cFFFF0000",   -- 红色
    Green = "|cFF00FF00", -- 绿色
    Blue = "|cFF0000FF",  -- 蓝色
    Yellow = "|cFFFFFF00",-- 黄色
    Cyan = "|cFF00FFFF",  -- 青色
    Magenta = "|cFFFF00FF",-- 品红
    Orange = "|cFFFFA500",-- 橙色
    Gray = "|cFF808080",  -- 灰色

    -- 魔兽世界职业颜色
    Classes = {
        WARRIOR = "|cFFC79C6E",       -- 战士
        PALADIN = "|cFFF58CBA",       -- 圣骑士
        HUNTER = "|cFFABD473",        -- 猎人
        ROGUE = "|cFFFFF569",         -- 潜行者
        PRIEST = "|cFFFFFFFF",        -- 牧师
        SHAMAN = "|cFF0070DE",        -- 萨满祭司
        MAGE = "|cFF40C7EB",          -- 法师
        WARLOCK = "|cFF8788EE",       -- 术士
        DRUID = "|cFFFF7D0A",         -- 德鲁伊
        DEATHKNIGHT = "|cFFC41F3B",   -- 死亡骑士
        MONK = "|cFF00FF98",          -- 武僧
        DEMONHUNTER = "|cFFA330C9",   -- 恶魔猎手
        EVOKER = "|cFF33937F"         -- 唤魔师
    },

    -- 重置颜色
    Reset = "|r"
}

local DefaultMessageStart = Colors.iWR .. "[iWR]: "
local function Msg(message)
    return DefaultMessageStart .. message
end

-- ╭────────────────────────────────────────────────────────────────────────────────╮
-- │                                 文本模板                                       │
-- ╰────────────────────────────────────────────────────────────────────────────────╯
L["NoteToolTip"] = Colors.iWR .. "[iWR]: "
L["ChatIconTooltipTitle"] = "iWR：%s"
L["ChatIconTooltipPlayer"] = "玩家：%s" -- AI translated
L["ChatIconTooltipClick"] = "点击图标查看完整的 iWR 备注。" -- AI translated
L["DefaultNameInput"] = "输入玩家名称..."
L["DefaultNoteInput"] = "输入备注..."
L["BindingToggleNoteEditor"] = "切换备注编辑器" -- AI translated
L["BindingToggleDatabase"] = "切换数据库" -- AI translated
L["KeepNotePrompt"] = "要保留关于 %s 的最近一条有内容的备注吗？\n\n%s" -- AI translated
L["KeepNoteRatingChange"] = "%s → %s"
L["KeepPreviousNote"] = "保留备注" -- AI translated
L["SaveRatingOnly"] = "仅保存评价" -- AI translated
L["KeepNotePersonal"] = "保留此备注会将这次更新保存为私人记录。" -- AI translated
L["KeepNoteRetry"] = Msg("确认窗口打开期间，玩家或备注已发生变化。请检查后重新保存。") -- AI translated
L["MinimapButtonLeftClick"] = (Colors.Yellow .. "左键点击: " .. Colors.Orange .. "打开iWR主菜单")
L["MinimapButtonShiftLeftClick"] = (Colors.Yellow .. "Shift+左键点击: " .. Colors.Orange .. "打开iWR数据库")
L["MinimapButtonRightClick"] = (Colors.Yellow .. "右键点击: " .. Colors.Orange .. "打开设置界面")
L["CharNoteCreated"] = Colors.iWR .."] 已保存。|r" -- AI translated
L["CharNoteUpdated"] = Colors.iWR .."] 已在iWR数据库中更新。|r"
L["CharNoteAppended"] = Colors.iWR .."] 新备注已追加至iWR数据库。|r"
L["CharNoteRemoved"] = Colors.iWR .."] 已从iWR数据库中移除。|r"
L["CharNoteClassMissing"] = " 缺少职业信息，选中玩家时自动补充。" -- AI translated
L["CharNoteColorUpdate"] = Msg("[%s" .. Colors.iWR .. "] 已更新职业信息。") -- AI translated
L["CharNoteFactionMissing"] = " 缺少阵营信息，选中玩家时自动补充。" -- AI translated
L["CharNoteClassFactionMissing"] = " 缺少职业和阵营信息，选中玩家时自动补充。" -- AI translated
L["CharNoteFactionUpdate"] = Msg("[%s" .. Colors.iWR .. "] 已补充阵营信息。") -- AI translated
L["CharNoteClassFactionUpdate"] = Msg("[%s" .. Colors.iWR .. "] 已更新职业和阵营信息。") -- AI translated
L["Translations"] = "语言翻译"
L["DiscordLinkMessage"] = "复制此链接加入我们的Discord服务器，获取支持与更新通知。"
L["CreatedBy"] = "创建者: " 
L["AboutMessageInfo"] = Colors.iWR .. "iWillRemember " .. Colors.Reset .. "是一款帮助你记录并与好友共享玩家备注的插件。"
L["AboutMessageEarlyDev"] = Colors.iWR .. "iWR " .. Colors.Reset .. "目前处于早期开发阶段。如遇问题、有疑问或建议，欢迎加入Discord反馈。"
L["Tab1General"] = "通用设置"
L["Tab2Sync"] = "同步设置"
L["Tab3Backup"] = "备份设置"
L["Tab4About"] = "关于插件"
L["NoBackup"] = "暂无可用备份"
L["LastBackup1"] = "最后备份时间: "
L["at"] = " 于 "
L["BackupRestoreError"] = Colors.Red .. "[iWR]: 未找到可恢复的备份文件。"
L["BackupRestore"] = Colors.iWR .. "[iWR]: 已从备份恢复数据库，备份创建时间为 "
L["RestoreConfirm"] = Colors.Red .. "确定要使用备份数据覆盖当前的iWR数据库吗？|n此操作不可撤销。|n|n备份创建时间："
L["UnknownDate"] = "未知日期"
L["UnknownTime"] = "未知时间"
L["Yes"] = "是"
L["No"] = "否"
L["KeepAsPersonal"] = "保留为私人备注" -- AI translated
L["SharedRemovalsTitle"] = "查看共享备注删除请求" -- AI translated
L["SharedRemovalsHelp"] = "同步联系人删除了这些备注。请选择如何处理你的副本。" -- AI translated
L["SharedRemovalsFrom"] = "删除者：%s" -- AI translated
L["SharedRemovalsSelectAll"] = "全选" -- AI translated
L["SharedRemovalsClearSelection"] = "取消选择" -- AI translated
L["SharedRemovalsSelection"] = "已选 %d 条，共 %d 条" -- AI translated
L["SharedRemovalsKeep"] = "保留并继续共享" -- AI translated
L["SharedRemovalsRemove"] = "删除选中的备注" -- AI translated
L["RestoreDatabase"] = "恢复数据库"
L["EnableBackup"] = "启用自动备份"
L["WhiteListTitle"] = Colors.iWR .. "白名单"
L["AddtoWhitelist"] = Colors.iWR .. "添加好友至白名单："
L["Friends"] = "好友"
L["AllFriends"] ="全部好友"
L["Whitelist"] = "白名单"
L["OnlyWhitelist"] = "仅同步白名单"
L["EnableWhitelistSharing"] = "启用白名单共享" -- AI translated
L["WhitelistSharingDescription"] = "|cFF808080登录、重载界面时以及每隔五分钟，自动与白名单中的玩家同步共享备注。|r" -- AI translated
L["WhitelistSharingHelp"] = "双方必须互相加入白名单，并使用 iWR 0.24.3 或更新版本。无需互加好友。同步会合并双方的备注。不同规则类型的服务器分别保存备注和共享联系人。检查玩家是否可用可能需要一点时间。" -- AI translated
L["WhitelistAddPlayer"] = "添加玩家" -- AI translated
L["WhitelistNameHint"] = "输入完整的角色名称，或从建议中选择。" -- AI translated
L["WhitelistAdded"] = "已添加玩家。点击“刷新状态”检查是否可用。" -- AI translated
L["WhitelistRefreshStatus"] = "刷新状态" -- AI translated
L["WhitelistSyncNow"] = "立即同步" -- AI translated
L["WhitelistEmpty"] = "当前服务器规则的白名单中没有玩家。" -- AI translated
L["WhitelistRuleset"] = "服务器规则：" -- AI translated
L["WhitelistLastSeen"] = "iWR 上次响应：" -- AI translated
L["WhitelistNotSeen"] = "尚未收到 iWR 响应。" -- AI translated
L["EnableSync"] = "启用与好友同步"
L["SyncSettings"] = Colors.iWR .. "同步设置"
L["ShowAuthor"] = "在提示框显示备注创建者"
L["ShowFullNoteInTooltips"] = "在提示框中显示完整备注" -- AI translated
L["ToolTipSettings"] = Colors.iWR .. "提示框设置"
L["EnableSoundWarning"] = "启用声音提醒"
L["EnableGroupWarning"] = "启用小队提醒"
L["WarningSettings"] = Colors.iWR .. "提醒设置"
L["ShowChatIcons"] = "在聊天框显示名声图标"
L["ShowGroupFinderNotes"] = "在队伍查找器中显示备注" -- AI translated
L["ShowWhoNotes"] = "在玩家查询结果中显示备注" -- AI translated
L["GroupFinderNoteTitle"] = "iWillRemember 备注" -- AI translated
L["GroupFinderNotedMembers"] = "iWillRemember：%d 位玩家有备注" -- AI translated
L["ShowPlatynatorIcons"] = "在 Platynator 姓名板上显示图标" -- AI translated
L["TabPlatynator"] = "Platynator"
L["PlatynatorSettings"] = Colors.iWR .. "Platynator 姓名板" -- AI translated
L["PlatynatorSettingsInfo"] = "设置 iWillRemember 关系图标在 Platynator 姓名板上的显示方式。调整会立即应用到可见的姓名板。" -- AI translated
L["PlatynatorIconOffsetX"] = "水平位置" -- AI translated
L["PlatynatorIconOffsetY"] = "垂直位置" -- AI translated
L["SimpleMenu"] = "简易菜单模式"
L["MenuModeSimple"] = "简易" -- AI translated
L["MenuModeAdvanced"] = "高级" -- AI translated
L["LevelColor"] = "颜色" -- AI translated
L["LevelAppearanceHeader"] = "图标与龙纹颜色" -- AI translated
L["ResetLevelColor"] = "重置颜色" -- AI translated
L["LevelColorHint"] = "选择此评价等级的龙纹和按钮边框颜色。" -- AI translated
L["LevelColorsDesc"] = "为每个评价等级选择图标和龙纹颜色。评价按钮也会使用相同的颜色。" -- AI translated
L["AppearanceRating"] = "评价等级" -- AI translated
L["AppearanceIcon"] = "图标" -- AI translated
L["AppearanceColor"] = "龙纹与边框" -- AI translated
L["AppearanceChooseColor"] = "选择" -- AI translated
L["AppearanceResetIconHint"] = "恢复此评价等级的默认图标。" -- AI translated
L["AppearanceResetColorHint"] = "恢复默认的龙纹和按钮边框颜色。" -- AI translated
L["MenuModeToggleHint"] = "在快捷按钮和详细评价滑块之间切换。当前输入的名称和备注会保留。" -- AI translated
L["EnhancedFrame"] = "显示增强目标框体"
L["DisplaySettings"] = Colors.iWR .. "显示设置"
L["SettingsTitle"] = Colors.iWR .." 插件选项"
L["SettingsSavedAutomatically"] = "更改会自动保存。" -- AI translated
L["SettingsGeneralSummary"] = "选择备注的显示位置和接收提醒的方式。" -- AI translated
L["SettingsSyncSummary"] = "与白名单中的玩家交换备注。" -- AI translated
L["SettingsBackupSummary"] = "备份备注或恢复之前的备份。" -- AI translated
L["SettingsCustomizeSummary"] = "自定义评价等级、图标和龙纹颜色。" -- AI translated
L["SettingsAboutSummary"] = "插件信息、支持和调试。" -- AI translated
L["SettingsCompanionSummary"] = "管理已安装的配套插件或了解详情。" -- AI translated
L["SettingsNameplateSummary"] = "选择已保存的评价在玩家姓名板上的显示方式。" -- AI translated
L["SettingsMenuAndHistory"] = "菜单和历史记录" -- AI translated
L["VersionWarning"] = Colors.iWR .. "[iWR]: " .. Colors.Yellow.. "警告" .. Colors.iWR .. "：当前版本为测试版，可能存在数据库不稳定或异常问题。如不想使用测试版，请降级至最新正式版本。"
L["DBNameNotFound1"] = Colors.iWR .. "[iWR]: 名称 [|r"
L["DBNameNotFound2"] = Colors.iWR .. "] 不存在于数据库中。"

L["HelpSync"] = Colors.Yellow .. "同步方法： " .. Colors.iWR .. "在游戏社交面板添加好友（仅支持魔兽世界好友列表，不支持战网实名好友），且双方互加好友后即可完成同步。"
L["HelpUse"] = Colors.Yellow .. "玩家： " .. Colors.White .. "选中玩家、在右键菜单中选择“创建备注”，或输入完整角色名称。也可以填写备注。" -- AI translated
L["HelpSave"] = Colors.Yellow .. "保存： " .. Colors.White .. "在高级模式中，选择一个非零评价等级后点击“保存备注”。在简易模式中，点击评价按钮即可保存。" -- AI translated
L["HelpSharing"] = Colors.Yellow .. "共享： " .. Colors.White .. "双方必须互相加入白名单。私人备注不会共享。" -- AI translated
L["HelpClear"] = Colors.Yellow .. "清除： " .. Colors.White .. "删除所填玩家的记录和备注历史。可在数据库中查看或编辑已保存的备注。" -- AI translated
L["HelpSettings"] = Colors.Yellow .. "小地图： " .. Colors.White .. "右键打开设置，按住 Shift 左键打开数据库。" -- AI translated
L["HelpDiscord"] = Colors.Yellow .."Discord帮助： " .. Colors.iWR .. "未输入玩家名称时点击问号按钮，可将链接代码复制到备注栏，以便复制加入[https://discord.gg/8nnt25aw8B]"

L["Russian"] = "俄语"

-- ╭────────────────────────────────────────────────────────────────────────────────╮
-- │                           选项面板描述                                         │
-- ╰────────────────────────────────────────────────────────────────────────────────╯
L["OptionsPanelSubtitle"] = "|cFF808080记录并与好友共享玩家备注信息。|r"
L["DescEnhancedFrame"] = "|cFF808080为已记录玩家的目标框体显示彩色边框覆盖层。|r"
L["DescShowChatIcons"] = "|cFF808080在聊天消息中已记录玩家名称旁显示名声图标。|r"
L["DescShowGroupFinderNotes"] = "|cFF808080在队伍查找器中显示已记录玩家的关系图标。将鼠标移到结果上，即可在联系或邀请前查看备注。|r" -- AI translated
L["DescShowWhoNotes"] = "|cFF808080在玩家查询结果中显示已记录玩家的关系图标。|r" -- AI translated
L["DescShowPlatynatorIcons"] = "|cFF808080加载 Platynator 后，在已记录玩家的姓名板旁显示关系图标。|r" -- AI translated
L["DescPlatynatorIconOffsetX"] = "|cFF808080相对生命值条向左或向右移动图标。|r" -- AI translated
L["DescPlatynatorIconOffsetY"] = "|cFF808080相对生命值条向下或向上移动图标。|r" -- AI translated
L["DescSimpleMenu"] = "|cFF808080使用五个带文字的快捷按钮保存或清除备注。可在“自定义设置”中更改按钮名称和图标。|r" -- AI translated
L["GoodLevels"] = "正面评价等级"
L["BadLevels"] = "负面评价等级"
L["SimpleLevelsHeader"] = Colors.iWR .. "简易菜单等级设置"
L["DescSimpleLevels"] = "|cFF808080设置简易菜单按钮的正面/负面评价等级数量，可在下方自定义各等级的图标与标签。|r"
L["RelationLevelsHeader"] = Colors.iWR .. "关系等级设置"
L["DescRelationLevels"] = "|cFF808080设置正面/负面关系等级数量，基础等级（卓越、尊敬、喜欢、不喜欢、厌恶）始终显示。|r"
L["DescEnableGroupWarning"] = "|cFF808080当小队/团队中出现含负面评价的玩家时发出提醒。|r"
L["DescEnableSoundWarning"] = "|cFF808080在小队提醒弹窗触发时播放声音提示。|r"
L["DescShowAuthor"] = "|cFF808080鼠标悬停至已记录玩家时显示该备注的创建者。|r"
L["DescShowFullNoteInTooltips"] = "|cFF808080鼠标悬停时显示完整备注。长备注会使提示框变高。|r" -- AI translated
L["MinimapSettings"] = Colors.iWR .. "小地图设置"
L["ShowMinimapButton"] = "显示小地图按钮"
L["DescShowMinimapButton"] = "|cFF808080切换iWillRemember小地图按钮的显示/隐藏状态。|r"
L["DescEnableSync"] = "|cFF808080与同样安装iWillRemember的好友共享数据库，双方必须互加好友才能同步。|r"
L["DescEnableBackup"] = "|cFF808080每小时自动创建一次数据库备份。|r"
L["DatabaseStats"] = Colors.iWR .. "数据库统计"
L["ResetSettingsHeader"] = Colors.iWR .. "重置设置"
L["ResetToDefaults"] = "恢复默认设置"
L["ResetConfirm"] = "确定要将所有设置恢复为默认值吗？|n|n玩家数据库不会受到影响。"
L["SettingsResetSuccess"] = Msg("设置已恢复默认值，输入/reload重载界面生效。")
L["ButtonLabelsSettings"] = Colors.iWR .. "按钮标签设置"
L["DescButtonLabels"] = "|cFF808080自定义各评价等级显示的文本，修改将同步应用至按钮、提示框、提醒及所有显示区域。|r"
L["ResetLabels"] = "恢复默认标签"
L["Tab5Customize"] = "自定义设置"
L["DescCustomizeInfo"] = "|cFF808080此页面的所有修改仅对本地视觉效果生效，不会同步给其他玩家或影响共享数据。|r"
L["CustomIconsSettings"] = Colors.iWR .. "自定义图标设置"
L["DescCustomIcons"] = "|cFF808080为各评价等级选择自定义图标，修改将应用至按钮、提示框和数据库显示界面。|r"
L["ChangeIcon"] = "修改"
L["ResetIcon"] = "重置"
L["SelectIcon"] = "选择图标"
L["IconPathHelpInline"] = "输入图标路径，例如：Interface\\Icons\\Spell_Fire_Fire - 可在wowhead.com查询图标名称"
L["TabINIF"] = "iNIF 设置"
L["INIFSettingsHeader"] = Colors.iWR .. "iNeedIfYouNeed 设置"
L["INIFInstalledDesc1"] = Colors.iWR .. "iNeedIfYouNeed" .. Colors.Reset .. " 已安装！可从此处进入iNIF设置界面。"
L["INIFInstalledDesc2"] = "|cFF808080注：这些设置由iNIF管理，修改将影响iNIF插件的功能。|r"
L["INIFOpenSettingsButton"] = "打开iNIF设置"
L["INIFPromoDesc"] = Colors.iWR .. "iNeedIfYouNeed" .. Colors.Reset .. " 是一款智能拾取插件。当队友需要某件物品时自动需求，否则贪婪。再也不会错过本该全体贪婪的随机装绑装备！|n|n" .. Colors.Reset .. "只需在拾取框体勾选复选框，再点击贪婪即可启用监控。"
L["INIFPromoLink"] = "可在CurseForge客户端或官网获取：curseforge.com/wow/addons/ineedifyouneed"
L["TabINIFPromo"] = "iNeedIfYouNeed"
L["TabIST"] = "iST 设置"
L["TabISTPromo"] = "iSealTwist"
L["ISTSettingsHeader"] = Colors.iWR .. "iSealTwist"
L["ISTInstalledDesc"] = Colors.iWR .. "iSealTwist" .. Colors.Reset .. " 已安装。打开其设置界面可配置攻击计时条和圣印舞窗口。"
L["ISTOpenSettingsButton"] = "打开iST设置"
L["ISTPromoHeader"] = Colors.iWR .. "iSealTwist"
L["ISTPromoDesc"] = Colors.iWR .. "iSealTwist" .. Colors.Reset .. " 是一款为TBC圣骑士打造的圣印舞计时辅助插件。可视化攻击计时条搭配延迟补偿的圣印舞窗口指示器，助你完美把控圣印切换时机。"
L["ISTPromoLink"] = "可在CurseForge客户端或官网获取：curseforge.com/wow/addons/isealtwist"
L["TabIRC"] = "iRC 设置" -- AI translated
L["TabIRCPromo"] = "iRC: Guild Connect"
L["IRCSettingsHeader"] = Colors.iWR .. "iRC: Guild Connect"
L["IRCInstalledDesc"] = Colors.iWR .. "iRC: Guild Connect" .. Colors.Reset .. " 已安装。打开设置可管理公会工具、共享规则和个人偏好。" -- AI translated
L["IRCOpenSettingsButton"] = "打开 iRC 设置" -- AI translated
L["IRCPromoDesc"] = Colors.iWR .. "iRC: Guild Connect" .. Colors.Reset .. " 集合公会统计、成员专业、共享规则和管理工具。支持普通公会和挑战公会。" -- AI translated
L["IRCPromoLink"] = "在 CurseForge 客户端中搜索 iRC: Guild Connect。" -- AI translated
L["SidebarHeaderiWR"] = Colors.iWR .. "iWillRemember|r"
L["SidebarHeaderOtherAddons"] = Colors.iWR .. "其他插件|r"
L["SetButton"] = "确认设置"
L["SyncModeLabel"] = "同步模式"
L["RemoveFromWhitelist"] = "从白名单移除"
L["NoFriendsWhitelist"] = "|cFF808080白名单中暂无好友。|r"
L["BackupSettingsHeader"] = Colors.iWR .. "备份设置"
L["INIFPromoHeader"] = Colors.iWR .. "iNeedIfYouNeed"
L["AboutHeader"] = Colors.iWR .. "关于插件"
L["DiscordHeader"] = Colors.iWR .. "Discord社区"
L["DeveloperHeader"] = Colors.iWR .. "开发者信息"
L["EnableDebugMode"] = "启用调试模式"
L["DescEnableDebugMode"] = "|cFF808080在聊天框显示详细调试信息，不建议普通用户启用。|r"
L["ResetSettingsDesc"] = "|cFF808080将所有插件设置恢复为默认值，玩家数据库和白名单不会受到影响。|r"
L["SettingsPanelStubDesc"] = "右键点击小地图按钮，或输入 |cFFFFFF00/iwr settings|r 打开选项面板。"
L["GameVersionLabel"] = Colors.iWR .. "游戏版本：|r"
L["TOCVersionLabel"] = Colors.iWR .. "TOC版本：|r"
L["BuildVersionLabel"] = Colors.iWR .. "构建版本：|r"
L["BuildDateLabel"] = Colors.iWR .. "构建日期：|r"

L["iWRLoaded"] = Msg("iWillRemember")
L["DiscordCopiedToNote"] = Msg("Discord链接已复制至备注输入框。")
L["DiscordLink"] = ("https://discord.gg/8nnt25aw8B")
L["InCombat"] = Msg("战斗中无法使用该功能。")
L["CharNoteStart"] = Msg("角色备注 [")
L["DebugError"] = Msg(Colors.Red .. "错误：" .. Colors.iWR)
L["DebugWarning"] = Msg(Colors.Yellow .. "警告：" .. Colors.iWR)
L["DebugInfo"] = Msg(Colors.White .. "信息：" .. Colors.iWR)
L["NameInputError"] = Msg("添加玩家失败：名称包含无效字符或为空。请移除空格、数字或特殊符号后重试。")
L["ClearInputError"] = Msg("清除玩家失败：名称包含无效字符或为空。请移除空格、数字或特殊符号后重试。")
L["RestrictedNoteInput"] = Msg("暂时无法读取此名称或备注。请手动输入后重试。") -- AI translated
L["GroupWarning"] = Msg((Colors.Red .. "警告：小队中存在数据库匹配的玩家。|r"))
L["NewVersionAvailable"] = Msg("CurseForge上已有新版本可用。")
L["FullDBSendSuccess"] = Msg("数据库已成功发送至：")
L["FullDBRetrieve"] = Msg("全量数据库同步预计耗时：")
L["FullDBRetrieveSuccess"] = Msg("已成功从以下玩家同步数据：")
L["WhitelistFriendsAdded"] = Msg("当前服务器白名单中缺失的好友已自动添加至好友列表。")

-- ╭────────────────────────────────────────────────────────────────────────────────╮
-- │                                  小队日志                                       │
-- ╰────────────────────────────────────────────────────────────────────────────────╯
L["NotesTab"] = "备注列表"
L["GroupLogTab"] = "小队日志"
L["GroupLogEmpty"] = "暂无已记录玩家。加入小队后，队友将自动显示在此处！"
L["GroupLogDismiss"] = "关闭"
L["GroupLogAddNote"] = "添加备注"
L["GroupLogClearAll"] = "清空日志"
L["GroupLogClearConfirm"] = Colors.iWR .. "确定要清空整个小队日志吗？"
L["GroupLogCleared"] = Msg("小队日志已清空。")
L["EnableGroupLog"] = "启用小队日志"
L["DescEnableGroupLog"] = "|cFF808080自动记录你组队的玩家，可在数据库的“小队日志”标签页中查看。|r"

-- 公会监视列表
L["GuildsTab"] = "公会管理"
L["GuildWatchlistHeader"] = "公会监视列表"
L["GuildWatchlistDesc"] = "|cFF808080添加公会名称和对应关系类型，当选中/组队该公会玩家时将自动导入至数据库。|r"
L["GuildNameLabel"] = "公会名称："
L["GuildNoteLabel"] = "默认备注："
L["GuildWatchlistAdd"] = "添加"
L["GuildWatchlistEmpty"] = "监视列表中暂无公会。"
L["GuildWatchlistAdded"] = Msg("已添加公会：%s（%s）")
L["GuildWatchlistRemoved"] = Msg("已移除公会：%s")
L["GuildWatchlistAutoImport"] = Msg("公会监视列表：自动导入玩家 %s（公会：%s）")
L["GuildWatchlistDefaultNote"] = "从公会自动导入：%s"

-- ╭────────────────────────────────────────────────────────────────────────────────╮
-- │                                  菜单滑块                                       │
-- ╰────────────────────────────────────────────────────────────────────────────────╯
L["SaveNote"] = "保存备注"
L["ClearButton"] = "清除"
L["EditButton"] = "编辑"
L["RemoveButton"] = "移除"
L["PlayerNameHeader"] = "玩家名称"
L["NoteHeader"] = "备注内容"
L["RelationLevelHeader"] = "关系等级"
L["ActionsHeader"] = "操作" -- AI translated
L["DatabaseRelationshipHeader"] = "关系" -- AI translated
L["DatabaseNoteEmpty"] = "暂无文字备注" -- AI translated
L["DatabaseSingleNote"] = "1 条备注" -- AI translated
L["PersonalCheckbox"] = "私人备注（不共享）"
L["PersonalDatabaseTitle"] = "iWillRemember 私人数据库"
L["DatabaseNotesSummary"] = "搜索和管理已保存的玩家备注。" -- AI translated
L["LatestNotesTab"] = "最新备注" -- AI translated
L["DatabaseLatestNotesSummary"] = "此数据库中最新的 10 条备注。" -- AI translated
L["DatabaseLatestNotesEmpty"] = "还没有带文字的备注。" -- AI translated
L["DatabaseGroupLogSummary"] = "按组队场次查看一起组过队的玩家。" -- AI translated
L["DatabaseGuildsSummary"] = "查看你关注的公会。" -- AI translated
L["CreateNote"] = "创建备注"
L["OpenDatabase"] = "打开数据库"
L["FilterAll"] = "全部"
L["FilterMine"] = "我的备注"
L["FilterFriends"] = "好友备注"
L["EntriesCount"] = "%d 条记录"
L["EntriesFiltered"] = "%d / %d 条记录"
L["SearchPlaceholder"] = "搜索..."
L["HelpTooltipTitle"] = "iWillRemember 使用指南"
L["RightClickWhisper"] = "右键点击发送悄悄话"
L["LeftClickNotes"] = "左键点击备注查看历史记录"

-- 详情标签
L["DetailName"] = "名称："
L["DetailType"] = "类型："
L["DetailNote"] = "备注："
L["DetailAuthor"] = "创建者："
L["DetailDate"] = "日期："
L["DetailStatus"] = "状态："
L["DetailFaction"] = "阵营："
L["DetailServer"] = "服务器："
L["DetailZone"] = "区域："
L["DetailInstanceType"] = "副本类型："
L["DetailPlayerDetails"] = "iWR：玩家详情"
L["DatabaseEntriesLabel"] = "数据库记录数："
L["BackupEntriesLabel"] = "备份记录数："
L["AITranslationNote"] = "部分文本由AI翻译生成，可能存在不完全准确的情况。"
L["MyCharsHeader"] = "我的角色" -- AI translated
L["MyCharsDescription"] = "备注数据库的“我的 / 好友”筛选会使用此列表。" -- AI translated
L["MyCharsEmpty"] = "尚未登记角色。" -- AI translated
L["MyCharsRemove"] = "移除 %s" -- AI translated
L["StatusPersonal"] = "私人"
L["StatusShared"] = "已共享"
L["NotesHistory"] = "备注历史"
L["NotesCount"] = "（共%d条备注）"
L["RemoveNoteConfirm"] = "确定要从历史记录中移除该备注吗？"

-- 按钮文本
L["ClearAllButton"] = "全部清除"

-- 弹窗文本
L["ClearDBConfirm"] = "确定要清空当前iWR数据库吗？|n此操作不可撤销。"
L["ClearDBSuccess"] = "[iWR]：数据库已清空。"
L["ShareDBConfirm"] = "要与白名单中的玩家同步备注吗？双方的备注将合并。" -- AI translated
L["ShareDBInitiated"] = "[iWR]：全量数据库同步流程已启动，此过程可能需要数分钟。"
L["RemoveConfirmCrossRealm"] = "确定要移除 |n|n[%s-%s" .. Colors.iWR .. "] |n|n 从iWR数据库中吗？"
L["RemoveConfirmSameRealm"] = "确定要移除 |n|n[%s" .. Colors.iWR .. "] |n|n 从iWR数据库中吗？"

-- ╭────────────────────────────────────────────────────────────────────────────────╮
-- │                                聊天输出配置                                     │
-- ╰────────────────────────────────────────────────────────────────────────────────╯
L["SectionChatOutput"] = "聊天输出设置"
L["ChatFrameAlwaysOn"] = "（始终启用）"
L["LanguageSettings"] = Colors.iWR .. "语言设置"
L["ForceEnglish"] = "强制使用英文"
L["DescForceEnglish"] = "|cFF808080强制插件使用英文文本，无视游戏客户端语言设置，需输入/reload重载界面生效。|r"
