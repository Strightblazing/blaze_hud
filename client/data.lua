-- Reads the game and tells the screen, only when something changed.
local radio = false
local PD = {}
local floor, max, min = math.floor, math.max, math.min
local function pct(v) return max(0, min(100, floor((tonumber(v) or 0) + 0.5))) end

-- ---------- you ----------
local function readPlayer()
    local core = Config.framework
    if core ~= 'qb-core' and GetResourceState('qbx_core') == 'started' then
        local ok, d = pcall(function() return exports.qbx_core:GetPlayerData() end)
        if ok and type(d) == 'table' then PD = d end
    elseif core ~= 'qbx_core' and GetResourceState('qb-core') == 'started' then
        local ok, d = pcall(function() return exports['qb-core']:GetCoreObject().Functions.GetPlayerData() end)
        if ok and type(d) == 'table' then PD = d end
    end
end
RegisterNetEvent('QBCore:Player:SetPlayerData', function(d) if type(d) == 'table' then PD = d end end)
RegisterNetEvent('QBCore:Client:OnJobUpdate', function(j) if type(j) == 'table' then PD.job = j end end)
RegisterNetEvent('QBCore:Client:SetDuty', function(on) if PD.job and type(on) == 'boolean' then PD.job.onduty = on end end)
RegisterNetEvent('QBCore:Client:OnPlayerUnload', function() PD = {} H.push('stats', { login = false }) end)
AddEventHandler('pma-voice:radioActive', function(on) radio = on and true or false end)

local function stats()
    local ped, me, st = PlayerPedId(), PlayerId(), LocalPlayer.state
    local job, meta, money = PD.job or {}, PD.metadata or {}, PD.money or {}
    local grade = type(job.grade) == 'table' and (job.grade.name or job.grade.label) or nil
    local works = job.name and job.name ~= 'unemployed'
    local sign = meta.callsign
    if type(sign) ~= 'string' or sign == '' or sign:upper() == 'NO CALLSIGN' then sign = '' end
    local top = max(1, GetEntityMaxHealth(ped) - 100)
    local breath = IsPedSwimmingUnderWater(ped) and GetPlayerUnderwaterTimeRemaining(me) * 10 or 100 - GetPlayerSprintStaminaRemaining(me)
    local prox = st.proximity or {}
    H.push('stats', {
        login = PD.job ~= nil,
        id = GetPlayerServerId(me),
        job = job.label or '', rank = works and grade or '', sign = works and sign or '',
        duty = works and (job.onduty and 'On duty' or 'Off duty') or '',
        color = Config.colors[job.name or ''] or Config.colors[job.type or ''] or Config.color,
        cash = floor(tonumber(money.cash) or 0), bank = floor(tonumber(money.bank) or 0),
        health = IsEntityDead(ped) and 0 or pct((GetEntityHealth(ped) - 100) / top * 100),
        armor = pct(GetPedArmour(ped)),
        hunger = pct(st.hunger or meta.hunger or 100), thirst = pct(st.thirst or meta.thirst or 100),
        stress = pct(st.stress or meta.stress or 0), stamina = pct(breath),
        range = type(prox.mode) == 'string' and prox.mode or '', reach = tonumber(prox.index) or 2,
        channel = tonumber(st.radioChannel) or 0,
    })
end

-- ---------- where you are ----------
local WEATHER = {}
for name, label in pairs({ CLEAR = 'Clear', EXTRASUNNY = 'Sunny', CLOUDS = 'Cloudy', OVERCAST = 'Overcast', RAIN = 'Rain', CLEARING = 'Light rain', THUNDER = 'Thunder', SMOG = 'Smog', FOGGY = 'Fog', XMAS = 'Snow', SNOW = 'Snow', SNOWLIGHT = 'Light snow', BLIZZARD = 'Blizzard', NEUTRAL = 'Clear', HALLOWEEN = 'Spooky' }) do WEATHER[joaat(name) & 0xFFFFFFFF] = label end

local POSTALS, postalFrom, postalWait = { 'jc-postal', 'jc-postals', 'nearest-postal', 'fst_enhanced_minimap_v2' }, nil, 0
local GETS = { 'getPostal', 'GetPostal', 'getNearestPostal' }
local function clean(v)
    if type(v) == 'table' then v = v.code or v.postal end
    if type(v) == 'number' or type(v) == 'string' and v ~= '' then return tostring(v) end
