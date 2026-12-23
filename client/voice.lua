-- Copyright (C) 2026 Brimvark Studio, GPL-3.0-only
-- Every voice script reports its state differently. They all end up in this table.
local voice = { index = 2, count = 3, talking = false, radio = false, muted = false }
local serverId = GetPlayerServerId(PlayerId())

local function range(index, count)
    index, count = tonumber(index), tonumber(count)
    if count and count >= 1 then voice.count = math.floor(count) end
    if index and index >= 1 then voice.index = math.floor(index) end
end

--- Finds the step for a distance. Both kinds of Lua and JS lists work.
local function rangeFromList(distance, list)
    distance = tonumber(distance)
    if not distance or type(list) ~= 'table' then return end
    local index, count = 0, 0
    for _, step in pairs(list) do
        count = count + 1
        if tonumber(step) and tonumber(step) <= distance + 0.01 then index = index + 1 end
    end
    range(math.max(1, index), count)
end

---------------------------------------------------------------- pma-voice (the range is in the `proximity` state bag)
RegisterNetEvent('pma-voice:radioActive', function(active) voice.radio = active == true end)

---------------------------------------------------------------- SaltyChat (index counts from 0)
AddEventHandler('SaltyChat_VoiceRangeChanged', function(_, index, count) range((tonumber(index) or -1) + 1, count) end)
AddEventHandler('SaltyChat_TalkStateChanged', function(talking) voice.talking = talking == true end)
AddEventHandler('SaltyChat_MicStateChanged', function(muted) voice.muted = muted == true end)
AddEventHandler('SaltyChat_RadioTrafficStateChanged', function(_, primary, _, secondary)
    voice.radio = primary == true or secondary == true
end)

---------------------------------------------------------------- YACA
local yacaRanges
local function yacaRange(distance)
    if not yacaRanges then
        local ok, list = pcall(function() return exports['yaca-voice']:getVoiceRanges() end)
        yacaRanges = ok and list or nil
    end
    rangeFromList(distance, yacaRanges)
end
AddEventHandler('yaca:external:voiceRangeUpdate', yacaRange)
AddEventHandler('yaca:external:isTalking', function(talking) voice.talking = talking == true end)
AddEventHandler('yaca:external:isRadioTalking', function(talking) voice.radio = talking == true end)
AddEventHandler('yaca:external:microphoneMuteStateChanged', function(muted) voice.muted = muted == true end)

---------------------------------------------------------------- mumble-voip
RegisterNetEvent('mumble:SetVoiceData', function(player, key, value)
    if player ~= serverId then return end
    if key == 'mode' then range(value) elseif key == 'radioActive' then voice.radio = value == true end
end)

---------------------------------------------------------------- TokoVOIP has no events, so it is asked while it runs
local tokoOrder = { 2, 1, 3 }       -- its modes are normal, whisper, shout
local function askToko()
    if GetResourceState('tokovoip_script') ~= 'started' then return end
    pcall(function()
        local toko = exports.tokovoip_script
        range(tokoOrder[toko:getPlayerData(serverId, 'voip:mode')])
        voice.talking = toko:getPlayerData(serverId, 'voip:talking') == 1
        voice.radio = toko:getPlayerData(serverId, 'radio:talking') == true
    end)
end

--- Called once the player is loaded, for scripts that already sent their first event before the HUD started.
function InitVoice()
    TriggerEvent('pma-voice:settingsCallback', function(cfg)
        if type(cfg) == 'table' and type(cfg.voiceModes) == 'table' then range(nil, #cfg.voiceModes) end
    end)
    if GetResourceState('yaca-voice') == 'started' then
        pcall(function() yacaRange(exports['yaca-voice']:getVoiceRange()) end)
    end
end

function VoiceStatus()
    askToko()
    local proximity = LocalPlayer.state.proximity
    if type(proximity) == 'table' then range(proximity.index) end
    return {
        range = math.min(voice.index, voice.count),
        ranges = voice.count,
        talking = voice.talking or Bool(NetworkIsPlayerTalking(PlayerId())),
        radio = voice.radio,
        muted = voice.muted,
    }
end

-- For any other voice script: exports.brim_hud:setVoice({ range = 2, ranges = 3, talking = true, radio = false, muted = false })
exports('setVoice', function(data)
    if type(data) ~= 'table' then return false end
    range(data.range, data.ranges)
    for _, key in ipairs({ 'talking', 'radio', 'muted' }) do
        if data[key] ~= nil then voice[key] = data[key] == true end
    end
    return true
end)
