local ADDON, NS = ...

-- Mueve los objetos de uno en uno: cada paso mira las bolsas de nuevo, así nunca actúa con datos viejos.
local Mover = { tried = {}, moves = 0 }
NS.Mover = Mover

local DELAY, RETRY, LIMIT, ATTEMPTS = 0.25, 1, 200, 2

local function bagID() return Enum and Enum.BagIndex and Enum.BagIndex.ReagentBag or 5 end
Mover.BagID = bagID

local function slots(bag) return C_Container.GetContainerNumSlots(bag) or 0 end

-- Las bolsas de profesión solo admiten lo suyo: ni se llenan ni se vacían.
local function generic(bag)
    if bag == 0 then return true end
    local _, family = C_Container.GetContainerNumFreeSlots(bag)
    return not family or family == 0
end

-- true si la bolsa de componentes lo admite; nil si el juego aún no tiene los datos del objeto.
local function eligible(itemID)
    local get = C_Item and C_Item.GetItemInfo or GetItemInfo
    local info = { get(itemID) }
    if not info[1] then
        if C_Item and C_Item.RequestLoadItemDataByID then C_Item.RequestLoadItemDataByID(itemID) end
        Mover.waiting = true
        return nil
    end
    return info[17] == true
end

local function maxStack(itemID)
    local get = C_Item and C_Item.GetItemInfo or GetItemInfo
    local _, _, _, _, _, _, _, stack = get(itemID)
    return stack or 1
end

local function item(bag, slot) return C_Container.GetContainerItemInfo(bag, slot) end

-- Primero una pila a medias del mismo objeto; si no, una ranura vacía.
local function destination(bags, itemID, key)
    local stack, empty = maxStack(itemID), nil
    for _, bag in ipairs(bags) do
        for slot = 1, slots(bag) do
            local info = item(bag, slot)
            local free = not info
            local partial = info and info.itemID == itemID and (info.stackCount or 1) < stack
            if (free or partial) and (Mover.tried[key .. ">" .. bag .. ":" .. slot] or 0) < ATTEMPTS then
                if partial then return bag, slot, info.isLocked end
                empty = empty or { bag, slot }
            end
        end
    end
    if empty then return empty[1], empty[2], false end
end

local function genericBags()
    local list = {}
    for bag = 0, 4 do
        if slots(bag) > 0 and generic(bag) then list[#list + 1] = bag end
    end
    return list
end

-- Devuelve el siguiente movimiento, o nil y si alguno se ha quedado sin sitio.
function Mover:Plan()
    local reagent, bags, full, busy = bagID(), genericBags(), false, false
    local function consider(bag, slot, info, targets)
        local key = bag .. ":" .. slot .. ":" .. info.itemID
        if info.isLocked then busy = true; return end
        local toBag, toSlot, locked = destination(targets, info.itemID, key)
        if not toBag then full = true; return end
        if locked then busy = true; return end
        return { bag, slot, toBag, toSlot, key .. ">" .. toBag .. ":" .. toSlot }
    end
    for slot = 1, slots(reagent) do
        local info = item(reagent, slot)
        if info and not NS.Filter.Wants(info.itemID) then
            local move = consider(reagent, slot, info, bags)
            if move then return move end
        end
    end
    if NS.Filter.Pulls() then
        for _, bag in ipairs(bags) do
            for slot = 1, slots(bag) do
                local info = item(bag, slot)
                if info and NS.Filter.Wants(info.itemID) and eligible(info.itemID) then
                    local move = consider(bag, slot, info, { reagent })
                    if move then return move end
                end
            end
        end
    end
    return nil, full, busy
end

local function cursorBusy() return GetCursorInfo and GetCursorInfo() ~= nil end

local function schedule(delay)
    if Mover.timer then Mover.timer:Cancel() end
    Mover.timer = C_Timer.NewTimer(delay, function()
        Mover.timer = nil
        Mover:Step()
    end)
end

-- Lo que se dice al jugador cuando es él quien pide ordenar.
local function finish(status)
    Mover.status = status
    if Mover.manual then
        Mover.manual = false
        if status == "done" then
            NS.Say(Mover.moves > 0 and string.format(NS.L.SORT_DONE, Mover.moves) or NS.L.SORT_NOTHING)
        else
            NS.Say(NS.L["SORT_" .. string.upper(status)])
        end
    end
    Mover.tried, Mover.moves = {}, 0
end

function Mover:Request()
    if not NS.Filter.DB().active then return end
    schedule(DELAY)
end

-- «Ordenar ahora»: el jugador pide que el filtro actúe.
function Mover:Sort()
    NS.Filter.DB().active = true
    self.manual, self.pending = true, false
    self.tried, self.moves = {}, 0
    schedule(0)
end

function Mover:Step()
    if not NS.Filter.DB().active then return end
    if not NS.Filter.IsEnabled() then return finish("off") end
    if NS.InCombat() then
        -- Se retoma solo al salir del combate.
        if self.manual and not self.pending then NS.Say(NS.L.SORT_COMBAT) end
        self.pending = true
        return
    end
    self.pending = false
    if slots(bagID()) == 0 then return finish("nobag") end
    if cursorBusy() then return schedule(RETRY) end
    self.waiting = false
    local move, full, busy = self:Plan()
    if not move then
        if busy then return schedule(RETRY) end
        return finish(full and "full" or "done")
    end
    if self.moves >= LIMIT then return finish("full") end
    local key = move[5]
    self.tried[key] = (self.tried[key] or 0) + 1
    self.moves = self.moves + 1
    C_Container.PickupContainerItem(move[1], move[2])
    C_Container.PickupContainerItem(move[3], move[4])
    -- Lo que no quepa en la pila vuelve a su sitio.
    if cursorBusy() then ClearCursor() end
    schedule(DELAY)
end

NS.Events:On("BAG_UPDATE_DELAYED", function() Mover:Request() end)
NS.Events:On("PLAYER_ENTERING_WORLD", function() Mover:Request() end)
NS.Events:On("PLAYER_REGEN_ENABLED", function()
    if Mover.pending then schedule(DELAY) end
end)
NS.Events:On("GET_ITEM_INFO_RECEIVED", function()
    if Mover.waiting then Mover:Request() end
end)
