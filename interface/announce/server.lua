local Announce = {}

function Announce.Show(src, data)
    TriggerClientEvent('tg_lib:client:announce', src, data)
end

TG.announcement = Announce