-- Run from the addon directory with Lua 5.4.
local function Read(path)
    local file = assert(io.open(path, "rb"))
    local contents = assert(file:read("*a"))
    file:close()
    return contents
end

local toc = Read("iWillRemember.toc")
assert(toc:match("## LoadSavedVariablesFirst:%s*1"), "language preference must load before locale scripts")
local localeXML = assert(toc:match("[\r\n](Localization\\locale%.xml)"), "TOC must load the locale XML")
local localeScripts, registered = {}, {}
for name in Read((localeXML:gsub("\\", "/"))):gmatch('<Script file="([^"]+)"/>') do
    local path = "Localization/" .. name
    local source = Read(path)
    assert(utf8.len(source), path .. " is not valid UTF-8")
    local assigned = {}
    for key in source:gmatch('[\r\n]L%["([^"]+)"%]') do
        assert(not assigned[key], path .. " defines " .. key .. " twice")
        assigned[key] = true
    end
    localeScripts[#localeScripts + 1] = path
    registered[name] = assigned
end
assert(registered["enUS.lua"] and registered["ruRU.lua"] and registered["zhCN.lua"],
    "the locale manifest must load all three locale files")

local function LoadLocale(code, settings)
    local env = setmetatable({
        GetLocale = function() return code end,
        geterrorhandler = function() return error end,
        iWRSettings = settings,
        strmatch = string.match,
    }, { __index = _G })
    env._G = env
    assert(loadfile("libs/LibStub/LibStub.lua", "t", env))()
    assert(loadfile("libs/AceLocale-3.0/AceLocale-3.0.lua", "t", env))()
    for _, path in ipairs(localeScripts) do
        assert(loadfile(path, "t", env))("iWillRemember", {})
    end
    return env.LibStub("AceLocale-3.0"):GetLocale("iWR")
end

local function FormatArgs(text)
    local args, signature = {}, {}
    for spec in text:gmatch("%%[-+ #0]*%d*%.?%d*([a-zA-Z%%])") do
        if spec ~= "%" then
            signature[#signature + 1] = spec
            args[#args + 1] = spec == "s" and "Sample Player" or 3
        end
    end
    return table.concat(signature), args
end

local english = LoadLocale("enUS")
local fallback = LoadLocale("frFR")
local labels = {
    ruRU = { "Введите заметку...", "Обновить статус" },
    zhCN = { "输入备注...", "刷新状态" },
}
for code, expected in pairs(labels) do
    local localized = LoadLocale(code, { ForceEnglish = false })
    local forced = LoadLocale(code, { ForceEnglish = true })
    assert(localized.DefaultNoteInput == expected[1] and localized.WhitelistRefreshStatus == expected[2],
        code .. " must load the correct note-editor and sync labels")
    for key in pairs(registered[code .. ".lua"]) do
        assert(rawget(english, key) ~= nil, code .. " defines obsolete key " .. key)
    end
    for key, default in pairs(english) do
        local sourceSignature, args = FormatArgs(default)
        local value = localized[key]
        assert(type(value) == "string" and value ~= "", code .. " missing " .. key)
        assert(FormatArgs(value) == sourceSignature, code .. " format mismatch for " .. key)
        if #args > 0 then
            assert(pcall(string.format, value, table.unpack(args)), code .. " cannot format " .. key)
        end
        assert(forced[key] == default and fallback[key] == default, code .. " English fallback mismatch for " .. key)
    end
    for _, key in ipairs({ "CharNoteColorUpdate", "CharNoteFactionUpdate", "CharNoteClassFactionUpdate" }) do
        assert(localized[key]:format("Sample Player"):find("Sample Player", 1, true),
            code .. " update message must display the player's name")
    end
end
print("PASS: Russian and Simplified Chinese load through the manifest, format messages, and respect Force English.")
