local Weather = {}
local currentResource = nil

function Weather.SetTime(hr, min)
    if currentResource == 'Renewed-Weathersync' then
        GlobalState.currentTime = {
            hour = tonumber(hr),
            minute = tonumber(min) or 0
        }
    elseif currentResource == 'easytime' or currentResource == 'cd_easytime' then
        exports[currentResource]:SetTime(hr,min)
    end
end

function Weather.SetWeather(weather)
    if currentResource == 'Renewed-Weathersync' then
        GlobalState.weather = {
            weather = weather,
            time = 9999999999
        }
    elseif currentResource == 'cd_easytime' then
        exports[currentResource]:SetWeather(weather)
    end
end

function Weather.SetBlackout(state)
    if currentResource == 'Renewed-Weathersync' then
        GlobalState.blackOut = state
        GlobalState.blackout = state
    elseif currentResource == 'easytime' or currentResource == 'cd_easytime' then
        if exports[currentResource] and exports[currentResource].SetBlackout then
            exports[currentResource]:SetBlackout(state)
        else
            GlobalState.blackOut = state
            GlobalState.blackout = state
        end
    else
        GlobalState.blackOut = state
        GlobalState.blackout = state
    end
end

RegisterNetEvent('tg_lib:onWeathersyncStart', function(resourceName)
    if resourceName == 'cd_easytime' and not GetResourceState('Renewed-Weathersync') then 
        currentResource = resourceName
    elseif resourceName == 'cd_easytime' and GetResourceState('Renewed-Weathersync') then
        currentResource = 'Renewed-Weathersync'
    end
end)

TG.Weather = Weather