-- Framework detection, shared by client and server.

local RESOURCE = GetCurrentResourceName()

local candidates = {
    { id = 'qbox', resource = 'qbx_core' },
    { id = 'qb',   resource = 'qb-core' },
    { id = 'esx',  resource = 'es_extended' },
}

local function isStarted(resource)
    local state = GetResourceState(resource)
    return state == 'started' or state == 'starting'
end

function HalyardDetectFramework()
    if Config.Framework ~= 'auto' then
        return Config.Framework
    end
    for _, c in ipairs(candidates) do
        if isStarted(c.resource) then
            return c.id
        end
    end
    return nil
end

function HalyardUseOx()
    if Config.Notify == 'ox' then return true end
    if Config.Notify == 'framework' then return false end
    return isStarted('ox_lib')
end

function HalyardLog(msg, ...)
    print(('[%s] ' .. msg):format(RESOURCE, ...))
end

function HalyardDebug(msg, ...)
    if Config.Debug then HalyardLog(msg, ...) end
end
