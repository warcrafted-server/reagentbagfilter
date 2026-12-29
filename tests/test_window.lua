local mock = dofile("tests/wowmock.lua")
mock.frameTemplatesUnavailable = true
local NS = mock.loadAddon("ReagentBagFilterDev")
mock.event("ADDON_LOADED", "ReagentBagFilterDev")
local main = NS.UI.Main
assert(main.frame == nil)
-- Las pestañas de la ventana se fijan al crearla: las de prueba se añaden antes de abrirla.
for _, key in ipairs({ "extra", "broken", "ghost" }) do main.tabs[#main.tabs + 1] = key end
NS.UI.Toggle()
assert(main.frame and main.frame.width == 864 and main.frame.height == 572)
assert(main.frame:IsShown() and main.frame.clamped)
assert(ReagentBagFilterDB.window.tab == "home")
assert(main.frame.statusText.text == "Version 0.1.0")

-- Las dos pestañas de ejemplo se construyen y la elegida se recuerda.
assert(main.modules.home.list and main.modules.home.list.selectedKey == "one")
main:SetTab("about")
assert(ReagentBagFilterDB.window.tab == "about" and main.modules.about.title.text == "ReagentBagFilterDev")
assert(main.modules.about.body.text:find("WarCrafted", 1, true))
main:Close()
main:Open()
assert(main.selected == "about")
assert(not main:SetTab("missing"))

-- Una pestaña se construye una vez y se refresca las demás.
local builds, refreshes = 0, 0
main:RegisterTab("extra", {
    Build = function(_, content) builds = builds + 1; assert(content.parent == main.content) end,
    Refresh = function() refreshes = refreshes + 1 end,
})
main:SetTab("extra")
assert(builds == 1 and refreshes == 1)
main:Refresh()
assert(builds == 1 and refreshes == 2)
main:SetTab("extra")
assert(builds == 1 and refreshes == 3)

-- Una pestaña que falla no rompe la ventana y queda registrada.
main:RegisterTab("broken", { Build = function() error("build failure") end })
main:SetTab("broken")
assert(main:IsShown())
main:Refresh()
assert(#ReagentBagFilterDB.log > 0)

-- Pestaña sin módulo: estado vacío con los textos del idioma.
main:SetTab("ghost")
assert(main.empty:IsShown())

main:SetTab("home")
main:Close()
SlashCmdList.REAGENTBAGFILTER("")
assert(main:IsShown())
local beforeHelp = #DEFAULT_CHAT_FRAME.messages
SlashCmdList.REAGENTBAGFILTER("help")
assert(#DEFAULT_CHAT_FRAME.messages == beforeHelp + 1 and DEFAULT_CHAT_FRAME.messages[#DEFAULT_CHAT_FRAME.messages]:find("/rbf opens", 1, true))
main.frame:ClearAllPoints()
main.frame:SetPoint("TOP", UIParent, "TOP", 75, -50)
ReagentBagFilterDB.window.point, ReagentBagFilterDB.window.x, ReagentBagFilterDB.window.y = "TOP", 75, -50
SlashCmdList.REAGENTBAGFILTER("reset")
assert(ReagentBagFilterDB.window.point == "CENTER" and main.frame.point[1] == "CENTER")

-- En combate no se abre; se abre al salir de él.
main:Close()
mock.event("PLAYER_REGEN_DISABLED")
assert(NS.State.inCombat)
SlashCmdList.REAGENTBAGFILTER("")
assert(not main:IsShown())
mock.event("PLAYER_REGEN_ENABLED")
assert(main:IsShown())

-- Con la plantilla nativa se usan sus elementos y no se duplican.
ReagentBagFilterDB, ReagentBagFilterCharDB, ReagentBagFilterFrame = nil, nil, nil
local nativeMock = dofile("tests/wowmock.lua")
local nativeNS = nativeMock.loadAddon("ReagentBagFilter")
nativeMock.event("ADDON_LOADED", "ReagentBagFilter")
nativeNS.UI.Toggle()
local native = nativeNS.UI.Main.frame
assert(native.titleValue == "ReagentBagFilter" and native.portraitAsset == nativeNS.UI.Theme.mediaIcon)
assert(native.title == nil and native.portrait == nil)
assert(native.closeButton == native.CloseButton and native.dragArea == native.TitleContainer)
assert(native.settingsButton:GetFrameLevel() > native.dragArea:GetFrameLevel())
for _, entry in ipairs(ReagentBagFilterDB.log) do assert(entry.lvl ~= "error", entry.msg) end
native.CloseButton:RunScript("OnClick")
assert(not nativeNS.UI.Main:IsShown())

-- Los widgets se construyen y aceptan datos, con y sin plantillas nativas.
for _, unavailable in ipairs({ false, true }) do
    nativeMock.frameTemplatesUnavailable = unavailable
    local W = nativeNS.UI.Widgets
    local parent = CreateFrame("Frame")
    local row = W.CreateListRow(parent)
    row:SetData({ title = "A", subtitle = "B", meta = "1/2", selected = true })
    row:SetData({ title = "A", dim = true, unconfirmed = true, badge = "1" })
    assert(W.CreateSectionHeader(parent):SetData("Inicio", 2) > 0)
    assert(W.CreateButton(parent, "Probar", 80, 24, function() end))
    assert(W.CreateIconButton(parent, "x", 20, "y", function() end))
    assert(W.CreateCheckButton(parent, "z", true, function() end))
    local scroll = W.CreateScroll(parent)
    assert(scroll and scroll.content)
    scroll:SetContentHeight(100)
end
