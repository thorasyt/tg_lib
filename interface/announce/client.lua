local Announce = {}

function Announce.Show(data)
    local id = data.id or ('ann-' .. tostring(GetGameTimer()) .. '-' .. math.random(1000, 9999))
    SendNUIMessage({
        action = 'showAnnouncement',
        data = {
            id = id,
            type = data.type,
            title = data.title,
            message = data.message,
            sender = data.sender,
            duration = data.duration or 8000,
            img = data.img,
        }
    }) 
    return id  
end

function Announce.Hide(id)
    SendNUIMessage({
        action = 'hideAnnouncement',
        data = {
            id = id
        }
    })
end

function Announce.Staff(title, message, duration)
    return Announce.Show({
        type = 'staff',
        title = title,
        message = message,
        duration = duration,
    })
end

function Announce.Server(title, message, duration)
    return Announce.Show({
        type = 'server',
        title = title,
        message = message,
        duration = duration,
    })
end

function Announce.DM(title, message, sender, duration)
    return Announce.Show({
        type = 'dm',
        title = title,
        message = message,
        sender = sender,
        duration = duration,
    })
end

RegisterNetEvent('tg_lib:client:announce', function(data)
    Announce.Show(data)
end)

TG.announcement = Announce

setmetatable(TG.announcement,{__call = function(self,...) return Announce.Show(...) end})

