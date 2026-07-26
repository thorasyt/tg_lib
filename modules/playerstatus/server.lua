CreateThread(function()
    Wait(1000)

    if not GlobalState.serverStartTime then
        GlobalState.serverStartTime = os.time()
    end
end)

local playerStats = {}
local playersCount = 0
local serverName = GetConvar("sv_hostname", "FiveM Server")
local maxPlayers = GetConvarInt("sv_maxclients", 48)
local resourceCount = GetNumResources()
local version = GetConvar('version', '')
local onesync = GetConvar("onesync", "Unknown")

local function getCurrentTime()
    return os.date("%H:%M") 
end

function TG.GetStartTime()
    local startTime = GlobalState.serverStartTime
    if not startTime then return "Unknown" end

    local diff = os.time() - startTime

    local totalMinutes = math.floor(diff / 60)
    local hours = math.floor(totalMinutes / 60)
    local minutes = totalMinutes % 60

    return string.format("%02dh %02dm", hours, minutes)
end

local function playerStatsAdder()
    table.insert(playerStats, {
        count = playersCount,
        time = getCurrentTime()
    })
end

AddEventHandler('playerJoining', function()
    playersCount = playersCount+1
    playerStatsAdder()
end)

AddEventHandler('onResourceStart', function(resource)
    if resource ~= TG.name then return end
    playersCount = #GetPlayers()
    playerStatsAdder()
end)

AddEventHandler('playerDropped', function()
    playersCount = playersCount-1
    playerStatsAdder()
end)

function TG.GetPlayerStatus()
    if #playerStats <= 5 then
        playerStatsAdder()
    end
    local times = {}
    local players = {}
    for k,v in pairs(playerStats) do
        times[k] = v.time
        players[k] = v.count
    end
    return {
        times = times,
        players = players
    }
end

function GetServerArtifact()
    local artifact = version:match('v1%.0%.0%.(%d+)')
    return artifact and tonumber(artifact) or nil
end

function TG.GetServerInfo()
    return {
        serverName = serverName,
        maxPlayers = maxPlayers,
        resourceCount = resourceCount,
        uptime = TG.GetStartTime(),
        artifact = GetServerArtifact(),
        onesync = onesync
    }
end
