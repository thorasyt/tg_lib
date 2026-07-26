local Inventory = {}
local Items = {}

function Inventory.View(src, action, target)
    exports.ox_inventory:forceOpenInventory(src, action, target)
end

function Inventory.getItems()
    if not Items or (#Items == 0 or #Items < 1) then
        local data = exports.ox_inventory:Items()
        for k,v in pairs(data) do
            Items[#Items+1] = {
                label = v.label, 
                value = v.name,
                img = ("nui://ox_inventory/web/images/%s.png"):format(v.name)
            }
        end
        table.sort(Items, function(a,b)
            return a.label < b.label
        end)
        --TG.Debug(Items)
        return Items
    else
        return Items 
    end
end

function Inventory.additem(target, item, count)
    local success, response = exports.ox_inventory:AddItem(target, item, count)
    return success,response
end

function Inventory.getPlayerInventory(target)
    local invItems = exports.ox_inventory:GetInventoryItems(target)
    local data = {}
    for k,v in pairs(invItems) do
        data[#data+1] = {
            label = v.label,
            value = v.name,
            count = v.count,
            img = ("nui://ox_inventory/web/images/%s.png"):format(v.name)
        }
    end
    table.sort(data, function(a,b)
        return a.label < b.label
    end)
    return data
end

function Inventory.removeItem(target, item, count)
    local success,res = exports.ox_inventory:RemoveItem(target, item, count)
    if not success then
        print(string.format('[Error]Remove Item : %s', res))
    end
    return success
end

function Inventory.ClearInventory(target, keep)
    return exports.ox_inventory:ClearInventory(target, keep)
end

function Inventory.RegisterStash(id, label, slots, maxWeight, owner, groups, coords)
    exports.ox_inventory:RegisterStash(id, label, slots, maxWeight, owner, groups, coords)
end

return Inventory