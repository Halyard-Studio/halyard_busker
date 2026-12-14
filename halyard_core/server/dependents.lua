-- Starts Halyard resources again after `restart halyard_core`.
-- FiveM stops every resource that depends on halyard_core before core itself stops, but
-- does not start them again. 0.2.1 checked resource states inside onResourceStop, and by
-- then the dependents could already read as stopped (and core as still started), so the
-- list came out empty (retest 18 Nov, 3/3). 0.2.2 instead watches dependents stop while
-- core is still running: anything that depends on core and stopped in the moments just
-- before core stopped was stopped by the restart, so core starts it again.

local RESOURCE = GetCurrentResourceName()
local KEY = 'halyardRestartAfterCore'
local CASCADE_WINDOW_MS = 2000   -- dependents stopped this close before core = stopped by the restart

local recentlyStopped = {}       -- [resourceName] = GetGameTimer() when it stopped

local function dependsOnCore(res)
    for _, field in ipairs({ 'dependency', 'dependencies' }) do
        for i = 0, GetNumResourceMetadata(res, field) - 1 do
            if GetResourceMetadata(res, field, i) == RESOURCE then return true end
        end
    end
    return false
end

AddEventHandler('onResourceStop', function(name)
    if name ~= RESOURCE then
        -- Another resource stopped while core is still running: remember dependents.
        if dependsOnCore(name) then recentlyStopped[name] = GetGameTimer() end
        return
    end

    -- Core itself is stopping: collect what the restart took down with it.
    local now, list, seen = GetGameTimer(), {}, {}
    local function add(res)
        if res and res ~= RESOURCE and not seen[res] then
            seen[res] = true
            list[#list + 1] = res
        end
    end
    -- Anything a dependent noted for itself (halyard_busker 1.0.1+ does this too).
    local noted = GlobalState[KEY]
    if type(noted) == 'table' then
        for _, res in ipairs(noted) do add(res) end
    end
    -- Dependents that stopped just now, as part of this stop.
    for res, at in pairs(recentlyStopped) do
        if now - at <= CASCADE_WINDOW_MS then add(res) end
    end
    -- Dependents still running (in case the order of stops differs on some server builds).
    for i = 0, GetNumResources() - 1 do
        local res = GetResourceByFindIndex(i)
        local state = res and GetResourceState(res)
        if (state == 'started' or state == 'starting' or state == 'stopping') and dependsOnCore(res) then
            add(res)
        end
    end

    GlobalState[KEY] = list
    if #list > 0 then
        print(('[%s] stopping; will start again afterwards: %s'):format(RESOURCE, table.concat(list, ', ')))
    end
end)

local function startAgain(res, attempt)
    local state = GetResourceState(res)
    if state == 'started' or state == 'starting' then return true end
    if state == 'missing' then
        print(('[%s] %s is no longer installed; not starting it'):format(RESOURCE, res))
        return true
    end
    if StartResource(res) then
        print(('[%s] started %s again after the core restart'):format(RESOURCE, res))
        return true
    end
    if attempt >= 3 then
        print(('[%s] could not start %s (state: %s): run "ensure %s"'):format(RESOURCE, res, state, res))
        return true
    end
    return false
end

CreateThread(function()
    Wait(500) -- let core finish starting first
    local list = GlobalState[KEY]
    GlobalState[KEY] = nil
    if type(list) ~= 'table' or #list == 0 then return end

    local pending = list
    for attempt = 1, 3 do
        local retry = {}
        for _, res in ipairs(pending) do
            if not startAgain(res, attempt) then retry[#retry + 1] = res end
        end
        if #retry == 0 then return end
        pending = retry
        Wait(1000)
    end
end)
