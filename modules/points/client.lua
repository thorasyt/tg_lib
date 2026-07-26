local Points = {
    _points = {},
    _grid = {},
    _gridSize = 50.0,
    _activeThread = false,
    _currentPoint = nil,
    _currentDistance = math.huge,
    _debugThreadActive = false
}

local function getGridCell(coords)
    return math.floor(coords.x / Points._gridSize), math.floor(coords.y / Points._gridSize)
end

local function addToGrid(point)
    local cellX, cellY = getGridCell(point.coords)
    Points._grid[cellX] = Points._grid[cellX] or {}
    Points._grid[cellX][cellY] = Points._grid[cellX][cellY] or {}
    table.insert(Points._grid[cellX][cellY], point)
end

local function removeFromGrid(point)
    local cellX, cellY = getGridCell(point.coords)
    local cell = Points._grid[cellX] and Points._grid[cellX][cellY]
    if not cell then return end
    for i = #cell, 1, -1 do
        if cell[i] == point then
            table.remove(cell, i)
            break
        end
    end
end

local function getNearbyPoints(coords)
    local cellX, cellY = getGridCell(coords)
    local nearby = {}
    for dx = -1, 1 do
        for dy = -1, 1 do
            local cell = Points._grid[cellX + dx] and Points._grid[cellX + dx][cellY + dy]
            if cell then
                for _, point in ipairs(cell) do
                    table.insert(nearby, point)
                end
            end
        end
    end
    return nearby
end

local function startThread()
    if Points._activeThread then return end
    Points._activeThread = true
    
    CreateThread(function()
        while Points._activeThread do
            local ped = PlayerPedId()
            local coords = GetEntityCoords(ped)
            local nearbyPoints = getNearbyPoints(coords)
            
            local closestPoint = nil
            local closestDist = math.huge
            
            local sleep = 500
            for _, point in ipairs(nearbyPoints) do
                if not point.paused then
                    local dist = #(coords - point.coords)
                    point.currentDistance = dist
                    local wasNearby = point._nearby or false
                    local isNearby = dist <= point.nearbyDistance
                    
                    if dist < closestDist and dist <= point.nearbyDistance then
                        closestDist = dist
                        closestPoint = point
                    end
                    
                    if isNearby and not wasNearby then
                        point._nearby = true
                        if point.onEnter then
                            point:onEnter()
                        end
                    elseif not isNearby and wasNearby then
                        point._nearby = false
                        if point.onExit then
                            point:onExit()
                        end
                    end
                    
                    if isNearby then
                        if point.nearby or point.inNearby then
                            sleep = 0
                        end
                        if point.nearby then
                            point:nearby(dist)
                        end
                        if point.inNearby then
                            point:inNearby(dist)
                        end
                    end
                end
            end
            
            Points._currentPoint = closestPoint
            Points._currentDistance = closestDist
            
            Wait(sleep)
        end
    end)
    
    Points.debugPoints()
end

function Points.new(data)
    local point = {
        coords = data.coords,
        distance = data.distance or 2.0,
        nearbyDistance = data.nearbyDistance or data.distance or 2.0,
        onEnter = data.onEnter,
        onExit = data.onExit,
        nearby = data.nearby,
        inNearby = data.inNearby,
        debug = data.debug or false,
        debugColor = data.debugColor or { r = 255, g = 255, b = 0 },
        paused = false,
        wait = data.wait or 500,
        _nearby = false,
        _id = #Points._points + 1
    }
    
    point.remove = function(self)
        removeFromGrid(self)
        for i, p in ipairs(Points._points) do
            if p == self then
                table.remove(Points._points, i)
                break
            end
        end
    end
    
    point.setCoords = function(self, coords)
        removeFromGrid(self)
        self.coords = coords
        addToGrid(self)
    end
    
    point.setDistance = function(self, distance)
        self.distance = distance
        self.nearbyDistance = distance
    end
    
    point.isNearby = function(self)
        return self._nearby
    end
    
    point.isnearby = point.isNearby
    
    point.getDistance = function(self)
        local ped = PlayerPedId()
        local coords = GetEntityCoords(ped)
        return #(coords - self.coords)
    end
    
    point.pause = function(self, paused)
        self.paused = paused
        if paused then
            self._nearby = false
        end
    end
    
    point.reset = function(self)
        self._nearby = false
    end
    
    table.insert(Points._points, point)
    addToGrid(point)
    startThread()
    if point.debug then
        Points.debugPoints()
    end
    
    return point
end

function Points.getAllPoints()
    return Points._points
end

function Points.getPointsInArea(coords, radius)
    local result = {}
    for _, point in ipairs(Points._points) do
        if #(coords - point.coords) <= radius then
            table.insert(result, point)
        end
    end
    return result
end

function Points.getClosestPoint(coords)
    local closest = nil
    local closestDist = math.huge
    
    for _, point in ipairs(Points._points) do
        local dist = #(coords - point.coords)
        if dist < closestDist then
            closestDist = dist
            closest = point
        end
    end
    
    return closest, closestDist
end

function Points.getCurrentPoint()
    return Points._currentPoint, Points._currentDistance
end

function Points.isCurrentPoint(point)
    return Points._currentPoint == point
end

function Points.clearAll()
    for i = #Points._points, 1, -1 do
        local point = Points._points[i]
        removeFromGrid(point)
        Points._points[i] = nil
    end
    Points._grid = {}
end

function Points.stop()
    Points._activeThread = false
end

function Points.debugPoints()
    if Points._debugThreadActive then return end
    Points._debugThreadActive = true
    
    CreateThread(function()
        while Points._activeThread do
            local hasDebug = false
            for _, point in ipairs(Points._points) do
                if point.debug then
                    hasDebug = true
                    local color = point.debugColor
                    local isCurrent = Points._currentPoint == point
                    
                    DrawMarker(28, point.coords.x, point.coords.y, point.coords.z,
                        0, 0, 0, 0, 0, 0,
                        0.3, 0.3, 0.3,
                        color.r, color.g, color.b, 200, false, false, 2, false, nil, nil, false)
                    
                    if point._nearby then
                        local ringColor = isCurrent and { r = 0, g = 255, b = 0 } or { r = 255, g = 165, b = 0 }
                        DrawMarker(1, point.coords.x, point.coords.y, point.coords.z - 1.0,
                            0, 0, 0, 0, 0, 0,
                            point.nearbyDistance * 2.0, point.nearbyDistance * 2.0, 0.5,
                            ringColor.r, ringColor.g, ringColor.b, 100, false, false, 2, false, nil, nil, false)
                    end
                end
            end
            
            if not hasDebug then
                Points._debugThreadActive = false
                break
            end
            Wait(0)
        end
        Points._debugThreadActive = false
    end)
end

return Points