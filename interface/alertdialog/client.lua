local alertDialog = {}
local alertCallback = nil
local alertId = 0
local Nui = TG.loadModule(TG.name, 'interface/nui.lua')
local cbType = false

---@param data table The alert configuration (header, content, cancel, confirmText, cancelText)
---@param cb function? Optional callback function(confirmed: boolean)
---@return promise? Returns a promise if no callback is provided
function alertDialog.Show(data, cb)
    if alertCallback then return end

    local id = alertId + 1
    alertId = id

    if cb then
        cbType = true
        alertCallback = cb
    else
        cbType = false
        alertCallback = promise.new()
    end

    Nui.setNuiFocus(false)

    data.resource = GetCurrentResourceName()
    SendNUIMessage({
        action = 'showAlertDialog',
        data = data
    })

    if not cb then
        return Citizen.Await(alertCallback)
    end
end

function alertDialog.Hide(reason)
    if not alertCallback then return end
    SendNUIMessage({ action = 'hideAlertDialog' })
    Nui.resetNuiFocus()
    if cbType then
        alertCallback(reason)
    else
        local p = alertCallback
        alertCallback = nil
        if reason then
            p:resolve(reason)
        else
            p:resolve()
        end
    end
end

RegisterNUICallback('alertConfirm', function(data, cb)
    handleRemains(true)
    cb({ success = true })
end)

RegisterNUICallback('alertCancel', function(data, cb)
    handleRemains(false)
    cb({ success = true })
end)

function handleRemains(value)
    Nui.resetNuiFocus()
    if cbType then
        alertCallback(value)
    else
        local p = alertCallback
        alertCallback = nil
        p:resolve(value)
    end
    alertCallback = nil
end

setmetatable(alertDialog,{
    __call = function(self, ...)
        return alertDialog.Show(...)
    end
})

TG.alertdialog = alertDialog