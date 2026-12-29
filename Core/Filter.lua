local ADDON, NS = ...

-- Qué materiales se quedan en la bolsa de componentes. Los ajustes son de cada personaje.
local Filter = {}
NS.Filter = Filter

local TRADEGOODS = 7
local OTHER = 11
-- Subtipos de «Objetos comerciables» que existen en Forever. El nombre lo pone el juego; el que no conozca no se enseña,
-- y cualquier otro material cuenta como «Otros».
local ORDER = { 5, 6, 7, 9, 8, 10, 12, 4, 1, OTHER }
local KNOWN = {}
for _, id in ipairs(ORDER) do KNOWN[id] = true end

local function db()
    ReagentBagFilterCharDB = type(ReagentBagFilterCharDB) == "table" and ReagentBagFilterCharDB or {}
    local data = ReagentBagFilterCharDB
    data.blocked = type(data.blocked) == "table" and data.blocked or {}
    data.keep = type(data.keep) == "table" and data.keep or {}
    data.out = type(data.out) == "table" and data.out or {}
    return data
end
Filter.DB = db

-- Hasta que el jugador no cambia algo del filtro no se mueve ni un objeto.
local function changed()
    db().active = true
    if NS.Mover then NS.Mover:Request() end
    if Filter.OnChange then Filter.OnChange() end
end
Filter.Changed = changed

function Filter.IsEnabled() return db().enabled ~= false end
function Filter.SetEnabled(value)
    db().enabled = value and true or false
    changed()
end

function Filter.Pulls() return db().pull ~= false end
function Filter.SetPulls(value)
    db().pull = value and true or false
    changed()
end

local function className(id)
    local get = C_Item and C_Item.GetItemSubClassInfo or GetItemSubClassInfo
    return get and get(TRADEGOODS, id)
end

function Filter.Categories()
    local list = {}
    for _, id in ipairs(ORDER) do
        local name = id == OTHER and NS.L.CATEGORY_OTHER or className(id)
        if name and name ~= "" then list[#list + 1] = { id = id, name = name } end
    end
    return list
end

function Filter.IsAllowed(id) return not db().blocked[id] end
function Filter.SetAllowed(id, value)
    db().blocked[id] = not value or nil
    changed()
end

function Filter.SetAll(value)
    for _, id in ipairs(ORDER) do db().blocked[id] = not value or nil end
    changed()
end

function Filter.CategoryOf(itemID)
    local get = C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant
    local _, _, _, _, _, classID, subClassID = get(itemID)
    if classID == TRADEGOODS and KNOWN[subClassID] then return subClassID end
    return OTHER
end

-- Las excepciones mandan sobre el tipo de material.
function Filter.Wants(itemID)
    local data = db()
    if data.out[itemID] then return false end
    if data.keep[itemID] then return true end
    return not data.blocked[Filter.CategoryOf(itemID)]
end

-- list: "keep" o "out". Un objeto solo puede estar en una de las dos.
function Filter.AddException(list, itemID)
    local data = db()
    data.keep[itemID], data.out[itemID] = nil, nil
    data[list][itemID] = true
    changed()
end

function Filter.RemoveException(list, itemID)
    db()[list][itemID] = nil
    changed()
end

function Filter.Exceptions(list)
    local ids = {}
    for itemID in pairs(db()[list]) do ids[#ids + 1] = itemID end
    table.sort(ids)
    return ids
end
