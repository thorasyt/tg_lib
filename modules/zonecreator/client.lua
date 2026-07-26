local Zones = {
    _zones = {},
    _grid = {},
    _gridSize = 100.0,
    _activeThread = false,
    _debugThreadActive = false
}

local function getGridCell(coords)
    return math.floor(coords.x / Zones._gridSize), math.floor(coords.y / Zones._gridSize)
end

local function addToGrid(zone)
    local cellX, cellY = getGridCell(zone.center or zone.coords or vector3(0, 0, 0))
    Zones._grid[cellX] = Zones._grid[cellX] or {}
    Zones._grid[cellX][cellY] = Zones._grid[cellX][cellY] or {}
    table.insert(Zones._grid[cellX][cellY], zone)
end

local function removeFromGrid(zone)
    local cellX, cellY = getGridCell(zone.center or zone.coords or vector3(0, 0, 0))
    local cell = Zones._grid[cellX] and Zones._grid[cellX][cellY]
    if not cell then return end
    for i = #cell, 1, -1 do
        if cell[i] == zone then
            table.remove(cell, i)
            break
        end
    end
end

local function getNearbyZones(coords)
    local cellX, cellY = getGridCell(coords)
    local nearby = {}
    for dx = -1, 1 do
        for dy = -1, 1 do
            local cell = Zones._grid[cellX + dx] and Zones._grid[cellX + dx][cellY + dy]
            if cell then
                for _, zone in ipairs(cell) do
                    table.insert(nearby, zone)
                end
            end
        end
    end
    return nearby
end

local function pointInPolygon(point, poly)
    local x, y = point.x, point.y
    local n = #poly.points
    local inside = false
    
    local j = n
    for i = 1, n do
        local xi, yi = poly.points[i].x, poly.points[i].y
        local xj, yj = poly.points[j].x, poly.points[j].y
        
        if ((yi > y) ~= (yj > y)) and (x < (xj - xi) * (y - yi) / (yj - yi) + xi) then
            inside = not inside
        end
        j = i
    end
    
    return inside
end

local function pointInBox(point, box)
    local min = box.min
    local max = box.max
    return point.x >= min.x and point.x <= max.x
       and point.y >= min.y and point.y <= max.y
       and point.z >= min.z and point.z <= max.z
end

local function rotatePoint(point, center, angle)
    local rad = math.rad(angle)
    local cos = math.cos(rad)
    local sin = math.sin(rad)
    local dx = point.x - center.x
    local dy = point.y - center.y
    return vector3(
        center.x + dx * cos - dy * sin,
        center.y + dx * sin + dy * cos,
        point.z
    )
end

local function pointInRotatedBox(point, box)
    local localPoint = rotatePoint(point, box.center, -box.heading)
    return pointInBox(localPoint, {
        min = box.localMin,
        max = box.localMax
    })
end

local function isPointInZone(point, zone)
    if zone.type == 'cylinder' then
        local dx = point.x - zone.center.x
        local dy = point.y - zone.center.y
        local dist2D = math.sqrt(dx * dx + dy * dy)
        if dist2D > zone.radius then return false end
        if zone.useZ then
            return point.z >= zone.center.z - zone.height and point.z <= zone.center.z + zone.height
        end
        if zone.minZ and zone.maxZ then
            return point.z >= zone.minZ and point.z <= zone.maxZ
        end
        return true
        
    elseif zone.type == 'sphere' then
        local dist = #(point - zone.center)
        return dist <= zone.radius
        
    elseif zone.type == 'box' then
        if zone.heading and zone.heading ~= 0 then
            return pointInRotatedBox(point, zone)
        end
        return pointInBox(point, zone)
        
    elseif zone.type == 'poly' then
        if not pointInPolygon(point, zone) then return false end
        if zone.minZ and zone.maxZ then
            return point.z >= zone.minZ and point.z <= zone.maxZ
        end
        return true
    end
    
    return false
end

local function startThread()
    if Zones._activeThread then return end
    Zones._activeThread = true
    
    CreateThread(function()
        while Zones._activeThread do
            local ped = PlayerPedId()
            local coords = GetEntityCoords(ped)
            local nearbyZones = getNearbyZones(coords)
            
            local sleep = 500
            for _, zone in ipairs(nearbyZones) do
                if not zone.paused then
                    local isInside = isPointInZone(coords, zone)
                    local wasInside = zone._inside or false
                    
                    if isInside and not wasInside then
                        zone._inside = true
                        if zone.onEnter then
                            zone:onEnter()
                        end
                    elseif not isInside and wasInside then
                        zone._inside = false
                        if zone.onExit then
                            zone:onExit()
                        end
                    end
                    
                    if isInside and zone.inside then
                        sleep = 0
                        zone:inside()
                    end
                end
            end
            
            Wait(sleep)
        end
    end)
    
    Zones.debugZones()
