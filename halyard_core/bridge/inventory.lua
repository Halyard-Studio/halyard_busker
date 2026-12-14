-- Server inventory bridge: one API for ox_inventory, qs-inventory, ps/qb-inventory and ESX.
--   exports.halyard_core:AddItem(src, 'stout', 2, { label = 'Saltline Stout' })
-- Picks the inventory automatically; force it with Config.Inventory.

local function started(r) local s = GetResourceState(r); return s == 'started' or s == 'starting' end

local function detect()
    local forced = Config.Inventory or 'auto'
    if forced ~= 'auto' then return forced end
    if started('ox_inventory') then return 'ox' end
    if started('qs-inventory') then return 'qs' end
    return 'framework'      -- qb-inventory, ps-inventory (QB functions) or ESX's own
end

local Inv
local function inv() Inv = Inv or detect(); return Inv end

local function fw()
    local f = HalyardDetectFramework()
    if f == 'esx' then return 'esx', exports.es_extended:getSharedObject() end
    if f == 'qb' then return 'qb', exports['qb-core']:GetCoreObject() end
    return f, nil
end

local function qbPlayer(src)
    local f, core = fw()
    if f == 'qb' then return core.Functions.GetPlayer(src) end
    if f == 'qbox' then return exports.qbx_core:GetPlayer(src) end
end

local function validCount(n) return type(n) == 'number' and n > 0 and n == math.floor(n) and n < 100000 end

local Items = {}

function Items.GetInventory() return inv() end

--- Can the player carry this many?
function Items.CanCarry(src, item, count)
    if not validCount(count) then return false end
    local i = inv()
    if i == 'ox' then return exports.ox_inventory:CanCarryItem(src, item, count) == true end
    if i == 'qs' then
        local ok, res = pcall(function() return exports['qs-inventory']:CanCarryItem(src, item, count) end)
        return not ok or res ~= false
    end
    local f, core = fw()
    if f == 'esx' then local p = core.GetPlayerFromId(src); return p ~= nil and p.canCarryItem(item, count) end
    return qbPlayer(src) ~= nil   -- QB checks weight inside AddItem
end

function Items.AddItem(src, item, count, metadata)
    if not validCount(count) then return false end
    local i = inv()
    if i == 'ox' then return exports.ox_inventory:AddItem(src, item, count, metadata) == true end
    if i == 'qs' then return exports['qs-inventory']:AddItem(src, item, count, nil, metadata) ~= false end
    local f, core = fw()
    if f == 'esx' then
        local p = core.GetPlayerFromId(src)
        if not p or not p.canCarryItem(item, count) then return false end
        p.addInventoryItem(item, count); return true
    end
    local p = qbPlayer(src)
    if not p then return false end
    local ok = p.Functions.AddItem(item, count, false, metadata)
    if ok and f == 'qb' then
        local core2 = select(2, fw())
        if core2 and core2.Shared and core2.Shared.Items[item] then TriggerClientEvent('inventory:client:ItemBox', src, core2.Shared.Items[item], 'add', count) end
    end
    return ok ~= false
end

function Items.CountItem(src, item)
    local i = inv()
    if i == 'ox' then return exports.ox_inventory:Search(src, 'count', item) or 0 end
    if i == 'qs' then return exports['qs-inventory']:GetItemTotalAmount(src, item) or 0 end
    local f, core = fw()
    if f == 'esx' then local p = core.GetPlayerFromId(src); local it = p and p.getInventoryItem(item); return it and it.count or 0 end
    local p = qbPlayer(src)
    if not p then return 0 end
    local total = 0
    for _, it in pairs(p.PlayerData.items or {}) do if it and it.name == item then total = total + (it.amount or it.count or 0) end end
    return total
end

function Items.RemoveItem(src, item, count)
    if not validCount(count) or Items.CountItem(src, item) < count then return false end
    local i = inv()
    if i == 'ox' then return exports.ox_inventory:RemoveItem(src, item, count) == true end
    if i == 'qs' then return exports['qs-inventory']:RemoveItem(src, item, count) ~= false end
    local f, core = fw()
    if f == 'esx' then local p = core.GetPlayerFromId(src); p.removeInventoryItem(item, count); return true end
    local p = qbPlayer(src)
    return p ~= nil and p.Functions.RemoveItem(item, count) ~= false
end

for name, fn in pairs(Items) do exports(name, fn) end
