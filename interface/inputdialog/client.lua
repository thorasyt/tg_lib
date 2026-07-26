local inputDialog = {}
local input
local cbType = false
local position = 'center'
local Nui = TG.load(TG.name, 'interface/nui.lua')

---@class InputOption
---@field type 'input'|'number'|'checkbox'|'select'|'multiselect'|'slider'|'color'|'date'|'time'|'textarea'
---@field label string Field label
---@field description string? Optional description
---@field icon string? Optional icon
---@field placeholder string? Placeholder text
---@field default any Default value
---@field required boolean? Whether field is required
---@field disabled boolean? Whether field is disabled
---@field min number? Minimum value (input/number/slider)
---@field max number? Maximum value (input/number/slider)
---@field password boolean? Whether input is password type
---@field step number? Step value for number/slider
---@field options {label: string, value: string}[]? Options for select/multiselect
---@field maxSelectedValues number? Maximum selections for multiselect

---@class InputDialogData
---@field title string Dialog title
---@field options InputOption[] Input options
---@field position 'left'|'right'|'center'? Dialog position
---@field allowCancel boolean? Whether cancel is allowed


--- Show an input dialog
---@param data InputDialogData
---@param cb function Callback function(result: table|nil)

local function isCallable(val)
    if not val then return false end
    local t = type(val)
    if t == 'function' then return true end
    if t == 'table' then
        local mt = getmetatable(val)
        return (mt and mt.__call ~= nil)
    end
    return false
end

function inputDialog.Show(heading, rows, options, cb)
    if input then return end
    if isCallable(options) then
        cb = options
        options = {}
    end

    local isCallback = isCallable(cb)
    cbType = false
    input = promise.new()

    for i=1,#rows do
        if type(rows[i]) == 'string' then
            rows[i] = { type = 'input', label = rows[i] }
        end
    end
    options = options or {}

    Nui.setNuiFocus(false)
    SendNUIMessage({
        action = 'showInputDialog',
        data = {
            resource = GetCurrentResourceName(),
            title = heading,
            options = rows,
            position = position,
            allowCancel = options.allowCancel or true
        }
    })

    if isCallback then
        CreateThread(function()
            local res = Citizen.Await(input)
            cb(res)
        end)
    else
        return Citizen.Await(input)
    end
end

setmetatable(inputDialog,{__call = function(self,...) return inputDialog.Show(...) end})

local function resolveInputDialog(value)
    Nui.resetNuiFocus()
    local p = input
    local isCb = cbType
    input = nil
    cbType = false
    if p then
        if type(value) == 'table' then
            local temp = {}
            for k, v in pairs(value) do
                local numKey = tonumber(k)
                if numKey then
                    temp[numKey] = v
                else
                    temp[k] = v
                end
            end
            value = temp
        end
        if isCb then
            p(value == nil and false or value)
        else
            p:resolve(value)
        end
    end
end

function inputDialog.Hide()
    if not input then return end
    resolveInputDialog(nil)
end

RegisterNUICallback('inputSubmit', function(data, cb)
    cb({ success = true })
    resolveInputDialog(data)
end)

RegisterNUICallback('inputCancel', function(data, cb)
    cb({ success = true })
    resolveInputDialog(nil)
end)

TG.inputDialog = inputDialog


