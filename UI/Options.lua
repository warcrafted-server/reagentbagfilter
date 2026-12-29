local ADDON, NS = ...

-- Todo se ajusta en las opciones del juego, salvo las excepciones: necesitan las bolsas
-- abiertas y las opciones no lo permiten, así que tienen ventana propia.
local Options = {}
NS.Options = Options
NS.UI = NS.UI or {}

NS.Coming = {
    es = { "Filtro en cada bolsa", "Perfiles de un clic", "Límite por material", "Filtro del banco" },
    en = { "A filter per bag", "One-click profiles", "Limit per material", "Bank filter" },
}

local ROW = 26
local categories = {}

local function disableAutoSort() return Enum and Enum.BagSlotFlags and Enum.BagSlotFlags.DisableAutoSort end

function Options:About() NS.OpenWeb("ReagentBagFilter", "reagentbagfilter") end

local window, exceptions

function Options:OpenExceptions()
    if not window then exceptions() end
    if SettingsPanel and SettingsPanel:IsShown() and not NS.InCombat() then HideUIPanel(SettingsPanel) end
    window:Show()
end

function Options:Open(page)
    if page == "exceptions" then return Options:OpenExceptions() end
    local category = categories[page or "main"]
    if not category then return end
    -- El juego prohíbe abrir sus opciones en combate.
    if NS.InCombat() then NS.Say(NS.L.OPTIONS_COMBAT); return end
    Settings.OpenToCategory(category:GetID())
end

local function checkbox(category, key, label, tip, default, get, set)
    local setting = Settings.RegisterProxySetting(category, "ReagentBagFilter_" .. key, "boolean", label, default, get, set)
    Settings.CreateCheckbox(category, setting, tip)
end

local function button(layout, label, text, click, tip)
    layout:AddInitializer(CreateSettingsButtonInitializer(label, text, click, tip, true))
end

local function general(category, layout)
    local L = NS.L
    button(layout, L.ABOUT, L.ABOUT_BUTTON, function() Options:About() end, L.ABOUT_TIP)
    checkbox(category, "enabled", L.FILTER, L.FILTER_TIP, true, NS.Filter.IsEnabled, NS.Filter.SetEnabled)
    checkbox(category, "pull", L.PULL, L.PULL_TIP, true, NS.Filter.Pulls, NS.Filter.SetPulls)
    local flag = disableAutoSort()
    if flag and C_Container.GetBagSlotFlag and C_Container.SetBagSlotFlag then
        checkbox(category, "keepSort", L.KEEP_SORT, L.KEEP_SORT_TIP, false,
            function() return C_Container.GetBagSlotFlag(NS.Mover.BagID(), flag) == true end,
            function(value) C_Container.SetBagSlotFlag(NS.Mover.BagID(), flag, value) end)
    end
    button(layout, L.EXCEPTIONS, L.EXCEPTIONS_BUTTON, function() Options:OpenExceptions() end, L.EXCEPTIONS_TIP)
    button(layout, L.SORT_NOW, L.SORT_BUTTON, function() NS.Mover:Sort() end, L.SORT_TIP)
    checkbox(category, "minimap", L.MINIMAP, L.MINIMAP_TIP, true,
        function() return NS.MinimapShown() end, function(value) NS.SetMinimapShown(value) end)
    local label, tip = NS.Updates.Option()
    checkbox(category, "updates", label, tip, true, NS.Updates.IsEnabled, NS.Updates.SetEnabled)
end

local function materials(category)
    for _, entry in ipairs(NS.Filter.Categories()) do
        checkbox(category, "material" .. entry.id, entry.name, NS.L.MATERIAL_TIP, true,
            function() return NS.Filter.IsAllowed(entry.id) end,
            function(value) NS.Filter.SetAllowed(entry.id, value) end)
    end
end

local function itemInfo(itemID)
    local get = C_Item and C_Item.GetItemInfo or GetItemInfo
    local name, _, quality = get(itemID)
    if not name and C_Item and C_Item.RequestLoadItemDataByID then C_Item.RequestLoadItemDataByID(itemID) end
    local icon = C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(itemID)
    return name or ("#" .. itemID), icon or 134400, ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality or 1]
end

local function itemTooltip(owner, itemID)
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:SetItemByID(itemID)
    GameTooltip:AddLine("Addon: ReagentBagFilter", 0.6, 0.6, 0.6)
    GameTooltip:Show()
end

