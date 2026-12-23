-- What you hold: rounds, or how much is left of it.
local CANS = { }
for name, full in pairs({ WEAPON_PETROLCAN = 4500, WEAPON_HAZARDCAN = 4500, WEAPON_FERTILIZERCAN = 4500, WEAPON_FIREEXTINGUISHER = 2000 }) do CANS[joaat(name) & 0xFFFFFFFF] = full end
local held -- ox_inventory tells which weapon it is and what it's called

AddEventHandler('ox_inventory:currentWeapon', function(w) held = type(w) == 'table' and w or nil end)

local function read()
    local ped = PlayerPedId()
    local hash = GetSelectedPedWeapon(ped)
    if hash == 0 or hash & 0xFFFFFFFF == joaat('WEAPON_UNARMED') & 0xFFFFFFFF then return { on = false } end
    local label = held and held.label or ''
    local cap = CANS[hash & 0xFFFFFFFF]
    if cap then return { on = true, label = label, percent = math.max(0, math.min(100, math.floor(GetAmmoInPedWeapon(ped, hash) / cap * 100))), clip = 0, size = 0, rest = 0 } end
    local size = GetMaxAmmoInClip(ped, hash, true)
    if not size or size < 1 or GetWeapontypeGroup(hash) & 0xFFFFFFFF == joaat('GROUP_MELEE') & 0xFFFFFFFF then return { on = false } end
    local _, clip = GetAmmoInClip(ped, hash)
    local rest = math.max(0, GetAmmoInPedWeapon(ped, hash) - (clip or 0))
    if held and type(held.ammo) == 'string' then
        local ok, n = pcall(function() return exports.ox_inventory:Search('count', held.ammo) end)
        rest = ok and tonumber(n) or rest
    end
    return { on = true, label = label, percent = -1, clip = clip or 0, size = size, rest = rest }
end

CreateThread(function()
    while true do
        local armed = H.ui and H.visible() and IsPedArmed(PlayerPedId(), 7)
        if armed then H.push('gun', read()) else H.push('gun', { on = false }) end
        Wait(armed and 100 or 400)
    end
end)
