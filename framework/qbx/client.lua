local function initialize()
    local Core = {}
    Core.framework = 'qbx'
    Core.vehicleList = require '@qbx_core.shared.vehicles'
    Core.MenuVehicleList = {}
    for k,v in pairs(Core.vehicleList) do
        table.insert(Core.MenuVehicleList, {
            label = v.name,
            value = k
        })
    end

    table.sort(Core.MenuVehicleList, function(a, b) return a.label < b.label end)

    function Core.getPlayerData()
        Core.PlayerData = exports.qbx_core:GetPlayerData()
        return Core.PlayerData
    end

    function Core.getPlayerNameClient()
        local playerData = Core.getPlayerData()
        if not playerData or not playerData.charinfo then return "" end
        return (playerData.charinfo.firstname or '') .. ' ' .. (playerData.charinfo.lastname or '')
    end

    function Core.GetJob()
        local playerData = Core.getPlayerData()
        return playerData and playerData.job
    end

    function Core.GetJobDuty()
        local job = Core.GetJob()
        return job and job.onduty
    end

    function Core.VehicleList()
        return Core.MenuVehicleList
    end

    TG.Core = Core
end

AddEventHandler('QBCore:Client:OnPlayerLoaded', function() 
    TriggerServerEvent('tg_lib:server:newPlayerJoin')
end)

if GetResourceState('qbx_core') == 'started' then
    initialize()
end