-- What you hold: rounds, how many you have, how much is left of it, or nothing at all.
--   guns            14 / 51
--   tasers          cartridges loaded / cartridges you carry (Config.charges)
--   cans, extinguisher   73%
--   things you throw     x3
--   melee, tools, flashlight, radar gun: nothing
local function key(v) return (type(v) == 'string' and joaat(v) or v or 0) & 0xFFFFFFFF end
local CANS, CHARGES = {}, {}
for name, full in pairs({ WEAPON_PETROLCAN = 4500, WEAPON_HAZARDCAN = 4500, WEAPON_FERTILIZERCAN = 4500, WEAPON_FIREEXTINGUISHER = 2000 }) do CANS[key(name)] = full end
for name, c in pairs(Config.charges or {}) do CHARGES[key(name)] = c end
local QUIET = { [key('GROUP_MELEE')] = true, [key('GROUP_STUNGUN')] = true, [key('GROUP_UNARMED')] = true }
local NOTHING = { on = false }

-- Asking the inventory costs the most, so its answers are kept for a moment
local KEEP = 500
local counted, held, heldFor, heldAt, lastClip = {}, nil, nil, 0, 0
local function forget() counted, heldFor = {}, nil end
AddEventHandler('ox_inventory:currentWeapon', forget)

local function count(item)
    local now, c = GetGameTimer(), counted[item]
    if c and now - c.at < KEEP then return c.n end
    local ok, n = pcall(function() return exports.ox_inventory:Search('count', item) end)
    n = ok and tonumber(n) or 0
    counted[item] = { n = n, at = now }
    return n
end
local function percent(v) return math.max(0, math.min(100, math.ceil(tonumber(v) or 0))) end
local function show(label, clip, size, rest, left) return { on = true, label = label or '', clip = clip, size = size, rest = rest, percent = left or -1 } end

--- ox_inventory knows what the weapon really is, and keeps what's left of tasers and cans
local function current(id)
    local now = GetGameTimer()
    if heldFor == id and now - heldAt < KEEP then return held end
    held, heldFor, heldAt = nil, id, now
    if Config.inventory == 'off' or GetResourceState('ox_inventory') ~= 'started' then return end
    local ok, w = pcall(function() return exports.ox_inventory:getCurrentWeapon() end)
    held = ok and type(w) == 'table' and w or nil
    if held and held.hash and key(held.hash) ~= id then held, heldFor = nil, nil end -- still switching: ask again next time
    return held
end

local function read()
    local ped = PlayerPedId()
    local hash = GetSelectedPedWeapon(ped)
    local id = key(hash)
    if id == 0 or id == key('WEAPON_UNARMED') then return NOTHING end
    local w = current(id)
    local label, meta = w and w.label, w and w.metadata or {}

    local c = CHARGES[id]
    if c and w and GetResourceState(c.resource) == 'started' then return show(label, tonumber(meta[c.loaded]) or 0, c.full, count(c.spare)) end
    if CANS[id] then
        if w then return show(label, 0, 0, 0, percent(meta.durability or meta.ammo or 100)) end
        return show(label, 0, 0, 0, percent(GetAmmoInPedWeapon(ped, hash) / CANS[id] * 100))
    end
    if w and w.throwable then return show(label, math.max(1, count(w.name)), 0, 0) end
    if w and type(w.ammo) ~= 'string' then return NOTHING end -- it takes no ammo

    local size = GetMaxAmmoInClip(ped, hash, true)
    if not size or size < 1 or QUIET[key(GetWeapontypeGroup(hash))] then return NOTHING end
    local _, clip = GetAmmoInClip(ped, hash)
    clip = clip or 0
    if clip > lastClip then counted = {} end -- reloaded: count again right away
    lastClip = clip
    return show(label, clip, size, w and count(w.ammo) or math.max(0, GetAmmoInPedWeapon(ped, hash) - clip))
end

-- Things in your hand that are no weapon: another script says what it is and how much is left
--   exports.blaze_hud:setHeld({ label = 'Pepper spray', percent = 80 })      exports.blaze_hud:setHeld(nil)
local inHand
exports('setHeld', function(d)
    local from = GetInvokingResource()
    if type(d) == 'table' then inHand = { from = from, show = show(tostring(d.label or ''), 0, 0, 0, percent(d.percent)) }
    elseif inHand and inHand.from == from then inHand = nil end
end)
AddEventHandler('onClientResourceStop', function(res) if inHand and inHand.from == res then inHand = nil end end)

CreateThread(function()
    while true do
        local up = H.ui and H.visible()
        local armed = up and IsPedArmed(PlayerPedId(), 7)
        H.push('gun', armed and read() or up and inHand and inHand.show or NOTHING)
        Wait((armed or inHand) and 100 or 300)
    end
end)
