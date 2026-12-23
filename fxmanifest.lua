-- Copyright (C) 2026 Brimvark Studio, GPL-3.0-only
fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'brim_hud'
author 'Brimvark Studio'
description 'Free roleplay HUD for Qbox, QBCore, ESX and standalone servers'
version '1.0.0'
license 'GPL-3.0-only'

ui_page 'web/index.html'
nui_callback_strict_mode 'true'

client_scripts {
    'config.lua',
    'client/locale.lua',
    'client/state.lua',
    'client/settings.lua',
    'client/bridge.lua',
    'client/voice.lua',
    'client/seatbelt.lua',
    'client/indicators.lua',
    'client/vehicle.lua',
    'client/main.lua',
}

server_script 'server/main.lua'

files {
    'locales/*.json',
    'web/index.html',
    'web/*.css',
    'web/*.js',
    'web/fonts/*',
    'web/sounds/*.ogg',
}
