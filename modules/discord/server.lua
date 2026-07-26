local discord = {}
local config = TG.load(TG.resName, 'shared/config.lua')

local savedUsers = {}      -- Key: Discord ID, Value: User Data (table) or false
local savedAvatar = {}     -- Key: Discord ID, Value: Avatar URL (string)
local discordIds = {}      -- Key: Server ID, Value: Discord ID
local pendingRequests = {} -- Key: Discord ID, Value: Promise

local function getDiscordId(id)
    if discordIds[id] then
        return discordIds[id]
    end
    local identifier = TG.getIdentifier(id, 'discord')
    if identifier then
        discordIds[id] = identifier
    end
    return identifier
end

function discord.GetUser(id)
    local identifier = getDiscordId(id)
    if not identifier then return false end

    if savedUsers[identifier] ~= nil then
        return savedUsers[identifier]
    end

    if pendingRequests[identifier] then
        return Citizen.Await(pendingRequests[identifier])
    end

    local p = promise.new()
    pendingRequests[identifier] = p

    local endpoint = config.DISCORD_API_URL .. "/guilds/" .. config.guildId .. "/members/" .. identifier
    PerformHttpRequest(endpoint, function(status, result, headers)
        if status == 200 and result then
            local success, data = pcall(json.decode, result)
            if success and data then
                savedUsers[identifier] = data
                p:resolve(data)
                return
            end
        end
        savedUsers[identifier] = false
        p:resolve(false)
    end, 'GET', '', {
        ['Authorization'] = 'Bot ' .. config.botToken,
    })

    local result = Citizen.Await(p)
    pendingRequests[identifier] = nil
    return result
end

function discord.GetAvatar(id)
    local identifier = getDiscordId(id)
    if not identifier then
        return 'https://cdn.discordapp.com/embed/avatars/0.png'
    end

    if savedAvatar[identifier] then
        return savedAvatar[identifier]
    end
    
    local user = discord.GetUser(id)
    if not user or not user.user or not user.user.avatar then
        savedAvatar[identifier] = 'https://cdn.discordapp.com/embed/avatars/0.png'
        return savedAvatar[identifier]
    end
    
    local avatarUrl
    if user.user.avatar:sub(1, 2) == "a_" then
        avatarUrl = string.format("https://cdn.discordapp.com/avatars/%s/%s.gif", user.user.id, user.user.avatar)
    else
        avatarUrl = string.format("https://cdn.discordapp.com/avatars/%s/%s.png", user.user.id, user.user.avatar)
    end
    savedAvatar[identifier] = avatarUrl
    return avatarUrl
end

function discord.GetName(id)
    local user = discord.GetUser(id)
    if not user or not user.user then
        return GetPlayerName(id) or "Unknown"
    end
    
    local name = user.nick
    if not name then
        name = user.user.global_name or user.user.username
    end
    return name
end

AddEventHandler('playerDropped', function()
    local src = source
    local identifier = discordIds[src]
    if identifier then
        savedUsers[identifier] = nil
        savedAvatar[identifier] = nil
        discordIds[src] = nil
    end
end)

TG.callback.register('tg_lib:callback:discord:getavatar', function(id)
    return discord.GetAvatar(id)
end)

TG.callback.register('tg_lib:callback:getname', function(id)
    return discord.GetName(id)
end)

TG.discord = discord