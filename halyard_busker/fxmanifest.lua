fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'halyard_busker'
author 'Halyard Studio'
description 'Street performing for roleplay servers: perform at busking spots, passers-by tip. ESX, QBCore and Qbox via halyard_core.'
version '1.0.5'

dependency 'halyard_core'

shared_scripts {
    'config.lua',
    'shared/locale.lua',
    'locales/*.lua',
}

server_scripts {
    'server/main.lua',
    'server/version.lua',
}

client_scripts {
    'client/main.lua',
}
