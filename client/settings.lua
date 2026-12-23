-- Copyright (C) 2026 Brimvark Studio, GPL-3.0-only
Settings = {}

local KEY = 'settings:v1'
local choices = {
    accent = { mint = true, sky = true, violet = true, rose = true, amber = true, white = true },
    unit = { kmh = true, mph = true },
    minimap = { vehicle = true, always = true, never = true },
}

--- Takes only known, valid values, so a broken save can never break the HUD.
local function sanitize(input)
    local base = Config.Defaults
    local out = { show = {}, layout = {} }
    input = type(input) == 'table' and input or {}

    for key, allowed in pairs(choices) do
        out[key] = allowed[input[key]] and input[key] or base[key]
    end
    if not out.minimap or not Config.Minimap.playersCanChange then out.minimap = Config.Minimap.show end
    for _, key in ipairs({ 'numbers', 'autohide', 'privacy' }) do
        if type(input[key]) == 'boolean' then out[key] = input[key] else out[key] = base[key] end
    end
    out.scale = math.floor(math.min(130, math.max(70, tonumber(input.scale) or base.scale)))

    local show = type(input.show) == 'table' and input.show or {}
    local layout = type(input.layout) == 'table' and input.layout or {}
    for key, default in pairs(base.show) do
        if type(show[key]) == 'boolean' then out.show[key] = show[key] else out.show[key] = default end
        local spot = layout[key]
        if type(spot) == 'table' and tonumber(spot.x) and tonumber(spot.y) then
            out.layout[key] = {
                x = math.min(100, math.max(0, spot.x + 0.0)),
                y = math.min(100, math.max(0, spot.y + 0.0)),
            }
        end
    end
    return out
end

local function read()
    local raw = GetResourceKvpString(KEY)
    local ok, data = pcall(json.decode, raw or '{}')
    Settings.data = sanitize(ok and data)
end

function Settings.save(data)
    Settings.data = sanitize(data)
    SetResourceKvp(KEY, json.encode(Settings.data))
end

function Settings.reset()
    DeleteResourceKvp(KEY)
    Settings.data = sanitize()
end

read()
