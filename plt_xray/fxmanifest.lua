fx_version 'cerulean'
game 'gta5'
lua54 'yes'

description 'EMS X-Ray Computer - 3D NUI'
author 'Pluto Dev'
version '1.0.0'

shared_scripts {
    'config.lua',
}

client_scripts {
    'client/lib_3dnui.lua',
    'client/main.lua',
}

server_scripts {
    'server/main.lua',
}

ui_page 'ui/index.html'

files {
    'ui/index.html',
    'ui/style.css',
    'ui/app.js',
    'assets/cursor.png',
    'assets/head-healthy.png',
    'assets/head-broken.png',
    'assets/chest-healthy.png',
    'assets/chest-broken.png',
    'assets/left-hand-healthy.png',
    'assets/left-hand-broken.png',
    'assets/right-hand-healthy.png',
    'assets/right-hand-broken.png',
    'assets/left-leg-healthy.png',
    'assets/left-leg-broken.png',
    'assets/right-leg-healthy.png',
    'assets/right-leg-broken.png',
}

dependencies {
    'es_extended',
    'plt_ambulance_job',
    '/assetpacks',
}

escrow_ignore {
    'config.lua',
}
