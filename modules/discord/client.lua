local discord = {}
local avatarPromise = nil

function discord.GetAvatar()
    if discord.avatar then 
        return discord.avatar
    end

    if avatarPromise then
        return Citizen.Await(avatarPromise)
    end

    avatarPromise = promise.new()
    local avatar = TG.callback.await('tg_lib:callback:discord:getavatar')
    discord.avatar = avatar
    avatarPromise:resolve(avatar)
    avatarPromise = nil

    return avatar
end

TG.discord = discord