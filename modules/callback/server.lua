local callback = {}
callback.requests = {}
callback.storage = {}
callback.id = 0

function callback.register(name, cb)
    local resource = GetInvokingResource() or "tc_core"

    callback.storage[name] = {
        resource = resource,
        cb = cb
    }
end

local function Execute(id, cb, ...)
    local success, err = pcall(cb, ...)
    if not success then
        print(("[^1ERROR^7] Callback failed (ID: %s)"):format(id))
        print("^3Error:^7 " .. tostring(err))
    end
end

local function Trigger(player, event, cb, invoker, ...)
    local requestId = callback.id
    callback.id += 1

    local isAwait = (cb == false)

    local p = isAwait and promise.new() or nil

    callback.requests[requestId] = {
        await = isAwait,
        cb = p or cb
    }

    TriggerClientEvent('tc_core:client:callback', player, event, requestId, invoker, ...)

    return p
end

local function ServerReceive(player, event, requestId, invoker, ...)
    local stored = callback.storage[event]
    if not stored then
        return
    end

    local cbFunc = stored.cb
    local hasResponded = false
    local returnCb = function(...)
        if hasResponded then return end
        hasResponded = true
        TriggerClientEvent('tc_core:client:callback-response', player, requestId, invoker, ...)
    end

    local success, r1, r2, r3, r4 = pcall(cbFunc, player, ...)
    if not success then
        print(("[^1ERROR^7] Server callback '%s' failed: %s"):format(event, r1))
        returnCb(nil)
    else
        returnCb(r1, r2, r3, r4)
    end
end

local function ReceiveClient(requestId, invoker, ...)
    local req = callback.requests[requestId]

    if not req then
        return
    end

    callback.requests[requestId] = nil

    if req.await then
        req.cb:resolve({ ... })
    else
        req.cb(...)
    end
end

function callback.run(event, playerId, cb, ...)
    local invoker = GetInvokingResource() or "tc_core"
    Trigger(playerId, event, cb, invoker, ...)
end

function callback.await(event, playerId, ...)
    local invoker = GetInvokingResource() or "tc_core"

    local p = Trigger(playerId, event, false, invoker, ...)
    if not p then return end

    SetTimeout(15000, function()
        if p.state == "pending" then
            p:reject("Callback timeout")
        end
    end)

    local result = Citizen.Await(p)
    return table.unpack(result)
end

function callback.exists(event)
    return callback.storage[event] ~= nil
end

RegisterNetEvent('tc_core:server:callback', function(event, requestId, invoker, ...)
    local src = source
    local args = table.pack(...)
    CreateThread(function()
        ServerReceive(src, event, requestId, invoker, table.unpack(args, 1, args.n))
    end)
end)

RegisterNetEvent('tc_core:server:callback-response', function(requestId, invoker, ...)
    ReceiveClient(requestId, invoker, ...)
end)

AddEventHandler('onResourceStop', function(resourceName)
    for k, v in pairs(callback.storage) do
        if v.resource == resourceName then
            callback.storage[k] = nil
        end
    end
end)

TG.callback = callback