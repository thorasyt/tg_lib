local Inventory = {}

function Inventory.openInventory(invType, data)
    local id = type(data) == 'table' and data.id or data
    exports.ox_inventory:openInventory(invType, id)
end

return Inventory
