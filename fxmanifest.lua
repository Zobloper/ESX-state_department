fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'state_department'
author 'Built for Zobeir'
description 'U.S. State Department - issue American passports (ESX + ox)'
version '1.0.0'

shared_script '@ox_lib/init.lua'

shared_scripts {
    'config.lua'
}

client_scripts {
    'client.lua'
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server.lua'
}

ui_page 'html/index.html'

files {
    'html/index.html',
    'html/style.css',
    'html/script.js'
}

dependencies {
    'es_extended',
    'ox_lib',
    'ox_inventory',
    'oxmysql'
}
