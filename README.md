# tg_lib — Developer API Reference Guide
tg_lib is a robust, modular utility library for FiveM developers. It handles user interfaces (NUI dialogs, menus, contexts, and banners), database interactions, roleplay framework adapters (ESX/Qbox), Discord integrations, client-side coordinates trackers, and client-server callbacks.

### Table of Contents
- Getting Started
- Callback System
- User Interface (NUI)
- Notifications
- Text UI (Floating labels)
- Alert Dialog
- Context Menu
- Input Dialog
- Discord Integration
- Points & Zones
- Framework Bridging (ESX & Qbox)
- Command Registration

## Getting Started
To use ``tg_lib`` in your script, make sure to add it to your resource manifest (fxmanifest.lua):

```lua
shared_scripts {
    '@tg_lib/init.lua',
    -- Your other scripts here
}
```
The global proxy table TG is automatically initialized and loaded into your resource scope.

------------------------------------------------------------------------------

## Callback System
Allows client-server communication. Supports both asynchronous standard callbacks and synchronous promise-resolved waits.

### Server-Side Registration
```lua
TG.callback.register('my_resource:callback:getPlayerStatus', function(source, accountType)
    local balance = TG.Core.GetPlayerAccount(source, accountType or 'money')
    return {
        name = TG.Core.GetPlayerName(source),
        balance = balance
    }
end)
```
### Client-Side Invocation
#### 1. Synchronous Await Style (Recommended)
Blocks the current thread until the server responds:

```lua
CreateThread(function()
    local data = TG.callback.await('my_resource:callback:getPlayerStatus', 'bank')
    if data then
        print(string.format("Player Name: %s, Bank Balance: $%d", data.name, data.balance))
    end
end)
```
#### 2. Asynchronous Style
Executes a callback function when the server responds:

```lua
TG.callback('my_resource:callback:getPlayerStatus', function(data)
    if data then
        print(string.format("Player Name: %s, Money Balance: $%d", data.name, data.balance))
    end
end, 'money')
```
### This is Client to Server.The same can be done Server to Client
-----------------------------------------------------------------------------------

## User Interface (NUI)
### Notifications
Modern UI toast notifications. Works on both client and server side.

#### Client Side
```lua
-- Standard Notification Configuration
TG.notification({
    title = 'System Warning',
    message = 'Your vehicle engine is overheating!',
    type = 'error', -- Options: 'success' | 'error' | 'info'
    duration = 5000
})
-- Quick Helpers
TG.notification.Success('Purchase completed successfully!', 'Store', 5000)
TG.notification.Error('Insufficient funds.', 'Bank', 5000)
```
#### Server Side
```lua
-- Sends notification directly to a target player ID
TG.notification.Success(targetSource, 'You have been paid $1,500.', 'Job Payment', 5000)
```
--------------------------------------------

### Text UI
Displays styled banners or overlays on screen. Useful for interactive prompts.

```lua
-- Show Text UI
TG.TextUI.Show('Press [E] to Access Stash', {
    position = 'right-center', -- Options: 'right-center' | 'left-center' | 'top-center'
    style = 1
})
-- Hide Text UI
TG.TextUI.Hide()
-- Check state
local isOpen = TG.TextUI.IsOpen()
```
------------------------------------------
### Alert Dialog
Displays confirmation prompts on screen. Blocks execution until confirmed or canceled.

```lua
CreateThread(function()
    local confirmed = TG.alertdialog({
        header = 'Sell Vehicle',
        content = 'Are you sure you want to sell this vehicle for $50,000?',
        confirmText = 'Yes, Sell',
        cancelText = 'Cancel'
    })
    
    if confirmed then
        print("User confirmed transaction")
    else
        print("User canceled transaction")
    end
end)
```
-------------------------------------------------
### Context Menu
Clickable options menu.

