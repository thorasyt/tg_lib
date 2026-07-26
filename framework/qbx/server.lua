
local function initiateFrameworkQbx()
    local Core = {}
    local result = TG.database.isExist('single', 'SELECT COUNT(*) as count FROM players')
    Core.totalPlayers = result and result.count or 0  
    Core.framework = 'qbx'

    local JobData = TG.loadModule(TG.name, 'framework/jobs.lua')

    local params = {
        name = function(target)
            if not target or not target.PlayerData or not target.PlayerData.charinfo then return nil end
            local charinfo = target.PlayerData.charinfo
            if not charinfo.firstname or not charinfo.lastname then return nil end
            return charinfo.firstname..' '..charinfo.lastname
        end,
        gender = function(target)
            if not target or not target.PlayerData or not target.PlayerData.charinfo then return nil end
            return target.PlayerData.charinfo.gender
        end,
        getBank = function(target, type)
            if not target or not target.PlayerData or not target.PlayerData.money then return 0 end
            return target.PlayerData.money[type] or 0
        end,
        AddMoney = function(target, type, amount)
            if not target or not target.Functions or not target.Functions.AddMoney then return false end
            return target.Functions.AddMoney(type, amount, 'tg_lib')
        end,
        SetJob = function(target, job, grade)
            if not target or not target.Functions or not target.Functions.SetJob then return false end
            return target.Functions.SetJob(job, grade)
        end,
        SetGang = function(target, gang, grade)
            if not target or not target.Functions or not target.Functions.SetGang then return false end
            return target.Functions.SetGang(gang, grade)
        end,
        RemoveMoney = function(target, type, amount)
            if not target or not target.Functions or not target.Functions.RemoveMoney then return false end
            return target.Functions.RemoveMoney(type, amount, 'tg_lib')
        end
    }

    function Core.HasPerms(src, perm)
        if not src or not perm then return false end
        if IsPlayerAceAllowed(src, perm) then
            return true
        end

        local cleanPerm = perm
        if type(perm) == 'string' and perm:sub(1, 6) == "group." then
            cleanPerm = perm:sub(7)
        end

        return exports.qbx_core:HasPermission(src, cleanPerm)

    end

    function Core.GetPlayers()
        local xPlayers = {}
        for k,v in pairs(exports.qbx_core:GetQBPlayers()) do
            local playerName = params.name(v) or GetPlayerName(k)
            local playerGender = params.gender(v)
            local data = {
                label = string.format('[%s] %s', k, playerName),
                name = playerName,
                id = k,
                value = k,
                sex =  (playerGender == 1 and 'f' or 'm'),
                description = string.format('Select player %s to access his details, FivemName : %s', k, GetPlayerName(k)),
                icon = playerGender == 1 and 'venus' or 'mars'
            }
            xPlayers[#xPlayers+1] = data
        end
        table.sort(xPlayers, function(a,b)
            return a.id < b.id
        end)
        return xPlayers
    end

    function Core.GetPlayer(src)
        local xPlayer = exports.qbx_core:GetPlayer(src)
        if not xPlayer then return false end
        return xPlayer
    end

    function Core.GetPlayerGang(src)
        local xPlayer = Core.GetPlayer(src)
        if not xPlayer then return false end
        if not xPlayer.PlayerData.gang.name then return false end
        return xPlayer.PlayerData.gang
    end

    function Core.GetPlayerJob(src)
        local xPlayer = Core.GetPlayer(src)
        if not xPlayer then return false end
        if not xPlayer.PlayerData.job.name then return false end
        return xPlayer.PlayerData.job
    end

    function Core.GetPlayerName(src)
        local xPlayer = exports.qbx_core:GetPlayer(src)
        if not xPlayer then return false end
        return params.name(xPlayer)
    end

    function Core.GetPlayerAccount(src, account)
        local xPlayer = exports.qbx_core:GetPlayer(src)
        if not xPlayer then return false end
        if account == 'money' then
            account = 'cash'
        end
        return params.getBank(xPlayer, account)
    end

    function Core.AddMoney(src, account, amount)
        local xPlayer = exports.qbx_core:GetPlayer(src)
        if not xPlayer then return false end
        if account == 'money' then
            account = 'cash'
        end
        return params.AddMoney(xPlayer, account, amount)
    end 

    function Core.RemoveMoney(src, account, amount)
        local xPlayer = exports.qbx_core:GetPlayer(src)
        if not xPlayer then return false end
        if account == 'money' then
            account = 'cash'
        end
        return params.RemoveMoney(xPlayer, account, amount)
    end

    function Core.GetJobs()
        
        local Jobs = {}
        for k,v in pairs(exports.qbx_core:GetJobs()) do
            local data = {
                value = k,
                label = v.label,
                icon = 'briefcase',
                name = k
            }
            local grades = {}
            for i,g in pairs(v.grades) do
                grades[#grades+1] = {
                    label = g.name,
                    value = i
                }
            end
            table.sort(grades, function(a,b)
                return a.value < b.value
            end)
            data.values = grades
            data.grades = grades
            data.description = string.format('%s Job has %s Grades', v.label,#grades)
            Jobs[k] = data
        end
        table.sort(Jobs, function(a,b) 
            return a.label < b.label
        end)
        return Jobs
    end

    function Core.SetJob(src, job, grade)
        local xPlayer = exports.qbx_core:GetPlayer(src)
        if not xPlayer then return false end
        return params.SetJob(xPlayer, job, grade)
    end

    function Core.GetGangs()
        local Gangs = {}
        for k,v in pairs(exports.qbx_core:GetGangs()) do
            local data = {
                value = k,
                label = v.label,
                icon = 'fence'
            }
            local grades = {}
            for i,g in pairs(v.grades) do
                grades[#grades+1] = {
                    label = g.name,
                    value = i
                }
            end
            table.sort(grades, function(a,b)
                return a.value < b.value
            end)
            data.values = grades
            data.description = string.format('%s Gang has %s Grades', v.label,#grades)
            Gangs[k] = data
        end
        table.sort(Gangs, function(a,b) 
            return a.label < b.label
        end)
        return Gangs
    end

    function Core.SetGang(src, gang, grade)
        local xPlayer = exports.qbx_core:GetPlayer(src)
        if not xPlayer then return false end
        return params.SetGang(xPlayer, gang, grade)
    end

    function Core.PlateExist(plate)
        return exports.qbx_vehicles:DoesPlayerVehiclePlateExist(plate)
    end

    function Core.AddVehicleToDatabase(src, model, plate)
        local xPlayer = exports.qbx_core:GetPlayer(src)
        if not xPlayer then return false end
        local vehicleClass = TG.spawnVehicle.GetVehicleClass(src, model)

        local pedCoords = GetEntityCoords(GetPlayerPed(src))
        local heading = GetEntityHeading(GetPlayerPed(src))
        local coords = { x = pedCoords.x, y = pedCoords.y, z = pedCoords.z, w = heading }
        local vehicleId = exports.qbx_vehicles:CreatePlayerVehicle({
            model = model,
            citizenid = xPlayer.PlayerData.citizenid,
            props = {
                plate = plate
            }
        })

        if not vehicleId then return false end

        local VehicleSpawnata = exports.qbx_vehicles:GetPlayerVehicle(vehicleId)

        if not VehicleSpawnata then return false end

        local vehicleData = VehicleSpawnata.props or {}
        vehicleData.plate = plate

        local netId,vehicle = TG.spawnVehicle.SetUp(VehicleSpawnata.modelName, vehicleClass, src, true, vehicleData, 0, coords)

        if (netId and vehicle) then
            return true
        else
            return false
        end
    end

    function Core.updateVehicle(plate, prop, cb)
        cb(true)
    end

    function Core.UpdatePlate(oplate, nplate, src)

    end

    function Core.SetVehicleOwner(src, plate)
        local vehicleId = exports.qbx_vehicles:GetVehicleIdByPlate(plate)
        if src and src > 0 then
            local xPlayer = Core.GetPlayer(src)
            if not xPlayer then return false end
            local success, error = exports.qbx_vehicles:SetPlayerVehicleOwner(vehicleId, xPlayer.PlayerData.citizenid)
            if success then
                return true
            else
                print(string.format('Can\'t set vehicle owner. error:%s', error))
                return false
            end
        else
            local success, error = exports.qbx_vehicles:SetPlayerVehicleOwner(vehicleId, nil)
            if success then
                return true
            else
                print(string.format('Can\'t set vehicle owner. error:%s', error))
                return false
            end
        end
    end

    function Core.GetVehicles(src, plate)
        local xPlayer = Core.GetPlayer(src)
        if not xPlayer then
            return {}
        end
        local data = exports.qbx_vehicles:GetPlayerVehicles({
            citizenid = xPlayer.PlayerData.citizenid
        })
    
        local vehicles = {}
    
        for _, vehicle in pairs(data) do
            local vehiclePlate = vehicle.props and vehicle.props.plate
    
            if plate and vehiclePlate == plate then
                return vehicle
            end
    
            vehicles[#vehicles + 1] = {
                label = vehicle.modelName,
                value = vehicle.modelName,
                plate = vehiclePlate or '',
                state = vehicle.state,
                garage = vehicle.garage or 'not have'
            }
        end
    
        return vehicles
    end

    function Core.SpawnVehicle(src, data, cb)
        local vehicle = Core.GetVehicles(src, data.plate)
        if not vehicle then return false end
        local vehicleClass = TG.spawnVehicle.GetVehicleClass(src, vehicle.modelName)
        local pedCoords = GetEntityCoords(GetPlayerPed(src))
        local heading = GetEntityHeading(GetPlayerPed(src))
        local coords = { x = pedCoords.x, y = pedCoords.y, z = pedCoords.z, w = heading }
        local netId, vehicleres = TG.spawnVehicle.SetUp(vehicle.modelName, vehicleClass, src, true, vehicle.props, 0, coords) 
        if cb then
            cb(netId and vehicleres)
        else
            return netId and vehicleres
        end
    end

    function Core.DeleteVehicle(target, plate)
        local success,res = exports.qbx_vehicles:DeletePlayerVehicles('plate', plate)
        if not success then
            print(string.format('[Error]DeleteVehicle\nCode: %s\nMessage: %s', res.code, res.message))
        end
        return success
    end

    function Core.getJobsAndEmploy()
        local data = Core.GetJobs()
        for k,v in pairs(data)do
           v.totalPlayer = #exports.qbx_core:GetGroupMembers(k, 'job')
        end
        return data
    end

    function Core.createJob(jobName, jobLabel, grades)
        local isExist = exports.qbx_core:GetJob(jobName)
        if isExist then
            return false, 'Job already exists'
        end
        local setGrades = {}
        for i=1, #grades do
            setGrades[grades[i].grade] = {
                name = grades[i].label,
                payment = grades[i].salary
            }
        end
        local success, message = exports.qbx_core:CreateJob(jobName, {label = jobLabel, grades = setGrades}, true)

        return success, message
    end

    function Core.GetJobData(job)
        local isExist = exports.qbx_core:GetJob(job)
        if not isExist then
            return false, 'Job not found'
        end

        local grades = {}
        if isExist.grades then
            for k, v in pairs(isExist.grades) do
                local gradeKey = tonumber(k) or 0
                table.insert(grades, {
                    grade = gradeKey,
                    name = string.lower(v.name),
                    label = v.name,
                    salary = v.payment or 0
                })
            end
            table.sort(grades, function(a, b)
                return a.grade < b.grade
            end)
        end

        local jobPlayers = exports.qbx_core:GetGroupMembers(job, 'job')
        local totalPlayers = {}
        if #jobPlayers > 0 then
            for k,v in pairs(jobPlayers)do
                local player = exports.qbx_core:GetPlayerByCitizenId(v.citizenid)
                if player then
                    table.insert(totalPlayers, {
                        label = params.name(player),
                        grade = v.grade,
                        sex = (params.gender(player) == 1 and 'f' or 'm'),
                        id = player.PlayerData.source
                    })
                end
            end
        end

        local selectJob = JobData.GetSelectedJob(job)

        local data = {
            name = job,
            label = isExist.label,
            grades = grades,
            players = totalPlayers,
            dutyzones = selectJob and selectJob.dutyzones or {},
            blips = selectJob and selectJob.blips or {},
            stashes = selectJob and selectJob.stashes or {},
            vehicles = selectJob and selectJob.vehicles or {},
            garages = selectJob and selectJob.garages or {}
        }
        return data
    end

    function Core.AddJobGrade(job, grade, gradeData)
        local isExist = exports.qbx_core:GetJob(job)
        if not isExist then
            return false, 'Job not found'
        end
        exports.qbx_core:UpsertJobGrade(job, grade, {name = gradeData.label, payment = gradeData.salary}, true)
        return true
    end

    function Core.DeleteJobGrade(job, grade)
        local isExist = exports.qbx_core:GetJob(job)
        if not isExist then return false end
        exports.qbx_core:UpsertJobGrade(job, grade, nil, true)
        return true
    end

    function Core.SetJobDuty(src, onDuty)
        exports.qbx_core:SetJobDuty(src, onDuty)
    end

    Core.AddJobVehicle = JobData.AddJobVehicle
    Core.AddJobDutyZone = JobData.AddJobDutyZone
    Core.EditJobVehicle = JobData.EditJobVehicle
    Core.DeleteJobVehicle = JobData.DeleteJobVehicle
    Core.AddJobBlip = JobData.AddJobBlip
    Core.DeleteJobBlip = JobData.DeleteJobBlip
    Core.AddJobStash = JobData.AddJobStash
    Core.DeleteJobStash = JobData.DeleteJobStash
    Core.AddJobGarage = JobData.AddJobGarage
    Core.DeleteJobGarage = JobData.DeleteJobGarage

    TG.callback.register('tg_lib:getJobData', function(source, job)
        return JobData.GetSelectedJob(job)
    end)

    TG.callback.register('tg_lib:callback:getjobvehicles', function(source)
        local job = Core.GetPlayerJob(source)
        if not job then return {} end
        return JobData.GetJobGarageVehicles(job.name, job.grade.level)
    end)

    RegisterNetEvent('tg_lib:server:spawnJobVehicle', function(modelName, className, coords, modelHash)
        local src = source
        local job = Core.GetPlayerJob(src)
        if not job then return end

        JobData.SpawnVehicle(job.name,modelName, className, coords, src, modelHash)
    end)

    TG.Core = Core
end

RegisterNetEvent('tg_lib:onFrameworkStart')
AddEventHandler('tg_lib:onFrameworkStart', function(resourceName)
    if resourceName == 'qbx_core' then
        CreateThread(function()
            initiateFrameworkQbx()
        end)
    end
end)