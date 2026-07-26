local Nui = TG.load(TG.name, 'interface/nui.lua')

local uiPreviewSettings = {}
local savedUIPreviewSettings = {}
local uiPreviewChanges = {}

RegisterNUICallback('nuiReady', function(data,cb)
    cb({success=true})
    TriggerServerEvent('tg_lib:server:nuiReady')
end)

RegisterNetEvent('tg_lib:client:setSettings', function(value)
    uiPreviewSettings = value
    savedUIPreviewSettings = value
    SendNUIMessage({
        action = 'setPreviewSettings',
        data = value
    })

    if value.notification then
        TriggerEvent('tg_lib:client:setNotificationPosition', value.notification.position, value.notification.style)
    end
    if value.listmenu then
        TriggerEvent('tg_lib:client:setMenuPosition', value.listmenu.position)
    end
    if value.textui then
        TriggerEvent('tg_lib:client:setTextUIPosition', value.textui.position, value.textui.style)
    end
end)

RegisterNetEvent('tg_lib:client:openInterface', function()
    SendNUIMessage({
        action = 'setPreviewSettings',
        data = uiPreviewSettings
    })
    SendNUIMessage({
        action = 'openDebugPanel'
    })
    Nui.setNuiFocus(false)
end)

RegisterNUICallback('debugPanelClosed', function(data, cb)
    Nui.resetNuiFocus()

    SendNUIMessage({
        action = 'closeDebugPanel'
    })

    cb({ success = true })
end)

RegisterNUICallback('uiPreviewChanged', function(data, cb)
    uiPreviewSettings = data.settings or uiPreviewSettings
    uiPreviewChanges[#uiPreviewChanges + 1] = data


    TriggerEvent('tg_lib:client:uiPreviewChanged', data)

    cb({ success = true })
end)

RegisterNUICallback('uiPreviewSave', function(data, cb)
    local settings = data.settings or uiPreviewSettings

    uiPreviewSettings = settings
    savedUIPreviewSettings = settings
    uiPreviewChanges[#uiPreviewChanges + 1] = {
        field = 'save',
        settings = settings
    }

    TriggerServerEvent('tg_lib:server:saveInterfaceSettings', settings)
    TriggerEvent('tg_lib:client:uiPreviewSaved', settings)

    Nui.resetNuiFocus()
    cb({ success = true })
end)

RegisterNUICallback('uiPreviewReset', function(data, cb)
    uiPreviewSettings = savedUIPreviewSettings
    uiPreviewChanges[#uiPreviewChanges + 1] = {
        field = 'reset',
        settings = savedUIPreviewSettings
    }

    TriggerEvent('tg_lib:client:uiPreviewReset', savedUIPreviewSettings)
    cb({ success = true })
end)

