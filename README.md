# Blaze HUD

A cinematic HUD for **Qbox** (and QBCore) with its own notifications, by Blaze Scriptworks. Free and open source (GPL-3.0).

![Blaze HUD](docs/hud.jpg)

- Compass with your waypoint, minimap with next turn, street, area and postal
- Health, armor, hunger, thirst, stamina, stress and voice, as rings, lines or blocks
- Three speedometers with gear, RPM, fuel, engine, seatbelt, nitro, lights and mileage; altitude in aircraft
- Job, rank, callsign, duty, ID, cash, bank, time, weather and ammo
- Every player can move, resize or turn off every piece
- Notifications in four colors, each with its own sound, and one switch to go back to your old ones

**Needs:** ox_lib. **Uses when they run:** ox_inventory, pma-voice, jc-postal, mst_seatbelt, oxmysql (mileage).

## Setup

1. Stop your old HUD (`element_hud`, `qbx_hud`, ...). While one of those runs, Blaze HUD stays off by itself.
2. Put the folder in your resources as `blaze_hud`, and `ensure blaze_hud` after ox_lib and your core.
3. For the notification switch, add the lines below to ox_lib.

## Settings

Everything is in `config.lua`. The scripts it works with are found by themselves, or you name them:

| Setting | What you can write |
|---|---|
| `Config.framework` | `'auto'`, `'qbx_core'`, `'qb-core'` |
| `Config.postal` | `'auto'`, the name of your script, `'off'` |
| `Config.seatbelt` | `'auto'`, the name of your script, `'state'`, `'off'` |
| `Config.fuel` | `'auto'`, a script with a `GetFuel` export such as `'LegacyFuel'`, `'off'` |
| `Config.inventory` | `'auto'`, `'ox_inventory'`, `'off'` |
| `Config.voice` | `'auto'`, `'pma-voice'`, `'off'` |
| `Config.minimap` | `'auto'` (ours, unless a map script such as Ryder's Map is running), `'blaze'`, `'other'` (you have another minimap script: Blaze HUD never touches the map), `'off'` |

### Another minimap script

Ryder's Map (`ryders_map`) is found by itself: Blaze HUD leaves the map to it and keeps the bottom left free. They also follow its size, so nothing gets covered when it grows in a vehicle. Want a fixed spot instead? Set `Config.mapSpace`, for example to `25` (percent of the screen width). For another map script, add its folder name to `Config.mapScripts`, or set `Config.minimap = 'other'`.

### Add your own script

Postal, seatbelt and fuel work with any script. Pick the way that fits, in `config.lua`:

```lua
-- 1. Its name, if it uses one of the usual exports
Config.seatbelt = 'my-seatbelt'

-- 2. Its name and the export that has the answer
Config.postal = { resource = 'my-postal', export = 'getPostal' }

-- 3. Your own code, for everything else
Config.seatbelt = function() return exports['my-seatbelt']:GetBelt().on end      -- true = on, false = off, nil = no warning
Config.postal = function() return exports['my-postal']:Where().number end         -- the postal, or nil
Config.fuel = function(vehicle) return exports['my-fuel']:Read(vehicle) * 100 end -- 0 to 100
```

If your code has a mistake, the rest of the HUD keeps working and the F8 console tells you what's wrong.

**Postals** found by `'auto'`: jc-postal, nearest-postal, FST Enhanced Minimap V2 (the list picked in its `config.lua`), and any script that names its `postal_file` in its fxmanifest. No export? Point at the file: `{ resource = 'my-postal', file = 'postals.json' }`. Use the postals that belong to your map, or the numbers won't match what players see.

**Seatbelts** found by `'auto'`: mst_seatbelt, qbx_seatbelt, qb-smallresources, scripts that set `LocalPlayer.state.seatbelt`, and scripts that send `seatbelt:client:ToggleSeatbelt`. If none of them is there, the warning stays away.

**Writing a script yourself?** It can also just tell the HUD: `LocalPlayer.state:set('seatbelt', true, false)` or `LocalPlayer.state:set('postal', '382', false)`.

Also there: 12 or 24 hour clock, money sign, job colors, what players start with (`Config.start`), and pieces nobody gets (`Config.never`).

## Notifications: one switch for everything

| Type this (admin) | What happens |
|---|---|
| `/notifies blaze` | every notification shows in the Blaze style |
| `/notifies old` | they show like before (Lation UI or ox_lib) |
| `/notifies` | flips it |

It changes for everybody right away and is remembered after a restart.
It works in the server console too (without the `/`).

Put this in `ox_lib/resource/interface/client/notify.lua`, as the **first lines inside** `function lib.notify(data)`:

```lua
    -- blaze_hud: shows notifications in the Blaze HUD style while /notifies is set to blaze
    if GetResourceState('blaze_hud') == 'started' then
        local ok, shown = pcall(function() return exports.blaze_hud:takeNotify(data) end)
        if ok and shown then return end
    end
```

Updating ox_lib removes these lines. Put them back after an update (Blaze HUD prints a reminder when they are missing).
Qbox and QBCore notifications go through ox_lib, so they are covered too. A script that calls `lation_ui` directly is not:
set that script's own notify option to `ox_lib`, or let it ask `takeNotify` first with the same lines as above.

Each type has its own color and sound (`Config.notify.types`). `/notifytest` shows and plays all of them.

## /job: your job on the screen

`/jobinfo` shows your job, rank, duty and pay. Staff (everybody who may use `/setjob`) also see the job name, every rank with its number and pay, and the `/setjob` line to type.

| Staff type this | What they see |
|---|---|
| `/jobinfo 12` | the job of the player with ID 12 |
| `/jobinfo police` | that job, with all its ranks |
| `/joblist` | every job name on the server (its own command, only for admins) |

To make Qbox's own `/job` do the same, change that command in `qbx_core/server/commands.lua` to:

```lua
lib.addCommand('job', {
    help = locale('command.job.help'),
    params = { { name = 'who', help = 'Staff: a player ID or a job name', optional = true } },
}, function(source, args)
    if GetResourceState('blaze_hud') == 'started' then
        local ok, shown = pcall(function() return exports.blaze_hud:showJob(source, args.who) end)
        if ok and shown then return end
    end
    local PlayerJob = GetPlayer(source).PlayerData.job
    Notify(source, locale('info.job_info', PlayerJob?.label, PlayerJob?.grade.name, PlayerJob?.onduty))
end)
```

Updating qbx_core removes this. The settings are in `Config.job`.

## For players

- `/hud` opens the settings: every piece can be turned on, off, moved and resized
- `/togglehud` hides or shows your HUD

If the frame doesn't sit right on the minimap, there are four sliders for it at the bottom of `/hud`.

## Exports (client)

```lua
exports.blaze_hud:setHudVisible(false)      -- hide (true = show)
exports.blaze_hud:toggleHud()               -- flip
exports.blaze_hud:isHudVisible()
exports.blaze_hud:getHudState()
exports.blaze_hud:hudOn()  exports.blaze_hud:hudOff()
exports.blaze_hud:keepMinimap(true)         -- keep the map while the HUD is hidden
exports.blaze_hud:keepVehicle(true)         -- keep the speedometer and compass while it's hidden

exports.blaze_hud:notify({ title = 'Hi', description = 'Text', type = 'success', duration = 5000 })
exports.blaze_hud:setMarker('my_call', coords, '#5aa2ff')   -- a diamond on the compass
exports.blaze_hud:clearMarker('my_call')

exports.blaze_hud:setHeld({ label = 'Pepper spray', percent = 80 })  -- something in your hand that is no weapon
exports.blaze_hud:setHeld(nil)                                       -- put away
```

From the server: `exports.blaze_hud:notify(source, { title = 'Hi', description = 'Text' })`

Two scripts can hide the HUD at once: it comes back when the last one lets go (or stops).
`AddEventHandler('blaze_hud:shown', function(shown) end)` tells your script when the HUD hides or comes back.
While a script shows its own camera, the HUD hides by itself (`Config.hideInCameras`).

The hide and keep exports also answer under the name `element_hud`, so scripts made for that one keep working.

## Tests

`lua tests/run.lua .` runs the Lua with a pretend game. `tests/demo.html` shows the screen in a browser.

License: GPL-3.0-or-later
