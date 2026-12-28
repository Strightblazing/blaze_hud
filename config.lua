Config = {}

-- ============================================================
--  NOTIFICATIONS: BLAZE OR THE ONES YOU HAD
--  'blaze' = every ox_lib, Qbox and QBCore notification shows in the Blaze HUD style
--  'old'   = they show the way they did before (Lation UI or ox_lib)
--
--  You don't have to restart to change it. An admin types in game (or in the server console, without the /):
--      /notifies blaze      /notifies old      /notifies   (that one flips it)
--  It changes for everybody at once and is remembered. What you typed last wins over this line.
--  This needs a few lines in ox_lib: see README.md.
-- ============================================================
Config.notifies = 'blaze'

Config.notify = {
    command = 'notifies',
    group = 'group.admin', -- who may use it
    time = 5000,           -- how long one stays, when the script that sent it doesn't say (1000 = 1 second)
    most = 4,              -- how many at once
    test = 'notifytest',   -- command that shows one of each, with its sound

    -- The color and sound of each type. The sounds are GTA's own (set = the group it is in, name = the sound).
    -- A script that sends its own sound with a notification gets that one instead.
    types = {
        info    = { color = '#5aa2ff', sound = { set = 'Phone_SoundSet_Default', name = 'Menu_Accept' } },
        success = { color = '#6fce8b', sound = { set = 'DLC_HEIST_HACKING_SNAKE_SOUNDS', name = 'Click' } },
        warning = { color = '#ffb84d', sound = { set = 'HUD_DEATHMATCH_SOUNDSET', name = 'DELETE' } },
        error   = { color = '#ff5a4d', sound = { set = 'HUD_AWARDS', name = 'CHALLENGE_UNLOCKED' } },
    },
}

