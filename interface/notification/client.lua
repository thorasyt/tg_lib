local Notification = {}
local style

---@class NotificationKeyword
---@field text string The text to highlight
---@field color string? Optional color for this keyword (hex)

---@class NotificationData
---@field title string? Optional title
---@field message string The notification message
---@field type 'success'|'error'|'warning'|'info'|'police'|'admin'|'custom'? Notification type (default: 'info')
---@field duration number? Duration in ms (default: 5000)
---@field style 1|2|3|4|5|6? Visual style (default: 1)
---   - Style 1: Modern Dark with Rings (circular progress, keyword highlighting, logos)
---   - Style 2: Charcoal with Bottom Bars (progress bar at bottom, timestamps)
---   - Style 3: Vibrant Pills (solid color backgrounds, white text)
---   - Style 4: Glass/Modern (blur effects, gradient borders)
---   - Style 5: Minimal/Compact (thin accent line, typography-focused)
---   - Style 6: Toast/Snackbar (horizontal bar, dismiss button)
---@field icon string? Custom icon name (lucide icon)
---@field iconColor string? Custom icon color (hex)
---@field keywords NotificationKeyword[]? Keywords to highlight in message (Style 1)
---@field logo string? Custom logo image URL (Style 1)
---@field showTimestamp boolean? Show timestamp (Style 2, default: true)
---@field accentColor string? Custom accent color (hex)
---@field progress boolean? Show/hide progress bar (default: true)
---@field silent boolean? Disable notification sound

function Notification.setStyle(s)
    style = s
end

function Notification.Show(data)
    local id = data.id or ('notif-' .. tostring(GetGameTimer()) .. '-' .. math.random(1000, 9999))
    
    SendNUIMessage({
        action = 'notify',
        data = {
            id = id,
            title = data.title,
            message = data.message,
            type = data.type or 'info',
            duration = data.duration or 5000,
            style = data.style or style,
            icon = data.icon,
            iconColor = data.iconColor,
            keywords = data.keywords,
            logo = data.logo,
            showTimestamp = data.showTimestamp,
            accentColor = data.accentColor,
            progress = data.progress,
            silent = data.silent,
        }
    })
    
    return id
end

function Notification.Remove(id)
    SendNUIMessage({
        action = 'hideNotification',
        data = { id = id }
    })
end

---@param position 'left-top'|'left-center'|'left-bottom'|'right-top'|'right-center'|'right-bottom'|'top-center'|'bottom-center'
function Notification.SetPosition(position)
    SendNUIMessage({
        action = 'setNotificationPosition',
        data = { position = position }
    })
end

function Notification.Success(message, title, duration )
    return Notification.Show({
        title = title or 'Success',
        message = message,
        type = 'success',
        duration = duration or 5000,
        style = style,
    })
end

function Notification.Error(message, title, duration )
    return Notification.Show({
        title = title or 'Error',
        message = message,
        type = 'error',
        duration = duration or 5000,
        style = style,
    })
end

function Notification.Warning(message, title, duration )
    return Notification.Show({
        title = title or 'Warning',
        message = message,
        type = 'warning',
        duration = duration or 5000,
        style = style,
    })
end

function Notification.Info(message, title, duration )
    return Notification.Show({
        title = title or 'Info',
        message = message,
        type = 'info',
        duration = duration or 5000,
        style = style,
    })
end

function Notification.Police(message, title, duration )
    return Notification.Show({
        title = title or 'Police Alert',
        message = message,
        type = 'police',
        duration = duration or 5000,
        style = style,
    })
end

function Notification.Admin(message, title, duration )
    return Notification.Show({
        title = title or 'Admin',
        message = message,
        type = 'admin',
        duration = duration or 5000,
        style = style,
    })
end

--- Show announcement notification (Style 1 with keyword highlighting)
---@param message string
---@param keywords NotificationKeyword[]?
---@param title string?
---@param logo string?
---@return string id
function Notification.Announcement(message, keywords, title, logo)
    return Notification.Show({
        title = title or 'Announcement',
        message = message,
        type = 'custom',
        style = 1,
        keywords = keywords,
        logo = logo,
        duration = 6000,
    })
end

RegisterNetEvent('tg-lib:showNotification', function(data)
    Notification.Show(data)
end)

RegisterNetEvent('tg-lib:removeNotification', function(id)
    Notification.Remove(id)
end)

setmetatable(Notification,{__call = function(self,data) return Notification.Show(data) end})

RegisterNetEvent('tg_lib:client:setNotificationPosition', function(ps, style)
    Notification.SetPosition(ps)
    Notification.setStyle(style)
end)

TG.notification = Notification
