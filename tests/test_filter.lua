local mock = dofile("tests/wowmock.lua")

-- Bolsas de mentira: 0 y 1 normales, 2 de profesión y 5 de componentes.
local sizes = { [0] = 4, [1] = 2, [2] = 2, [5] = 3 }
local family = { [2] = 32 }
local bags, cursor
-- id = { clase, subclase, ¿componente?, pila }
local items = {
    [1] = { 7, 7, true, 20 },  -- mineral
    [2] = { 7, 5, true, 20 },  -- tela
    [3] = { 2, 0, false, 1 },  -- arma
    [4] = { 7, 5, false, 20 }, -- tela que la bolsa no admite
}
local function reset()
    bags = { [0] = {}, [1] = {}, [2] = {}, [5] = {} }
    cursor = nil
    ReagentBagFilterCharDB = nil
end
C_Container = {
    GetContainerNumSlots = function(bag) return sizes[bag] or 0 end,
    GetContainerNumFreeSlots = function(bag) return 0, family[bag] or 0 end,
    GetContainerItemInfo = function(bag, slot) return bags[bag][slot] end,
    PickupContainerItem = function(bag, slot)
        local there = bags[bag][slot]
        if not cursor then
            cursor, bags[bag][slot] = there, nil
            if cursor then cursor.from = { bag, slot } end
        elseif not there then
            bags[bag][slot], cursor = cursor, nil
        elseif there.itemID == cursor.itemID then
            local room = items[there.itemID][4] - there.stackCount
            local moved = math.min(room, cursor.stackCount)
            there.stackCount = there.stackCount + moved
            cursor.stackCount = cursor.stackCount - moved
            if cursor.stackCount == 0 then cursor = nil end
        end
    end,
}
function GetCursorInfo() return cursor and "item" or nil end
function ClearCursor()
    if cursor then bags[cursor.from[1]][cursor.from[2]], cursor = cursor, nil end
end
C_Item = {
    GetItemInfoInstant = function(id) local i = items[id]; return id, "", "", "", 1, i[1], i[2] end,
    GetItemInfo = function(id)
        local i = items[id]
        return "item" .. id, "link", 1, 1, 1, "", "", i[4], "", 1, 0, i[1], i[2], 0, 0, nil, i[3]
    end,
    GetItemSubClassInfo = function(_, sub) if sub == 5 then return "Cloth" elseif sub == 7 then return "Metal & Stone" end end,
    RequestLoadItemDataByID = function() end,
}
local function put(bag, slot, id, count) bags[bag][slot] = { itemID = id, stackCount = count or 1 } end
local function count(bag, id)
    local total = 0
    for _, info in pairs(bags[bag]) do if info.itemID == id then total = total + info.stackCount end end
    return total
end

reset()
local NS = mock.loadAddon("ReagentBagFilter")
mock.event("ADDON_LOADED", "ReagentBagFilter")

-- Solo se enseñan los tipos que el juego conoce, más «Otros».
local categories = NS.Filter.Categories()
assert(#categories == 3 and categories[1].id == 5 and categories[2].id == 7 and categories[3].id == 11)

-- Recién instalado no mueve nada, ni con bolsas que se actualizan.
put(0, 1, 1, 5)
put(5, 1, 3)
mock.event("BAG_UPDATE_DELAYED")
mock.flushTimers()
assert(count(0, 1) == 5 and count(5, 3) == 1)

-- Al quitar la tela: sale de la bolsa, se junta con la pila que hay fuera, y el mineral entra.
reset()
put(5, 1, 2, 15)
put(0, 1, 2, 10)
put(0, 2, 1, 7)
put(5, 2, 1, 18)
NS.Filter.SetAllowed(5, false)
mock.flushTimers()
assert(count(5, 2) == 0 and count(0, 2) == 25)
assert(bags[0][1].stackCount == 20)
assert(count(5, 1) == 25 and count(0, 1) == 0)
assert(cursor == nil)

-- Lo que la bolsa no admite ni se intenta; las excepciones mandan.
reset()
put(0, 1, 4, 3)
put(0, 2, 1, 4)
put(0, 3, 2, 2)
NS.Filter.SetAllowed(5, false)
NS.Filter.AddException("keep", 2)
NS.Filter.AddException("out", 1)
mock.flushTimers()
assert(count(0, 4) == 3 and count(0, 1) == 4 and count(5, 2) == 2)
NS.Filter.AddException("out", 2)
assert(not ReagentBagFilterCharDB.keep[2] and #NS.Filter.Exceptions("out") == 2)
mock.flushTimers()
assert(count(5, 2) == 0)

-- No usa las bolsas de profesión y, sin sitio, para sin insistir.
reset()
for slot = 1, 4 do put(0, slot, 3) end
for slot = 1, 2 do put(1, slot, 3) end
put(5, 1, 2, 5)
NS.Filter.SetAllowed(5, false)
NS.Mover:Sort()
mock.flushTimers()
assert(count(5, 2) == 5 and next(bags[2]) == nil)
assert(DEFAULT_CHAT_FRAME.messages[#DEFAULT_CHAT_FRAME.messages]:find(NS.L.SORT_FULL, 1, true))

-- En combate espera y al salir sigue.
reset()
put(0, 1, 1, 5)
InCombatLockdown = function() return true end
NS.Mover:Sort()
mock.flushTimers()
assert(count(5, 1) == 0 and NS.Mover.pending)
InCombatLockdown = function() return false end
mock.event("PLAYER_REGEN_ENABLED")
mock.flushTimers()
assert(count(5, 1) == 5)

-- Con algo en el cursor no toca nada.
reset()
put(0, 1, 1, 5)
local realCursor = GetCursorInfo
GetCursorInfo = function() return "item" end
NS.Mover:Sort()
table.remove(C_Timer.queue, 1).fn()
assert(count(0, 1) == 5)
GetCursorInfo = realCursor
mock.flushTimers()
assert(count(5, 1) == 5)

-- Desactivado no mueve.
reset()
put(0, 1, 1, 5)
NS.Filter.SetEnabled(false)
mock.flushTimers()
assert(count(0, 1) == 5)
