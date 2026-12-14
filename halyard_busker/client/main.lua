-- halyard_busker client: menus, the performance animation and the tip prompt.
-- Nothing here moves money; it only asks the server.

local Core = exports.halyard_core
local RESOURCE = GetCurrentResourceName()

local buskers = GlobalState.halyardBuskers or {}  -- [tostring(serverId)] = spotIndex
local myPerformance = nil                         -- the Config.Performances entry while performing
local myProp = nil                                -- instrument prop we created (deleted on stop)
local menuOpen = false
local blips = {}

-- Keys that end a performance: move (W/A/S/D and stick), sprint, jump, cover.
-- X and Ctrl are left out on purpose: frameworks bind them (QBCore hands-up / crouch), and
-- stopping on them left those features half-on (no melee or aiming; retest 19 Nov).
local CANCEL_CONTROLS = { 30, 31, 32, 33, 34, 35, 21, 22, 44 }
local ANY_WEAPON = 7 -- IsPedArmed flags: melee + explosives + firearms

-- Hands-up animations used by common frameworks (QBCore qb-smallresources and similar).
-- When one of them plays, the player put their hands up: the performance ends at once.
local HANDS_UP_ANIMS = {
    { 'missminuteman_1ig_2', 'handsup_base' },
    { 'missminuteman_1ig_2', 'handsup_enter' },
    { 'random@mugging3', 'handsup_standing_base' },
}

local function handsUp(ped)
    for i = 1, #HANDS_UP_ANIMS do
        if IsEntityPlayingAnim(ped, HANDS_UP_ANIMS[i][1], HANDS_UP_ANIMS[i][2], 3) then return true end
    end
    return false
end

AddStateBagChangeHandler('halyardBuskers', 'global', function(_, _, value)
    buskers = value or {}
end)

-- Helpers -------------------------------------------------------------------

local function performanceById(id)
    for _, p in ipairs(Config.Performances) do
        if p.id == id then return p end
    end
end

local function nearestSpot()
    local pos = GetEntityCoords(PlayerPedId())
    for i, spot in ipairs(Config.Spots) do
        if #(pos - spot.coords) <= spot.radius then return i, spot end
    end
end

local function isPerforming(serverId)
    return buskers[tostring(serverId)] ~= nil
end

local function serverIdFromPed(ped)
    local player = NetworkGetPlayerIndexFromPed(ped)
    if player == -1 then return nil end
    return GetPlayerServerId(player)
end

-- Performing in, on or while entering a vehicle is blocked (exploit fixed in 1.0.1).
local function inOrOnVehicle(ped)
    return IsPedInAnyVehicle(ped, true) or IsPedOnVehicle(ped) or GetVehiclePedIsTryingToEnter(ped) ~= 0
end

-- The locale key explaining why the player can't start right now, or nil if they can.
local function startBlocker(ped)
    if inOrOnVehicle(ped) then return 'not_in_vehicle' end
    local okDowned, downed = pcall(function() return Core:IsDowned() end) -- halyard_core 0.2.3+
    if (okDowned and downed) or IsEntityDead(ped) or IsPedRagdoll(ped) or IsPedFalling(ped) or IsPedSwimming(ped) then
        return 'cant_perform_now'
    end
    if IsTaskMoveNetworkActive(ped) then return 'cant_perform_now' end -- pointing or another gesture
    -- Weapon in hand: ask the player to put it away. Holstering it for them clashed with
    -- qb-weapons (its holster animation cancelled the start) and ox_inventory (kept it in hand).
    if IsPedArmed(ped, ANY_WEAPON) then return 'weapon_out' end
    return nil
end

local function loadModel(model)
    if not IsModelValid(model) then return false end
    RequestModel(model)
    local timeout = GetGameTimer() + 5000
    while not HasModelLoaded(model) do
        if GetGameTimer() > timeout then return false end
        Wait(0)
    end
    return true
end

local function loadAnimDict(dict)
    if not DoesAnimDictExist(dict) then return false end
    RequestAnimDict(dict)
    local timeout = GetGameTimer() + 5000
    while not HasAnimDictLoaded(dict) do
        if GetGameTimer() > timeout then return false end
        Wait(0)
    end
    return true
end

-- Menus (run in a thread: ShowMenu waits for the player) ----------------------

