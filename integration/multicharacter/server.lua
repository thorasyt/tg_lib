local res = nil

function TG.Relog(src)
    if res == 'esx_multicharacter' then
        TriggerEvent('esx:playerLogout', src)
    elseif res == 'um-multicharacter' then
    elseif res == 'ZSX_Multicharacter' then
    elseif res == 'op-multicharacter' then
    elseif res == 'qs-multicharacter' then
    elseif res == 'um-ronin-multicharacter' then
    else
        TriggerClientEvent('qbx_core:client:playerLoggedOut', src)
        exports.qbx_core:Logout(src)
    end
end

RegisterNetEvent('tg_lib:onMulticharacterStart', function(resourceName)
    res = resourceName
end)