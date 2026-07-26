local VehicleSpawn = {}
local framework = TG.ResourceState('qbx_core') and 'qbx' or TG.ResourceState('es_extended') and 'esx' or 'qbcore'

function VehicleSpawn.SetUp(model, mtype, source, warp, vehicleData, bucket, coords)
    local ped = GetPlayerPed(source)
    if not ped then return end
    local modelHash = type(model) == 'string' and joaat(model) or model
    local attempts = 0
    local veh, netId
    while attempts < 3 do
        attempts = attempts + 1
        veh = CreateVehicleServerSetter(modelHash, mtype, coords.x, coords.y, coords.z, coords.w)
        if bucket and bucket > 0 then
            SetEntityRoutingBucket(veh, bucket)
        end
        local success, err = pcall(function()
            while not DoesEntityExist(veh) do Wait(0) end
            local plate = vehicleData and (vehicleData.plate or (vehicleData.props and vehicleData.props.plate))
            if plate then
                SetVehicleNumberPlateText(veh, plate)
            end
            while GetVehicleNumberPlateText(veh) == '' do Wait(0) end
            if warp and ped then
                SetPedIntoVehicle(ped, veh, -1)
            end
            TG.waitFor(function()
                local nid = NetworkGetNetworkIdFromEntity(veh)
                if not nid or nid == 0 then return false end

                local owner = NetworkGetEntityOwner(veh)
                if ped then
                    if owner == NetworkGetEntityOwner(ped) then return true end
                else
                     if owner ~= -1 then return true end
                end
            end, 'Failed to initialize vehicle network state', 5000)
            local owner = NetworkGetEntityOwner(veh)
            netId = NetworkGetNetworkIdFromEntity(veh)
            TriggerClientEvent('tg_lib:client:setproperties', source, netId, vehicleData.plate, vehicleData)
                if vehicleData.plate then
                    local plateMatched = false
                    TG.waitFor(function()
                        if GetVehicleNumberPlateText(veh):gsub('^%s*(.-)%s*$', '%1') == vehicleData.plate:gsub('^%s*(.-)%s*$', '%1') then
                            local currentOwner = NetworkGetEntityOwner(veh)
                            assert(currentOwner == owner, ('Owner changed during vehicle init. expected=%s, actual=%s'):format(owner, currentOwner))
                            if plateMatched then
                                return true
                            end
                            plateMatched = true
                            Wait(100)
                        end
                    end, 'failed to set properties for vehicle', 5000)
                end
            --end
        end)
        if success then
            SetEntityOrphanMode(veh, 2)
            if framework == 'qbx' then
                 exports.qbx_core:EnablePersistence(veh)
            end
            return netId, veh
        else
            print("^1[tg_lib] Vehicle spawn failed! Error:^7", err)
            if DoesEntityExist(veh) then
                DeleteEntity(veh)
            end
        end
    end
    error('unable to successfully spawn vehicle after 3 attempts')
end

function VehicleSpawn.GetVehicleClass(src, model)
    return TG.callback.await('tg_lib:callback:getvehicleclass', src, model)
end

TG.spawnVehicle = VehicleSpawn