end

function Zones.cylinder(data)
    local zone = {
        type = 'cylinder',
        center = data.coords or data.center,
        radius = data.radius,
        height = data.height or 2.0,
        useZ = data.useZ or false,
        minZ = data.minZ,
        maxZ = data.maxZ,
        onEnter = data.onEnter,
        onExit = data.onExit,
        inside = data.inside,
        debug = data.debug or false,
        debugColor = data.debugColor or { r = 255, g = 0, b = 0 },
        paused = false,
        wait = data.wait or 500,
        _inside = false
    }
    
    zone.id = #Zones._zones + 1
    zone.remove = function(self)
        removeFromGrid(self)
        Zones._zones[self.id] = nil
    end
    
    zone.setCoords = function(self, coords)
        removeFromGrid(self)
        self.center = coords
        addToGrid(self)
    end
    
    zone.setRadius = function(self, radius)
        self.radius = radius
    end
    
    zone.contains = function(self, coords)
        return isPointInZone(coords, self)
    end
    
    zone.pause = function(self, paused)
        self.paused = paused
    end
    
    table.insert(Zones._zones, zone)
    addToGrid(zone)
    startThread()
    if zone.debug then
        Zones.debugZones()
    end
    
    return zone
end

function Zones.sphere(data)
    local zone = {
        type = 'sphere',
        center = data.coords or data.center,
        radius = data.radius,
        onEnter = data.onEnter,
        onExit = data.onExit,
        inside = data.inside,
        debug = data.debug or false,
        debugColor = data.debugColor or { r = 0, g = 255, b = 0 },
        paused = false,
        wait = data.wait or 500,
        _inside = false
    }
    
    zone.id = #Zones._zones + 1
    zone.remove = function(self)
        removeFromGrid(self)
        Zones._zones[self.id] = nil
    end
    
    zone.setCoords = function(self, coords)
        removeFromGrid(self)
        self.center = coords
        addToGrid(self)
    end
    
    zone.setRadius = function(self, radius)
        self.radius = radius
    end
    
    zone.contains = function(self, coords)
        return isPointInZone(coords, self)
    end
    
    zone.pause = function(self, paused)
        self.paused = paused
    end
    
    table.insert(Zones._zones, zone)
    addToGrid(zone)
    startThread()
    if zone.debug then
        Zones.debugZones()
    end
    
    return zone
end

function Zones.box(data)
    local center = data.coords or data.center
    local size = data.size or vector3(2.0, 2.0, 2.0)
    local heading = data.heading or 0.0
    
    local halfSize = vector3(size.x / 2, size.y / 2, size.z / 2)
    local min = vector3(center.x - halfSize.x, center.y - halfSize.y, center.z - halfSize.z)
    local max = vector3(center.x + halfSize.x, center.y + halfSize.y, center.z + halfSize.z)
    
    local zone = {
        type = 'box',
        center = center,
        size = size,
        heading = heading,
        min = min,
        max = max,
        localMin = vector3(-halfSize.x, -halfSize.y, -halfSize.z),
        localMax = vector3(halfSize.x, halfSize.y, halfSize.z),
        onEnter = data.onEnter,
        onExit = data.onExit,
        inside = data.inside,
        debug = data.debug or false,
        debugColor = data.debugColor or { r = 0, g = 0, b = 255 },
        paused = false,
        wait = data.wait or 500,
        _inside = false
    }
    
    zone.id = #Zones._zones + 1
    zone.remove = function(self)
        removeFromGrid(self)
        Zones._zones[self.id] = nil
    end
    
    zone.setCoords = function(self, coords)
        removeFromGrid(self)
        self.center = coords
        local halfSize = vector3(self.size.x / 2, self.size.y / 2, self.size.z / 2)
        self.min = vector3(coords.x - halfSize.x, coords.y - halfSize.y, coords.z - halfSize.z)
        self.max = vector3(coords.x + halfSize.x, coords.y + halfSize.y, coords.z + halfSize.z)
        addToGrid(self)
    end
    
    zone.setHeading = function(self, heading)
        self.heading = heading
    end
    
    zone.contains = function(self, coords)
        return isPointInZone(coords, self)
    end
    
    zone.pause = function(self, paused)
        self.paused = paused
    end
    
    table.insert(Zones._zones, zone)
    addToGrid(zone)
    startThread()
    if zone.debug then
        Zones.debugZones()
    end
    
    return zone
