
local table_names = TG.load(TG.resName, 'shared/config.lua').databaseString 
local jobData = TG.load(TG.resName, 'shared/jobdata.lua')
local tables = {
    {
        name = 'tg_lib',
        sql = [[
            CREATE TABLE IF NOT EXISTS `tg_lib` (
                `id` INT AUTO_INCREMENT PRIMARY KEY,
                `identifier` VARCHAR(255) NOT NULL UNIQUE,

                `notification_settings` JSON NOT NULL DEFAULT (
                    JSON_OBJECT(
                        'style',1,
                        'position','right-center'
                    )
                ),

                `listmenu_position` ENUM(
                    'left-top',
                    'left-center',
                    'left-bottom',
                    'right-top',
                    'right-center',
                    'right-bottom',
                    'center'
                ) NOT NULL DEFAULT 'right-center',

                `contextmenu_position` ENUM(
                    'left',
                    'right'
                ) NOT NULL DEFAULT 'right',

                `textui_settings` JSON NOT NULL DEFAULT (
                    JSON_OBJECT(
                        'position','right-center',
                        'style',1
                    )
                )
            );
        ]]
    },
    {
        name = 'tg_banned_players',
        sql = [[ 
            CREATE TABLE IF NOT EXISTS `tg_banned_players` (
                `id` INT(11) NOT NULL AUTO_INCREMENT,
                `admin` VARCHAR(50) DEFAULT NULL,
                `license` VARCHAR(50) DEFAULT NULL,
                `reason` LONGTEXT DEFAULT NULL,
                `permanent` TINYINT(1) DEFAULT 0,
                `created_at` INT(11) DEFAULT NULL,  
                `duration` INT(11) DEFAULT NULL,    
                PRIMARY KEY (`id`)
            );
        ]]
    }
}

CreateThread(function()
    for _, tbl in ipairs(tables) do
        local result = TG.database.isExist(
            'single',
            table_names.istableExist,
            {tbl.name}
        )
        if result.count == 0 then
            TG.database.execute('query', tbl.sql)
            TG.Debug("Create table: " .. tbl.name)
        
        end
    end
end)

TG.commands.add('tg_lib_ui', {
    help = 'to change interface',
}, function(source, args)
    TriggerClientEvent('tg_lib:client:openInterface', source)
end)

TG.commands.add('spawn', {
    help = 'to change interface',
}, function(source, args)
    TG.Inventory.getPlayerInventory(source)
end)

CreateThread(function()
    Wait(2000)

    if not TG.Inventory or not TG.Inventory.RegisterStash then
        print("[TG Jobs] Inventory system not available")
        return
    end

    for jobName, data in pairs(jobData) do
        for stashId, stash in pairs(data.stashes or {}) do
            local identifier = ("%s_%s"):format(jobName, stashId)

            local coords = vec3(
                stash.x,
                stash.y,
                stash.z
            )

            local groups = {
                [jobName] = tonumber(stash.grade) or 0
            }

            TG.Inventory.RegisterStash(
                identifier,
                stash.label or "Job Stash",
                tonumber(stash.slots) or 50,
                tonumber(stash.weight) or 500000,
                false,
                groups,
                coords
            )

            print(("[TG Jobs] Registered stash: %s"):format(identifier))
        end
    end
end)
