fx_version 'cerulean'

game 'gta5'

author 'Thoraz'

description 'Advance lib which has so much module to handle activity'

ui_page 'ui/dist/index.html'

shared_scripts {
    'shared/import.lua',
    'init.lua',
    'modules/**/shared.lua'
}

client_scripts {
    'client/main.lua',
    'interface/nui.lua',
    'interface/**/client.lua',
    'modules/**/client.lua',
    'framework/**/client.lua',
    'client/jobdata_manager.lua',
    'integration/**/client.lua'
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'modules/**/server.lua',
    'framework/**/server.lua',
    'integration/**/server.lua',
    'interface/**/server.lua',
    'server/main.lua',
    'server/loader.lua',
    'server/info.js'
}

files {
    'init.lua',
    'shared/config.lua',
    'shared/jobdata.lua',
    'ui/dist/**/*',
    'ui/images/**/*'
}