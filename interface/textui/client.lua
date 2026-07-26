
local TextUI = {}

---@class TextUIData
---@field text string Text to display
---@field icon string? Optional icon
---@field iconColor string? Icon color
---@field iconAnimation 'spin'|'pulse'|'beat'|'fade'|'bounce'? Icon animation
---@field position 'right-center'|'left-center'|'top-center'|'bottom-center'? Position
---@field style 1|2|3|4|table? Visual style number, or legacy custom CSS styles
---@field variant 1|2|3|4? Visual style alias
---@field customStyle table? Custom CSS styles

local isShowing = false
local currentText = nil
local position ='top-center'
local style 

---@param text string
---@param options TextUIData?
function TextUI.Show(text, options)
    options = options or {}
    if isShowing and currentText == text then return end
    isShowing = true
    currentText = text
    
    SendNUIMessage({
        action = 'showTextUI',
        data = {
            text = text,
            icon = options.icon,
            iconColor = options.iconColor,
            iconAnimation = options.iconAnimation,
            position = options.position or position,
            style = options.style or style,
            customStyle = options.customStyle or options.css,
        }
    })
end

function TextUI.Hide()
    if not isShowing then return end
    isShowing = false
    currentText = nil
    SendNUIMessage({ action = 'hideTextUI' })
end

---@return boolean
function TextUI.IsOpen()
    return isShowing
end

---@return string|nil
function TextUI.GetText()
    return currentText
end

function TextUI.SetPosition(pos, style)
    if pos then 
        position = pos
    end
    if style then
        style = style
    end
end

RegisterNetEvent('tg_lib:client:setTextUIPosition', function(pos, style)
    TextUI.SetPosition(pos, style)
end)

TG.TextUI = TextUI