-- Soltar sobre cualquier parte de la columna añade el objeto; sin nada en el ratón, solo la marca.
local function accepts(frame, drop)
    frame:EnableMouse(true)
    frame:SetScript("OnMouseUp", drop)
    frame:SetScript("OnReceiveDrag", drop)
end

local function buildRow(row, data, panel)
    row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    row.stripe = row:CreateTexture(nil, "BACKGROUND")
    row.stripe:SetAllPoints()
    row.stripe:SetColorTexture(1, 1, 1, 0.05)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(20, 20)
    row.icon:SetPoint("LEFT", 3, 0)
    row.border = row:CreateTexture(nil, "OVERLAY")
    row.border:SetAllPoints(row.icon)
    row.border:SetTexture("Interface\\Common\\WhiteIconFrame")
    row.text = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    row.text:SetPoint("LEFT", row.icon, "RIGHT", 8, 0)
    row.text:SetPoint("RIGHT", -24, 0)
    row.text:SetJustifyH("LEFT")
    row.text:SetWordWrap(false)
    row.remove = CreateFrame("Button", nil, row, "UIPanelCloseButtonNoScripts")
    row.remove:SetSize(20, 20)
    row.remove:SetPoint("RIGHT", -1, 0)
    row.remove:SetScript("OnClick", function()
        NS.Filter.RemoveException(data.list, row.itemID)
        panel:Refresh()
    end)
    row:SetScript("OnClick", data.drop)
    row:SetScript("OnReceiveDrag", data.drop)
    row:SetScript("OnEnter", function(self) itemTooltip(self, self.itemID) end)
    row:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

