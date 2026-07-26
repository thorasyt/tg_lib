local resourceName = GetCurrentResourceName()
local context = IsDuplicityVersion() and 'server' or 'client'
local cache = {
    playerId = context == 'client' and PlayerId() or nil,
    ped = context == 'client' and PlayerPedId() or nil,
}

local function wrapTable(key, tbl)
    if type(tbl) ~= 'table' then return tbl end

    if key == 'callback' then
        setmetatable(tbl, {
            __call = function(self, ...)
                return self.run(...)
            end
        })
    elseif key == 'Core' then
        setmetatable(tbl, {
            __call = function(self, ...)
                return self.framework
            end
        })
    elseif key == 'announcement' then
        setmetatable(tbl, {
            __call = function(self, ...)
                return self.Show(...)
            end
        }) 
    elseif key == 'notification' then
        setmetatable(tbl, {
            __call = function(self, ...)
                return tbl.Show(...)
            end
        })
    elseif context == 'server' then
        if key == 'commands' then
            setmetatable(tbl, {
                __call = function(self, ...)
                    return self.add(...)
                end
            })
        end
    else
        if key == 'alertdialog' then
            setmetatable(tbl, {
                __call = function(self, ...)
                    return tbl.Show(...)
                end
            }) 
        elseif key == 'contextMenu' then
            setmetatable(tbl, {
                __call = function(self, ...)
                    return tbl.Show(...)
                end
            }) 
        elseif key == 'inputDialog' then
            setmetatable(tbl, {
                __call = function(self, ...)
                    return tbl.Show(...)
                end
            })
        elseif key == 'menu' then
            setmetatable(tbl, {
                __call = function(self, ...)
                    return tbl.Show(...)
                end
            })
        elseif key == 'TextUI' then
            setmetatable(tbl, {
                __call = function(self, ...)
                    return self.Show(...)
                end
            })
        elseif key == 'permission' then
            setmetatable(tbl, {
                __call = function(self, permission)
                    return TG.callback.await('tg-lib:hasPermission', permission)
                end
            })
        end
    end

    return tbl
end

local string_char = string.char
local math_random = math.random

local function getLetter() return string_char(math_random(65, 90)) end
local function getLowerLetter() return string_char(math_random(97, 122)) end
local function getInt() return math_random(0, 9) end
local function getAlphanumeric() return math_random(0, 1) == 1 and getLetter() or getInt() end

local formatChar = {
    ['1'] = getInt,
    ['A'] = getLetter,
    ['a'] = getLowerLetter,
    ['.'] = getAlphanumeric,
}

---@param pattern string
---@param length? integer Sets the length of the returned string, either padding it or omitting characters.
---@return string
function string.random(pattern, length)
    local len = length or #pattern:gsub('%^', '')
    local arr = table.create(len, 0)
    local size = 0
    local i = 0

    while size < len do
        i += 1
        ---@type string | integer
        local char = pattern:sub(i, i)

        if char == '' then
            arr[size + 1] = string.rep(' ', len - size)
            break
        elseif char == '^' then
            i += 1
            char = pattern:sub(i, i)
        else
            local fn = formatChar[char]
            char = fn and fn() or char
        end

        size += 1
        arr[size] = char
    end

    return table.concat(arr)
end

if resourceName == 'tg_lib' then
    TG = TG or {}
    
    for k, v in pairs(TG) do
        if type(v) == 'table' then
            wrapTable(k, v)
        end
    end
else
    
    local getLib = exports['tg_lib'] and exports['tg_lib'].getLib
    while not getLib do
        Wait(0)
        getLib = exports['tg_lib'] and exports['tg_lib'].getLib
    end

    local rawLib = getLib()
    while not rawLib do
        Wait(0)
        rawLib = getLib()
    end

    local currentRawTG = rawLib
    local cache = {}
    local overrides = {}

    TG = setmetatable({}, {
        __index = function(t, k)
            local localVal = overrides[k]
            if localVal ~= nil then
                return localVal
            end

            local rawLib = exports['tg_lib']:getLib()
            if not rawLib then return nil end

            if rawLib ~= currentRawTG then
                currentRawTG = rawLib
                cache = {}
            end

            local cachedVal = cache[k]
            if cachedVal ~= nil then
                return cachedVal
            end

            local val = rawLib[k]
            if val ~= nil then
                if type(val) == 'table' then
                    val = wrapTable(k, val)
                end
                cache[k] = val
            end
            return val
        end,
        __newindex = function(t, k, v)
            overrides[k] = v
        end
    })
end

TG.random = string.random

function TG.getNearByPlayers(coords, radius, selfInclude)
    local players
    local nearby = {}
    local count = 0
    radius = radius or 2.0
    if context == 'server' then
        players = GetPlayers()
    else
        players = GetActivePlayers()
    end
    for i=1,#players do
        local player = players[i]
        if context == 'server' or (player ~= cache.playerId or selfInclude) then
            local playerPed = GetPlayerPed(player)
            local playerCoords = GetEntityCoords(playerPed)
            local dis = #(coords-playerCoords)
            if dis < radius then
                count+=1
                nearby[count] = {
                    id = player,
                    ped = playerPed,
                    coords = playerCoords,
                }
            end
        end
    end
    return nearby
