local commands = {}
local suggestions = {}

local function addSuggestion(src, name, properties)
    if not properties then return end

    local params = {}

    if properties.params then
        for i = 1, #properties.params do
            local p = properties.params[i]

            params[#params + 1] = {
                name = p.name,
                help = p.help or ''
            }
        end
    end

    TriggerClientEvent('chat:addSuggestion', src, '/' .. name, properties.help or '', params)
end

AddEventHandler('playerJoining', function()
    local src = source

    for name, props in pairs(suggestions) do
        addSuggestion(src, name, props)
    end
end)

local function hasPermission(src, perm, cmdName)
    if not perm then return true end
    if src == 0 or tostring(src) == "0" then return true end

    local srcStr = tostring(src)

    if IsPlayerAceAllowed(srcStr, perm) then
        return true
    end
    
    if cmdName and IsPlayerAceAllowed(srcStr, 'command.' .. cmdName) then
        return true
    end

    if TG.Core and TG.Core.HasPerms then
        return TG.Core.HasPerms(src, perm)
    end
    return false
end

local function parseArgs(source, inputArgs, params)
    local parsed = {}

    for i = 1, #params do
        local param = params[i]
        local value = inputArgs[i]

        if not value then
            if not param.optional then
                return false, ("Missing argument: %s"):format(param.name)
            end
        else
            if param.type == 'number' then
                value = tonumber(value)
                if not value then
                    return false, ("Invalid number for %s"):format(param.name)
                end

            elseif param.type == 'playerId' then
                if value == 'me' then value = source end
                value = tonumber(value)
                if not value or not GetPlayerName(value) then
                    return false, ("Invalid playerId for %s"):format(param.name)
                end
            end

            parsed[param.name] = value
        end
    end

    return true, parsed
end

local registeredCommands = {}

function commands.add(name, properties, cb)
    local invoker = GetInvokingResource() or GetCurrentResourceName()
    
    if registeredCommands[name] then
        registeredCommands[name] = {
            resource = invoker,
            cb = cb,
            properties = properties
        }
        suggestions[name] = properties
        return
    end

    registeredCommands[name] = {
        resource = invoker,
        cb = cb,
        properties = properties
    }
    suggestions[name] = properties

    RegisterCommand(name, function(source, args, raw)
        local cmdData = registeredCommands[name]
        if not cmdData then return end
        
        local props = cmdData.properties
        if props.restricted then
            if not hasPermission(source, props.restricted, name) then
                print(("Player %s tried to use %s without permission"):format(source, name))
                if TG.notification then
                    TG.notification.Error(source, ("You do not have permission to use the /%s command."):format(name), "No Permission")
                end
                return
            end
        end

        local success, result = parseArgs(source, args, props.params or {})
        if not success then
            print(result)
            return
        end

        if GetResourceState(cmdData.resource) == 'started' then
            cmdData.cb(source, result, raw)
        else
            print(("^1[TG Lib] Command /%s failed: Resource %s is not started.^7"):format(name, cmdData.resource))
        end
    end, false)

    for _, playerId in ipairs(GetPlayers()) do
        addSuggestion(tonumber(playerId), name, properties)
    end
end

TG.commands = commands