```lua
-- Register the menu layout
TG.contextMenu.Register({
    id = 'vehicle_actions_menu',
    title = 'Vehicle Options',
    options = {
        {
            title = 'Repair Vehicle',
            description = 'Fix your engine and body',
            icon = 'wrench',
            onSelect = function()
                print("Repairing vehicle...")
            end
        },
        {
            title = 'Clean Vehicle',
            description = 'Washes the vehicle exterior',
            icon = 'sparkles',
            onSelect = function()
                print("Cleaning vehicle...")
            end
        }
    }
})
-- Display the menu
TG.contextMenu('vehicle_actions_menu')
```
--------------------------------------------------
### Input Dialog
Fully customizable multi-element input forms.

```lua
TG.inputDialog('Player Configuration Menu', {
    { type = 'input', label = 'Character Name', placeholder = 'Enter name...', required = true },
    { type = 'number', label = 'Spawn Multiplier', default = '1', required = true },
    { type = 'checkbox', label = 'Activate Godmode' }
}, {}, function(results)
    if not results then return end -- Canceled
    
    local name = results[1]
    local multiplier = tonumber(results[2])
    local godmode = results[3]
    
    print("User input:", name, multiplier, godmode)
end)
```
----------------------------------------------------

## Discord Integration
Provides optimized server-side query tools for Discord bot lookups. Resolves discord avatars, guild nicknames, usernames, and profiles.

```lua
-- Server Side
local discordUser = TG.discord.GetUser(source)
if discordUser then
    print("Discord Username: " .. discordUser.user.username)
end
-- Fetch Discord Avatar URL (falls back to a default avatar if missing)
local avatarUrl = TG.discord.GetAvatar(source)
-- Fetch Discord Guild Nickname (falls back to global_name -> username -> FiveM Profile Name)
local discordNick = TG.discord.GetName(source)
```
--------------------------------------------------
## Points & Zones
Standardized performance tracking for specific coordinates.

```lua
-- Registers a coordinate point
local point = TG.Points.new({
    coords = vector3(-294.0, -927.0, 28.0),
    distance = 5.0,
    onEnter = function(self)
        TG.TextUI.Show('Accessing Locker Room')
    end,
    onExit = function(self)
        TG.TextUI.Hide()
    end,
    nearby = function(self, distance)
        -- Runs every frame when inside `distance` radius
        DrawMarker(1, self.coords.x, self.coords.y, self.coords.z - 1.0, 0, 0, 0, 0, 0, 0, 1.0, 1.0, 1.0, 0, 255, 0, 100)
        if distance <= 1.5 and IsControlJustReleased(0, 38) then
            print("Accessing locker...")
        end
    end
})
```
----------------------------------------
## Framework Bridging
Eliminates specific ESX or QBX dependencies, wrapping them under TG.Core.

```lua
-- Retrieve active framework
local framework = TG.Core() -- returns 'esx' or 'qbx'
-- Retrieve framework player objects
local xPlayer = TG.Core.GetPlayer(source)
-- Jobs
local job = TG.Core.GetPlayerJob(source)
print("Current Job: " .. job.name .. " (Grade: " .. job.grade.level .. ")")
-- Money Operations
local bankBalance = TG.Core.GetPlayerAccount(source, 'bank')
TG.Core.AddMoney(source, 'bank', 500)
TG.Core.RemoveMoney(source, 'money', 100)
```
-------------------------------------------
## Command Registration
Features integrated ace authorization and autocomplete descriptors.

```lua
-- Server Side
TG.commands.add('paybonus', {
    help = 'Give a job bonus payment to a player',
    params = {
        { name = 'id', help = 'Player Server ID', type = 'number' },
        { name = 'amount', help = 'Bonus payment amount', type = 'number' }
    },
    permission = 'group.admin' -- Ace permission requirement
}, function(source, args)
    local targetId = args.id
    local amount = args.amount
    
    if TG.Core.AddMoney(targetId, 'bank', amount) then
        TG.notification.Success(targetId, ("You received a bonus of $%d"):format(amount))
    end
end)
```
