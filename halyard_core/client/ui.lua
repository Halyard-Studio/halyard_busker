-- Halyard UI: toasts and menus drawn by html/.
-- The page only displays things. Lua keeps the menu and decides what a click means.
--
--   local choice = exports.halyard_core:ShowMenu({
--       title = 'Bait & Tackle',
--       items = {
--           { id = 'rod',  label = 'Fishing rod', detail = '$25' },
--           { id = 'bait', label = 'Bait', description = 'Pack of 10', disabled = true },
--       },
--   })
--
-- ShowMenu and Confirm wait for the player, so call them from a thread or event handler.

local RESOURCE = GetCurrentResourceName()
local VALID_KINDS = { success = true, error = true, inform = true }

local pageReady = false
local queue = {}

local function send(message)
    if pageReady then
        SendNUIMessage(message)
    else
        queue[#queue + 1] = message
    end
end

RegisterNUICallback('ready', function(_, cb)
    pageReady = true
    for _, message in ipairs(queue) do
        SendNUIMessage(message)
    end
    queue = {}
    cb({})
end)

function HalyardToast(message, kind)
    send({
        action = 'toast',
        message = tostring(message),
        kind = VALID_KINDS[kind] and kind or 'inform',
        duration = Config.NotifyDuration,
    })
end

RegisterNetEvent('halyard_core:toast', HalyardToast)

-- The menu on screen: { id, items, ids, result, owner }, or nil.
local current
local lastId = 0

local function finish(choice)
    if not current then return end
    local menu = current
    current = nil
    SetNuiFocus(false, false)
    send({ action = 'closeMenu', id = menu.id })
    menu.result:resolve(choice)
end

-- Copies only the fields the page needs, as strings, so a bad definition cannot break it.
-- ids[i] is what ShowMenu returns for row i: the item's id, or its position.
local function cleanItems(items)
    local rows, ids = {}, {}
    if type(items) ~= 'table' then return rows, ids end
    for i, item in ipairs(items) do
        rows[i] = {
            label = tostring(item.label or ''),
            description = item.description and tostring(item.description) or nil,
            detail = item.detail and tostring(item.detail) or nil,
            disabled = item.disabled == true,
        }
        ids[i] = item.id or i
    end
    return rows, ids
end

local function showMenu(def)
    if type(def) ~= 'table' then return nil end
    local owner = GetInvokingResource()
    local rows, ids = cleanItems(def.items)
    if #rows == 0 then
        HalyardDebug('ShowMenu ignored: no items (from %s)', owner or RESOURCE)
        return nil
    end

    -- Only one menu at a time: a new one cancels whatever is open.
    finish(nil)

    lastId = lastId + 1
    local result = promise.new()
    current = { id = lastId, items = rows, ids = ids, result = result, owner = owner }
    send({
        action = 'openMenu',
        id = lastId,
        title = tostring(def.title or ''),
        subtitle = def.subtitle and tostring(def.subtitle) or nil,
        items = rows,
        hint = L('menu_hint'),
    })
    SetNuiFocus(true, true)
    return Citizen.Await(result)
end

local function confirm(def)
    if type(def) ~= 'table' then def = { title = def } end
    return showMenu({
        title = def.title or L('confirm_title'),
        subtitle = def.message,
        items = {
            { id = 'yes', label = def.confirmLabel or L('confirm_yes') },
            { id = 'no', label = def.cancelLabel or L('confirm_no') },
        },
    }) == 'yes'
end

RegisterNUICallback('menuSelect', function(data, cb)
    cb({})
    if not current or data.id ~= current.id then return end
    local index = tonumber(data.index)
    local row = index and current.items[index]
    if row and not row.disabled then
        finish(current.ids[index])
    end
end)

RegisterNUICallback('menuClose', function(data, cb)
    cb({})
    if current and data.id == current.id then
        finish(nil)
    end
end)

-- Never leave a player stuck with the cursor if a resource restarts mid-menu.
AddEventHandler('onResourceStop', function(name)
    if current and (name == RESOURCE or name == current.owner) then
        finish(nil)
    end
end)

exports('ShowMenu', showMenu)
exports('Confirm', confirm)
exports('CloseMenu', function() finish(nil) end)
