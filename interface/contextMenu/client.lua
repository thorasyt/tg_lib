local contextMenu = {}
local currentContextMenu = {}
local openContextMenu = nil
local Nui = TG.load(TG.name, 'interface/nui.lua')
local position = 'right'

local menuCallbacks = {}

local function prepareMenuData(id)
    local original = currentContextMenu[id]
    if not original then return nil end

    local menu = {
        id = original.id,
        title = original.title,
        position = original.position,
        canClose = original.canClose,
        options = {}
    }

    if original.options then
        for i = 1, #original.options do
            local opt = original.options[i]
            local clonedOpt = {}
            for k, v in pairs(opt) do
                if k ~= 'onSelect' then
                    clonedOpt[k] = v
                end
            end

            if type(opt.onSelect) == 'function' then
                local callbackKey = id .. ':' .. tostring(i)
                menuCallbacks[callbackKey] = opt.onSelect
                clonedOpt.event = 'tg_lib:contextMenu:onSelect'
                clonedOpt.args = { _callbackKey = callbackKey, originalArgs = opt.args }
            end

            menu.options[i] = clonedOpt
        end
    end

    return menu
end

function contextMenu.Register(data)
    for k,v in pairs(data) do
        if type(k) == 'number' then
            currentContextMenu[v.id] = v
        else
            currentContextMenu[data.id] = data
            break
        end
    end
end

---@class ContextMenuItem
---@field title string Item title
---@field description string? Optional description
---@field icon string? Optional icon (lucide icon name)
---@field iconColor string? Icon color (hex)
---@field iconAnimation 'spin'|'pulse'|'beat'|'fade'|'bounce'? Icon animation
---@field image string? Optional image URL
---@field arrow boolean? Show arrow indicator
---@field progress number? Progress bar (0-100)
---@field colorScheme string? Color for progress bar (hex)
---@field readOnly boolean? Read-only item (non-clickable)
---@field disabled boolean? Whether item is disabled
---@field close boolean? Whether to close on click (default: true)
---@field metadata string[]|table<string, any>|{label: string, value: any, progress?: number, colorScheme?: string}[]? Metadata display
---@field event string? Client event to trigger
---@field serverEvent string? Server event to trigger
---@field args any? Arguments to pass with event
---@field menu string? Reference to submenu ID

---@class ContextMenuData
---@field title string Menu title
---@field menu string? Menu identifier
---@field canClose boolean? Whether menu can be closed (default: true)
---@field options ContextMenuItem[] Menu options
---@field position 'left'|'right'|{x: number, y: number}? Menu position

function contextMenu.Show(id)
    if not currentContextMenu[id] then error('No context menu of such id found.') end

    local data = prepareMenuData(id)
    openContextMenu = id

    data.position = currentContextMenu[id].position or position

    data.resource = GetCurrentResourceName()
    Nui.setNuiFocus(false)

    SendNUIMessage({
        action = 'showContextMenu',
        data = data
    })
end

local function closeContext(_,cb,onExit)
    if cb then cb({ success = true }) end
    Nui.resetNuiFocus()
    SendNUIMessage({ action = 'hideContextMenu' })

    if not openContextMenu then return end

    if (cb or onExit) and currentContextMenu[openContextMenu].onExit then 
        currentContextMenu[openContextMenu].onExit()
    end
    openContextMenu = nil
end

function contextMenu.getOpenContetMenu()
    return openContextMenu
end

function contextMenu.hideContextMenu(onExit)
    closeContext(nil, nil, onExit)
end

RegisterNUICallback('openMenucontext', function(data, cb)
    cb({success = true})
    contextMenu.Show(data.menu)
end)
RegisterNUICallback('contextClick', function(data, cb)
    cb({success = true})
    local id
    if math.type(tonumber(data.index)) == 'float' then
        id = math.tointeger(data.index)
    elseif tonumber(data.index) then
        id = data.index+1
    end
    local option = currentContextMenu[openContextMenu].options[id]
    if not option.event and not option.serverEvent and not option.onSelect then return end
    openContextMenu = nil
    SendNUIMessage({ action = 'hideContextMenu' })
    Nui.resetNuiFocus()

    if option.onSelect then option.onSelect(option.args) end
    if option.event then TriggerEvent(option.event, option.args) end
    if option.serverEvent then TriggerServerEvent(option.serverEvent, option.args) end
end)

RegisterNUICallback('contextClose', function(data, cb)
    closeContext(nil, cb)
end)

setmetatable(contextMenu,{__call = function(self,...) return contextMenu.Show(...) end})

TG.contextMenu = contextMenu