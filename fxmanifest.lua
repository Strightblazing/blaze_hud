fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'blaze_hud'
author 'Blaze Scriptworks'
description 'Blaze HUD: a cinematic HUD with its own notifications (Qbox and QBCore)'
version '1.1.2'
repository 'Strightblazing/blaze_hud'
license 'GPL-3.0-or-later'

-- Scripts that call exports['element_hud']:... keep working: Blaze HUD answers them.
provide 'element_hud'

dependencies { 'ox_lib', '/onesync' }

shared_scripts { '@ox_lib/init.lua', 'config.lua' }

client_scripts {
    'client/state.lua',
    'client/map.lua',
    'client/data.lua',
    'client/weapon.lua',
    'client/notify.lua',
    'client/menu.lua',
}

server_scripts { 'server/main.lua', 'server/job.lua', 'server/version.lua' }

ui_page 'web/index.html'
files { 'web/index.html', 'web/hud.css', 'web/hud.js', 'web/mask.png' }
