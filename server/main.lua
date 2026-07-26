
local dbString = TG.load(TG.resName, 'shared/config.lua').databaseString 
local BanDuration = {
    ['Hour'] = 3600,
    ['Day'] = 86400,
    ['Week'] = 604800,
    ['Month'] = 2629800
}

RegisterNetEvent('tg_lib:server:nuiReady', function()
    local src = source
    CreateThread(function()
        local identifier = TG.getIdentifier(src, 'license')
        if not identifier then return end
        local existValue = TG.database.isExist('single', dbString.interfaice_wait, {identifier})
        if not existValue then
            TG.database.execute('prepare', dbString.interfaice_create, {identifier})
            existValue = {
                listmenu_position = 'right-center',
                notification_settings = '{"position":"right-top","style":1}',
                contextmenu_position = 'right',
                textui_settings = '{"position":"right-center","style":1}'
            }
        end
        TriggerClientEvent('tg_lib:client:setSettings', src, {
            listmenu = { position = existValue.listmenu_position },
            notification = json.decode(existValue.notification_settings),
            contextmenu = { position = existValue.contextmenu_position},
            textui = json.decode(existValue.textui_settings)
        })
        local noti_settings = json.decode(existValue.notification_settings)
        TriggerClientEvent('tg_lib:client:setNotificationPosition', src, noti_settings.position, noti_settings.style)
        TriggerClientEvent('tg_lib:client:setMenuPosition', src, existValue.listmenu_position)
        local textui_settings = json.decode(existValue.textui_settings)
        TriggerClientEvent('tg_lib:client:setTextUIPosition', src, textui_settings.position, textui_settings.style)
    end)
end)

RegisterNetEvent('playerJoining')
AddEventHandler('playerJoining', function()
    local src = source
    CreateThread(function()
        local identifier = TG.getIdentifier(src, 'license')
        if identifier then
            local isExist = TG.database.isExist('single', dbString.interfaice_wait, {identifier})
            if not isExist then
                TG.database.execute('prepare', dbString.interfaice_create, {identifier}, function(res)
                end)
            end
        end
    end)
end)

RegisterNetEvent('tg_lib:server:saveInterfaceSettings', function(settings)
    local src = source
    local identifier = TG.getIdentifier(src, 'license')
    if not identifier or type(settings) ~= 'table' then return end

    local notification = settings.notification 
    local listmenu = settings.listmenu 
    local contextmenu = settings.contextmenu 
    local textui = settings.textui
    local contextPosition = contextmenu.position

    if contextPosition == 'cursor' then
        contextPosition = 'right'
    end

    TG.database.execute('prepare', dbString.interfaice_update, {
        json.encode({
            position = notification.position ,
            style = notification.style ,
        }),
        listmenu.position ,
        contextPosition ,
        json.encode({
            position = textui.position,
            style = textui.style ,
        }),
        identifier,
    }, function()
        TriggerClientEvent('tg_lib:client:setSettings', src, {
            selected = settings.selected,
            notification = {
                position = notification.position,
                style = notification.style,
            },
            listmenu = {
                position = listmenu.position ,
            },
            contextmenu = {
                position = contextPosition ,
            },
            textui = {
                position = textui.position ,
                style = textui.style ,
            },
        })
    end)
end)

AddEventHandler("playerSpawned", function()
    local src = source
    TriggerEvent('tg_lib:playerJoin', src)
end)

TG.callback.register('tg-lib:hasPermission', function(source, permission)
    return TG.permission.hasPermission(source, permission)
end)

function setBanDuration(ctime, type, duration)
    if type == 'hr' then
        local ltime = BanDuration['Hour']
        return ctime + (ltime*duration)
    elseif type == 'dy' then
        local ltime = BanDuration['Day']
        return ctime + (ltime*duration)
    elseif type == 'wk' then
        local ltime = BanDuration['Week']
        return ctime + (ltime*duration)
    elseif type == 'mh' then
        local ltime = BanDuration['Month']
        return ctime + (ltime*duration)
    end
end

function timeSpliter(time)
    time = tonumber(time) or 0
    if time <= 0 then
        return "00 Hours and 00 Minutes"
    else
        local hours = string.format('%02.f', math.floor(time / 3600))
        local minutes = string.format('%02.f', math.floor(time / 60 - (hours * 60)))
        local seconds = string.format('%02.f', math.floor(time - hours * 3600 - minutes * 60))
        return hours.." Hours and "..minutes.." Minutes"
    end
