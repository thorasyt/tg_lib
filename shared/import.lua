TG = TG or {}
TG.resName = GetCurrentResourceName()
TG.name = TG.resName
TG.maxSlot = GetConvar("sv_maxclients", "64")
TG.serverName = GetConvar("sv_hostname", "TG-Server")
TG.IntegratedResources = {}
TG.framework = nil
local context = IsDuplicityVersion() and 'server' or 'client'
print(context)
local wait = 500

local resourcesIntegrate = {
    ['es_extended'] = 'framework',
    ['qbx_core'] = 'framework',
    ['wasabi_ambulance_v2'] = 'ambulance',
    ['wasabi_ambulance'] = 'ambulance',
    ['brutal_ambulancejob'] = 'ambulance',
    ['esx_ambulancejob'] = 'ambulance',
    ['qbx_ambulancejob'] = 'ambulance',
    ['rcore_clothing'] = 'clothing',
    ['illenium-appearance'] = 'clothing',
    ['esx_skin'] = 'clothing',
    ['bl_appearance'] = 'clothing',
    ['ox_inventory'] = 'inventory',
    ['ox_target'] = 'target',
    ['LegacyFuel'] = 'fuel',
    ['ps-fuel'] = 'fuel',
    ['lj-fuel'] = 'fuel',
    ['ox_fuel'] = 'fuel',
    ['cdn-fuel'] = 'fuel',
    ['hyon_gas_station'] = 'fuel',
    ['okokGasStation'] = 'fuel',
    ['nd_fuel'] = 'fuel',
    ['myFuel'] = 'fuel',
    ['Renewed-Fuel'] = 'fuel',
    ['rcore_fuel'] = 'fuel',
    ['esx_multicharacter'] = 'multicharacter',
    ['qb-multicharacter'] = 'multicharacter',
    ['um-multicharacter'] = 'multicharacter',
    ['ZSX_Multicharacter'] = 'multicharacter',
    ['op-multicharacter'] = 'multicharacter',
    ['qs-multicharacter'] = 'multicharacter',
    ['um-ronin-multicharacter'] = 'multicharacter',
    ['qbx_vehiclekeys'] = 'vehiclekeys',
    ['jaksam-vehicles-keys'] = 'vehiclekeys',
    ['qs-vehiclekeys'] = 'vehiclekeys',
    ['mk_vehiclekeys'] = 'vehiclekeys',
    ['wasabi_carlock'] = 'vehiclekeys',
    ['MrNewbVehicleKeys'] = 'vehiclekeys',
    ['Renewed-Vehiclekeys'] = 'vehiclekeys',
    ['tgiann-hotwire'] = 'vehiclekeys',
    ['Renewed-Weathersync'] = 'weathersync',
    ['cd_easytime'] = 'weathersync'
}

function loadModule(res,path)
    if type(res) ~= 'string' then
        error(("resource must be a string (got %s)"):format(type(res)), 2)
    end

    if type(path) ~= 'string' then
        error(("path must be a string (got %s)"):format(type(path)), 2)
    end

    local file = LoadResourceFile(res, path)
    if not file then
        error(("Module not found: @%s/%s"):format(res, path), 2)
    end

    local fn, err = load(file, ('@@%s/%s'):format(res, path), 't')
    if not fn then
        error(("Error loading module @%s/%s\n%s"):format(res, path, err), 2)
    end

    local success, result = pcall(fn)
    if not success then
        error(("Error running module @%s/%s\n%s"):format(res, path, result), 2)
    end

    return result
end

local function isResourceActive(name)
    local state = GetResourceState(name)
    return state == 'started' or state == 'starting'
end

