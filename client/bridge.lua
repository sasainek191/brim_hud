-- Copyright (C) 2026 Brimvark Studio, GPL-3.0-only
-- Everything framework specific lives here. The rest of the HUD only reads `Player`.
local framework = Config.Framework
local serverId = GetPlayerServerId(PlayerId())

local function running(resource)
    local state = GetResourceState(resource)
    return state == 'started' or state == 'starting'
end

--- On join the framework may start a moment after the HUD, so look for a few seconds before giving up.
local function detect()
    for _ = 1, 50 do
        if running('qbx_core') then return 'qbox' end
        if running('qb-core') then return 'qbcore' end
        if running('es_extended') then return 'esx' end
        Wait(100)
    end
    return 'standalone'
end

local function waitFor(resource)
    while GetResourceState(resource) ~= 'started' do Wait(100) end
end

local function setMoney(account, amount)
    amount = tonumber(amount)
    if not amount or (account ~= 'cash' and account ~= 'bank') then return end
    Player[account] = math.floor(amount)
end

local function setNeeds(hunger, thirst, stress)
    if hunger then Player.hunger = Percent(hunger) end
    if thirst then Player.thirst = Percent(thirst) end
    if stress then Player.stress = Percent(stress) end
end

local function clear()
    for key in pairs(Player) do Player[key] = nil end
    Player.loaded = false
end

---------------------------------------------------------------- Qbox and QBCore
local function applyQb(data)
    if type(data) ~= 'table' or not data.citizenid then return end
    local money, meta, job = data.money or {}, data.metadata or {}, data.job or {}
    setMoney('cash', money.cash)
    setMoney('bank', money.bank)
    setNeeds(meta.hunger, meta.thirst, meta.stress)
    Player.job = job.label
    Player.grade = type(job.grade) == 'table' and job.grade.name or nil
    Player.loaded = true
end

local function startQb()
    local core = framework == 'qbox' and 'qbx_core' or 'qb-core'

    local function fetch()
        if framework == 'qbox' then return exports.qbx_core:GetPlayerData() end
        return exports['qb-core']:GetCoreObject().Functions.GetPlayerData()
    end

    RegisterNetEvent('QBCore:Client:OnPlayerLoaded', function() applyQb(fetch()) end)
    RegisterNetEvent('QBCore:Client:OnPlayerUnload', clear)
    RegisterNetEvent('QBCore:Player:SetPlayerData', function(data)
        -- during character selection data arrives before the player has spawned
        if Player.loaded or LocalPlayer.state.isLoggedIn then applyQb(data) end
    end)
    RegisterNetEvent('hud:client:UpdateNeeds', function(hunger, thirst) setNeeds(hunger, thirst) end)
    RegisterNetEvent('hud:client:UpdateStress', function(stress) setNeeds(nil, nil, stress) end)

    -- Qbox keeps needs in state bags
    for _, key in ipairs({ 'hunger', 'thirst', 'stress' }) do
        AddStateBagChangeHandler(key, ('player:%s'):format(serverId), function(_, _, value)
            if type(value) == 'number' then Player[key] = Percent(value) end
        end)
    end

    waitFor(core)
    if LocalPlayer.state.isLoggedIn then applyQb(fetch()) end
end

---------------------------------------------------------------- ESX
local function startEsx()
    local function setJob(job)
        if type(job) ~= 'table' then return end
        Player.job, Player.grade = job.label, job.grade_label
    end

    local function setAccount(account)
        if type(account) == 'table' then
            setMoney(account.name == 'money' and 'cash' or account.name, account.money)
        end
    end

    local function apply(data)
        if type(data) ~= 'table' then return end
        for _, account in pairs(data.accounts or {}) do setAccount(account) end
        setJob(data.job)
        Player.loaded = true
    end

    RegisterNetEvent('esx:playerLoaded', apply)
    RegisterNetEvent('esx:onPlayerLogout', clear)
    RegisterNetEvent('esx:setAccountMoney', setAccount)
    RegisterNetEvent('esx:setJob', setJob)
    AddEventHandler('esx_status:onTick', function(list)
        for _, status in pairs(list or {}) do
            if status.name == 'hunger' or status.name == 'thirst' or status.name == 'stress' then
                Player[status.name] = Percent(status.percent)
            end
        end
    end)

    waitFor('es_extended')
    local ESX = exports.es_extended:getSharedObject()
    if ESX.IsPlayerLoaded() then apply(ESX.GetPlayerData()) end
end

---------------------------------------------------------------- start
CreateThread(function()
    if framework == 'auto' then framework = detect() end
    if framework == 'qbox' or framework == 'qbcore' then
        startQb()
    elseif framework == 'esx' then
        startEsx()
    else
        while not NetworkIsPlayerActive(PlayerId()) do Wait(200) end
        Player.loaded = true
    end
end)

-- For servers with their own systems: exports.brim_hud:set('hunger', 80)
local writable = { cash = 'n', bank = 'n', job = 's', grade = 's', hunger = 'p', thirst = 'p', stress = 'p' }
exports('set', function(key, value)
    local kind = writable[key]
    if not kind then return false end
    if value == nil then Player[key] = nil
    elseif kind == 'p' then Player[key] = Percent(value)
    elseif kind == 'n' then Player[key] = math.floor(tonumber(value) or 0)
    else Player[key] = tostring(value) end
    return true
end)
