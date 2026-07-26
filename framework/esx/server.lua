local function initiateFrameworkEsx()
    local Core = {}
    local ESX = exports["es_extended"]:getSharedObject()
    local result = TG.database.isExist('single', 'SELECT COUNT(*) as count FROM users')
    local vehicleList = TG.database.isExist('query', 'SELECT * FROM vehicles', {})
    Core.totalPlayers = result and result.count or 0  
    Core.vehicleList = {}
    Core.framework = 'esx'

    local JobData = TG.loadModule(TG.name, 'framework/jobs.lua')

    for k,v in pairs(vehicleList) do
        table.insert(Core.vehicleList, {
            label = v.name, 
            value = v.model,
            hash = joaat(v.model)
        })
    end

    local function getVehicleName(hash)
        for k,v in pairs(Core.vehicleList) do
            if v.hash == hash then
                return v.label
            end
        end
        return nil
    end

    function Core.GetPlayer(src)
        local xPlayer = ESX.GetPlayerFromId(src)
        if not xPlayer then return false end
        return xPlayer
    end

    function Core.HasPerms(src, perm)
        if not src or not perm then return false end
        if IsPlayerAceAllowed(src, perm) then
            return true
        end
        local cleanPerm = perm
        if type(perm) == 'string' and perm:sub(1, 6) == 'group.' then
            cleanPerm = perm:sub(7)
        end
        local xPlayer = Core.GetPlayer(src)
        if not xPlayer then return false end
        return (xPlayer.group == cleanPerm) and true or false
    end

    function Core.GetPlayers()
        local xPlayers = {}
        for k,v in pairs(ESX.GetExtendedPlayers()) do
            local playerName = v.getName()
            local playerGender = v.sex == 1 and 'f' or 'm'
            local data = {
                label = string.format('[%s] %s', k, playerName),
                name = playerName,
                id = k,
                value = k,
                sex = playerGender,
                description = string.format('Select player %s to access his details, FivemName : %s', v.source, GetPlayerName(v.source)),
                icon = playerGender == 'f' and 'venus' or 'mars'
            }
            xPlayers[#xPlayers+1]=data
        end
        table.sort(xPlayers, function(a,b)
            return a.id < b.id
        end)
        return xPlayers
    end

    function Core.GetPlayerJob(src)
        local xPlayer = Core.GetPlayer(src)
        if not xPlayer then return false end
        return xPlayer.job
    end

    function Core.GetPlayerName(src)
        local xPlayer = Core.GetPlayer(src)
        if not xPlayer then return false end
        return xPlayer.getName()
    end

    function Core.GetPlayerAccount(src, account)
        local xPlayer = Core.GetPlayer(src)
        if not xPlayer then return false end
        return xPlayer.getAccount(account).money
    end

    function Core.AddMoney(src, account, amount)
        local xPlayer = Core.GetPlayer(src)
        if not xPlayer then return false end
        xPlayer.addAccountMoney(account, amount, 'tg_lib')
        return true
    end

    function Core.RemoveMoney(src, account, amount)
        local xPlayer = Core.GetPlayer(src)
        if not xPlayer then return false end
        xPlayer.removeAccountMoney(account, amount, 'tg_lib')
        return true
    end

    function Core.GetJobs()
        local Jobs = {}
        for k,v in pairs(ESX.GetJobs()) do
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
        local xPlayer = Core.GetPlayer(src)
        if not xPlayer then return false end
        xPlayer.setJob(job, grade, true)
        return true
    end

    function Core.PlateExist(plate)
        local result = TG.database.isExist('scalar', 'SELECT plate FROM owned_vehicles WHERE plate = ?', {plate})
        if result then return true else return false end
    end

    function Core.AddVehicleToDatabase(src, model, plate)
        local xPlayer = Core.GetPlayer(src)
        if not xPlayer then return false end
        local vehicleClass = TG.spawnVehicle.GetVehicleClass(src, model)
        local pedCoords = GetEntityCoords(GetPlayerPed(src))
        local heading = GetEntityHeading(GetPlayerPed(src))
        local coords = { x = pedCoords.x, y = pedCoords.y, z = pedCoords.z, w = heading }
        local result = TG.database.isExist('insert', 'INSERT INTO owned_vehicles (owner, plate, vehicle) VALUES (?, ?, ?)', {xPlayer.getIdentifier(), plate, json.encode({model = joaat(model), plate = plate})})
        if not result then return false end
        local vehicleData = {plate=plate}
        local netId,vehicle = TG.spawnVehicle.SetUp(model, vehicleClass, src, true, vehicleData, 0, coords)

        if (netId and vehicle) then
            return true
        else
            return false
        end
    end

    function Core.updateVehicle(plate, prop, cb)
        TG.database.execute('update','UPDATE owned_vehicles SET vehicle = ? WHERE plate = ?', {json.encode(prop), plate}, function(res)
            if cb then cb(res and true or false) end
        end)
    end

    function Core.UpdatePlate(oplate, nplate, src)
        TG.database.execute('update', 'UPDATE owned_vehicles SET plate = ? WHERE plate = ?', {nplate, oplate}, function(res)
            if src then
                TG.notification.Success(src,'plate has been updated', 'tg_lib', 5000 )
            end
        end)
    end

    function Core.SetVehicleOwner(src, plate)
        
        if src and src > 0 then
            local xPlayer = Core.GetPlayer(src)
            if not xPlayer then return false end
            TG.database.execute('update', 'UPDATE owned_vehicles SET owner = ? WHERE plate = ?', {xPlayer.identifier, plate} ,function(res)
                if not res then
                 print(string.format('Can\'t set vehicle owner. error:%s', error))
                end  
            end)
        else
            TG.database.execute('query', 'DELETE FROM owned_vehicles WHERE plate = ?', {plate}, function(res)
                if not res then
                 print(string.format('Can\'t set vehicle owner. error:%s', error))
                end   
            end)
        end
    end

    function Core.GetVehicles(src, plate, isProp)
        local xPlayer = Core.GetPlayer(src)
        if not xPlayer then return end
        if plate then
            local result = TG.database.isExist('single', 'SELECT * FROM owned_vehicles WHERE owner = ? and plate = ?', {xPlayer.getIdentifier(), plate})
            if not result then return {} end
            local label = getVehicleName(result.vehicle.model)
            local vehicle = {
                label = label,
                value = label,
                plate = plate,
                state = result.stored,
                garage = result.parking
    
            }
            if isProp then
                vehicle.props = json.decode(result.vehicle)
            end
    
            return vehicle
        else
            local results = TG.database.isExist('query', 'SELECT * FROM owned_vehicles WHERE owner = ?', {xPlayer.getIdentifier()})
            local vehicles = {}
            for _, result in pairs(results) do
                local label = getVehicleName(result.vehicle.model)
                table.insert(vehicles, {
                    label = label,
                    value = label,
                    plate = result.plate,
                    state = result.stored,
                    garage = result.parking,
                    props = isProp and json.decode(result.vehicle) or nil
                })
            end
            return vehicles
        end
    end

    function Core.SpawnVehicle(src, data, cb)
        local vehicle = Core.GetVehicles(src, data.plate, true)
        if not vehicle then return false end
        local vehicleClass = TG.spawnVehicle.GetVehicleClass(src, vehicle.value)
        local pedCoords = GetEntityCoords(GetPlayerPed(src))
        local heading = GetEntityHeading(GetPlayerPed(src))
        local coords = { x = pedCoords.x, y = pedCoords.y, z = pedCoords.z, w = heading }
        local netId, vehicleres = TG.spawnVehicle.SetUp(vehicle.value, vehicleClass, src, true, vehicle.props, 0, coords)
        if cb then
            cb(netId and vehicleres)
        else
            return netId and vehicleres
        end
    end

    function Core.DeleteVehicle(target, plate)
        local success = TG.database.isExist('query', 'DELETE FROM owned_vehicles WHERE plate = ?', {plate})
        return success and true or false
    end

    function Core.getJobsAndEmploy()
        local data = Core.GetJobs()
        for k,v in pairs(data)do
           v.totalPlayer = #ESX.GetExtendedPlayers('job', k)
        end
        return data
    end

    function Core.createJob(jobName, jobLabel, grades)
        local success = ESX.CreateJob(jobName, jobLabel, grades)
        local message = success and 'done' or 'error'
        return success, message
    end

    function Core.GetJobData(job)
        local isExist = ESX.Jobs[job]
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
        local totalPlayers = {}
        local jobPlayers = ESX.GetExtendedPlayers('job', job)
        if #jobPlayers > 0 then
            for k, v in pairs(jobPlayers) do
                table.insert(totalPlayers, {
                    label = v.getName(),
                    grade = v.getJob().grade,
                    sex = (v.sex == 1 and 'f' or 'm'),
                    id = v.source
                })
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
        return false, 'This function not work in esx, we will add in future'
    end

    function Core.DeleteJobGrade(job, grade)
        local success = TG.database.isExist('query', 'DELETE FROM job_grades WHERE job_name = ? AND grade =?', {job, grade})
        return success and true or false
    end

    function Core.SetJobDuty(src, onDuty)
        local xPlayer = Core.GetPlayer(src)
        if not xPlayer then return false end
        local job = xPlayer.getJob()
        xPlayer.setJob(job.name, job.gradeData, onDuty)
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

    TG.callback.register('tg_lib:esx:getvehiclelist', function(source)
        return Core.vehicleList
    end)

    TG.callback.register('tg_lib:esx:getjobduty', function(source)
        local xPlayer = Core.GetPlayer(source)
        if not xPlayer then return false end
        return xPlayer.getMeta['jobDuty']
    end)

    TG.Core = Core
end

RegisterNetEvent('tg_lib:onFrameworkStart')
AddEventHandler('tg_lib:onFrameworkStart', function(resourceName)
    if resourceName == 'es_extended' then
        CreateThread(function()
            initiateFrameworkEsx()
        end)
    end
end)