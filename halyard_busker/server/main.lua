-- halyard_busker server: the server decides everything that touches money.
-- Clients only ask to start, stop or tip; every request is re-checked here.

local Core = exports.halyard_core
local RESOURCE = GetCurrentResourceName()

local buskers = {}      -- [src] = { spot, performance, identifier, lastNpcRoll }
local spotTaken = {}    -- [spotIndex] = src
local lastTip = {}      -- [src] = os.time() of the player's last tip (cooldown)
local tipWindow = {}    -- [src] = { start, total } player tips received in the current hour
local lastEvent = {}    -- [src] = GetGameTimer() of the last start/stop request (spam guard)

local SPAM_GUARD_MS = 1000
local POSITION_SLACK = 2.0   -- metres of leeway for server/client position lag

-- Helpers -------------------------------------------------------------------

local function log(msg, ...)
    print(('[%s] ' .. msg):format(RESOURCE, ...))
end

local function debug(msg, ...)
    if Config.Debug then log(msg, ...) end
end

local function suspicious(src, action, reason)
    if not Config.LogSuspicious then return end
    log(L('suspicious', action, GetPlayerName(src) or '?', src, reason))
end

local function isInt(n)
    return type(n) == 'number' and n == math.floor(n)
end

local function pedCoords(src)
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then return nil end
    return GetEntityCoords(ped)
end

local function performanceById(id)
    for _, p in ipairs(Config.Performances) do
        if p.id == id then return p end
    end
end

-- True if the player's ped sits in a vehicle (performing from a seat is an exploit, fixed in 1.0.1).
local function inVehicle(src)
    local ped = GetPlayerPed(src)
    return ped and ped ~= 0 and GetVehiclePedIsIn(ped, false) ~= 0
end

-- Reasons a client may give when its performance ends; anything else shows the plain "stopped".
local STOP_REASONS = { stopped = true, hurt = true, not_in_vehicle = true, cant_perform = true }

local function atSpot(src, spotIndex)
    local spot = Config.Spots[spotIndex]
    local pos = pedCoords(src)
    return spot and pos and #(pos - spot.coords) <= spot.radius + POSITION_SLACK
end

local function spamGuard(src)
    local now = GetGameTimer()
    if lastEvent[src] and now - lastEvent[src] < SPAM_GUARD_MS then
        return false
    end
    lastEvent[src] = now
    return true
end

-- Shares who is performing (server id -> spot) with every client. String keys keep
-- the table a map when it is serialised.
local function publish()
    local list = {}
    for src, b in pairs(buskers) do
        list[tostring(src)] = b.spot
    end
    GlobalState.halyardBuskers = list
end

-- Start and stop ------------------------------------------------------------

local function stopBusking(src, reasonKey)
    local b = buskers[src]
    if not b then return end
    buskers[src] = nil
    if spotTaken[b.spot] == src then spotTaken[b.spot] = nil end
    publish()
    if reasonKey then
        TriggerClientEvent('halyard_busker:stopped', src)
        local kind = (reasonKey == 'stopped' or reasonKey == 'hurt') and 'inform' or 'error'
        Core:Notify(src, L(reasonKey), kind)
    end
end

RegisterNetEvent('halyard_busker:start', function(spotIndex, performanceId)
    local src = source
    if not spamGuard(src) then return end

    if not isInt(spotIndex) or not Config.Spots[spotIndex] then
        return suspicious(src, 'start', 'unknown spot')
    end
    local performance = type(performanceId) == 'string' and performanceById(performanceId)
    if not performance then
        return suspicious(src, 'start', 'unknown performance')
    end
    if buskers[src] then
        -- The client only asks to start when it thinks it is not performing, so the server's
        -- record is stale (e.g. a lost stop). Clear it and handle this as a fresh start.
        stopBusking(src, nil)
    end

    if inVehicle(src) then
        return Core:Notify(src, L('not_in_vehicle'), 'error')
    end
    if not atSpot(src, spotIndex) then
        return Core:Notify(src, L('not_at_spot'), 'error')
    end
    if spotTaken[spotIndex] then
        return Core:Notify(src, L('spot_taken'), 'error')
    end

    buskers[src] = {
        spot = spotIndex,
        performance = performance.id,
        identifier = Core:GetIdentifier(src),
        lastNpcRoll = os.time(),
    }
    spotTaken[spotIndex] = src
    publish()

    TriggerClientEvent('halyard_busker:started', src, performance.id)
    Core:Notify(src, L('started'), 'success')
    debug('%s started at %s', src, Config.Spots[spotIndex].label)
end)

RegisterNetEvent('halyard_busker:stop', function(reasonKey)
    local src = source
    if not buskers[src] then
        -- Nothing to stop (e.g. the client refused to start): just make sure it is clean.
        if STOP_REASONS[reasonKey] and reasonKey ~= 'stopped' then
            TriggerClientEvent('halyard_busker:stopped', src)
            Core:Notify(src, L(reasonKey), 'error')
        end
        return
    end
    -- No spam guard on stop: stopping never pays anything, and dropping a stop left the
    -- player "performing" on the server after a quick start-stop (retest 18 Nov, High).
    stopBusking(src, STOP_REASONS[reasonKey] and reasonKey or 'stopped')
end)

-- Player tips ---------------------------------------------------------------

