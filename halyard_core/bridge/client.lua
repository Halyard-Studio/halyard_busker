-- Client bridge: notifications and the local player's job.
--   exports.halyard_core:Notify('Saved', 'success')

local Framework = HalyardDetectFramework()
local Core

if Framework == 'esx' then
    Core = exports.es_extended:getSharedObject()
elseif Framework == 'qb' then
    Core = exports['qb-core']:GetCoreObject()
end

local Bridge = {}

function Bridge.GetFramework()
    return Framework
end

function Bridge.Notify(message, kind)
    kind = kind or 'inform'
    if Config.Notify == 'halyard' then
        HalyardToast(message, kind)
    elseif HalyardUseOx() then
        exports.ox_lib:notify({ description = message, type = kind })
    elseif Framework == 'esx' then
        Core.ShowNotification(message, kind == 'inform' and 'info' or kind)
    elseif Framework == 'qb' then
        Core.Functions.Notify(message, kind == 'inform' and 'primary' or kind)
    elseif Framework == 'qbox' then
        exports.qbx_core:Notify(message, kind)
    else
        HalyardToast(message, kind)
    end
end

--- Returns { name, label, grade, gradeLabel, onDuty } or nil.
function Bridge.GetJob()
    if Framework == 'esx' then
        local data = Core.GetPlayerData()
        local j = data and data.job
        if not j then return nil end
        return { name = j.name, label = j.label, grade = j.grade, gradeLabel = j.grade_label, onDuty = true }
    elseif Framework == 'qb' or Framework == 'qbox' then
        local data = Framework == 'qb' and Core.Functions.GetPlayerData() or exports.qbx_core:GetPlayerData()
        local j = data and data.job
        if not j then return nil end
        return { name = j.name, label = j.label, grade = j.grade.level, gradeLabel = j.grade.name, onDuty = j.onduty }
    end
end

--- True while the local player is dead or downed (bleeding out / last stand).
--- Uses the framework's own flags where it has them, plus the game's own checks.
function Bridge.IsDowned()
    local ped = PlayerPedId()
    if IsEntityDead(ped) or IsPedFatallyInjured(ped) then return true end
    local st = LocalPlayer.state
    if st.isDead or st.dead or st.inLastStand or st.laststand then return true end
    if Framework == 'qb' or Framework == 'qbox' then
        local ok, data = pcall(function()
            return Framework == 'qb' and Core.Functions.GetPlayerData() or exports.qbx_core:GetPlayerData()
        end)
        local meta = ok and data and data.metadata
        if meta and (meta.isdead or meta.inlaststand) then return true end
    elseif Framework == 'esx' then
        local ok, data = pcall(Core.GetPlayerData)
        if ok and data and data.dead then return true end
    end
    return false
end

for name, fn in pairs(Bridge) do
    exports(name, fn)
end