end
-- Most postal scripts keep their postals in a file, and name it in their fxmanifest (postal_file). So a script we never
-- heard of works too: we read its file and look for the closest one ourselves.
local files = {}
-- FST Enhanced Minimap V2 comes with three lists, and its config.lua says which one the server uses
local FST, fstFile = 'fst_enhanced_minimap_v2', nil
local LISTS = { ocrp = 'data/postals_ocrp.lua', oulsen = 'data/postals_oulsen.lua', fourdigits = 'data/postals.lua' }
local function fstList()
    if not fstFile then
        local set = (LoadResourceFile(FST, 'config.lua') or ''):match('postalCodes%s*=%s*(%b{})') or ''
        fstFile = LISTS[set:match('dataset%s*=%s*["\'](%w+)') or ''] or LISTS.ocrp
    end
    return fstFile
end
AddEventHandler('onClientResourceStart', function(res) -- it may come back with another list
    if res == FST then fstFile = nil end
    for key in pairs(files) do if key:sub(1, #res + 1) == res .. '/' then files[key] = nil end end
end)
local function closest(res, file)
    if GetResourceState(res) ~= 'started' then return end
    file = file or res == FST and fstList() or GetResourceMetadata(res, 'postal_file', 0)
    if type(file) ~= 'string' or file == '' then return end
    local key = res .. '/' .. file
    if files[key] == nil then
        local list, raw = {}, LoadResourceFile(res, file)
        local good, all = pcall(json.decode, raw and raw:gsub('^\239\187\191', '') or '')
        for _, p in ipairs(good and type(all) == 'table' and all or {}) do
            local x, y, code = tonumber(p.x), tonumber(p.y), clean(p.code)
            if x and y and code then list[#list + 1] = { x, y, code } end
        end
        if not list[1] and raw then -- or a Lua list, like FST Enhanced Minimap has: [001] = vec2(57.89, 7211.67)
            for code, x, y in raw:gmatch('%[["\']?(%w+)["\']?%]%s*=%s*vec%w+%(%s*(-?[%d.]+)%s*,%s*(-?[%d.]+)') do
                x, y = tonumber(x), tonumber(y)
                if x and y then list[#list + 1] = { x, y, code } end
            end
        end
        files[key] = list[1] and list or false
        if not list[1] then print(('^3[blaze_hud]^7 no postals in %s'):format(key)) end
    end
    if not files[key] then return end
    local c, best, code = GetEntityCoords(PlayerPedId()), nil, nil
    for _, p in ipairs(files[key]) do
        local far = (p[1] - c.x) ^ 2 + (p[2] - c.y) ^ 2
        if not best or far < best then best, code = far, p[3] end
    end
    return code
end
local function postalOf(set)
    if type(set) == 'function' then return clean(H.ask(set)) end
    if type(set) == 'table' then return set.export and clean(H.ask(set, GETS)) or closest(set.resource, set.file) end
    return clean(H.ask(set, GETS)) or closest(set)
end
local function postal()
    local set = Config.postal
    if set == 'off' then return '' end
    if set ~= 'auto' then return postalOf(set) or '' end
    local v = clean(LocalPlayer.state.postal) or postalFrom and postalOf(postalFrom)
    if v then return v end
    if GetGameTimer() < postalWait then return '' end
    postalWait = GetGameTimer() + 30000 -- none found: look again later
    for _, res in ipairs(POSTALS) do
        v = postalOf(res)
        if v then postalFrom = res return v end
    end
    for i = 0, GetNumResources() - 1 do -- any other script with a postal file
        local res = GetResourceByFindIndex(i)
        v = res and GetResourceState(res) == 'started' and GetResourceMetadata(res, 'postal_file', 0) and postalOf(res)
        if v then postalFrom = res return v end
    end
    return ''
end

local function place()
    local c = GetEntityCoords(PlayerPedId())
    local a, b = GetStreetNameAtCoord(c.x, c.y, c.z)
    local zone = GetLabelText(GetNameOfZone(c.x, c.y, c.z))
    local h, m = GetClockHours(), GetClockMinutes()
    H.push('place', {
        street = GetStreetNameFromHashKey(a), cross = b and b ~= 0 and GetStreetNameFromHashKey(b) or '',
        zone = zone ~= 'NULL' and zone or '', postal = postal(),
        clock = Config.clock == 24 and ('%02d:%02d'):format(h, m) or ('%d:%02d %s'):format((h + 11) % 12 + 1, m, h < 12 and 'AM' or 'PM'),
        weather = WEATHER[GetPrevWeatherTypeHashName() & 0xFFFFFFFF] or '',
    })
end

-- the way to your waypoint
local function trip()
    local blip = GetFirstBlipInfoId(8)
    if not DoesBlipExist(blip) then H.push('trip', { on = false }) return end
    local to, c = GetBlipInfoIdCoord(blip), GetEntityCoords(PlayerPedId())
    local far = GetGpsBlipRouteLength()
    local straight = #(vec2(to.x, to.y) - vec2(c.x, c.y))
    if not far or far < straight * 0.8 then far = straight end -- no route on the map: as the crow flies
    local veh = GetVehiclePedIsIn(PlayerPedId(), false)
    local turn, nxt = 0, 0
    if veh ~= 0 then
        local _, dir, _, dist = GenerateDirectionsToCoord(to.x, to.y, to.z, true)
        turn, nxt = dir or 0, floor((tonumber(dist) or 0) / 10) -- the game gives it times ten
    end
    local pace = veh ~= 0 and max(13.0, GetEntitySpeed(veh)) or 3.0
    H.push('trip', { on = true, far = floor(far / 10) * 10, mins = max(1, floor(far / pace / 60 + 0.5)), turn = turn, next = floor(nxt / 5) * 5 })
end

-- diamonds on the compass: your waypoint, and whatever other scripts set
local marks = {}
exports('setMarker', function(id, coords, color)
    if not id or not coords then return false end
    marks[tostring(id)] = { x = coords.x + 0.0, y = coords.y + 0.0, color = type(color) == 'string' and color or nil, res = GetInvokingResource() }
    return true
end)
exports('clearMarker', function(id) marks[tostring(id)] = nil end)
AddEventHandler('onClientResourceStop', function(res) for id, m in pairs(marks) do if m.res == res then marks[id] = nil end end end)
local function toward(x, y, c) return (360 - floor(GetHeadingFromVector_2d(x - c.x, y - c.y))) % 360 end -- the game counts the other way around
local function bearings()
    local c, out = GetEntityCoords(PlayerPedId()), {}
    local blip = GetFirstBlipInfoId(8)
    if DoesBlipExist(blip) then local p = GetBlipInfoIdCoord(blip) out[1] = ('%d|#ffb84d'):format(toward(p.x, p.y, c)) end
    for _, m in pairs(marks) do out[#out + 1] = ('%d|%s'):format(toward(m.x, m.y, c), m.color or '') end
    table.sort(out)
    H.push('marks', { list = table.concat(out, ',') })
end

-- ---------- your vehicle ----------
local NOBELT = { [8] = true, [13] = true, [14] = true, [15] = true, [16] = true, [21] = true }
local BELTS = { 'HasSeatbelt', 'HasSeatbeltOn', 'hasSeatbelt', 'isSeatbeltOn', 'IsSeatbeltOn' }
local BELTFROM = { { 'mst_seatbelt', { 'HasSeatbelt' } }, { 'qb-smallresources', { 'HasSeatbeltOn' } } }
local heard -- what the seatbelt event last said, for scripts that have nothing else
AddEventHandler('seatbelt:client:ToggleSeatbelt', function(on) if type(on) == 'boolean' then heard = on else heard = not heard end end)
-- true = on, false = off, nil = nobody knows, and then there is no warning
local function belted()
    local st, set = LocalPlayer.state, Config.seatbelt
    if set == 'off' then return true end
    if st.harness then return true end
    local on
    if set == 'auto' then
        for _, b in ipairs(BELTFROM) do
            on = H.ask(b[1], b[2])
            if type(on) == 'boolean' then return on or H.ask(b[1], { 'HasHarness' }) == true end
        end
    elseif set ~= 'state' then
        on = H.ask(set, BELTS)
        if type(on) == 'boolean' or type(set) == 'function' then return on end
    end
    if st.seatbelt ~= nil then return st.seatbelt and true or false end
    if set == 'state' then return false end
    return heard
end
local TANKS = { 'GetFuel', 'getFuel' }
local function fuelOf(veh, st)
    local set = Config.fuel
    if set ~= 'auto' and set ~= 'off' then
        local v = tonumber((H.ask(set, TANKS, veh)))
        if v then return v end
    end
    return tonumber(st.fuel) or GetVehicleFuelLevel(veh)
end
local driven, sentAt = 0.0, 0
local function flush(veh)
    if Config.mileage and driven > 20 and veh ~= 0 and DoesEntityExist(veh) and NetworkGetEntityIsNetworked(veh) then
        TriggerServerEvent('blaze_hud:drove', VehToNet(veh), driven)
    end
    driven, sentAt = 0.0, GetGameTimer()
end
local function vehicleSlow(veh)
    local class = GetVehicleClass(veh)
    local st = Entity(veh).state
    local _, low, high = GetVehicleLightsState(veh)
    local blink = GetVehicleIndicatorLights(veh)
    H.push('car', {
        fuel = pct(fuelOf(veh, st)), engine = pct(GetVehicleEngineHealth(veh) / 10), nitro = pct(st.nitrous or 0),
        belt = not NOBELT[class] and belted() == false, beam = (low == 1 or low == true or high == 1 or high == true),
        left = blink == 1 or blink == 3, right = blink == 2 or blink == 3,
        air = class == 15 or class == 16, bike = class == 13,
        miles = Config.mileage and class ~= 13 and floor(((st.blazeMeters or 0) + driven) / 160.934) / 10 or -1,
    })
end
local function vehicleFast(veh)
    local speed, gear, class = GetEntitySpeed(veh), GetVehicleCurrentGear(veh), GetVehicleClass(veh)
    local on = GetIsVehicleEngineRunning(veh)
    local air = class == 15 or class == 16
    H.push('drive', {
        on = on or class == 13,
        speed = floor(speed * 10) / 10, rpm = on and floor(GetVehicleCurrentRpm(veh) * 100) / 100 or 0,
        gear = not on and '' or speed < 0.3 and 'N' or gear == 0 and 'R' or tostring(gear),
        pitch = air and floor(GetEntityPitch(veh)) or 0, roll = air and floor(GetEntityRoll(veh)) or 0,
        high = air and floor(GetEntityHeightAboveGround(veh)) or 0,
    })
end

-- ---------- loops ----------
-- The compass follows your camera closely. Nothing is sent while you look the same way.
CreateThread(function()
    while true do
        if H.ui and H.carVisible() then
            H.push('look', { heading = floor((360.0 - GetGameplayCamRot(0).z) % 360.0 * 10) / 10 })
            Wait(15)
        else Wait(300) end
    end
end)

CreateThread(function()
    local was = 0
    while true do
        if not H.ui or not H.carVisible() then Wait(300) else
            local veh = GetVehiclePedIsIn(PlayerPedId(), false)
            if veh ~= was then was = veh if veh ~= 0 and Config.mileage and NetworkGetEntityIsNetworked(veh) then TriggerServerEvent('blaze_hud:miles', VehToNet(veh)) end end
            if veh ~= 0 then vehicleFast(veh) else H.push('drive', { on = false }) end
            H.push('look', { talk = radio and 'radio' or MumbleIsPlayerTalking(PlayerId()) and 'talk' or '' })
            Wait(veh ~= 0 and 60 or 100)
        end
    end
end)

CreateThread(function()
    local n, at, car = 0, GetGameTimer(), 0 -- car = the one you drive, so the mileage never lands on another one
    while true do
        Wait(300)
        local now = GetGameTimer()
        local veh = GetVehiclePedIsIn(PlayerPedId(), false)
        local mine = Config.mileage and veh ~= 0 and GetPedInVehicleSeat(veh, -1) == PlayerPedId() and veh or 0
        if mine ~= car then flush(car) car = mine end
        if mine ~= 0 then
            driven = driven + GetEntitySpeed(veh) * (now - at) / 1000
            if now - sentAt > 30000 then flush(veh) end
        end
        at = now
        if H.ui and H.carVisible() then
            if n % (PD.job and 34 or 7) == 0 then readPlayer() end -- in case an event was missed
            stats()
            if veh ~= 0 then vehicleSlow(veh) elseif heard then heard = false end -- getting out takes it off
            bearings()
            if n % 3 == 0 then place() trip() end
            n = n + 1
        end
    end
end)