end

function TG.PermanentBan(src, name, identifier, reason)
    local success = TG.database.isExist('insert', 'INSERT INTO tg_banned_players (admin, license, reason, permanent) VALUES (?,?,?,?)', {
        name, identifier, reason, 1
    })
    if success then
        DropPlayer(src, string.format('You have been banned From server Permanently\nAuthor : %s\nReason : %s', name, reason))
        return true
    else
        return false
    end
end

function TG.PlayerBan(target, type, duration, reason, name)
    local ctime = os.time()
    local cDuration = setBanDuration(ctime, type, duration) or (ctime + 3600 * duration)
    local success = TG.database.isExist('insert', 'INSERT INTO tg_banned_players (admin, license, reason, permanent,created_at, duration) VALUES (?,?,?,0,?,?)', {
        name, TG.getIdentifier(target, 'license'), reason, ctime, cDuration
    })
    if success then
        DropPlayer(target, string.format('you have been banned from server\nAuthor : %s\nReason : %s\nYou Can Rejoin in %s', name, reason, timeSpliter(cDuration - ctime)))
        return true
    else 
        return false
    end
end

AddEventHandler('playerConnecting', function(name, setKickReason, deferrals)
    local src = source
    deferrals.defer()
    Wait(0)
    deferrals.update(string.format('hello %s,Hope you are doing well\nWe are review your entry and we will verify your identity\nPlease wait for response\nIf you are not in whitelist then you will not be able to join the server\nGood luck', name))
    Wait(1500)
    local license = TG.getIdentifier(src, 'license')
    if not license then
        deferrals.done("No license found. Please restart FiveM.")
        return
    end
    local isBanned = TG.database.isExist('single', dbString.banned_wait, {license})
    if not isBanned then
        deferrals.update('Verified your identity, Welcome to server!')
        deferrals.done()
        return 
    end
    local isPermenent = (isBanned.permanent == 1 or isBanned.permanent == true) and true or false
    if isPermenent then
        deferrals.done(string.format('\nHey %s, \nYou are permanently banned From server\nAuthor : %s\nReason : %s', name, isBanned.admin or "Unknown", isBanned.reason or "No reason"))
        return
    else
        local currentTime = os.time()
        local duration = tonumber(isBanned.duration) or 0
        if currentTime >= duration then
            TG.database.execute('prepare', 'DELETE FROM tg_banned_players WHERE license = ?', {license}, function()
                deferrals.update('Verified your identity, Welcome to server!')
                deferrals.done()
            end)
            return
        else
            local secondsRemaining = duration - currentTime
            local timeString = timeSpliter(secondsRemaining)
            deferrals.done(string.format('you have been banned from server\nAuthor : %s\nReason : %s\nYou Can Rejoin in %s', isBanned.admin or "Unknown", isBanned.reason or "No reason", timeString))
            return
        end
    end
end)

function TG.GetResources()
    local count = GetNumResources()
    local data = {}
    for i=1, count - 1 do
        local resourceName = GetResourceByFindIndex(i)
        if resourceName then
            local state = GetResourceState(resourceName)
            local author = GetResourceMetadata(resourceName, 'author', 0) or 'Cfx.re'
            local version = GetResourceMetadata(resourceName, 'version', 0) or '1.0.0'
            data[#data+1] = {
                name = resourceName,
                state = state,
                author = author,
                version = version
            }
        end
    end
    table.sort(data, function(a, b)
        return a.name < b.name
    end)
    return data
end

function TG.StartResource(res)
    ExecuteCommand(("start %s"):format(res))
end

function TG.StopResource(res)
    ExecuteCommand(("stop %s"):format(res))
end

function TG.RestartResource(res)
    ExecuteCommand(("restart %s"):format(res))
end

function TG.RefreshScripts()
    ExecuteCommand("refresh")
end

function CreateIdForAction(type, id)
    if type == 'duty' then return 'dutyzone_'..id end
    if type == 'vehicles' then return 'vehicle_'..id end
    if type == 'blip' then return 'blip_'..id end
    if type == 'stash' then return 'stash_'..id end
    if type == 'garage' then return 'garage_'..id end
end

RegisterNetEvent('tg_lib:server:setjobduty', function(bool)
    local src = source
    TG.Core.SetJobDuty(src, bool)
end)