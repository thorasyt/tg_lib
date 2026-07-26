local perms = {}
local users = TG.load(TG.resName, 'shared/config.lua').usersAsAdmin

local function allowAce(allow)
    return allow == false and 'deny' or 'allow'
end

function perms.addAce(priciple, ace, allow)
    if type(priciple) == 'number' then
        priciple = string.format('player.%s', priciple)
    end
    ExecuteCommand(string.format('add_ace %s %s %s', priciple, ace, allowAce(allow)))
    print(string.format('add_ace %s %s %s', priciple, ace, allowAce(allow)))
end

function perms.removeAce(priciple, ace, allow)
    if type(priciple) == 'number' then
        priciple = string.format('player.%s', priciple)
    end
    ExecuteCommand(string.format('remove_ace %s %s %s', priciple, ace, allowAce(allow)))
end

function perms.addPrincipal(child, parent)
    if type(child) == 'number' then
        child = string.format('player.%s', child)
    end
    if type(parent) == 'number' then
        parent = string.format('player.%s', parent)
    end
    ExecuteCommand(string.format('add_principal %s %s', child, parent))
end

function perms.removePrincipal(child, parent)
    if type(child) == 'number' then
        child = string.format('player.%s', child)
    end
    if type(parent) == 'number' then
        parent = string.format('player.%s', parent)
    end
    ExecuteCommand(string.format('remove_principal %s %s', child, parent))
end

function perms.hasPermission(source, permission)
    if not source or not permission then return false end
    if IsPlayerAceAllowed(source, permission) then
        return true
    elseif TG.Core.HasPerms(source, permission) then
        return true
    else 
        return false
    end
end

TG.permission = perms

CreateThread(function()
    if users and next(users) then
        RegisterNetEvent('playerJoining')
        AddEventHandler('playerJoining', function()
            local src = source 
            for k,v in pairs(users) do
                if k:find("discord:") then
                    if TG.getIdentifier(src, 'discord') == k:match("^discord:(.+)$") then
                        perms.addAce(src, v, true)
                    end
                end
            end
        end)
    end
end)