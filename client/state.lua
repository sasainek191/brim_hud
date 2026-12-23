-- Copyright (C) 2026 Brimvark Studio, GPL-3.0-only
-- Player data filled in by the framework bridge, and the only door to the UI.
Player = { loaded = false }

local sent = {}
local ready = false

--- Sends only the keys that changed since the last call. Use false instead of nil to clear a value.
function Push(group, data)
    if not ready then return end
    local known = sent[group]
    if not known then known = {}; sent[group] = known end

    local changed
    for key, value in pairs(data) do
        if known[key] ~= value then
            known[key] = value
            changed = changed or {}
            changed[key] = value
        end
    end
    if changed then SendNUIMessage({ type = group, data = changed }) end
end

--- One-off message without caching.
function Emit(kind, data)
    if ready then SendNUIMessage({ type = kind, data = data }) end
end

function UiReady()
    ready = true
    sent = {}
end

function IsUiReady()
    return ready
end

function Percent(value)
    value = tonumber(value) or 0
    if value ~= value or value < 0 then return 0 end
    if value > 100 then return 100 end
    return math.floor(value + 0.5)
end

--- Natives return 1 or false in Lua.
function Bool(value)
    return value == true or value == 1
end
