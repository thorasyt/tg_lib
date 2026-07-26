local keybinds = {}

local IsPauseMenuActive = IsPauseMenuActive
local GetControlInstructionalButton = GetControlInstructionalButton

local keybind_mt = {
    disabled = false,
    isPressed = false,
    defaultKey = '',
    defaultMapper = 'keyboard',
}

keybind_mt.__index = function(tbl, index)
    if index == 'currentKey' then
        return tbl:getCurrentKey()
    end
    return keybind_mt[index]
end

function keybind_mt:getCurrentKey()
    return GetControlInstructionalButton(0, self.hash, true):sub(3)
end

function keybind_mt:isControlPressed()
    return self.isPressed
end

function keybind_mt:disable(toggle)
    self.disabled = toggle
end

---@param data table
---@return table
function keybinds.add(data)
    assert(data.name, "Keybind must have a name")

    data.hash = (joaat('+' .. data.name) | 0x80000000)

    local bind = setmetatable(data, keybind_mt)
    keybinds[data.name] = bind

    RegisterCommand('+' .. data.name, function()
        if bind.disabled or IsPauseMenuActive() then return end

        bind.isPressed = true

        if bind.onPressed then
            bind.onPressed(bind)
        end
    end)

    RegisterCommand('-' .. data.name, function()
        if bind.disabled or IsPauseMenuActive() then return end

        bind.isPressed = false

        if bind.onReleased then
            bind.onReleased(bind)
        end
    end)

    RegisterKeyMapping(
        '+' .. data.name,
        data.description or data.name,
        data.defaultMapper or 'keyboard',
        data.defaultKey or ''
    )

    if data.secondaryKey then
        RegisterKeyMapping(
            '~!+' .. data.name,
            data.description or data.name,
            data.secondaryMapper or data.defaultMapper or 'keyboard',
            data.secondaryKey
        )
    end

    local function removeSuggestions()
        TriggerEvent('chat:removeSuggestion', ('/+%s'):format(data.name))
        TriggerEvent('chat:removeSuggestion', ('/-%s'):format(data.name))
    end

    SetTimeout(500, removeSuggestions)
    SetTimeout(1000, removeSuggestions)
    SetTimeout(2000, removeSuggestions)

    return bind
end

RegisterNetEvent('chat:init')
AddEventHandler('chat:init', function()
    SetTimeout(1000, function()
        for _, bind in pairs(keybinds) do
            if type(bind) == 'table' and bind.name then
                TriggerEvent('chat:removeSuggestion', ('/+%s'):format(bind.name))
                TriggerEvent('chat:removeSuggestion', ('/-%s'):format(bind.name))
            end
        end
    end)
end)

function keybinds.get(name)
    return keybinds[name]
end

TG.keybinds = keybinds