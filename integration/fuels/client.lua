local fuels = {}

function fuels.Set(vehicle, amount)
    local fuelResource = TG.fuelRes
    if (fuelResource == 'LegacyFuel' or 
    fuelResource == 'ps-fuel' or 
    fuelResource == 'lj-fuel' or 
    fuelResource == 'cdn_fuel' or 
    fuelResource == 'hyon_gas_station' or 
    fuelResource == 'okokGasStation' or 
    fuelResource == 'nd_fuel' or 
    fuelResource == 'myFuel' or
    fuelResource == 'Renewed-Fuel' or 
    fuelResource == 'rcore_fuel') then
        exports[fuelResource]:SetFuel(vehicle, amount)
    elseif fuelResource == 'ox_fuel' then
        Entity(vehicle).state.fuel = amount
    else
        SetVehicleFuelLevel(vehicle, amount)
    end
end

function fuels.Get(vehicle)
    local fuelResource = TG.fuelRes
    if (fuelResource == 'LegacyFuel' or 
    fuelResource == 'ps-fuel' or 
    fuelResource == 'lj-fuel' or 
    fuelResource == 'cdn_fuel' or 
    fuelResource == 'hyon_gas_station' or 
    fuelResource == 'okokGasStation' or 
    fuelResource == 'nd_fuel' or 
    fuelResource == 'myFuel' or
    fuelResource == 'Renewed-Fuel' or 
    fuelResource == 'rcore_fuel') then
        return exports[fuelResource]:GetFuel(vehicle)
    elseif fuelResource == 'ox_fuel' then
        return Entity(vehicle).state.fuel
    else
        return GetVehicleFuelLevel(vehicle)
    end
end

TG.fuel = fuels
TG.Fuel = fuels