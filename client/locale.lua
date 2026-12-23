-- Copyright (C) 2026 Brimvark Studio, GPL-3.0-only
Locale = {}

local function load(name)
    local raw = LoadResourceFile(GetCurrentResourceName(), ('locales/%s.json'):format(name))
    return raw and json.decode(raw)
end

local name = Config.Locale
if name == 'auto' then
    name = 'en'
    for _, convar in ipairs({ 'brim:locale', 'ox:locale', 'esx:locale', 'txAdmin-locale' }) do
        local value = GetConvar(convar, '')
        if value ~= '' and value ~= 'custom' then name = value break end
    end
end

Locale.name = name
Locale.strings = load('en') or {}

if name ~= 'en' then
    local strings = load(name) or load(name:sub(1, 2))
    if strings then
        for key, value in pairs(strings) do Locale.strings[key] = value end
    else
        Locale.name = 'en'
        print(('^3Locale "%s" was not found, using English.^0'):format(name))
    end
end

function L(key)
    return Locale.strings[key] or key
end