end

local loaded = {}
local _require = require
package = {
    path = './?.lua;./?/init.lua',
    preload = {},
    loaded = setmetatable({}, {
        __index = loaded,
        __newindex = function() end,
        __metatable = false,
    })
}

local importScriptSrc = debug.getinfo(1, 'S').source

local function getModuleInfo(modName)
    local resource = modName:match('^@(.-)/.+')

    if resource then
        return resource, modName:sub(#resource + 3)
    end

    local idx = 2
    while true do
        local dbgInfo = debug.getinfo(idx, 'S')
        local src = dbgInfo and dbgInfo.source

        if not src then
            return GetCurrentResourceName(), modName
        end

        if src ~= importScriptSrc then
            resource = src:match('^@@([^/]+)/.+')

            if resource then
                return resource, modName
            end
        end

        idx = idx + 1
    end
end

local tempData = {}

function package.searchpath(name, path)
    local resource, modName = getModuleInfo(name:gsub('%.', '/'))
    local tried = {}

    for template in path:gmatch('[^;]+') do
        local fileName = template
            :gsub('^%./', '')
            :gsub('?', modName)

        local file = LoadResourceFile(resource, fileName)

        if file then
            tempData[1] = file
            tempData[2] = resource
            return fileName
        end

        tried[#tried + 1] = ("no file '@%s/%s'"):format(resource, fileName)
    end

    return nil, table.concat(tried, "\n\t")
end

local function loadModule(modName, env)
    local fileName, err = package.searchpath(modName, package.path)

    if fileName then
        local file = tempData[1]
        local resource = tempData[2]

        tempData = {}

        return assert(load(file, ('@@%s/%s'):format(resource, fileName), 't', env or _ENV))
    end

    return nil, err or 'unknown error'
end

package.searchers = {
    function(modName)
        local ok, result = pcall(_require, modName)
        if ok then return result end
        return nil, result
    end,

    function(modName)
        if package.preload[modName] ~= nil then
            return package.preload[modName]
        end
        return nil, ("no field package.preload['%s']"):format(modName)
    end,

    function(modName)
        return loadModule(modName)
    end,
}

function TG.require(modName)
    if type(modName) ~= 'string' then
        error(("module name must be string (got '%s')"):format(type(modName)), 2)
    end

    local module = loaded[modName]

    if module == '__loading' then
        error(("circular dependency while loading '%s'"):format(modName), 2)
    end

    if module ~= nil then
        return module
    end

    loaded[modName] = '__loading'

    local errors = {}

    for i = 1, #package.searchers do
        local result, err = package.searchers[i](modName)

        if result then
            if type(result) == 'function' then
                result = result()
            end

            loaded[modName] = result or true
            return loaded[modName]
        end

        errors[#errors + 1] = err
    end

    error(("module '%s' not found:\n\t%s"):format(modName, table.concat(errors, "\n\t")))
end

require = TG.require

function TG.loadJson(filePath)
    if type(filePath) ~= 'string' then
        error(("file path must be string (got '%s')"):format(type(filePath)), 2)
    end

    local resource, modPath = getModuleInfo(filePath:gsub('%.', '/'))
    local file = LoadResourceFile(resource, modPath .. '.json')

    if file then
        return json.decode(file)
    end

    error(("json '%s' not found (@%s/%s.json)"):format(filePath, resource, modPath))
end

function TG.load(filePath, env)
    if type(filePath) == 'string' and type(env) == 'string' then
        local resource = filePath
        local path = env
        local file = LoadResourceFile(resource, path)
        if not file then
            error(("file '%s' not found in resource '%s'"):format(path, resource), 2)
        end
        local fn, err = load(file, ('@@%s/%s'):format(resource, path), 't')
        if not fn then
            error(("Error loading module @%s/%s\n%s"):format(resource, path, err), 2)
        end
        local success, result = pcall(fn)
        if not success then
            error(("Error running module @%s/%s\n%s"):format(resource, path, result), 2)
        end
        return result
    end

    local fn, err = loadModule(filePath, env)

    if fn then
        return fn()
    end

    error(("file '%s' not found:\n\t%s"):format(filePath, err))
end

function TG.SaveJson(filePath, data)
    if type(filePath) ~= 'string' then
        error(("file path must be string (got '%s')"):format(type(filePath)), 2)
    end
    if type(data) ~= 'table' then
        error(("data must be table (got '%s')"):format(type(data)), 2)
    end
    local resource, modPath = getModuleInfo(filePath:gsub('%.', '/'))
    local file = json.encode(data)
    SaveResourceFile(resource, modPath .. '.json', file, -1)
end

function TG.Debug(msg)
    print(json.encode(msg, { indent = true }))
end

local NativeGetPlayerName = GetPlayerName

function TG.GetPlayerName(id)
    if context == 'server' then
        return TG.discord.GetName(id)
    else
        local serverId = GetPlayerFromServerId(id)
        return TG.callback.await('tg_lib:callback:getname', serverId)
    end
end

GetPlayerName = TG.GetPlayerName

if context == 'client' then
    TG.zones = TG.load('@tg_lib/modules/zonecreator/client')
    TG.Points = TG.load('@tg_lib/modules/points/client')
end