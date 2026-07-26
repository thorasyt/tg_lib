local jobSavedData = TG.loadModule(TG.name, 'shared/jobdata.lua')

local function serializeTable(val, indent)
    indent = indent or ""
    local nextIndent = indent .. "    "
    local t = type(val)
    if t == "table" then
        local parts = {}
        local keys = {}
        local isArray = true
        local maxIndex = 0
        for k, v in pairs(val) do
            if type(k) == "number" and k > 0 and math.floor(k) == k then
                if k > maxIndex then maxIndex = k end
            else
                isArray = false
            end
            table.insert(keys, k)
        end
        
        if isArray and #keys == maxIndex then
            for i = 1, maxIndex do
                local v = val[i]
                table.insert(parts, nextIndent .. serializeTable(v, nextIndent))
            end
            if #parts == 0 then return "{}" end
            return "{\n" .. table.concat(parts, ",\n") .. "\n" .. indent .. "}"
        else
            table.sort(keys, function(a, b)
                local ta, tb = type(a), type(b)
                if ta ~= tb then
                    return ta < tb
                else
                    return tostring(a) < tostring(b)
                end
            end)
            for _, k in ipairs(keys) do
                local v = val[k]
                local keyStr
                if type(k) == "string" then
                    if k:match("^[a-zA-Z_][a-zA-Z0-9_]*$") then
                        keyStr = k
                    else
                        keyStr = string.format("[%q]", k)
                    end
                else
                    keyStr = string.format("[%s]", tostring(k))
                end
                
                local valStr = serializeTable(v, nextIndent)
                if valStr then
                    table.insert(parts, nextIndent .. keyStr .. " = " .. valStr)
                end
            end
            if #parts == 0 then return "{}" end
            return "{\n" .. table.concat(parts, ",\n") .. "\n" .. indent .. "}"
        end
    elseif t == "string" then
        return string.format("%q", val)
    elseif t == "number" or t == "boolean" then
        return tostring(val)
    elseif t == "vector2" then
        return string.format("vector2(%s, %s)", tostring(val.x), tostring(val.y))
    elseif t == "vector3" then
        return string.format("vector3(%s, %s, %s)", tostring(val.x), tostring(val.y), tostring(val.z))
    elseif t == "vector4" then
        return string.format("vector4(%s, %s, %s, %s)", tostring(val.x), tostring(val.y), tostring(val.z), tostring(val.w))
    else
        return nil
    end
end

local function saveJobData()
    local content = "return " .. serializeTable(jobSavedData) .. "\n"
    SaveResourceFile(TG.name, "shared/jobdata.lua", content, -1)
end

local function updateJobbedPlayers(jobName)
    if not jobName then return end

    local players = GetPlayers()
    for i = 1, #players do
        local src = tonumber(players[i])
        if src and TG and TG.Core and TG.Core.GetPlayerJob then
            local job = TG.Core.GetPlayerJob(src)
            if job and job.name == jobName then
                TriggerClientEvent('tg_core:jobdata:init', src)
            end
        end
    end
end

