TG.vehiclekeys = {}
local keysRes = TG.Vehiclekeys

function TG.vehiclekeys.add(vehicle, plate)
    if not keysRes then return end

    if keysRes == 'qb-vehiclekeys' or keysRes == 'qbx_vehiclekeys' then
        print(vehicle, plate)
        TriggerEvent("vehiclekeys:client:SetOwner", plate)
    elseif keysRes == 'jaksam-vehicles-keys' then
        TriggerServerEvent("vehicles_keys:selfGiveVehicleKeys", plate)
    elseif keysRes == 'qs-vehiclekeys' then
        local model = GetDisplayNameFromVehicleModel(GetEntityModel(vehicle))
        exports["qs-vehiclekeys"]:GiveKeys(plate, model)
    elseif keysRes == 'mk_vehiclekeys' then
        exports["mk_vehiclekeys"]:AddKey(vehicle)
    elseif keysRes == 'wasabi_carlock' then
        exports.wasabi_carlock:GiveKey(plate)
    elseif keysRes == 'MrNewbVehicleKeys' then
        exports.MrNewbVehicleKeys:GiveKeys(vehicle)
    elseif keysRes == 'Renewed-Vehiclekeys' then
        exports["Renewed-Vehiclekeys"]:addKey(plate)
    elseif keysRes == 'tgiann-hotwire' then
        exports["tgiann-hotwire"]:CheckKeyInIgnitionWhenSpawn(vehicle, plate)
    end
end

function TG.vehiclekeys.remove(vehicle, plate)
    
    if not keysRes then return end

    if keysRes == 'qs-vehiclekeys' then
        local model = GetDisplayNameFromVehicleModel(GetEntityModel(vehicle))
        exports["qs-vehiclekeys"]:RemoveKeys(plate, model)
    elseif keysRes == 'wasabi_carlock' then
        exports.wasabi_carlock:RemoveKey(plate)
    elseif keysRes == 'MrNewbVehicleKeys' then
        exports.MrNewbVehicleKeys:RemoveKeys(vehicle)
    elseif keysRes == 'Renewed-Vehiclekeys' then
         exports["Renewed-Vehiclekeys"]:removeKey(plate)
    end
end