-- Returns true if the performer can take `amount` more this hour, and records it.
local function reserveTipWindow(target, amount)
    local cap = Config.MaxPlayerTipsPerHour
    if not cap or cap <= 0 then return true end
    local now = os.time()
    local w = tipWindow[target]
    if not w or now - w.start >= 3600 then
        w = { start = now, total = 0 }
        tipWindow[target] = w
    end
    if w.total + amount > cap then return false end
    w.total = w.total + amount
    return true
end

local function releaseTipWindow(target, amount)
    local w = tipWindow[target]
    if w then w.total = math.max(0, w.total - amount) end
end

RegisterNetEvent('halyard_busker:tip', function(target, option)
    local src = source

    if not isInt(target) or not isInt(option) then
        return suspicious(src, 'tip', 'bad arguments')
    end
    local amount = Config.TipOptions[option]
    if not amount then
        return suspicious(src, 'tip', 'unknown tip option')
    end
    if target == src then
        return suspicious(src, 'tip', 'tried to tip themselves')
    end

    local now = os.time()
    local waited = now - (lastTip[src] or 0)
    if waited < Config.TipCooldown then
        return Core:Notify(src, L('tip_cooldown', Config.TipCooldown - waited), 'error')
    end

    if not buskers[target] then
        return Core:Notify(src, L('tip_not_performing'), 'error')
    end

    if inVehicle(src) then
        return Core:Notify(src, L('tip_in_vehicle'), 'error')
    end

    local from, to = pedCoords(src), pedCoords(target)
    if not from or not to or #(from - to) > Config.TipDistance + POSITION_SLACK then
        return Core:Notify(src, L('tip_too_far'), 'error')
    end

    -- Cooldown starts now, before any money moves, so repeated events cannot double up.
    lastTip[src] = now

    if not reserveTipWindow(target, amount) then
        lastTip[src] = nil -- nothing was paid, so no cooldown (same as "not enough cash")
        return Core:Notify(src, L('tip_performer_full'), 'error')
    end

    if not Core:RemoveMoney(src, 'cash', amount, 'busker-tip-sent') then
        releaseTipWindow(target, amount)
        lastTip[src] = nil
        return Core:Notify(src, L('tip_not_enough', amount), 'error')
    end

    if not Core:AddMoney(target, 'cash', amount, 'busker-tip-received') then
        -- Performer left or the framework refused: give the money back.
        Core:AddMoney(src, 'cash', amount, 'busker-tip-refund')
        releaseTipWindow(target, amount)
        return Core:Notify(src, L('tip_failed'), 'error')
    end

    Core:Notify(src, L('tip_sent', amount), 'success')
    Core:Notify(target, L('tip_received', amount, L('a_stranger')), 'success')
end)

-- Local (NPC) tips, daily cap stored in KVP so restarts do not reset it ------

local function npcKey(identifier)
    return ('npc:%s:%s'):format(identifier, os.date('%Y-%m-%d'))
end

local function payNpcTip(src, b)
    if not b.identifier then return end
    local key = npcKey(b.identifier)
    local earned = GetResourceKvpInt(key)
    local room = Config.NpcTips.dailyCap - earned
    if room <= 0 then return end

    local amount = math.min(math.random(Config.NpcTips.min, Config.NpcTips.max), room)
    if amount <= 0 or not Core:AddMoney(src, 'cash', amount, 'busker-npc-tip') then return end

    SetResourceKvpInt(key, earned + amount)
    Core:Notify(src, L('npc_tip', amount), 'success')
    if earned + amount >= Config.NpcTips.dailyCap then
        Core:Notify(src, L('npc_cap_reached'), 'inform')
    end
end

-- One light loop for all performers: checks they are still at their spot and rolls local tips.
CreateThread(function()
    while true do
        Wait(next(buskers) and 5000 or 10000)
        local now = os.time()
        for src, b in pairs(buskers) do
            if inVehicle(src) then
                stopBusking(src, 'not_in_vehicle')
            elseif not atSpot(src, b.spot) then
                stopBusking(src, 'moved_away')
            elseif Config.NpcTips.enabled and now - b.lastNpcRoll >= Config.NpcTips.interval then
                b.lastNpcRoll = now
                if math.random() <= Config.NpcTips.chance then
                    payNpcTip(src, b)
                end
            end
        end
    end
end)

-- Cleanup -------------------------------------------------------------------

AddEventHandler('playerDropped', function()
    local src = source
    stopBusking(src, nil)
    lastTip[src], tipWindow[src], lastEvent[src] = nil, nil, nil
end)

AddEventHandler('onResourceStop', function(name)
    if name ~= RESOURCE then return end
    GlobalState.halyardBuskers = {}
    -- Stopped because halyard_core is restarting? Ask core to start us again (core 0.2.2+ also tracks this itself).
    if GetResourceState('halyard_core') ~= 'started' then
        local list = GlobalState.halyardRestartAfterCore or {}
        list[#list + 1] = RESOURCE
        GlobalState.halyardRestartAfterCore = list
    end
end)

CreateThread(function()
    if GetResourceState('halyard_core') ~= 'started' then
        log(L('core_missing'))
    end
    math.randomseed(os.time())
    publish()
    log(L('started_console', GetResourceMetadata(RESOURCE, 'version', 0) or '?'))
end)
