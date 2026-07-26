return {
    DISCORD_API_URL = "https://discord.com/api/v9",

    botToken = '',
    guildId = '1133800043669885041',
    databaseString = {
        interfaice_wait =
            'SELECT * FROM tg_lib WHERE identifier = ?',
    
        interfaice_create =
            'INSERT INTO tg_lib (identifier) VALUES (?)',
    
        interfaice_update =
            'UPDATE tg_lib SET notification_settings = ?, listmenu_position = ?, contextmenu_position = ?, textui_settings = ? WHERE identifier = ?',
    
        istableExist =
            'SELECT COUNT(*) AS count FROM information_schema.tables WHERE table_schema = DATABASE() AND table_name = ?',
        
        banned_wait =
            'SELECT * FROM tg_banned_players WHERE license = ?',
    },
    usersAsAdmin = {
        ['discord:869838160841019402'] = 'admin'
    }
}