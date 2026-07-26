local points = TG.load('@tg_lib/modules/points/client')
local peds = {
    garages = `a_m_y_genstreet_01`,
    dutyzones = `a_f_y_business_01`,
    stashes = `csb_alan`
}

local blipTypes = {
    garages = {
        sprite = 357,
        scale = 0.5,
        color = 2,
        label = "Job Garage"
    },
    dutyzones = {
        sprite = 280,
        scale = 0.5,
        color = 2,
        label = "Job Duty Zone"
    },
    stashes = {
        sprite = 478,
        scale = 0.5,
        color = 3,
        label = 'Job Stash'
    }
}

local createdPeds = {}
local createdBlips = {}


local function SpawnPed(section, coords, scenario)
    local modelHash = peds[section]

    if not modelHash then
        print(("[Error] Unknown ped section: %s"):format(section))
        return nil
    end

    if not IsModelInCdimage(modelHash) or not IsModelValid(modelHash) then
        print(("[Error] Invalid ped model: %s"):format(section))
        return nil
    end

    RequestModel(modelHash)

    local timeout = GetGameTimer() + 5000

    while not HasModelLoaded(modelHash) do
        if GetGameTimer() >= timeout then
            print(("[Error] Failed to load ped model: %s"):format(section))
            return nil
        end

        Wait(0)
    end

    local ped = CreatePed(
        4,
        modelHash,
        coords.x,
        coords.y,
        coords.z - 1.0,
        coords.w or 0.0,
        false,
        false
    )

    if not DoesEntityExist(ped) then
        SetModelAsNoLongerNeeded(modelHash)
        return nil
    end

    SetEntityAsMissionEntity(ped, true, true)
    SetBlockingOfNonTemporaryEvents(ped, true)
    SetEntityInvincible(ped, true)
    FreezeEntityPosition(ped, true)

    if scenario then
        TaskStartScenarioInPlace(ped, scenario, 0, true)
    end

    SetModelAsNoLongerNeeded(modelHash)

    return ped
end


local function CreateBlipUsingData(coords, blipType, overrides)
    local defaultData = blipTypes[blipType] or {}

    overrides = overrides or {}

    local data = {
        label = overrides.label or defaultData.label or "N/A",
        sprite = overrides.sprite or defaultData.sprite or 1,
        scale = overrides.scale or defaultData.scale or 0.5,
        color = overrides.color or defaultData.color or 2,
        display = overrides.display or defaultData.display or 4,
        shortRange = overrides.shortRange
    }

    if data.shortRange == nil then
        data.shortRange = defaultData.shortRange

        if data.shortRange == nil then
            data.shortRange = true
        end
    end

    local blip = AddBlipForCoord(
        coords.x,
        coords.y,
        coords.z
    )

    SetBlipSprite(blip, data.sprite)
    SetBlipDisplay(blip, data.display)
    SetBlipScale(blip, data.scale)
    SetBlipColour(blip, data.color)
    SetBlipAsShortRange(blip, data.shortRange)

    BeginTextCommandSetBlipName("STRING")
    AddTextComponentString(data.label)
    EndTextCommandSetBlipName(blip)

    return blip
end