local function openBuskMenu()
    if menuOpen then return end
    menuOpen = true

    if myPerformance then
        if Core:Confirm(L('menu_stop')) then
            TriggerServerEvent('halyard_busker:stop', 'stopped')
        end
        menuOpen = false
        return
    end

    local blocker = startBlocker(PlayerPedId())
    if blocker then
        Core:Notify(L(blocker), 'error')
        menuOpen = false
        return
    end

    local spotIndex, spot = nearestSpot()
    if not spotIndex then
        Core:Notify(L('not_at_spot'), 'error')
        menuOpen = false
        return
    end

    local items = {}
    for _, p in ipairs(Config.Performances) do
        items[#items + 1] = { id = p.id, label = LT(p.label) }
    end
    local choice = Core:ShowMenu({ title = L('menu_title'), subtitle = L('menu_subtitle', LT(spot.label)), items = items })
    -- Re-check: the player may have got into a car while the menu was open.
    if choice then
        local late = startBlocker(PlayerPedId())
        if late then
            Core:Notify(L(late), 'error')
        else
            TriggerServerEvent('halyard_busker:start', spotIndex, choice)
        end
    end
    menuOpen = false
end

local function openTipMenu(serverId)
    if menuOpen or not isPerforming(serverId) then return end
    if IsPedInAnyVehicle(PlayerPedId(), true) then
        return Core:Notify(L('tip_in_vehicle'), 'error')
    end
    menuOpen = true
    local items = {}
    for i, amount in ipairs(Config.TipOptions) do
        items[#items + 1] = { id = i, label = L('tip_option', amount), detail = ('$%s'):format(amount) }
    end
    local choice = Core:ShowMenu({ title = L('tip_title'), subtitle = L('tip_subtitle'), items = items })
    if choice then
        -- Only the option number is sent; the server looks up the amount.
        TriggerServerEvent('halyard_busker:tip', serverId, choice)
    end
    menuOpen = false
end

RegisterCommand(Config.Command, function()
    CreateThread(openBuskMenu)
end, false)

-- Performing ----------------------------------------------------------------

local function deleteProp()
    if myProp and DoesEntityExist(myProp) then
        DetachEntity(myProp, true, false)
        SetEntityAsMissionEntity(myProp, true, true)
        DeleteEntity(myProp)
    end
    myProp = nil
end

-- Removes our prop and ends our own animation, and nothing else.
-- `cause` says why the performance ended when it wasn't the player's own stop:
--   'weapon' / 'gesture'  a weapon was drawn or a gesture started over our pose
--   'handsup' / 'gone'    another script's animation replaced ours (keep it playing)
--   'ragdoll'             the game took over the ped (fall, death)
-- An animation performance always stops just its own clip, which never touches other
-- scripts' animations. A scenario can only be left with ClearPedTasks, so that is used
-- only when our scenario is still the one playing and nobody else's animation replaced it.
local function stopAnimation(performance, cause)
    local ped = PlayerPedId()
    deleteProp()
    if not performance or IsPedInAnyVehicle(ped, true) then return end
    if performance.anim then
        StopAnimTask(ped, performance.anim.dict, performance.anim.clip, 2.0)
    elseif (cause == nil or cause == 'weapon' or cause == 'gesture')
        and IsPedUsingScenario(ped, performance.scenario) then
        ClearPedTasks(ped)
    end
end

-- Cleans up locally straight away and tells the server why the performance ended.
local function endPerformance(reasonKey, cause)
    local performance = myPerformance
    if not performance then return end
    myPerformance = nil
    stopAnimation(performance, cause)
    TriggerServerEvent('halyard_busker:stop', reasonKey)
end

-- Starts the animation (and prop) for a performance. Returns true only if it really plays.
local function playPerformance(performance)
    local ped = PlayerPedId()

    if performance.anim then
        local a = performance.anim
        if not loadAnimDict(a.dict) then return false end
        TaskPlayAnim(ped, a.dict, a.clip, 4.0, 4.0, -1, 1, 0.0, false, false, false)

        if performance.prop then
            local p = performance.prop
            local model = joaat(p.model)
            if not loadModel(model) then return false end
            local pos = GetEntityCoords(ped)
            myProp = CreateObject(model, pos.x, pos.y, pos.z + 0.2, true, true, false)
            SetEntityCollision(myProp, false, false)
            AttachEntityToEntity(myProp, ped, GetPedBoneIndex(ped, p.bone),
                p.offset.x, p.offset.y, p.offset.z, p.rotation.x, p.rotation.y, p.rotation.z,
                true, true, false, true, 1, true)
            SetModelAsNoLongerNeeded(model)
        end

        return true
    end

    -- Scenario performances (base-game scenarios pick their own props and idle moves).
    TaskStartScenarioInPlace(ped, performance.scenario, 0, true)
    return true
end

-- Waits for the performance to begin (anim 0.5 s, scenario 1.5 s) and reports what happened:
-- 'ok', 'player' (the player pressed a key or acted during the start, e.g. crouch), or 'failed'.
local START_KEYS = { 30, 31, 32, 33, 34, 35, 21, 22, 36, 44, 73, 29 }
local function waitForStart(ped, performance)
    local untilTime = GetGameTimer() + (performance.anim and 500 or 1500)
    local playerActed = false
    while GetGameTimer() < untilTime do
        for i = 1, #START_KEYS do
            if IsControlPressed(0, START_KEYS[i]) or IsDisabledControlJustPressed(0, START_KEYS[i]) then
                playerActed = true
            end
        end
        Wait(0)
    end
    local playing
    if performance.anim then
        playing = IsEntityPlayingAnim(ped, performance.anim.dict, performance.anim.clip, 3)
    else
        playing = IsPedUsingScenario(ped, performance.scenario)
    end
    if playing then return 'ok' end
    return playerActed and 'player' or 'failed'
end

local function stillPlaying(ped, performance)
    if performance.anim then
        return IsEntityPlayingAnim(ped, performance.anim.dict, performance.anim.clip, 3)
    end
    return IsPedUsingScenario(ped, performance.scenario)
end

-- Only enabled controls count: typing in chat or a menu never ends a performance.
local function anyCancelPressed()
    for i = 1, #CANCEL_CONTROLS do
        if IsControlPressed(0, CANCEL_CONTROLS[i]) then return true end
    end
    return false
end

RegisterNetEvent('halyard_busker:started', function(performanceId)
    local performance = performanceById(performanceId)
    if not performance or myPerformance then return end
    local ped = PlayerPedId()

    -- Never perform from a vehicle (or mid-gesture), even if the request got through.
    local blocker = startBlocker(ped)
    if blocker then
        TriggerServerEvent('halyard_busker:stop', blocker == 'not_in_vehicle' and 'not_in_vehicle' or 'cant_perform')
        return
    end

    myPerformance = performance
    local started = playPerformance(performance) and waitForStart(ped, performance) or 'failed'
    if started ~= 'ok' then
        if myPerformance == performance then
            -- The player stopping in the first moment is a normal stop, not a failure.
            endPerformance(started == 'player' and 'stopped' or 'cant_perform', 'gone')
        end
        return
    end

    local startHealth = GetEntityHealth(ped)

    -- While performing, check 10 times a second whether the player moved, got hurt,
    -- got into a vehicle or something else ended the animation. Runs only while performing.
    CreateThread(function()
        while myPerformance == performance do
            ped = PlayerPedId()
            InvalidateIdleCam()           -- keep GTA's idle camera off the performer
            InvalidateVehicleIdleCam()

            local reason, cause = nil, nil
            if inOrOnVehicle(ped) then
                reason = 'not_in_vehicle'
            elseif IsEntityDead(ped) or IsPedRagdoll(ped) then
                reason, cause = 'hurt', 'ragdoll'    -- the game already took over the ped
            elseif GetEntityHealth(ped) < startHealth then
                reason = 'hurt'                      -- hit but still standing: stop our animation
            elseif anyCancelPressed() then
                reason = 'stopped'
            elseif handsUp(ped) then
                reason, cause = 'stopped', 'handsup' -- framework hands-up (X on QBCore)
            elseif IsPedArmed(ped, ANY_WEAPON) then
                reason, cause = 'stopped', 'weapon'
            elseif IsTaskMoveNetworkActive(ped) then
                reason, cause = 'stopped', 'gesture' -- pointing and similar
            elseif not stillPlaying(ped, performance) then
                reason, cause = 'stopped', 'gone'    -- another script's animation replaced ours
            end

            if reason then
                endPerformance(reason, cause)
                break
            end
            Wait(100)
        end
    end)
end)

RegisterNetEvent('halyard_busker:stopped', function()
    -- Server-side stop (moved away, vehicle, /busk Confirm). If the client already ended the
    -- performance itself, only make sure our prop is gone: never clear the ped's tasks then.
    local performance = myPerformance
    myPerformance = nil
    if performance then stopAnimation(performance, nil) else deleteProp() end
end)

-- Safety net: if the server still lists this player as performing but the client is not
-- (a stop got lost), tell the server to stop. Checks every 3 s, only while listed.
CreateThread(function()
    local myId = tostring(GetPlayerServerId(PlayerId()))
    while true do
        Wait(3000)
        local list = GlobalState.halyardBuskers
        if not myPerformance and type(list) == 'table' and list[myId] then
            Wait(1500) -- a start may still be on its way; look again before acting
            list = GlobalState.halyardBuskers
            if not myPerformance and type(list) == 'table' and list[myId] then
                TriggerServerEvent('halyard_busker:stop', 'stopped')
            end
        end
    end
end)

-- Tipping: target (ox_target / qb-target) or a key prompt ---------------------

local function useTarget()
    if Config.Interaction == 'key' then return nil end
    if GetResourceState('ox_target') == 'started' then return 'ox' end
    if GetResourceState('qb-target') == 'started' then return 'qb' end
    return nil
end

local targetMode = useTarget()

local function canTip(entity)
    if IsPedInAnyVehicle(PlayerPedId(), true) then return false end
    local id = serverIdFromPed(entity)
    return id ~= nil and isPerforming(id)
end

local function tipEntity(entity)
    local id = serverIdFromPed(entity)
    if id then CreateThread(function() openTipMenu(id) end) end
end

if targetMode == 'ox' then
    exports.ox_target:addGlobalPlayer({
        {
            name = 'halyard_busker_tip',
            icon = 'fa-solid fa-guitar',
            label = L('target_tip'),
            distance = Config.TipDistance,
            canInteract = canTip,
            onSelect = function(data) tipEntity(data.entity) end,
        },
    })
elseif targetMode == 'qb' then
    exports['qb-target']:AddGlobalPlayer({
        options = {
            {
                icon = 'fas fa-guitar',
                label = L('target_tip'),
                canInteract = canTip,
                action = tipEntity,
            },
        },
        distance = Config.TipDistance,
    })
else
    AddTextEntry('HALYARD_BUSKER_TIP', L('help_tip'))

    -- Sleeps for up to 1.5 s when nobody performs nearby; runs every frame only
    -- while the player stands within tipping distance of a performer.
    CreateThread(function()
        while true do
            local sleep = 1500
            if next(buskers) and not menuOpen then
                local myPed = PlayerPedId()
                local myPos = GetEntityCoords(myPed)
                local me = PlayerId()
                local nearestId, nearestDist = nil, math.huge
                for sid in pairs(buskers) do
                    local player = GetPlayerFromServerId(tonumber(sid))
                    if player ~= -1 and player ~= me then
                        local d = #(myPos - GetEntityCoords(GetPlayerPed(player)))
                        if d < nearestDist then nearestId, nearestDist = tonumber(sid), d end
                    end
                end

                if nearestDist <= Config.TipDistance and not IsPedInAnyVehicle(myPed, true) then
                    sleep = 0
                    BeginTextCommandDisplayHelp('HALYARD_BUSKER_TIP')
                    EndTextCommandDisplayHelp(0, false, false, -1)
                    if IsControlJustReleased(0, Config.TipKey) then
                        CreateThread(function() openTipMenu(nearestId) end)
                    end
                elseif nearestDist <= 20.0 then
                    sleep = 250
                else
                    sleep = 1000
                end
            end
            Wait(sleep)
        end
    end)
end

-- Blips ---------------------------------------------------------------------

CreateThread(function()
    for _, spot in ipairs(Config.Spots) do
        if spot.blip then
            local blip = AddBlipForCoord(spot.coords.x, spot.coords.y, spot.coords.z)
            SetBlipSprite(blip, Config.Blip.sprite)
            SetBlipColour(blip, Config.Blip.colour)
            SetBlipScale(blip, Config.Blip.scale)
            SetBlipAsShortRange(blip, true)
            BeginTextCommandSetBlipName('STRING')
            AddTextComponentSubstringPlayerName(L('blip_name'))
            EndTextCommandSetBlipName(blip)
            blips[#blips + 1] = blip
        end
    end
end)

-- Cleanup on restart: stop the animation, remove the prop, blips and target options --

AddEventHandler('onResourceStop', function(name)
    if name ~= RESOURCE then return end
    if myPerformance then stopAnimation(myPerformance, nil) end
    deleteProp()
    for _, blip in ipairs(blips) do RemoveBlip(blip) end
    if targetMode == 'ox' then
        exports.ox_target:removeGlobalPlayer('halyard_busker_tip')
    elseif targetMode == 'qb' then
        exports['qb-target']:RemoveGlobalPlayer(L('target_tip'))
    end
end)
