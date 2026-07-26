local clothingrs = nil

function TG.clothing(src)
    if clothingrs == 'rcore_clothing' then
        TriggerClientEvent('rcore_clothing:openClothingShopWithEverythingAndFree', src)
    elseif clothingrs == 'illenium-appearance' then
        TriggerClientEvent("illenium-appearance:client:openClothingShopMenu", src, true)
    elseif clothingrs == 'esx_skin' then
        TriggerClientEvent('esx_skin:openSaveableMenu', src)
    elseif clothingrs == 'qb-clothing' then
        TriggerClientEvent('qb-clothing:client:openMenu', src)
    elseif clothingrs == 'bl_appearance' then
        TriggerClientEvent('bl_appearance:client:open', src, 'appearance')
    end
end

RegisterNetEvent('tg_lib:onClothingStart', function(res)
    clothingrs = res
end)