RegisterNetEvent('tg_lib:setupGarage', function(data, name)
    if not data then
        return
    end

    for k, v in pairs(data) do
        local coords = vec4(
            v.x,
            v.y,
            v.z,
            v.w or 0.0
        )

        local ped = SpawnPed(
            'garages',
            coords,
            'WORLD_HUMAN_CLIPBOARD'
        )
        local pPed = PlayerPedId()

        if ped then
            local optionName = 'tg_lib_garage_' .. tostring(v.id)
            local headingRad = math.rad(coords.w)

            local spawnCoords = {
                x = coords.x - math.sin(headingRad) * 5.0,
                y = coords.y + math.cos(headingRad) * 5.0,
                z = coords.z,
                w = coords.w
            }

            TG.Target.addLocalEntity(ped, {
                {
                    name = optionName,
                    icon = 'fas fa-car',
                    label = 'Garage',

                    onSelect = function(targetData)
                        if not TG.Core.GetJobDuty() then
                            TG.notification.Error('You need to be in duty to access the garage')
                            return
                        end
                        local menuId = 'tg_lib_garage'
                        local vehicles = TG.callback.await('tg_lib:callback:getjobvehicles')
                        if not vehicles or (#vehicles == 0 or #vehicles < 1) then
                            TG.notification.Error('No vehicles available for this job or grade')
                            return
                        end

                        TG.menu.Register({
                            id = menuId,
                            title = 'Job Garage',
                            onClose = function(keyPressed)
                            end,
                            options = vehicles
                        }, function(selected, index, args)
                            local model = vehicles[selected].description
                            TriggerServerEvent('tg_lib:server:spawnJobVehicle', vehicles[selected].value, TG.spawnVehicle.getvehicleclass(model), spawnCoords, type(model) == 'string' and joaat(model) or model)
                        end)
                        TG.menu(menuId)
                    end
                }
            })

            table.insert(createdPeds, ped)

            points.new({
                coords = vec3(
                    spawnCoords.x,
                    spawnCoords.y,
                    spawnCoords.z
                ),
            
                distance = 5.0,
            
                debug = false,
            
                onEnter = function(self)
                end,
            
                onExit = function(self)
                    TG.TextUI.Hide()
                end,
            
                nearby = function(self, dist)
                    local pPed = PlayerPedId()
            
                    DrawMarker(
                        1,
                        self.coords.x,
                        self.coords.y,
                        self.coords.z - 0.95,
                        0.0, 0.0, 0.0,
                        0.0, 0.0, 0.0,
                        4.0, 4.0, 0.5,
                        0, 150, 255, 80,
                        false, false, 2, false, nil, nil, false
                    )
            
                    if dist <= 2.0 then
                        if not IsPedInAnyVehicle(pPed, false) then
                            TG.TextUI.Hide()
                            return
                        end
                
                        local vehicle = GetVehiclePedIsIn(pPed, false)
                
                        if vehicle == 0 then
                            TG.TextUI.Hide()
                            return
                        end
                
                        TG.TextUI.Show("Press E to exit vehicle")
                
                        if IsControlJustReleased(0, 38) then
                            TG.TextUI.Hide()
                            TaskLeaveVehicle(pPed, vehicle, 0)
                            CreateThread(function()
                                Wait(1000)
                                if DoesEntityExist(vehicle) then
                                    DeleteEntity(vehicle)
                                end
                            end)
                        end
                    else
                        TG.TextUI.Hide()
                    end
                end,
            })

            if v.hasBlip then
                table.insert(createdBlips, CreateBlipUsingData(coords, 'garages'))
            end
        else
            print(
                "FAILED TO CREATE PED",
                k,
                json.encode(v)
            )
        end
    end
end)

RegisterNetEvent('tg_lib:setupDutyZone', function(data)
    if not data then return end
    for k, v in pairs(data) do
        local coords = vec4(
            v.x,
            v.y,
            v.z,
            v.w or 0.0
        )
        local ped = SpawnPed('dutyzones', coords, 'WORLD_HUMAN_CLIPBOARD')
        if ped then
            local optionName = 'tg_lib_dutyzone_' .. tostring(v.id)
            TG.Target.addLocalEntity(ped, {
                {
                    name = optionName,
                    icon = 'fas fa-briefcase',
                    label = 'Toggle Duty',

                    onSelect = function(targetData)
                        TriggerServerEvent('tg_lib:server:setjobduty', not TG.Core.GetJobDuty())
                    end
                }
            })
            table.insert(createdPeds, ped)
            table.insert(createdBlips, CreateBlipUsingData(coords, 'dutyzones'))
        else
            print("Failed to create dutyzone ped")
        end
    end
end)

RegisterNetEvent("tg_lib:setupStash", function(data, jobName)
    if not data or not jobName then
        return
    end

    for stashKey, stash in pairs(data) do
        local stashId = stash.id or stashKey

        local identifier = ("%s_%s"):format(
            jobName,
            stashId
        )

        local coords = vec4(
            stash.x,
            stash.y,
            stash.z,
            stash.w or 0.0
        )

        local ped = SpawnPed(
            "stashes",
            coords,
            "WORLD_HUMAN_CLIPBOARD"
        )

        if ped then
            local optionName = (
                "tg_lib_stash_%s_%s"
            ):format(jobName, stashId)

            TG.Target.addLocalEntity(ped, {
                {
                    name = optionName,
                    icon = "fas fa-box",
                    label = stash.label or "Stash",

                    onSelect = function()
                        if TG.Core
                            and TG.Core.GetJobDuty
                            and not TG.Core.GetJobDuty()
                        then
                            TG.notification.Error(
                                "You cannot open this inventory",
                                "Stash"
                            )

                            return
                        end

                        if not TG.Inventory
                            or not TG.Inventory.openInventory
                        then
                            TG.notification.Error(
                                "Inventory system not available",
                                "Stash"
                            )

                            return
                        end

                        TG.Inventory.openInventory(
                            "stash",
                            identifier
                        )
                    end
                }
            })

            createdPeds[#createdPeds + 1] = ped

            createdBlips[#createdBlips + 1] =
                CreateBlipUsingData(
                    coords,
                    "stashes"
                )
        else
            print(
                ("[TG Jobs] Failed to create stash ped: %s")
                :format(identifier)
            )
        end
    end
end)

RegisterNetEvent('tg_lib:setupBlips', function(data, job)
    if not data then return end
    for k, v in pairs(data) do
        local coords = vec3(
            v.x,
            v.y,
            v.z
        )
        createdBlips[#createdBlips + 1] = CreateBlipUsingData(coords, v.label or job, {
            label = v.label,
            sprite = v.sprite,
            color = v.color,
            scale = v.scale,
            display = 3
        })
    end
end)

local function CleanUpJobSetup()
    for k, ped in pairs(createdPeds) do
        if DoesEntityExist(ped) then
            SetEntityAsMissionEntity(ped, true, true)
            DeletePed(ped)
            DeleteEntity(ped)
        end
    end
    createdPeds = {}

    for k, blip in pairs(createdBlips) do
        if DoesBlipExist(blip) then
            RemoveBlip(blip)
        end
    end
    createdBlips = {}
end

RegisterNetEvent('tg_core:jobdata:init', function()
    CleanUpJobSetup()

    local job = TG.Core and TG.Core.GetJob and TG.Core.GetJob()
    if not job or not job.name then return end

    local jobData = TG.callback.await('tg_lib:getJobData', job.name)
    if jobData then 
        if jobData.garages then
            TriggerEvent('tg_lib:setupGarage', jobData.garages, job.name)
        end
        if jobData.dutyzones then
            TriggerEvent('tg_lib:setupDutyZone', jobData.dutyzones)
        end
        if jobData.stashes then
            TriggerEvent('tg_lib:setupStash', jobData.stashes, job.name)
        end
        if jobData.blips then
            TriggerEvent('tg_lib:setupBlips', jobData.blips, job.name)
        end
    end
end)

RegisterNetEvent('QBCore:Client:OnPlayerLoaded', function()
    Wait(1000)
    TriggerEvent('tg_core:jobdata:init')
end)

RegisterNetEvent('QBCore:Client:OnJobUpdate', function(jobInfo)
    TriggerEvent('tg_core:jobdata:init')
end)

RegisterNetEvent('esx:playerLoaded', function(xPlayer)
    TriggerEvent('tg_core:jobdata:init')
end)

RegisterNetEvent('esx:setJob', function(job)
    TriggerEvent('tg_core:jobdata:init')
end)

RegisterNetEvent('QBCore:Client:SetDuty', function(onDuty)
    if onDuty then
        TG.notification.Success("You are now on duty!", "Duty Status")
    else
        TG.notification.Error("You are now off duty!", "Duty Status")
    end
end)

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName == TG.name then
        CleanUpJobSetup()
    end
end)

CreateThread(function()
    Wait(1000)
    local job = TG.Core and TG.Core.GetJob and TG.Core.GetJob()
    if job and job.name then
        TriggerEvent('tg_core:jobdata:init')
    end
end)