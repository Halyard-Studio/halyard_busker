-- One-line update check against https://halyard.gg/versions.json, e.g. { "halyard_busker": "1.0.1" }.
-- Never blocks start-up and stays silent if the site cannot be reached.

local RESOURCE = GetCurrentResourceName()
local URL = 'https://halyard.gg/versions.json'

local function parse(v)
    local major, minor, patch = tostring(v or ''):match('^(%d+)%.(%d+)%.(%d+)')
    if not major then return nil end
    return { tonumber(major), tonumber(minor), tonumber(patch) }
end

local function isNewer(latest, current)
    for i = 1, 3 do
        if latest[i] ~= current[i] then return latest[i] > current[i] end
    end
    return false
end

CreateThread(function()
    if not Config.VersionCheck then return end
    Wait(5000)
    local currentText = GetResourceMetadata(RESOURCE, 'version', 0)
    PerformHttpRequest(URL, function(status, body)
        if status ~= 200 or not body then return end
        local ok, data = pcall(json.decode, body)
        if not ok or type(data) ~= 'table' then return end
        local latest, current = parse(data[RESOURCE]), parse(currentText)
        if latest and current and isNewer(latest, current) then
            print(('[%s] ' .. L('update_available', data[RESOURCE], currentText)):format(RESOURCE))
        end
    end, 'GET')
end)
