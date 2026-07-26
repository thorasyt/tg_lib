local Notification = {}

Notification.Show = function(src, data)
    TriggerClientEvent('tg-lib:showNotification', src, data)
end

Notification.Remove = function(src, id)
    TriggerClientEvent('tg-lib:removeNotification', src, id)
end

function Notification.Success(src, message, title, duration, style)
    return Notification.Show(src, {
        title = title or 'Success',
        message = message,
        type = 'success',
        duration = duration or 5000,
        style = style or 1,
    })
end

function Notification.Error(src, message, title, duration, style)
    return Notification.Show(src, {
        title = title or 'Error',
        message = message,
        type = 'error',
        duration = duration or 5000,
        style = style or 1,
    })
end

function Notification.Warning(src, message, title, duration, style)
    return Notification.Show(src, {
        title = title or 'Warning',
        message = message,
        type = 'warning',
        duration = duration or 5000,
        style = style or 1,
    })
end

function Notification.Info(src, message, title, duration, style)
    return Notification.Show(src, {
        title = title or 'Info',
        message = message,
        type = 'info',
        duration = duration or 5000,
        style = style or 1,
    })
end

function Notification.Police(src, message, title, duration, style)
    return Notification.Show(src, {
        title = title or 'Police Alert',
        message = message,
        type = 'police',
        duration = duration or 5000,
        style = style or 1,
    })
end

function Notification.Admin(src, message, title, duration, style)
    return Notification.Show(src, {
        title = title or 'Admin',
        message = message,
        type = 'admin',
        duration = duration or 5000,
        style = style or 1,
    })
end

--- Show announcement notification (Style 1 with keyword highlighting)
---@param src number
---@param message string
---@param keywords NotificationKeyword[]?
---@param title string?
---@param logo string?
function Notification.Announcement(src, message, keywords, title, logo)
    return Notification.Show(src, {
        title = title or 'Announcement',
        message = message,
        type = 'custom',
        style = 1,
        keywords = keywords,
        logo = logo,
        duration = 6000,
    })
end

TG.notification = Notification