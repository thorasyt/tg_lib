local callback = {}
callback.requests = {}
callback.storage = {}
callback.id = 0

function callback.register(event, cb)
    local invoker = GetInvokingResource() or "tc_core"

    callback.storage[event] = {
        invoker = invoker,
        cb = cb
    }
end

local function Execute(cb, id, ...)
    local success, err = pcall(cb, ...)
    if not success then
        print(("[^1ERROR^7] Callback failed (ID: %s): %s^0"):format(id, err))
    end
end

local function Trigger(event, cb, invoker, ...)
    local requestId = callback.id
    callback.id += 1

    local isPromise = (cb == false)
    local p = isPromise and promise.new() or nil

    callback.requests[requestId] = {
        await = isPromise,
        cb = p or cb
    }

    TriggerServerEvent('tc_core:server:callback', event, requestId, invoker, ...)

    return p
end

local function ReceiveServerResponse(requestId, invoker, ...)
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

local function ReceiveClientCall(event, requestId, invoker, ...)
    local stored = callback.storage[event]

    if not stored then
        return
    end

    local hasResponded = false
    local returnCb = function(...)
        if hasResponded then return end
        hasResponded = true
        TriggerServerEvent("tc_core:server:callback-response", requestId, invoker, ...)
    end

    local success, r1, r2, r3, r4 = pcall(stored.cb, ...)
    if not success then
        print(("[^1ERROR^7] Client callback '%s' failed: %s"):format(event, r1))
        returnCb(nil)
    else
        returnCb(r1, r2, r3, r4)
    end
end

function callback.run(event, cb, ...)
    local invoker = GetInvokingResource() or "tc_core"
    Trigger(event, cb, invoker, ...)
end

function callback.await(event, ...)
    local invoker = GetInvokingResource() or "tc_core"

    local p = Trigger(event, false, invoker, ...)
    if not p then return end

    SetTimeout(15000, function()
        if p.state == "pending" then
            p:reject("Callback timeout")
        end
    end)

    local result = Citizen.Await(p)
    return table.unpack(result)
end

function callback.DoesClientHasCallback(event)
    return callback.storage[event] ~= nil
end

RegisterNetEvent('tc_core:client:callback-response', function(requestId, invoker, ...)
    ReceiveServerResponse(requestId, invoker, ...)
end)

RegisterNetEvent('tc_core:client:callback', function(event, requestId, invoker, ...)
    local args = table.pack(...)
    CreateThread(function()
        ReceiveClientCall(event, requestId, invoker, table.unpack(args, 1, args.n))
    end)
end)

AddEventHandler('onResourceStop', function(resourceName)
    if GetCurrentResourceName() == resourceName then return end

    for k, v in pairs(callback.storage) do
        if v.invoker == resourceName then
            callback.storage[k] = nil
        end
    end
end)

TG.callback = callback
