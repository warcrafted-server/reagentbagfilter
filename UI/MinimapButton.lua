local ADDON, NS = ...

NS.UI = NS.UI or {}

local DEFAULT_ANGLE = 220
local ICON = "Interface\\AddOns\\" .. ADDON .. "\\Media\\MinimapIcon"
local button

NS.Settings:Define({ key = "general.minimap", type = "toggle", default = true, section = "general", label = "MINIMAP", order = 2 })

-- Si Uniframe tiene recogido el botón, su opción y esta son la misma. nil: no lo tiene.
local function inUniframe(show)
    local ask = type(Uniframe) == "table" and Uniframe.MinimapButton
    if not ask then return nil end
    return ask(button, show)
end

function NS.MinimapShown()
    local kept = inUniframe()
    if kept ~= nil then return kept end
    return NS.Settings:Get("general.minimap")
end

function NS.SetMinimapShown(value)
    if inUniframe(value) == nil then NS.Settings:Set("general.minimap", value) end
end

function NS.UpdateButton() return button end

local inCombat = NS.InCombat

local function settings()
    ReagentBagFilterDB = type(ReagentBagFilterDB) == "table" and ReagentBagFilterDB or {}
    ReagentBagFilterDB.minimap = type(ReagentBagFilterDB.minimap) == "table" and ReagentBagFilterDB.minimap or {}
    local angle = tonumber(ReagentBagFilterDB.minimap.angle) or DEFAULT_ANGLE
    ReagentBagFilterDB.minimap.angle = angle % 360
    return ReagentBagFilterDB.minimap
end

local function position()
    -- El botón es propio y no protegido: se coloca también en combate para que no quede suelto tras recargar.
    if not button or not Minimap then
        return
    end
    local width = type(Minimap.GetWidth) == "function" and Minimap:GetWidth() or 150
    local angle = math.rad(settings().angle)
    local radius = width / 2 + 5
    button:ClearAllPoints()
    button:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * radius, math.sin(angle) * radius)
end

local function click(owner, mouseButton)
    if mouseButton == "RightButton" then
        NS.Options:Open()
    else
        NS.Menu.Open(owner)
    end
end

local function tooltip(owner)
    if not GameTooltip or inCombat() then
        return
    end
    GameTooltip:SetOwner(owner, "ANCHOR_LEFT")
    GameTooltip:AddLine("ReagentBagFilter", 1, 0.82, 0, true)
    GameTooltip:AddLine(string.format(NS.L.STATUS_VERSION, NS.version or "?"), 0.8, 0.8, 0.8, true)
    GameTooltip:AddLine(NS.L.MINIMAP_LEFT, 0.6, 0.8, 1, true)
    GameTooltip:AddLine(NS.L.MINIMAP_RIGHT, 0.6, 0.8, 1, true)
    GameTooltip:Show()
end

local function drag(self)
    if inCombat() or not self.dragging or not Minimap or not NS.Compat:has("GetCursorPosition") then
        return
    end
    local ok, x, y = NS.Compat:call(GetCursorPosition)
    if not ok then
        return
    end
    local scale = type(Minimap.GetEffectiveScale) == "function" and Minimap:GetEffectiveScale() or 1
    local cx, cy = Minimap:GetCenter()
    if not cx or not cy then
        return
    end
    local angle = math.deg(math.atan2(y / scale - cy, x / scale - cx))
    settings().angle = angle % 360
    position()
end

local function createButton()
    if button then
        button:Show()
        position()
        return
    end
    if not Minimap or type(CreateFrame) ~= "function" then
        return
    end
    button = CreateFrame("Button", "ReagentBagFilterMinimapButton", Minimap)
    button:SetSize(31, 31)
    button:SetFrameStrata("MEDIUM")
    button:SetFrameLevel(8)
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:RegisterForDrag("LeftButton")
    local background = button:CreateTexture(nil, "BACKGROUND")
    background:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    background:SetSize(20, 20)
    background:SetPoint("CENTER", button, "CENTER", 0, 0)
    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetTexture(ICON)
    icon:SetSize(20, 20)
    icon:SetPoint("CENTER", button, "CENTER", 0, 0)
    local border = button:CreateTexture(nil, "OVERLAY")
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    border:SetSize(53, 53)
    border:SetPoint("TOPLEFT", button, "TOPLEFT", 0, 0)
    local highlight = button:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    highlight:SetBlendMode("ADD")
    highlight:SetSize(31, 31)
    highlight:SetPoint("TOPLEFT", button, "TOPLEFT", 0, 0)
    button:SetScript("OnEnter", NS.Log:Wrap("Minimap:Tooltip", tooltip))
    button:SetScript("OnLeave", function()
        if GameTooltip and not inCombat() then
            GameTooltip:Hide()
        end
    end)
    button:SetScript("OnClick", NS.Log:Wrap("Minimap:Click", function(self, mouseButton)
        click(self, mouseButton)
    end))
    button:SetScript("OnDragStart", function(self)
        if not inCombat() then
            self.dragging = true
            self:SetScript("OnUpdate", NS.Log:Wrap("Minimap:Drag", drag))
        end
    end)
    button:SetScript("OnDragStop", function(self)
        self.dragging = false
        self:SetScript("OnUpdate", nil)
        position()
    end)
    position()
    button:Show()
end

local function reset()
    if inCombat() then
        return
    end
    settings().angle = DEFAULT_ANGLE
    position()
end

NS.Modules:Register("minimap", {
    requires = { "CreateFrame" },
    setting = "general.minimap",
    OnEnable = createButton,
    OnDisable = function()
        if button then
            button:Hide()
        end
    end,
})

NS.MinimapButton = { Reset = reset }
