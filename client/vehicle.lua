-- Copyright (C) 2026 Brimvark Studio, GPL-3.0-only
-- Runs only while the player sits in a vehicle or hangs on a parachute.
local kinds = { [8] = 'bike', [13] = 'bicycle', [14] = 'boat', [15] = 'heli', [16] = 'plane', [21] = 'train' }
local flying = { heli = true, plane = true, parachute = true }
local current = 0

local function models(names)
    local set = {}
    for _, name in ipairs(names) do set[joaat(name)] = true end
    return set
end
local submarines = models({ 'submersible', 'submersible2', 'avisa', 'kosatka' })
local electric = models(Config.Electric)

local function kindOf(vehicle)
    if submarines[GetEntityModel(vehicle)] or Bool(IsVehicleInSubmarineMode(vehicle)) then return 'submarine' end
    return kinds[GetVehicleClass(vehicle)] or 'car'
end

local function gear(vehicle, speed)
    local value = GetVehicleCurrentGear(vehicle)
    if value > 0 then return tostring(value) end
    return speed > 1 and 'R' or 'N'
end

--- up, down or retracted landing gear, false when the plane has a fixed one
local function landingGear(vehicle)
    if not Bool(GetVehicleHasLandingGear(vehicle)) then return false end
    local state = GetLandingGearState(vehicle)
    return state == 0 and 'down' or state == 4 and 'up' or state == 5 and 'broken' or 'moving'
end

--- Values that do not need 16 updates a second.
local function slow(vehicle, data)
    local kind = kindOf(vehicle)
    data.kind = kind
    if kind == 'bicycle' or kind == 'train' then return kind end

    local _, lights, high = GetVehicleLightsState(vehicle)
    local signal = GetVehicleIndicatorLights(vehicle)
    local fuel, health = Percent(Config.GetFuel(vehicle)), Percent(GetVehicleEngineHealth(vehicle) / 10)
    data.fuel, data.fuelLow = fuel, fuel <= Config.LowFuel
    data.electric = electric[GetEntityModel(vehicle)] == true
    data.engine, data.engineLow = Bool(GetIsVehicleEngineRunning(vehicle)), health <= Config.LowEngine
    data.lights = Bool(high) and 2 or Bool(lights) and 1 or 0
    data.left = signal == 1 or signal == 3
    data.right = signal == 2 or signal == 3
    data.locked = GetVehicleDoorLockStatus(vehicle) >= 2
    data.hasBelt, data.belt = Seatbelt.fits(vehicle), Seatbelt.active()
    if kind == 'plane' then data.wheels = landingGear(vehicle) end
    if kind == 'boat' then data.anchor = Bool(IsBoatAnchored(vehicle)) end
    return kind
end

--- A ped under an open canopy is attached to it and has no speed of its own, so it is measured from the distance travelled.
local function measure(entity)
    local from, since, speed, climb = GetEntityCoords(entity), GetGameTimer(), 0.0, 0.0
    return function()
        local passed = (GetGameTimer() - since) / 1000
        if passed >= 0.25 then
            local to = GetEntityCoords(entity)
            local x, y, z = to.x - from.x, to.y - from.y, to.z - from.z
            speed, climb = math.sqrt(x * x + y * y + z * z) / passed, z / passed
            from, since = to, GetGameTimer()
        end
        return speed, climb
    end
end

local function loop(entity, parachute)
    local kind = parachute and 'parachute' or kindOf(entity)
    local tick = 0
    local travelled = parachute and measure(entity)
    Push('vehicle', { on = true, kind = kind })

    while current == entity and DoesEntityExist(entity) do
        if Hud.visible then
            local factor = Settings.data.unit == 'mph' and 2.236936 or 3.6
            local metres, climb
            if travelled then metres, climb = travelled() else metres = GetEntitySpeed(entity) end
            local speed = math.floor(metres * factor + 0.5)
            local data = { speed = speed }

            if not parachute then
                if tick % 5 == 0 then kind = slow(entity, data) end
                local running = Bool(GetIsVehicleEngineRunning(entity))
                data.rpm = running and math.floor(GetVehicleCurrentRpm(entity) * 50 + 0.5) * 2 or 0
                if kind == 'car' or kind == 'bike' then data.gear = gear(entity, speed) end
            end
            if flying[kind] then
                data.height = math.max(0, math.floor(GetEntityHeightAboveGround(entity) + 0.5))
            elseif kind == 'submarine' then
                data.height = math.max(0, math.floor(0.5 - GetEntityCoords(entity).z))      -- the sea level is 0
            end
            if data.height then
                climb = climb or GetEntityVelocity(entity).z
                data.trend = climb > 1.0 and 1 or climb < -1.0 and -1 or 0
            end
            Push('vehicle', data)
        end
        tick = tick + 1
        Wait(Config.Refresh.vehicle)
    end
end

--- Returns what the player rides: a vehicle, their own ped while parachuting, or 0.
local function ride(ped)
    local vehicle = GetVehiclePedIsIn(ped, false)
    if vehicle ~= 0 then return vehicle, false end
    local state = GetPedParachuteState(ped)
    if state == 1 or state == 2 or Bool(IsPedInParachuteFreeFall(ped)) then return ped, true end
    return 0, false
end

function UpdateVehicle(ped)
    local entity, parachute = ride(ped)
    if entity == current then return entity end
    current = entity
    Seatbelt.reset()
    if entity == 0 then
        Push('vehicle', { on = false })
    else
        CreateThread(function() loop(entity, parachute) end)
    end
    return entity
end

--- After the UI reloads the running loop has to announce the vehicle again.
function ForgetVehicle()
    current = 0
end
