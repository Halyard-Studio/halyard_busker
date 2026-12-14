-- Server bridge. Other resources call these through exports, e.g.
--   local cash = exports.halyard_core:GetMoney(source, 'cash')
-- Accounts are always 'cash' or 'bank', whatever the framework calls them.

local Framework = HalyardDetectFramework()
local Core

if Framework == 'esx' then
    Core = exports.es_extended:getSharedObject()
elseif Framework == 'qb' then
    Core = exports['qb-core']:GetCoreObject()
end

if Framework then
    HalyardLog(L('framework_detected', Framework))
else
    HalyardLog(L('framework_missing'))
end

-- ESX names cash 'money'.
local ESX_ACCOUNTS = { cash = 'money', bank = 'bank' }
local VALID_ACCOUNTS = { cash = true, bank = true }

local function getPlayer(src)
    if Framework == 'esx' then
        return Core.GetPlayerFromId(src)
    elseif Framework == 'qb' then
        return Core.Functions.GetPlayer(src)
    elseif Framework == 'qbox' then
        return exports.qbx_core:GetPlayer(src)
    end
end

local function validAmount(amount)
    return type(amount) == 'number' and amount > 0 and amount == math.floor(amount) and amount < 2^31
end

local Bridge = {}

function Bridge.GetFramework()
    return Framework
end

--- Stable character identifier (ESX identifier, QB/Qbox citizenid).
function Bridge.GetIdentifier(src)
    local p = getPlayer(src)
    if not p then return nil end
    if Framework == 'esx' then return p.identifier end
    return p.PlayerData.citizenid
end

--- Character name (first and last), falling back to the player's FiveM name.
function Bridge.GetName(src)
    local p = getPlayer(src)
    local ok, name = pcall(function()
        if not p then return nil end
        if Framework == 'esx' then return p.getName and p.getName() or p.name end
        local c = p.PlayerData and p.PlayerData.charinfo
        if c then return ((c.firstname or '') .. ' ' .. (c.lastname or '')):gsub('^%s+', ''):gsub('%s+$', '') end
    end)
    if ok and type(name) == 'string' and name ~= '' then return name end
    return GetPlayerName(src) or ('Player ' .. tostring(src))
end

--- Returns { name, label, grade, gradeLabel, onDuty } or nil.
function Bridge.GetJob(src)
    local p = getPlayer(src)
    if not p then return nil end
    if Framework == 'esx' then
        local j = p.job
        return { name = j.name, label = j.label, grade = j.grade, gradeLabel = j.grade_label, onDuty = true }
    end
    local j = p.PlayerData.job
    return { name = j.name, label = j.label, grade = j.grade.level, gradeLabel = j.grade.name, onDuty = j.onduty }
end

function Bridge.GetMoney(src, account)
    if not VALID_ACCOUNTS[account] then return 0 end
    local p = getPlayer(src)
    if not p then return 0 end
    if Framework == 'esx' then
        local acc = p.getAccount(ESX_ACCOUNTS[account])
        return acc and acc.money or 0
    end
    return p.PlayerData.money[account] or 0
end

function Bridge.AddMoney(src, account, amount, reason)
    if not VALID_ACCOUNTS[account] or not validAmount(amount) then return false end
    local p = getPlayer(src)
    if not p then return false end
    reason = reason or GetInvokingResource() or 'halyard'
    if Framework == 'esx' then
        p.addAccountMoney(ESX_ACCOUNTS[account], amount, reason)
        return true
    end
    return p.Functions.AddMoney(account, amount, reason) ~= false
end

--- Removes money only if the player has enough. Returns true on success.
function Bridge.RemoveMoney(src, account, amount, reason)
    if not VALID_ACCOUNTS[account] or not validAmount(amount) then return false end
    local p = getPlayer(src)
    if not p then return false end
    if Bridge.GetMoney(src, account) < amount then return false end
    reason = reason or GetInvokingResource() or 'halyard'
    if Framework == 'esx' then
        p.removeAccountMoney(ESX_ACCOUNTS[account], amount, reason)
        return true
    end
    local ok = p.Functions.RemoveMoney(account, amount, reason)
    if not ok then HalyardDebug('RemoveMoney refused for %s (%s %s)', src, account, amount) end
    return ok == true
end

--- type: 'success' | 'error' | 'inform'
function Bridge.Notify(src, message, kind)
    kind = kind or 'inform'
    if Config.Notify == 'halyard' then
        TriggerClientEvent('halyard_core:toast', src, message, kind)
    elseif HalyardUseOx() then
        TriggerClientEvent('ox_lib:notify', src, { description = message, type = kind })
    elseif Framework == 'esx' then
        TriggerClientEvent('esx:showNotification', src, message, kind == 'inform' and 'info' or kind)
    elseif Framework == 'qb' then
        TriggerClientEvent('QBCore:Notify', src, message, kind == 'inform' and 'primary' or kind)
    elseif Framework == 'qbox' then
        exports.qbx_core:Notify(src, message, kind)
    else
        TriggerClientEvent('halyard_core:toast', src, message, kind)
    end
end

for name, fn in pairs(Bridge) do
    exports(name, fn)
end
