local target = {}

function target.addLocalEntity(entity, options)
    if not entity or entity == 0 then
        return false
    end

    if not DoesEntityExist(entity) then
        return false
    end

    exports.ox_target:addLocalEntity(entity, options)

    return true
end

return target