end

function Zones.poly(data)
    local points = data.points or {}
    local center = vector3(0, 0, 0)
    
    if #points > 0 then
        local sumX, sumY, sumZ = 0, 0, 0
        for _, p in ipairs(points) do
            sumX = sumX + p.x
            sumY = sumY + p.y
            sumZ = sumZ + (p.z or 0)
        end
        center = vector3(sumX / #points, sumY / #points, sumZ / #points)
    end
    
    local zone = {
        type = 'poly',
        points = points,
        center = center,
        minZ = data.minZ,
        maxZ = data.maxZ,
        onEnter = data.onEnter,
        onExit = data.onExit,
        inside = data.inside,
        debug = data.debug or false,
        debugColor = data.debugColor or { r = 255, g = 255, b = 0 },
        paused = false,
        wait = data.wait or 500,
        _inside = false
    }
    
    zone.id = #Zones._zones + 1
    zone.remove = function(self)
        removeFromGrid(self)
        Zones._zones[self.id] = nil
    end
    
    zone.contains = function(self, coords)
        return isPointInZone(coords, self)
    end
    
    zone.pause = function(self, paused)
        self.paused = paused
    end
    
    table.insert(Zones._zones, zone)
    addToGrid(zone)
    startThread()
    if zone.debug then
        Zones.debugZones()
    end
    
    return zone
end

function Zones.getAllZones()
    return Zones._zones
end

function Zones.getZonesInArea(coords, radius)
    local result = {}
    for _, zone in ipairs(Zones._zones) do
        local zoneCenter = zone.center or zone.coords
        if zoneCenter and #(coords - zoneCenter) <= radius then
            table.insert(result, zone)
        end
    end
    return result
end

function Zones.stop()
    Zones._activeThread = false
end

function Zones.debugZones()
    if Zones._debugThreadActive then return end
    Zones._debugThreadActive = true
    
    CreateThread(function()
        while Zones._activeThread do
            local hasDebug = false
            for _, zone in ipairs(Zones._zones) do
                if zone.debug then
                    hasDebug = true
                    local color = zone.debugColor
                    local r, g, b, a = color.r, color.g, color.b, color.a or 100
                    
                    if zone.type == 'cylinder' then
                        local z = zone.center.z
                        local height = zone.height
                        if zone.minZ and zone.maxZ then
                            z = (zone.minZ + zone.maxZ) / 2
                            height = zone.maxZ - zone.minZ
                        elseif zone.useZ then
                            height = zone.height * 2.0
                        end
                        DrawMarker(1, zone.center.x, zone.center.y, z, 
                            0, 0, 0, 0, 0, 0, 
                            zone.radius * 2.0, zone.radius * 2.0, height, 
                            r, g, b, a, false, false, 2, false, nil, nil, false)
                    elseif zone.type == 'sphere' then
                        DrawMarker(28, zone.center.x, zone.center.y, zone.center.z,
                            0, 0, 0, 0, 0, 0,
                            zone.radius * 2.0, zone.radius * 2.0, zone.radius * 2.0,
                            r, g, b, a, false, false, 2, false, nil, nil, false)
                    elseif zone.type == 'box' then
                        DrawMarker(43, zone.center.x, zone.center.y, zone.center.z,
                            0, 0, 0, 0, 0, zone.heading or 0,
                            zone.size.x, zone.size.y, zone.size.z,
                            r, g, b, a, false, false, 2, false, nil, nil, false)
                    elseif zone.type == 'poly' then
                        for i = 1, #zone.points do
                            local p1 = zone.points[i]
                            local p2 = zone.points[i % #zone.points + 1]
                            DrawLine(p1.x, p1.y, p1.z or zone.minZ or 0, 
                                p2.x, p2.y, p2.z or zone.minZ or 0,
                                r, g, b, a)
                        end
                    end
                end
            end
            
            if not hasDebug then
                Zones._debugThreadActive = false
                break
            end
            Wait(0)
        end
        Zones._debugThreadActive = false
    end)
end

return Zones