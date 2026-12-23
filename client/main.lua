-- Copyright (C) 2026 Brimvark Studio, GPL-3.0-only
Hud = { visible = false }

local hidden, cinema, menuOpen = false, false, false
local mapReady, started = false, false
local bars                          -- minimap scaleform, used to hide the GTA health bar

---------------------------------------------------------------- minimap
--- Screen position of the minimap in percent, so the tiles line up at every resolution and safezone.
local function mapArea()
    local aspect = GetAspectRatio(false)
    local edge = math.abs(GetSafeZoneSize() - 1.0) * 0.5
    local offset = 0.0
    if aspect > 2.0 then            -- the map stays on the centre 16:9 area of ultrawide screens
        offset = (1.0 - (16 / 9) / aspect) / 2
        edge = edge * ((16 / 9) / aspect)
    end
    local safeY = math.abs(GetSafeZoneSize() - 1.0) * 0.5
    return {
        left = (offset + edge) * 100,
        bottom = safeY * 100,
        width = 100 / (4 * aspect),
        height = 100 / 5.674,
    }
end

--- GTA sometimes shows only an empty grey map after joining. Switching the big map on and off makes it load.
local function wakeMap()
    if mapReady then return end
    mapReady = true
    CreateThread(function()
        for _ = 1, 2 do
            SetBigmapActive(true, false)
            Wait(50)
            SetBigmapActive(false, false)
            Wait(2000)
        end
    end)
end

local function applyMap(show)
    if show then wakeMap() end
    if Bool(IsRadarHidden()) == show then DisplayRadar(show) end
    if show then
        if not bars then bars = RequestScaleformMovie('minimap') end
        if HasScaleformMovieLoaded(bars) then
            BeginScaleformMovieMethod(bars, 'SETUP_HEALTH_ARMOUR')
            ScaleformMovieMethodAddParamInt(3)
            EndScaleformMovieMethod()
        end
    end
end

local function wantsMap(vehicle)
    local mode = Settings.data.minimap
    return Hud.visible and (mode == 'always' or (mode == 'vehicle' and vehicle ~= 0))
end

---------------------------------------------------------------- status
local function status(ped)
    local player = PlayerId()
    local maxHealth = GetEntityMaxHealth(ped) - 100
    local dead = IsEntityDead(ped)
    local underwater = IsPedSwimmingUnderWater(ped)
    local maxArmour = GetPlayerMaxArmour(player)

    Push('status', {
        health = dead and 0 or Percent((GetEntityHealth(ped) - 100) / math.max(1, maxHealth) * 100),
        armor = Percent(GetPedArmour(ped) / math.max(1, maxArmour) * 100),
        stamina = Percent(100 - GetPlayerSprintStaminaRemaining(player)),
        oxygen = underwater and Percent(GetPlayerUnderwaterTimeRemaining(player) * 10) or 100,
        hunger = Player.hunger or false,
        thirst = Player.thirst or false,
        stress = Player.stress or false,
    })
    Push('status', VoiceStatus())
end

local function info()
    Push('info', {
        id = GetPlayerServerId(PlayerId()),
        cash = Player.cash or false,
        bank = Player.bank or false,
        job = Player.job or false,
        grade = Player.grade or false,
    })
end

---------------------------------------------------------------- compass
local function location(ped)
    local pos = GetEntityCoords(ped)
    local street, crossing = GetStreetNameAtCoord(pos.x, pos.y, pos.z)
    Push('compass', {
        street = GetStreetNameFromHashKey(street),
        crossing = crossing ~= 0 and GetStreetNameFromHashKey(crossing) or false,
        zone = GetLabelText(GetNameOfZone(pos.x, pos.y, pos.z)),
    })
end

CreateThread(function()
    local tick = 0
    while true do
        local on = Hud.visible and Settings.data.show.compass and (Config.Compass.onFoot or Hud.vehicle)
        if on then
            Push('compass', { on = true, heading = math.floor((360 - GetGameplayCamRot(0).z) % 360) })
            if tick % 10 == 0 then location(PlayerPedId()) end
            tick = tick + 1
            Wait(100)
        else
            Push('compass', { on = false })
            tick = 0
            Wait(400)
        end
    end
end)

---------------------------------------------------------------- main loop
CreateThread(function()
    -- move the GTA cash, area, street and vehicle names off screen once instead of hiding them every frame
    for _, component in ipairs({ 3, 4, 6, 7, 8, 9, 13 }) do
        SetHudComponentPosition(component, 10.0, 10.0)
    end

    while true do
        if IsUiReady() then
            local ped = PlayerPedId()
            Hud.visible = Player.loaded and not hidden and not cinema
                and not IsPauseMenuActive() and not IsScreenFadedOut() and not IsCutsceneActive()

            if Player.loaded and not started then
                started = true
                Seatbelt.init()
                InitVoice()
            end
            local vehicle = UpdateVehicle(ped)
            Hud.vehicle = vehicle ~= 0
            local map = wantsMap(vehicle)
            applyMap(map)

            Push('view', { visible = Hud.visible, cinema = cinema and not IsPauseMenuActive(), map = map })
            Push('map', mapArea())
            if Hud.visible then
                status(ped)
                info()
            end
        end
        Wait(Config.Refresh.status)
    end
end)

---------------------------------------------------------------- UI
local function open(show)
    menuOpen = show
    SetNuiFocus(show, show)
    Emit('menu', { open = show })
end

RegisterNUICallback('ready', function(_, cb)
    UiReady()
    ForgetVehicle()
    cb({
        locale = Locale.name,
        strings = Locale.strings,
        settings = Settings.data,
        status = Config.Status,
        currency = Config.Currency,
        server = Config.ServerName,
        minimapChoice = Config.Minimap.playersCanChange,
    })
end)

RegisterNUICallback('save', function(data, cb)
    Settings.save(data)
    cb(Settings.data)
end)

RegisterNUICallback('reset', function(_, cb)
    Settings.reset()
    cb(Settings.data)
end)

RegisterNUICallback('close', function(_, cb)
    open(false)
    cb({})
end)

RegisterCommand(Config.Commands.settings, function()
    if Player.loaded and not menuOpen and not IsPauseMenuActive() then open(true) end
end, false)

RegisterCommand(Config.Commands.cinema, function() cinema = not cinema end, false)

if Config.SettingsKey ~= '' then
    RegisterKeyMapping(Config.Commands.settings, L('key_settings'), 'keyboard', Config.SettingsKey)
end

exports('setVisible', function(show) hidden = show == false end)
exports('isVisible', function() return Hud.visible end)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    if menuOpen then SetNuiFocus(false, false) end
    if Seatbelt.builtIn then SetPedConfigFlag(PlayerPedId(), 32, true) end
    DisplayRadar(true)
end)
