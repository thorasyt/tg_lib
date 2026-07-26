local function initialize()
    local Core = {}
    Core.framework = 'esx'
    
    local ESX = ESX or {}
    if not ESX then
        local success, result = pcall(function()
            return exports["es_extended"]:getSharedObject()
        end)
        if success then
            ESX = result
        end
    end

    if not ESX then
        print("[TG Lib] Error: Could not load ESX. ESX is nil.")
        return
    end

    Core.PlayerData = ESX.PlayerData

    function Core.getPlayerData()
        if not Core.PlayerData then
            Core.PlayerData = ESX.PlayerData
        end
        return Core.PlayerData
    end

    function Core.getPlayerNameClient()
        local playerData = Core.getPlayerData()
        if not playerData or not playerData.name then return "Un" end
        return playerData.name
    end

    function Core.GetJob()
        local playerData = Core.getPlayerData()
        return playerData and playerData.job
    end

    function Core.GetJobDuty()
        return TG.callback.await('tg_lib:esx:getjobduty')
    end

    TG.Core = Core

    local function loadVehiclesClient()
        local list = TG.callback.await('tg_lib:esx:getvehiclelist')
        Core.MenuVehicleList = {}
        Core.vehicleList = {}
        if list then
            for i = 1, #list do
                local v = list[i]
                table.insert(Core.MenuVehicleList, {
                    label = v.label,
                    value = v.value
                })
                Core.vehicleList[v.value] = {
                    name = v.label,
                    type = TG.spawnVehicle.getvehicleclass(v.value) or 'automobile'
                }
            end
        end
        table.sort(Core.MenuVehicleList, function(a, b) return a.label < b.label end)
    end

    CreateThread(loadVehiclesClient)

    function Core.VehicleList()
        if not Core.MenuVehicleList then
            loadVehiclesClient()
        end
        return Core.MenuVehicleList
    end
end

AddEventHandler('esx:onPlayerSpawn', function ()
    TriggerServerEvent('tg_lib:server:newPlayerJoin')
end)

if GetResourceState('es_extended') == 'started' then
    initialize()
end