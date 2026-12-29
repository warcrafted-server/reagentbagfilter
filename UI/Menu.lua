local ADDON, NS = ...

-- El mismo menú en el retrato de la bolsa de componentes y en el botón del minimapa.
local Menu_ = {}
NS.Menu = Menu_

-- Un icono por tipo de material (subclase de «Objetos comerciales»), para encontrarlo de un vistazo.
local ICONS = {
    [1] = "INV_Gizmo_02", [4] = "INV_Misc_Gem_01", [5] = "INV_Fabric_Linen_01",
    [6] = "INV_Misc_LeatherScrap_03", [7] = "INV_Ore_Copper_01", [8] = "INV_Misc_Food_14",
    [9] = "INV_Misc_Flower_02", [10] = "Spell_Fire_Fire", [11] = "INV_Misc_Bag_10",
    [12] = "INV_Enchant_DustStrange",
}

local function label(category)
    local icon = ICONS[category.id]
    if not icon then return category.name end
    return "|TInterface\\Icons\\" .. icon .. ":16:16|t " .. category.name
end

local function materials(root)
    local sub = root:CreateButton(NS.L.MENU_MATERIALS)
    for _, category in ipairs(NS.Filter.Categories()) do
        sub:CreateCheckbox(label(category), function() return NS.Filter.IsAllowed(category.id) end,
            function() NS.Filter.SetAllowed(category.id, not NS.Filter.IsAllowed(category.id)) end)
    end
    sub:CreateDivider()
    sub:CreateButton(NS.L.MENU_ALL, function() NS.Filter.SetAll(true); return MenuResponse and MenuResponse.Refresh end)
    sub:CreateButton(NS.L.MENU_NONE, function() NS.Filter.SetAll(false); return MenuResponse and MenuResponse.Refresh end)
end

function Menu_.Fill(root)
    root:CreateCheckbox(NS.L.FILTER, NS.Filter.IsEnabled,
        function() NS.Filter.SetEnabled(not NS.Filter.IsEnabled()) end)
    materials(root)
    root:CreateButton(NS.L.SORT_NOW, function() NS.Mover:Sort() end)
    root:CreateButton(NS.L.EXCEPTIONS, function() NS.Options:Open("exceptions") end)
    root:CreateButton(NS.L.SETTINGS, function() NS.Options:Open() end)
end

function Menu_.Open(owner)
    if not MenuUtil or not MenuUtil.CreateContextMenu then return NS.Options:Open() end
    MenuUtil.CreateContextMenu(owner, function(_, root)
        root:CreateTitle("ReagentBagFilter")
        Menu_.Fill(root)
        root:CreateButton(NS.L.ABOUT, function() NS.Options:About() end)
    end)
end

-- El menú de la bolsa es de Blizzard: se le añade lo nuestro al final, solo en la de componentes.
if Menu and Menu.ModifyMenu then
    Menu.ModifyMenu("MENU_CONTAINER_FRAME", function(owner, root)
        local frame = owner and owner.GetParent and owner:GetParent()
        if not frame or not frame.GetBagID or frame:GetBagID() ~= NS.Mover.BagID() then return end
        root:CreateDivider()
        root:CreateTitle("ReagentBagFilter")
        Menu_.Fill(root)
    end)
end
