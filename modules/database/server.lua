local db = {}

function db.isExist(type, query, params)
    if type == 'single' then
        local row = MySQL.single.await(query, params)

        if not row then
            return false
        end

        return row

    elseif type == 'query' then
        local rows = MySQL.query.await(query, params)

        if not rows or #rows == 0 then
            return false
        end

        return rows
    elseif type == 'insert' then
        local rows = MySQL.insert.await(query, params)
        if not rows then
            return false
        end
        return rows
    elseif type == 'scalar' then
        local row = MySQL.scalar.await(query, params)
        if not row then
            return false
        end
        return row
    elseif type == 'update' then
        local row = MySQL.update.await(query, params)
        if not row then
            return false
        end
        return row
    end
end

function db.execute(type, query, params, cb)
    if type == 'prepare' then
        MySQL.prepare(query, params, function(response)
            if cb then
                cb(response)
            end
        end)

    elseif type == 'query' then
        MySQL.query(query, params, function(response)
            if cb then
                cb(response)
            end
        end)

    elseif type == 'insert' then
        return MySQL.insert(query, params, function(response)
            if cb then 
                cb(response)
            end
        end)
    elseif type == 'update' then
        return MySQL.update(query, params, function(response)
            if cb then 
                cb(response)
            end
        end)
    end
end

db.insertData = db.execute

TG.database = db