local mock = dofile("tests/wowmock.lua")
mock.setupMinimap()
local NS = mock.loadAddon("ReagentBagFilterDev")
assert(NS.Settings:Get("general.minimap") == true)
mock.event("ADDON_LOADED", "ReagentBagFilterDev")
mock.event("PLAYER_LOGIN")
local button
for _, frame in ipairs(mock.frames) do
    if frame.parent == Minimap then button = frame end
end
assert(button and button.shown)
assert(button.point[4] < 0 and button.point[5] < 0)
assert(button.name == "ReagentBagFilterMinimapButton")
local hasIcon = false
for _, frame in ipairs(mock.frames) do
    if frame.texture == "Interface\\AddOns\\ReagentBagFilterDev\\Media\\MinimapIcon" then hasIcon = true end
end
assert(hasIcon)
assert(ReagentBagFilterDB.minimap.angle == 220)

local menus, opened = 0, 0
NS.Menu.Open = function() menus = menus + 1 end
NS.Options.Open = function() opened = opened + 1 end
button:RunScript("OnClick", "LeftButton")
button:RunScript("OnClick", "RightButton")
assert(menus == 1 and opened == 1)

button:RunScript("OnEnter")
assert(GameTooltip.shown and GameTooltip.lines[1] == "ReagentBagFilter")
assert(#GameTooltip.lines == 4 and GameTooltip.lines[2] == "Version 0.1.0")

button:RunScript("OnDragStart")
mock.cursorX, mock.cursorY = 100, 200
button:RunScript("OnUpdate")
assert(math.abs(ReagentBagFilterDB.minimap.angle - 90) < 0.01)
button:RunScript("OnDragStop")
assert(button.point[4] > 0)
SlashCmdList.REAGENTBAGFILTER("reset")
assert(ReagentBagFilterDB.minimap.angle == 220)
SlashCmdList.REAGENTBAGFILTER("minimap")
assert(NS.Settings:Get("general.minimap") == false and not button.shown)
SlashCmdList.REAGENTBAGFILTER("minimap")
assert(NS.Settings:Get("general.minimap") == true and button.shown)
ReagentBagFilter_OnCompartmentClick()
assert(opened == 2)

-- Si Uniframe tiene recogido el botón, se lee y se cambia su opción.
local kept = true
Uniframe = { MinimapButton = function(_, show)
    if show ~= nil then kept = show end
    return kept
end }
NS.SetMinimapShown(false)
assert(kept == false and NS.MinimapShown() == false and NS.Settings:Get("general.minimap") == true)
Uniframe = nil

-- En combate no se enseña el recuadro.
GameTooltip.shown = false
InCombatLockdown = function() return true end
button:RunScript("OnEnter")
assert(not GameTooltip.shown)
InCombatLockdown = function() return false end

-- Sin minimapa el módulo sigue activo y no falla.
local noMapMock = dofile("tests/wowmock.lua")
local noMapNS = noMapMock.loadAddon("ReagentBagFilter")
noMapMock.event("PLAYER_LOGIN")
assert(noMapNS.Modules:Status().minimap.state == "enabled")