return {
    GetSelectedJob = function(job)
        if not jobSavedData[job] then return false end
        return jobSavedData[job]
    end,
    
    AddJobVehicle = function(data)
        if not data or not data.job or data.grade == nil or not data.name then
            return false, "Invalid vehicle data"
        end
    
        local job = data.job
        local grade = tonumber(data.grade)
    
        if not grade then
            return false, "Invalid grade"
        end
    
        if not jobSavedData[job] then
            jobSavedData[job] = {
                vehicles = {}
            }
        end
    
        jobSavedData[job].vehicles = jobSavedData[job].vehicles or {}
    
        local vehicles = jobSavedData[job].vehicles
    
        local index = 0
        local id
    
        repeat
            id = CreateIdForAction("vehicles", index)
            index = index + 1
        until not vehicles[id]
    
        vehicles[id] = {
            id = id,
            label = data.label or data.name,
            grade = grade,
            name = data.name,
            mods = {}
        }
    
        saveJobData()
        updateJobbedPlayers(job)
    
        return true, id
    end,

    AddJobDutyZone = function(job, radius, coords, label, id)
        if not jobSavedData[job] then
            jobSavedData[job] = {
                dutyzones = {}
            }
        end
        jobSavedData[job].dutyzones = jobSavedData[job].dutyzones or {}
        local dutyzones = jobSavedData[job].dutyzones

        if not id then
            local index = 0
            repeat
                id = CreateIdForAction("duty", index)
                index = index + 1
            until not dutyzones[id]
        end

        dutyzones[id] = {
            id = id,
            x = coords.x,
            y = coords.y,
            z = coords.z,
            w = coords.w,
            label = label,
            radius = radius
        }

        saveJobData()
        updateJobbedPlayers(job)
        return true, id
    end,

    EditJobVehicle = function(data)
        if not data or not data.job or not data.id then
            return false, "Invalid vehicle data"
        end
        local job = data.job
        local id = data.id
        if not jobSavedData[job] or not jobSavedData[job].vehicles then
            return false, "Job not found."
        end
        local vehicles = jobSavedData[job].vehicles
        if not vehicles[id] then
            return false, "Vehicle not found."
        end
        local grade = tonumber(data.grade)
        if not grade then
            return false, "Invalid grade"
        end

        for k, v in pairs(vehicles) do
            if k ~= id and v.name == data.name then
                return false, "Vehicle name already exists."
            end
        end

        vehicles[id] = {
            id = id,
            label = data.label or data.name,
            grade = grade,
            name = data.name,
            mods = {}
        }

        saveJobData()
        updateJobbedPlayers(job)
        return true
    end,

    DeleteJobVehicle = function(job, id)
        if not jobSavedData[job] or not jobSavedData[job].vehicles then
            return false, "Job not found."
        end
        if not jobSavedData[job].vehicles[id] then
            return false, "Vehicle not found."
        end
        jobSavedData[job].vehicles[id] = nil
        saveJobData()
        updateJobbedPlayers(job)
        return true
    end,

    DeleteJobDutyZone = function(job, id)
        if not jobSavedData[job] or not jobSavedData[job].dutyzones then
            return false, "Job not found."
        end
        if not jobSavedData[job].dutyzones[id] then
            return false, "Zone not found."
        end
        jobSavedData[job].dutyzones[id] = nil
        saveJobData()
        updateJobbedPlayers(job)
        return true
    end,

    AddJobBlip = function(job, label, coords, blipData, id)
        if not jobSavedData[job] then
            jobSavedData[job] = {
                blips = {}
            }
        end
        jobSavedData[job].blips = jobSavedData[job].blips or {}
        local blips = jobSavedData[job].blips

        if not id then
            local index = 0
            repeat
                id = CreateIdForAction("blip", index)
                index = index + 1
            until not blips[id]
        end

        blips[id] = {
            id = id,
            x = coords.x,
            y = coords.y,
            z = coords.z,
            w = coords.w,
            label = label,
            scale = blipData.scale or blipData[1] or 1.0,
            color = blipData.color or blipData[2] or 1,
            sprite = blipData.sprite or blipData[3] or 1
        }

        saveJobData()
        updateJobbedPlayers(job)
        return true, id
    end,

    DeleteJobBlip = function(job, id)
        if not jobSavedData[job] or not jobSavedData[job].blips then
            return false, "Job not found."
        end
        if not jobSavedData[job].blips[id] then
            return false, "Blip not found."
        end
        jobSavedData[job].blips[id] = nil
        saveJobData()
        updateJobbedPlayers(job)
        return true
    end,

    AddJobStash = function(job, label, coords, stashData, id)
        if not jobSavedData[job] then
            jobSavedData[job] = {
                stashes = {}
            }
        end
        jobSavedData[job].stashes = jobSavedData[job].stashes or {}
        local stashes = jobSavedData[job].stashes

        if not id then
            local index = 0
            repeat
                id = CreateIdForAction("stash", index)
                index = index + 1
            until not stashes[id]
        end

        stashes[id] = {
            id = id,
            x = coords.x,
            y = coords.y,
            z = coords.z,
            w = coords.w,
            label = label,
            weight = stashData.weight or 500000,
            slots = stashData.slots or 50
        }

        saveJobData()
        if TG.Inventory and TG.Inventory.RegisterStash then
            local uniqueId = string.format('%s_%s', job, id)
            local coordsVec = coords and vec3(coords.x, coords.y, coords.z) or nil
            TG.Inventory.RegisterStash(uniqueId, label..' stash', stashData.slots or 50, stashData.weight or 500000, false, {job}, coordsVec)
        end
        updateJobbedPlayers(job)
        return true, id
    end,

    DeleteJobStash = function(job, id)
        if not jobSavedData[job] or not jobSavedData[job].stashes then
            return false, "Job not found."
        end
        if not jobSavedData[job].stashes[id] then
            return false, "Stash not found."
        end
        jobSavedData[job].stashes[id] = nil
        saveJobData()
        updateJobbedPlayers(job)
        return true
    end,

    AddJobGarage = function(job, label, coords, garageData, id)
        if not jobSavedData[job] then
            jobSavedData[job] = {
                garages = {}
            }
        end
        jobSavedData[job].garages = jobSavedData[job].garages or {}
        local garages = jobSavedData[job].garages

        if not id then
            local index = 0
            repeat
                id = CreateIdForAction("garage", index)
                index = index + 1
            until not garages[id]
        end

        garages[id] = {
            id = id,
            x = coords.x,
            y = coords.y,
            z = coords.z,
            w = coords.w,
            label = label,
            hasBlip = garageData.hasBlip ~= false
        }

        saveJobData()
        updateJobbedPlayers(job)
        return true, id
    end,

    DeleteJobGarage = function(job, id)
        if not jobSavedData[job] or not jobSavedData[job].garages then
            return false, "Job not found."
        end
        if not jobSavedData[job].garages[id] then
            return false, "Garage not found."
        end
        jobSavedData[job].garages[id] = nil
        saveJobData()
        updateJobbedPlayers(job)
        return true
    end,

    GetJobGarageVehicles = function(job, grade)
        if not jobSavedData[job] or not jobSavedData[job].vehicles then
            return {}
        end
        local options = {}
        for k,v in pairs(jobSavedData[job].vehicles) do
            table.insert(options, {
                label = v.label,
                value = v.id,
                description = v.name
            })
        end
        return options
    end,

    SpawnVehicle = function(job, id, class, coords, src, modelHash)
        local vehicle = jobSavedData[job].vehicles[id]
        if not vehicle then
            return false, "Vehicle not found."
        end
        local vehicleData = {}
        if vehicle.mods then
            for k, v in pairs(vehicle.mods) do
                vehicleData[k] = v
            end
        end
        if not vehicleData.plate then
            local prefix = string.sub(job, 1, 3):upper()
            vehicleData.plate = prefix .. string.random("111AA")
        end
        vehicleData.model = vehicleData.model or modelHash or joaat(vehicle.name)

        TG.spawnVehicle.SetUp(vehicle.name, class, src, true, vehicleData, 0, coords)
    end,
}
