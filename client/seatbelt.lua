-- Copyright (C) 2026 Brimvark Studio, GPL-3.0-only
Seatbelt = { on = false }

local others = { 'qbx_seatbelt', 'qb-smallresources', 'esx_cruisecontrol', 'jim-mechanic', 'seatbelt' }
local FLY_THROUGH_WINDSCREEN = 32
local EXIT, SHUFFLE = 75, 104         -- controls
local locked = false

local function builtIn()
    if Config.Seatbelt.builtIn ~= 'auto' then return Config.Seatbelt.builtIn end
    for _, resource in ipairs(others) do
        local state = GetResourceState(resource)
        if state == 'started' or state == 'starting' then return false end
    end
    return true
end

--- Bikes, bicycles, boats and aircraft have no belt.
function Seatbelt.fits(vehicle)
    local class = GetVehicleClass(vehicle)
    return class ~= 8 and class ~= 13 and class ~= 14 and class ~= 15 and class ~= 16 and class ~= 21
end

--- A buckled player cannot get out or jump out until they unbuckle. Trying it shows a hint.
local function lockExit()
    if locked or not Config.Seatbelt.lockExit then return end
    locked = true
    CreateThread(function()
        while Seatbelt.on do
            DisableControlAction(0, EXIT, true)
            DisableControlAction(0, SHUFFLE, true)
            if Bool(IsDisabledControlJustPressed(0, EXIT)) then Emit('beltHint', {}) end
            Wait(0)
        end
        locked = false
    end)
end

local function set(on)
    Seatbelt.on = on == true
    if Seatbelt.builtIn then
        SetPedConfigFlag(PlayerPedId(), FLY_THROUGH_WINDSCREEN, not Seatbelt.on)
        if Seatbelt.on then lockExit() end
    end
end

function Seatbelt.reset()
    if Seatbelt.on then set(false) end
end

--- Called once the player is loaded, when every other resource is known.
function Seatbelt.init()
    if Seatbelt.builtIn ~= nil then return end
    Seatbelt.builtIn = builtIn()

    if Seatbelt.builtIn then
        RegisterCommand('+brim_seatbelt', function()
            local vehicle = GetVehiclePedIsIn(PlayerPedId(), false)
            if vehicle == 0 or IsPauseMenuActive() or not Seatbelt.fits(vehicle) then return end
            set(not Seatbelt.on)
            if Config.Seatbelt.sound > 0 then
                Emit('sound', { name = Seatbelt.on and 'belt-on' or 'belt-off', volume = Config.Seatbelt.sound })
            end
        end, false)
        RegisterCommand('-brim_seatbelt', function() end, false)
        RegisterKeyMapping('+brim_seatbelt', L('key_seatbelt'), 'keyboard', Config.Seatbelt.key)
    else
        -- qb-smallresources sends the new state, older versions and qbx_seatbelt only say that it changed
        RegisterNetEvent('seatbelt:client:ToggleSeatbelt', function(on)
            if type(on) == 'boolean' then
                Seatbelt.on = on
            elseif GetResourceState('qbx_seatbelt') ~= 'started' then
                Seatbelt.on = not Seatbelt.on
            end
        end)
    end
end

function Seatbelt.active()
    if Seatbelt.on then return true end
    if Seatbelt.builtIn then return false end
    if GetResourceState('esx_cruisecontrol') == 'started' then
        local ok, on = pcall(function() return exports.esx_cruisecontrol:isSeatbeltOn() end)
        return ok and on == true
    end
    local state = LocalPlayer.state
    return state.seatbelt == true or state.harness == true
end

exports('setSeatbelt', function(on) set(on) end)
exports('isSeatbeltOn', function() return Seatbelt.active() end)