local function handleResourceStart(resourceName)
    local resource = resourcesIntegrate[resourceName]
    if not resource then return end
    if not isResourceActive(resourceName) then return end

    TG.IntegratedResources[resource] = resourceName
    if resource == 'framework' then
        TG.framework = resourceName == 'qbx_core' and 'qbx' or resourceName == 'es_extended' and 'esx' or 'not detected'
        TriggerEvent('tg_lib:onFrameworkStart', resourceName)
    elseif resource == 'ambulance' then
        TriggerEvent('tg_lib:onAmbulanceStart', resourceName)
    elseif resource == 'clothing' then
        TriggerEvent('tg_lib:onClothingStart', resourceName)
    elseif resource == 'fuel' then
        TG.fuelRes = resourceName
    elseif resource == 'inventory' then
        local invpath = string.format('integration/inventory/%s/server.lua',resourceName )
        if context == 'server' then
            TG.Inventory = loadModule(TG.name, invpath)
        else
            TG.Inventory = loadModule(TG.name, string.format('integration/inventory/%s/client.lua',resourceName ))
        end
    elseif resource == 'multicharacter' then
        TriggerEvent('tg_lib:onMulticharacterStart', resourceName)
    elseif resource == 'target' then
        if context == 'client' then
            TG.Target = loadModule(TG.name, string.format('integration/target/%s/client.lua',resourceName ))
        end
    elseif resource == 'vehiclekeys' then
        TG.Vehiclekeys = resourceName
    elseif resource == 'weathersync' then
        TriggerEvent('tg_lib:onWeathersyncStart', resourceName)
    end
    wait = wait + 100
end

local function handleResourceStop(resourceName)
    local resource = resourcesIntegrate[resourceName]
    if not resource then return end
    if TG.IntegratedResources[resource] == resourceName then
        TG.IntegratedResources[resource] = nil
        if resource == 'framework' then
            TG.framework = nil
        elseif resource == 'fuel' then
            TG.fuelRes = nil
            TG.fuel = nil
            TG.Fuel = nil
        elseif resource == 'inventory' then
            TG.Inventory = nil
        elseif resource == 'target' then
            TG.Target = nil
        elseif resource == 'vehiclekeys' then
            TG.Vehiclekeys = nil
        end
    end
end

AddEventHandler('onResourceStart', function(resourceName)
    handleResourceStart(resourceName)
end)

AddEventHandler('onResourceStop', function(resourceName)
    handleResourceStop(resourceName)
end)

CreateThread(function()
    Wait(500)
    for resourceName, _ in pairs(resourcesIntegrate) do
        if isResourceActive(resourceName) then
            handleResourceStart(resourceName)
        end
    end
    Wait(wait)
    if IsDuplicityVersion() then
        local formatted = {}
        for k, v in pairs(TG.IntegratedResources) do
            formatted[#formatted+1] = string.format('Integrated %s : %s', k, v)
        end
        print(("^2[TG Lib] Integrated Resources:^7\n%s"):format(json.encode(formatted, {indent = true})))
    end
end)

function ResourceState(name)
    return GetResourceState(name) == 'started'
end

function getIdentifier(source, key)
    if not source then return false end

    local identifiers = GetPlayerIdentifiers(source)
    if not identifiers or #identifiers == 0 then
        return false
    end

    if key then
        local prefix = key .. ':'

        for _, id in ipairs(identifiers) do
            if id:sub(1, #prefix) == prefix then
                return id:sub(#prefix + 1)
            end
        end

        return false
    end

    local data = {}

    for _, id in ipairs(identifiers) do
        local type, value = id:match("([^:]+):(.+)")
        if type and value then
            data[type] = value
        end
    end

    return data
end

TG.loadModule = loadModule
TG.load = loadModule
TG.ResourceState = ResourceState
TG.getIdentifier = getIdentifier

function TG.waitFor(cb, errMessage, timeout)
    local value = cb()

    if value ~= nil then return value end

    if timeout or timeout == nil then
        if type(timeout) ~= 'number' then timeout = 1000 end
    end

    local start = timeout and GetGameTimer()

    while value == nil do
        Wait(0)

        local elapsed = timeout and GetGameTimer() - start

        if elapsed and elapsed > timeout then
            return error(('%s (waited %.1fms)'):format(errMessage or 'failed to resolve callback', elapsed), 2)
        end

        value = cb()
    end

    return value
end

exports('getLib', function()
    return TG
end)