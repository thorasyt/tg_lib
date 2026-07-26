local abresource = nil
local Ambulance = {}

function Ambulance.Revive(target)
    if abresource == 'wasabi_ambulance_v2' or abresource == 'wasabi_ambulance' then
        exports[abresource]:RevivePlayer(target)
    elseif abresource == 'brutal_ambulancejob' then
        TriggerClientEvent('brutal_ambulancejob:revive', target)
    elseif abresource == 'esx_ambulancejob' then
        TriggerClientEvent('esx_ambulancejob:revive', target)
    elseif abresource == 'qbx_ambulancejob' then
        TriggerClientEvent('qbx_medical:client:playerRevived', target)
    else
        print('No Ambulance Job Detected !')
    end
end

TG.Ambulance = Ambulance

RegisterNetEvent('tg_lib:onAmbulanceStart', function(resName)
    abresource = resName
end)