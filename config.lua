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

-- What players start with. Each player can change it all in the HUD settings.
Config.start = {
    speedo = 'round',  -- 'round', 'clean' or 'wide'
    life = 'rings',    -- 'rings', 'lines' or 'blocks'
    unit = 'mph',      -- 'mph' or 'km/h'
    map = 'on',        -- 'on', 'car' (only in a vehicle) or 'off'
}

Config.commands = {
    settings = 'hud',       -- opens the HUD settings
    toggle = 'togglehud',   -- hides or shows your own HUD
}
Config.key = ''             -- a key for the HUD settings, like 'F7'. '' = none (players can still pick one in GTA's key settings)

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

-- Where the postal comes from. The first one that runs is used.
Config.postals = { 'jc-postal', 'jc-postals', 'nearest-postal' }

-- While one of these runs, Blaze HUD stays off so you never see two HUDs. The notifications still work.
Config.otherHuds = { 'element_hud', 'qbx_hud', 'qb-hud', 'ps-hud' }
