-- Copyright (C) 2026 Brimvark Studio, GPL-3.0-only
if not Config.Indicators.enabled then return end

local OFF, LEFT, RIGHT = 0, 1, 2
local none = { [13] = true, [14] = true, [15] = true, [16] = true, [21] = true }    -- bicycles, boats, aircraft, trains
local nextToggle = 0

local function apply(vehicle, signal)
    SetVehicleIndicatorLights(vehicle, 1, signal == LEFT)
    SetVehicleIndicatorLights(vehicle, 0, signal == RIGHT)
end

local function toggle(side)
    local ped = PlayerPedId()
    local vehicle = GetVehiclePedIsIn(ped, false)
    if vehicle == 0 or IsPauseMenuActive() or none[GetVehicleClass(vehicle)] then return end
    if GetPedInVehicleSeat(vehicle, -1) ~= ped or GetGameTimer() < nextToggle then return end
    nextToggle = GetGameTimer() + 150

    local signal = GetVehicleIndicatorLights(vehicle) == side and OFF or side
    apply(vehicle, signal)
    Push('vehicle', { left = signal == LEFT, right = signal == RIGHT })
    TriggerServerEvent('brim_hud:indicators', signal)
end

for name, side in pairs({ left = LEFT, right = RIGHT }) do
    RegisterCommand('+brim_' .. name, function() toggle(side) end, false)
    RegisterCommand('-brim_' .. name, function() end, false)
    RegisterKeyMapping('+brim_' .. name, L('key_' .. name), 'keyboard', Config.Indicators[name])
end

AddStateBagChangeHandler('brimIndicators', nil, function(bag, _, signal)
    if type(signal) ~= 'number' then return end
    CreateThread(function()
        for _ = 1, 20 do            -- the vehicle may still be loading in
            local vehicle = GetEntityFromStateBagName(bag)
            if vehicle ~= 0 then return apply(vehicle, signal) end
            Wait(100)
        end
    end)
end)
