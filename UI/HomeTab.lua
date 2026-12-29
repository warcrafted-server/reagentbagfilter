local ADDON, NS = ...

-- Pestaña de ejemplo con lista y detalle. Sustituye las filas por las de tu addon.
local HomeTab = {}

local function model()
    local L = NS.L
    return {
        sections = {
            { title = L.HOME_SECTION, rows = {
                { key = "one", title = L.HOME_ROW1_TITLE, subtitle = L.HOME_ROW1_SUB, icon = "Interface\\Icons\\INV_Misc_Map_01",
                  detail = { title = L.HOME_ROW1_TITLE, subtitle = L.HOME_ROW1_SUB,
                      blocks = { { label = L.HOME_LABEL, text = L.HOME_ROW1_TEXT } },
                      buttons = { { text = L.HOME_BUTTON, primary = true, onClick = function() NS.Say(L.HOME_CLICKED) end } } } },
                { key = "two", title = L.HOME_ROW2_TITLE, subtitle = L.HOME_ROW2_SUB, icon = "Interface\\Icons\\INV_Misc_Note_01",
                  detail = { title = L.HOME_ROW2_TITLE, subtitle = L.HOME_ROW2_SUB,
                      blocks = { { label = L.HOME_LABEL, text = L.HOME_ROW2_TEXT } } } },
            } },
        },
        empty = { title = L.EMPTY_HOME_TITLE, body = L.EMPTY_HOME_BODY, hint = L.EMPTY_HINT },
    }
end

function HomeTab:Build(parent)
    self.list = NS.UI.ListDetail.New(parent)
    self:Refresh()
end

function HomeTab:Refresh()
    if NS.InCombat() or not self.list then return end
    self.list:SetModel(model())
end

NS.UI.Main:RegisterTab("home", HomeTab)