-- Una columna: el hueco donde soltar el objeto y la lista debajo.
local function column(panel, list, x, title)
    local data = { list = list }
    local inset = CreateFrame("Frame", nil, panel, "InsetFrameTemplate")
    inset:SetPoint("TOPLEFT", x, -68)
    inset:SetPoint("BOTTOM", 0, 8)
    inset:SetWidth(304)

    data.glow = inset:CreateTexture(nil, "BORDER")
    data.glow:SetPoint("TOPLEFT", 3, -3)
    data.glow:SetPoint("BOTTOMRIGHT", -3, 3)
    data.glow:SetColorTexture(1, 0.82, 0, 0.08)

    data.drop = function()
        local kind, itemID = GetCursorInfo()
        if kind == "item" then
            ClearCursor()
            NS.Filter.AddException(list, itemID)
        end
        panel.selected = list
        panel:Refresh()
    end
    accepts(inset, data.drop)

    local slot = CreateFrame("Button", nil, inset)
    slot:SetSize(38, 38)
    slot:SetPoint("TOPLEFT", 10, -10)
    local empty = slot:CreateTexture(nil, "BACKGROUND")
    empty:SetAllPoints()
    empty:SetAtlas("bags-item-slot64")
    slot:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    slot:SetScript("OnClick", data.drop)
    slot:SetScript("OnReceiveDrag", data.drop)
    slot:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(title, 1, 0.82, 0)
        GameTooltip:AddLine(NS.L.SLOT_TIP, 1, 1, 1, true)
        GameTooltip:AddLine("Addon: ReagentBagFilter", 0.6, 0.6, 0.6)
        GameTooltip:Show()
    end)
    slot:SetScript("OnLeave", function() GameTooltip:Hide() end)

    data.head = inset:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    data.head:SetPoint("LEFT", slot, "RIGHT", 10, 0)
    data.head:SetPoint("RIGHT", -10, 0)
    data.head:SetJustifyH("LEFT")
    data.head:SetText(title)

    local scrollBox = CreateFrame("Frame", nil, inset, "WowScrollBoxList")
    scrollBox:SetPoint("TOPLEFT", 6, -56)
    scrollBox:SetPoint("BOTTOMRIGHT", -22, 6)
    accepts(scrollBox, data.drop)
    local scrollBar = CreateFrame("EventFrame", nil, inset, "MinimalScrollBar")
    scrollBar:SetPoint("TOPLEFT", scrollBox, "TOPRIGHT", 6, -2)
    scrollBar:SetPoint("BOTTOMLEFT", scrollBox, "BOTTOMRIGHT", 6, 2)
    scrollBar:SetHideIfUnscrollable(true)

    data.empty = scrollBox:CreateFontString(nil, "ARTWORK", "GameFontDisable")
    data.empty:SetPoint("CENTER")
    data.empty:SetWidth(230)
    data.empty:SetText(NS.L.DROP_HERE)

    local view = CreateScrollBoxListLinearView()
    view:SetElementExtent(ROW)
    view:SetElementInitializer("Button", function(row, entry)
        if not row.text then buildRow(row, data, panel) end
        local name, icon, color = itemInfo(entry.itemID)
        row.itemID = entry.itemID
        row.stripe:SetShown(entry.index % 2 == 0)
        row.icon:SetTexture(icon)
        row.text:SetText(name)
        local r, g, b = 1, 1, 1
        if color then r, g, b = color.r, color.g, color.b end
        row.text:SetTextColor(r, g, b)
        row.border:SetVertexColor(r, g, b)
    end)
    ScrollUtil.InitScrollBoxListWithScrollBar(scrollBox, scrollBar, view)

    function data:Refresh(selected)
        local provider = CreateDataProvider()
        local ids = NS.Filter.Exceptions(self.list)
        for index, itemID in ipairs(ids) do provider:Insert({ index = index, itemID = itemID }) end
        scrollBox:SetDataProvider(provider, ScrollBoxConstants.RetainScrollPosition)
        self.empty:SetShown(#ids == 0)
        self.glow:SetShown(selected == self.list)
    end
    return data
end

function exceptions()
    local panel = CreateFrame("Frame", "ReagentBagFilterExceptions", UIParent, "ButtonFrameTemplate")
    panel:Hide()
    panel:SetSize(630, 420)
    panel:SetPoint("CENTER", -160, 20)
    panel:SetFrameStrata("HIGH")
    panel:SetToplevel(true)
    panel:SetClampedToScreen(true)
    panel:SetMovable(true)
    panel:EnableMouse(true)
    panel:RegisterForDrag("LeftButton")
    panel:SetScript("OnDragStart", panel.StartMoving)
    panel:SetScript("OnDragStop", panel.StopMovingOrSizing)
    ButtonFrameTemplate_HideButtonBar(panel)
    panel.Inset:Hide()
    panel:SetPortraitToAsset("Interface\\AddOns\\" .. ADDON .. "\\Media\\Icon")
    panel:SetTitle("ReagentBagFilter · " .. NS.L.EXCEPTIONS)
    tinsert(UISpecialFrames, "ReagentBagFilterExceptions")
    panel.selected = "keep"
    local help = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    help:SetPoint("TOPLEFT", 68, -32)
    help:SetPoint("RIGHT", -16, 0)
    help:SetJustifyH("LEFT")
    help:SetText(NS.L.EXCEPTIONS_HELP)

    local columns = { column(panel, "keep", 8, NS.L.KEEP_LIST), column(panel, "out", 318, NS.L.OUT_LIST) }
    function panel:Refresh()
        for _, data in ipairs(columns) do data:Refresh(self.selected) end
    end
    panel:SetScript("OnShow", function(self) self:Refresh() end)
    panel:SetScript("OnEvent", function(self) if self:IsVisible() then self:Refresh() end end)
    panel:RegisterEvent("GET_ITEM_INFO_RECEIVED")

    -- Mayús+clic en un objeto de tus bolsas lo añade a la columna marcada.
    if hooksecurefunc and HandleModifiedItemClick then
        hooksecurefunc("HandleModifiedItemClick", function(link)
            local writing = ChatFrameUtil and ChatFrameUtil.GetActiveWindow and ChatFrameUtil.GetActiveWindow()
            if not panel:IsVisible() or not IsShiftKeyDown() or writing then return end
            local itemID = tonumber(tostring(link):match("item:(%d+)"))
            if itemID then
                NS.Filter.AddException(panel.selected, itemID)
                panel:Refresh()
                -- El mismo clic abre después la ventana de dividir la pila.
                if StackSplitFrame then C_Timer.After(0, function() StackSplitFrame:Hide() end) end
            end
        end)
    end
    window = panel
end

local function build()
    if not (Settings and Settings.RegisterVerticalLayoutCategory) then return end
    local category, layout = Settings.RegisterVerticalLayoutCategory("ReagentBagFilter")
    categories.main = category
    general(category, layout)
    local sub = Settings.RegisterVerticalLayoutSubcategory(category, NS.L.MATERIALS)
    categories.materials = sub
    materials(sub)
    Settings.RegisterAddOnCategory(category)
end

NS.UI.Toggle = function() Options:Open() end
NS.UI.OpenSettings = NS.UI.Toggle

NS.Events:On("PLAYER_LOGIN", function() build() end)
