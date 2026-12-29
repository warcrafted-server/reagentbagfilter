local ADDON, NS = ...
ReagentBagFilter = NS
NS.Slashes = { "/rbf", "/reagentbagfilter" }
NS.ResetHooks = {}

local function say(message)
    if type(DEFAULT_CHAT_FRAME) == "table" and type(DEFAULT_CHAT_FRAME.AddMessage) == "function" then
        DEFAULT_CHAT_FRAME:AddMessage("|cff80d0ff" .. ADDON .. ":|r " .. tostring(message))
    elseif type(print) == "function" then print(ADDON .. ": " .. tostring(message)) end
end
NS.Say = say
local L = NS.L
local function help() say(L.HELP) end

-- Devuelve ventana, botón del minimapa y lo que el addon registre en NS.ResetHooks a su sitio.
function NS.ResetAll()
    if NS.MinimapButton then NS.MinimapButton:Reset() end
    for _, hook in ipairs(NS.ResetHooks) do pcall(hook) end
end

local function command(input)
    local words = {}
    for word in tostring(input or ""):gmatch("%S+") do words[#words + 1] = string.lower(word) end
    local action = words[1]
    if action == "sort" then NS.Mover:Sort()
    elseif action == "toggle" then
        NS.Filter.SetEnabled(not NS.Filter.IsEnabled())
        say(NS.Filter.IsEnabled() and L.FILTER_ON or L.FILTER_OFF)
    elseif action == "version" then
        local build = "unknown"
        if type(GetBuildInfo) == "function" then local _, currentBuild = GetBuildInfo(); build = currentBuild or build end
        say(string.format(L.VERSION, NS.version or "unknown", build))
    elseif action == "log" then
        local mode = words[2]
        if mode == "on" then NS.Settings:Set("general.debug", true); say(L.LOG_ON)
        elseif mode == "off" then NS.Settings:Set("general.debug", false); say(L.LOG_OFF)
        elseif mode == "status" then say(string.format(L.LOG_STATUS, NS.Settings:Get("general.debug") and L.LOG_ENABLED or L.LOG_DISABLED))
        elseif mode == "clear" then ReagentBagFilterDB.log = {}; NS.Log.pending = {}; say(L.LOG_CLEAR)
        else help() end
    elseif action == "diag" then NS.Diag:Run(); say(L.DIAG_SAVED)
    elseif action == "minimap" then
        NS.SetMinimapShown(not NS.MinimapShown())
        local visible = NS.MinimapShown()
        say(visible and L.MINIMAP_ON or L.MINIMAP_OFF)
    elseif action == "reset" then
        NS.ResetAll()
        say(L.MINIMAP_RESET)
    elseif action == "help" then help()
    elseif action == nil then
        if type(NS.UI.Toggle) == "function" then NS.UI.Toggle() else help() end
    else help() end
end
SLASH_REAGENTBAGFILTER1, SLASH_REAGENTBAGFILTER2 = NS.Slashes[1], NS.Slashes[2]
SlashCmdList = SlashCmdList or {}
SlashCmdList.REAGENTBAGFILTER = NS.Log:Wrap("Commands", command)

ReagentBagFilter_OnCompartmentClick = function()
    if type(NS.UI) == "table" and type(NS.UI.Toggle) == "function" then
        NS.UI.Toggle()
    else
        help()
    end
end

local function metadata(key)
    local value
    if C_AddOns and C_AddOns.GetAddOnMetadata then value = C_AddOns.GetAddOnMetadata(ADDON, key) end
    if (not value or value == "") and type(GetAddOnMetadata) == "function" then value = GetAddOnMetadata(ADDON, key) end
    return value
end

local function initialize(_, loadedName)
    if loadedName ~= ADDON then return end
    ReagentBagFilterDB = ReagentBagFilterDB or {}
    ReagentBagFilterDB.log = ReagentBagFilterDB.log or {}
    ReagentBagFilterDB.settings = ReagentBagFilterDB.settings or {}
    ReagentBagFilterCharDB = ReagentBagFilterCharDB or {}
    NS.Log:Flush()
    NS.SetLocale()
    NS.version = metadata("Version") or "unknown"
    NS.author = metadata("Author") or "unknown"
    local build = "unknown"
    if type(GetBuildInfo) == "function" then local _, current = GetBuildInfo(); build = current or build end
    NS.Log:Info("Core", "Versión", NS.version, "compilación", build)
end
NS.Events:On("ADDON_LOADED", initialize)
NS.Events:On("ADDON_ACTION_BLOCKED", function(_, addon, fn)
    -- La pila dice qué llamada del addon se bloqueó: el cliente a veces solo da «UNKNOWN()».
    if addon == ADDON then
        NS.Log:Error("Blocked", "Acción bloqueada", fn, "\n" .. tostring(type(debugstack) == "function" and debugstack() or ""))
    end
end)
NS.Events:On("ADDON_ACTION_FORBIDDEN", function(_, addon, fn)
    if addon == ADDON then NS.Log:Error("Blocked", "Acción prohibida", fn) end
end)