-- ============================================================
--  WHICH SCRIPTS IT WORKS WITH
--  'auto' finds it by itself, and is right for most servers.
--  Or write the name of your script. 'off' = don't use it at all.
--  Is your script not in the list? Give its name and the export that has the answer, like this:
--      Config.postal = { resource = 'my-postal', export = 'getPostal' }
--      Config.seatbelt = { resource = 'my-seatbelt', export = 'IsBeltOn' }
--  A postal script without an export: give its file with postals instead:
--      Config.postal = { resource = 'my-postal', file = 'postals.json' }
--  Anything else: write your own code. It has to be quick, because it runs a few times a second:
--      Config.seatbelt = function() return exports['my-seatbelt']:GetBelt().on end      -- true = on, false = off, nil = no warning
--      Config.postal = function() return exports['my-postal']:Where().number end         -- the postal, or nil
--      Config.fuel = function(vehicle) return exports['my-fuel']:Read(vehicle) * 100 end -- 0 to 100
-- ============================================================
Config.framework = 'auto'   -- 'auto', 'qbx_core' or 'qb-core'
Config.postal    = 'auto'   -- 'auto' (jc-postal, nearest-postal, FST Enhanced Minimap V2, and any script with a postal_file in its fxmanifest), the name of your script, { resource, export }, { resource, file } or 'off'
Config.seatbelt  = 'auto'   -- 'auto' (mst_seatbelt, qbx_seatbelt, qb-smallresources, and scripts that set LocalPlayer.state.seatbelt), 'state', the name of your script, { resource, export } or 'off'
Config.fuel      = 'auto'   -- 'auto' (blaze_fuel, ox_fuel, GTA's own), a script with a GetFuel export ('LegacyFuel', 'cdn-fuel', 'ps-fuel'...), { resource, export } or 'off'
Config.inventory = 'auto'   -- 'auto', 'ox_inventory' or 'off' (ammo then comes from GTA itself)
Config.voice     = 'auto'   -- 'auto', 'pma-voice' or 'off' (hides the voice piece)

-- The minimap
--   'auto'  = Blaze HUD's own, unless one of the map scripts below is running: then that one gets the map
--   'blaze' = always Blaze HUD's own
--   'other' = you have another minimap script: Blaze HUD never touches the map, and keeps the spot in the bottom left free
--   'off'   = no minimap at all
Config.minimap = 'auto'
Config.mapScripts = { 'ryders_map' } -- the folder names of map scripts it makes room for
Config.mapSpace = 'auto'    -- how much of the left side stays free for that map: 'auto' (follows the size of Ryder's Map), or a percent of the screen width such as 25

-- How things are written
Config.clock = 12           -- 12 (8:05 PM) or 24 (20:05)
Config.currency = '$'       -- the sign in front of money

-- Pieces nobody gets. They also disappear from the HUD settings. Example: { 'stress', 'weather' }
-- job rank sign duty id clock weather cash bank | map trip street cross zone postal compass marks
-- health armor hunger thirst stamina stress voice | speed gear rpm fuel engine belt nitro miles lights alt weapon
Config.never = {}

-- What players start with. Each player can change it all in the HUD settings.
Config.start = {
    speedo = 'round',  -- 'round', 'clean' or 'wide'
    life = 'rings',    -- 'rings', 'lines' or 'blocks'
    unit = 'mph',      -- 'mph' or 'km/h'
    map = 'on',        -- 'on', 'car' (only in a vehicle) or 'off'
    size = 100,        -- size of everything, 70 to 140
    dark = true,       -- darken the corners of the screen, so white text is easy to read
    notifications = 'on', -- 'on', 'big' (only warnings and errors) or 'off'
    sound = true,      -- notification sounds
    -- pieces that start differently: 'on', 'off' or 'need' (only when it matters). Example: { weather = 'off', health = 'need' }
    -- 'need' works for: armor hunger thirst stamina stress voice fuel engine health
    show = {},
}

Config.commands = {
    settings = 'hud',       -- opens the HUD settings
    toggle = 'togglehud',   -- hides or shows your own HUD
}
Config.key = ''             -- a key for the HUD settings, like 'F7'. '' = none (players can still pick one in GTA's key settings)

-- Your job on the screen: rank, duty and pay. Staff also see the job name, the rank numbers and the /setjob line.
-- To make Qbox's own /job show this too, add the lines from README.md to qbx_core.
Config.job = {
    command = 'jobinfo',        -- /jobinfo    staff: /jobinfo 12 (a player), /jobinfo police (a job)
    list = 'joblist',           -- every job name on the server. Only for admins: players don't even see this command
    listGroup = 'group.admin',  -- who may use that one
    staff = 'command.setjob',   -- who gets the staff part: everybody with this permission (admins have it by themselves)
    time = 20000,               -- how long it stays (1000 = 1 second)
}

-- The color of the HUD follows the job: a job name, or a Qbox job type ('leo', 'ems')
Config.colors = {
    leo = '#5aa2ff',
    ems = '#ff6054',
    police = '#5aa2ff',
    ambulance = '#ff6054',
    firefighter = '#ff6054',
}
Config.color = '#e8edf1'    -- everybody else

Config.hideInCameras = true  -- hide the HUD while a script shows its own camera (security cameras, car previews, clothing...)

Config.mileage = true       -- keep the mileage of owned vehicles (saved by blaze_hud itself, no database changes)

-- Weapons that use loaded cartridges instead of ammo. loaded = the name in the item's metadata, spare = the item you reload with.
-- Without that resource the weapon just shows nothing.
Config.charges = {
    WEAPON_STUNGUN = { resource = 'blaze_police_extras', loaded = 'cartridges', full = 2, spare = 'taser_cartridge' },
}

-- Looks for a newer version on GitHub when the server starts
Config.VersionCheck = true

-- While one of these runs, Blaze HUD stays off so you never see two HUDs. The notifications still work.
Config.otherHuds = { 'element_hud', 'qbx_hud', 'qb-hud', 'ps-hud' }
