-- Copyright (C) 2026 Brimvark Studio, GPL-3.0-only
-- Indicators are a local effect in GTA, so the server tells everyone nearby about them.
local last = {}

RegisterNetEvent('brim_hud:indicators', function(signal)
    local player = source
    if signal ~= 0 and signal ~= 1 and signal ~= 2 then return end

    local now = GetGameTimer()
    if last[player] and now - last[player] < 100 then return end
    last[player] = now

    local ped = GetPlayerPed(player)
    local vehicle = ped ~= 0 and GetVehiclePedIsIn(ped, false) or 0
    if vehicle == 0 or GetPedInVehicleSeat(vehicle, -1) ~= ped then return end
    Entity(vehicle).state:set('brimIndicators', signal, true)
end)

AddEventHandler('playerDropped', function() last[source] = nil end)
