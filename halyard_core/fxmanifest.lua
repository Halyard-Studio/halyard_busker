fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'halyard_core'
author 'Halyard Studio'
description 'Shared core for Halyard resources: framework bridge (ESX, QBCore, Qbox), inventory bridge (ox, qs, qb, ps, ESX), notifications, menus, config and locales'
version '0.3.1'

ui_page 'html/index.html'

files {
    'html/index.html',
    'html/style.css',
    'html/app.js',
}

shared_scripts {
    'config.lua',
    'shared/locale.lua',
    'locales/*.lua',
    'shared/framework.lua',
}

server_scripts {
    'bridge/server.lua',
    'bridge/inventory.lua',
    'server/dependents.lua',
}

client_scripts {
    'client/ui.lua',
    'bridge/client.lua',
}
