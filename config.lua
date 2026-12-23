-- Copyright (C) 2026 Brimvark Studio, GPL-3.0-only
Config = {}

-- 'auto' detects qbx_core, qb-core or es_extended. Force one with 'qbox', 'qbcore', 'esx' or 'standalone'.
Config.Framework = 'auto'

-- Language file from /locales. 'auto' reads the convars brim:locale, ox:locale, esx:locale and txAdmin-locale, otherwise English.
Config.Locale = 'auto'

Config.ServerName = ''              -- shown top right, '' hides it

Config.Currency = {
    symbol = '$',
    after = false,                  -- true: "1 250 Kč", false: "$1,250"
}

Config.Commands = {
    settings = 'hud',               -- opens the settings menu
    cinema = 'cinema',              -- black bars, everything else hidden
}
Config.SettingsKey = ''             -- optional default key, e.g. 'F7'. Players can rebind it in GTA settings.

-- Status tiles, left to right. Remove a line to remove a tile.
-- hide: 'empty' hides the tile at 0, 'full' at 100 (only while the player keeps auto-hide on).
-- low: warning colour at or below this number. high: the same for values that are bad when they rise.
Config.Status = {
    { name = 'voice' },
    { name = 'health',  low = 25 },
    { name = 'armor',   hide = 'empty' },
    { name = 'hunger',  low = 20 },
    { name = 'thirst',  low = 20 },
    { name = 'stress',  high = 75, hide = 'empty' },
    { name = 'stamina', low = 20, hide = 'full' },
    { name = 'oxygen',  low = 35, hide = 'full' },
}

-- Milliseconds between updates. Values are only sent to the UI when they change.
Config.Refresh = {
    status = 250,
    vehicle = 60,
}

Config.Minimap = {
    show = 'vehicle',               -- vehicle, always, never
    playersCanChange = true,        -- false: hidden from /hud, everyone gets the value above
}

Config.Compass = {
    onFoot = false,                 -- true: visible on foot as well
}

-- 'auto' uses the built-in seatbelt only when no other seatbelt script runs.
-- true always uses it, false only displays state from other scripts.
Config.Seatbelt = {
    builtIn = 'auto',
    key = 'B',
    sound = 0.4,                    -- volume of the built-in belt 0.0-1.0, 0 turns it off
    lockExit = true,                -- belted players have to unbuckle before they can leave or switch seats
}

-- Only the driver can use them, other players see them too. Turn off if another script handles indicators.
Config.Indicators = {
    enabled = true,
    left = 'LEFT',                  -- arrow keys, players can rebind them in the GTA settings
    right = 'RIGHT',
}

-- These show a battery bolt instead of the fuel pump. Add your own electric cars.
Config.Electric = {
    'airtug', 'buffalo5', 'caddy', 'caddy2', 'caddy3', 'coureur', 'cyclone', 'cyclone2', 'envisage', 'imorgon', 'inductor',
    'inductor2', 'iwagen', 'khamelion', 'neon', 'omnisegt', 'pipistrello', 'powersurge', 'raiden', 'surge', 'tezeract', 'virtue',
    'vivanite', 'voltic', 'voltic2',
}

Config.LowFuel = 15                 -- percent
Config.LowEngine = 35               -- percent

-- Return the fuel level in percent. The default works with ox_fuel and every script that keeps the native level in sync.
Config.GetFuel = function(vehicle)
    return Entity(vehicle).state.fuel or GetVehicleFuelLevel(vehicle)
end

-- Defaults for new players. Everyone can change these in the settings menu.
Config.Defaults = {
    accent = 'mint',                -- mint, sky, violet, rose, amber, white
    scale = 100,                    -- 70-130
    unit = 'kmh',                   -- kmh, mph
    numbers = false,                -- show values under the status tiles
    autohide = true,                -- hide tiles that do not matter right now
    privacy = false,                -- hide money and ID, for streamers
    show = { status = true, info = true, compass = true, vehicle = true },
}
