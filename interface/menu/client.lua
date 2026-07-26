local Menu = {}
local openMenu = nil
local registedMenu = {}
local Nui = TG.load(TG.name, 'interface/nui.lua')

function Menu.Register(data, cb)
    if cb then
        data.cb = cb
    end
    registedMenu[data.id] = data
end

---@class MenuData
---@field id string Menu identifier
---@field title string? Menu title
---@field subtitle string? Menu subtitle
---@field options MenuOption[] Menu options
---@field canClose boolean? Whether menu can be closed (default: true)
---@field startIndex number? Starting selected index
---@field position string? Menu position
function Menu.Show(id)
    local data = registedMenu[id]
    if not data then
        print('Menu not registed: ' .. id)
        return
    end
    if table.type(data.options) == 'empty' or #data.options == 0 then
        print('Menu has no options: ' .. id)
        return
    end
    if not openMenu then
        local control = 140

        CreateThread(function()
            while openMenu do
                if openMenu.disableInput == nil or openMenu.disableInput then
                    DisablePlayerFiring(PlayerId(), true)
                    HudWeaponWheelIgnoreSelection()
                    DisableControlAction(0, control, true)
                end
                Wait(0)
            end
        end)
    end
    openMenu = data
    Nui.setNuiFocus(not openMenu.disabledInput, true)
    SendNUIMessage({
        action = 'showMenu',
        data = {
            resource = GetCurrentResourceName(),
            title = data.title,
            subtitle = data.subtitle,
            options = data.options,
            canClose = data.canClose,
            startIndex = data.startIndex,
        }
    })
end

setmetatable(Menu, { __call = function(_, id) return Menu.Show(id) end})

--- Set menu position
---@param position 'left-top'|'left-center'|'left-bottom'|'right-top'|'right-center'|'right-bottom'|'center'
function Menu.SetPosition(position)
    SendNUIMessage({
        action = 'setMenuPosition',
        data = { position = position }
    })
end

function Menu.Hide(onExit)
    local data = openMenu
    openMenu = nil
    if not data then return end
    Nui.resetNuiFocus()
    SendNUIMessage({ action = 'hideMenu' })
    if onExit and data.onClose then
        data.onClose()
    end
end

function Menu.getOpenMenu()
    return openMenu, openMenu.id
end

function Menu.SetOptions(id, options)
    registedMenu[id].options = options
end

function Menu.AddEditOption(id, option, index)
    local data = registedMenu[id]
    if not index or index == 0 then
        data.options[#data.options + 1] = option
    else
        data.options[index] = option
    end
    registedMenu[id] = data
end

RegisterNUICallback('menuClose', function(data, cb)
    cb({ success = true })
    local menu = openMenu
    Nui.resetNuiFocus()
    if not menu then return end
    openMenu = nil
    SendNUIMessage({ action = 'hideMenu' })
    if menu.onClose then
        menu.onClose(data)
    end
end)

RegisterNUICallback('menuChange', function(data, cb)
    cb({ success = true })
    if not openMenu or not openMenu.onSelected then return end
    local index = data.index + 1
    local args = openMenu.options[index].args
    local current
    local opt = data.option
    if opt.toggle then 
        current= 'checked'
    elseif opt.slider ~= nil then
       current =  'slider'
    elseif opt.values then
        if opt.valueIndex then
            current = opt.valueIndex + 1
        else
            current = 1
        end
    elseif opt.progress ~= nil then
        current = 'progress'
    elseif opt.alert then
        current = 'alert'
    elseif opt.disabled then
        current = 'disabled'
    else
        current = 'normal'
    end
    if args and type(args) ~= 'table' then
        return error("Menu args must be passed as a table")
    end
    if not args then args = {} end
    openMenu.onSelected(index, current, table.unpack(args))
end)

RegisterNUICallback('menuSelect', function(data, cb)
    cb({ success = true })
    local index = data.index+1
    local args = openMenu.options[index].args
    local current
    local opt = data.option
    if opt.progress ~= nil then
        current = 'progress'
    elseif opt.disabled then
        current = 'disabled'
    else
        current = 'normal'
    end
    if not args then args = {} end
    local mains = openMenu
    if not mains then return end
    if mains.options[index].close ~= false then
        Nui.resetNuiFocus()
        openMenu = nil
    end
    if mains.cb then
        mains.cb(index, current, args, nil)
    end
end)

RegisterNUICallback('menuToggle', function(data, cb)
    cb({ success = true })
    if not openMenu or not openMenu.onCheck then return end
    local index = data.index + 1
    local args = openMenu.options[index].args
    if not args then args = {} end
    openMenu.onCheck(index, data.value, table.unpack(args))
end)

RegisterNUICallback('menuSliderChange', function(data, cb)
    cb({ success = true })
    if not openMenu or not openMenu.onSliderChange then return end
    local index = data.index + 1
    local args = openMenu.options[index].args
    if not args then args = {} end
    openMenu.onSliderChange(index, data.value, table.unpack(args))
end)

RegisterNUICallback('menuSliderConfirm', function(data, cb)
    cb({ success = true })
    local index = data.index + 1
    local mains = openMenu
    if not mains then return end
    if mains.options[index].close ~= false then
        Nui.resetNuiFocus()
        openMenu = nil
    end
    if mains.cb then
        local args = mains.options[index].args or {}
        mains.cb(index, data.value, table.unpack(args), 'slider')
    end
end)

RegisterNUICallback('menuValueChange', function(data, cb)
    cb({ success = true })
    if not openMenu or not openMenu.onSideScroll then return end
    local index = data.index + 1
    local args = openMenu.options[index].args
    if not args then args = {} end
    openMenu.onSideScroll(index, data.valueIndex+1, table.unpack(args))
end)

RegisterNUICallback('menuValueConfirm', function(data, cb)
    cb({ success = true })
    local index = data.index + 1
    local mains = openMenu
    if not mains then return end
    if mains.options[index].close ~= false then
        Nui.resetNuiFocus()
        openMenu = nil
    end
    if mains.cb then
        local args = mains.options[index].args or {}
        mains.cb(index, data.valueIndex+1, table.unpack(args), 'values')
    end
end)

RegisterNUICallback('menuAlert', function(data, cb)
    cb({ success = true })
    local index = data.index + 1
    local mains = openMenu
    if not mains then return end
    if mains.options[index].close ~= false then
        Nui.resetNuiFocus()
        openMenu = nil
    end
    if mains.cb then
        local args = mains.options[index].args or {}
        mains.cb(index, data.value, table.unpack(args), 'alert')
    end
end)

RegisterNUICallback('menuAlertChange', function(data, cb)
    cb({ success = true })
    if not openMenu or not openMenu.onAlertChange then return end
    local index = data.index + 1
    local args = openMenu.options[index].args
    if not args then args = {} end
    openMenu.onAlertChange(index, data.value, table.unpack(args))
end)

RegisterNetEvent('tg_lib:client:setMenuPosition', function(pos)
    Menu.SetPosition(pos)
end)

TG.menu = Menu