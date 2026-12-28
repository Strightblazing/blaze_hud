-- Runs the real Lua with a pretend game:  lua tests/run.lua <resource folder>
local root = arg[1] or '.'
local pass, fail = 0, 0
local function ok(v, what) if v then pass = pass + 1 else fail = fail + 1 print('FAIL  ' .. what) end end
local function hash(s) local h = 0 s = s:lower() for i = 1, #s do h = (h + s:byte(i)) & 0xFFFFFFFF h = (h + (h << 10)) & 0xFFFFFFFF h = h ~ (h >> 6) end h = (h + (h << 3)) & 0xFFFFFFFF h = h ~ (h >> 11) return (h + (h << 15)) & 0xFFFFFFFF end
local function V(x, y, z) return setmetatable({ x = x, y = y, z = z }, { __sub = function(a, b) return V(a.x - b.x, a.y - b.y, 0) end, __len = function(a) return math.floor(math.sqrt(a.x ^ 2 + a.y ^ 2)) end }) end

local function world(side)
    local w = { events = {}, sent = {}, threads = {}, kvp = {}, res = { blaze_hud = 'started', qbx_core = 'started', ox_lib = 'started' }, exp = {}, cmds = {}, nui = {}, clock = 1000, server = {}, client = {}, bigmap = 0, radar = false, natives = {} }
    local env = setmetatable({}, { __index = function(_, k)
        if _G[k] ~= nil and k ~= 'arg' then return _G[k] end
        if type(k) == 'string' and k:match('^%u') and k ~= 'H' then error('native not in the test: ' .. k, 2) end
    end })
    w.env = env
    env.joaat = hash env.vec2 = V env.H = nil
    env.json = { encode = function(t) w.json = t return 'json' end, decode = function(s) return s == 'json' and w.json or {} end }
    env.GetCurrentResourceName = function() return 'blaze_hud' end
    env.GetInvokingResource = function() return w.caller end
    env.GetResourceState = function(n) return w.res[n] or 'missing' end
    env.GetNumResources = function() local n = 0 for _ in pairs(w.res) do n = n + 1 end return n end
    env.GetResourceByFindIndex = function(i) local l = {} for n in pairs(w.res) do l[#l + 1] = n end table.sort(l) return l[i + 1] end
    env.GetGameTimer = function() return w.clock end
    env.GetResourceMetadata = function(r, k) return k == 'postal_file' and w.files and w.files[r] and w.files[r].named or nil end env.LoadResourceFile = function(r, f) return w.files and w.files[r] and w.files[r][f] or nil end
    env.CreateThread = function(f) w.threads[#w.threads + 1] = { co = coroutine.create(f), at = w.clock } end
    env.Wait = function(ms) coroutine.yield(ms) end
    env.SetTimeout = function(ms, f) w.threads[#w.threads + 1] = { co = coroutine.create(f), at = w.clock + ms } end
    env.AddEventHandler = function(n, f) w.events[n] = w.events[n] or {} table.insert(w.events[n], f) end
    env.RegisterNetEvent = function(n, f) if f then env.AddEventHandler(n, f) end end
    env.TriggerEvent = function(n, ...) for _, f in ipairs(w.events[n] or {}) do f(...) end end
    env.TriggerServerEvent = function(...) table.insert(w.server, { ... }) end
    env.TriggerClientEvent = function(...) table.insert(w.client, { ... }) end
    env.exports = setmetatable({}, { __call = function(_, n, f) w.exp[n] = f end, __index = function(_, r) return w.other and w.other[r] or setmetatable({}, { __index = function(_, k) error('no export ' .. r .. ':' .. k) end }) end })
    for _, k in ipairs({ 'String', 'Float' }) do env['GetResourceKvp' .. k] = function(n) return w.kvp[n] end end
    env.SetResourceKvp = function(n, v) w.kvp[n] = v end env.SetResourceKvpFloat = env.SetResourceKvp
    env.RegisterCommand = function(n, f) w.cmds[n] = f end env.RegisterKeyMapping = function() end
    env.GlobalState = {}
    env.print = function(...) w.said = table.concat({ ... }, ' ') end
    function w.load(f) local fn, err = loadfile(root .. '/' .. f, 't', env) assert(fn, err)() end
    function w.run(ms) local stop = w.clock + ms while w.clock < stop do for _, t in ipairs(w.threads) do if t.co and t.at <= w.clock then local good, res = coroutine.resume(t.co) if not good then fail = fail + 1 print('ERROR ' .. tostring(res)) t.co = nil elseif coroutine.status(t.co) == 'dead' then t.co = nil else t.at = w.clock + math.max(res or 0, 10) end end end w.clock = w.clock + 10 end end
    w.load('config.lua') env.Config.postal = 'auto' -- whatever this server uses
    return w, env
end

-- ===================== your game =====================
local c, e = world()
local state = { isLoggedIn = true, seatbelt = false, proximity = { mode = 'Normal', index = 2, distance = 3.0 }, radioChannel = 3 }
c.veh, c.alive = 0, true
local bag = { fuel = 40.4, nitrous = 0, blazeMeters = 16093.4 }
local pd = { job = { name = 'police', type = 'leo', label = 'Police', onduty = true, grade = { name = 'Sergeant', level = 3 } }, money = { cash = 100, bank = 2000 }, metadata = { hunger = 80, thirst = 60, callsign = '2L-14' } }
c.other = { qbx_core = { GetPlayerData = function() return pd end }, ['jc-postal'] = { getPostal = function() return '382' end }, ox_inventory = { Search = function(_, _, item) return c.carry and c.carry[item] or 51 end, getCurrentWeapon = function() return c.gun end } } c.res['jc-postal'] = 'started' c.res.ox_inventory = 'started'
local const = { PlayerPedId = 1, PlayerId = 0, GetPlayerServerId = 42, GetEntityMaxHealth = 200, GetEntityHealth = 150, GetPedArmour = 40, IsPedSwimmingUnderWater = false, GetPlayerSprintStaminaRemaining = 10.0, IsEntityDead = false, GetLabelText = 'Mission Row', GetNameOfZone = 'X', GetClockHours = 20, GetClockMinutes = 5, GetFirstBlipInfoId = 9, DoesBlipExist = true, GetGpsBlipRouteLength = 1930, IsPauseMenuActive = false, GetRenderingCam = -1, GetPrevWeatherTypeHashName = hash('RAIN') - 0x100000000, GetEntitySpeed = 20.0, GetVehicleCurrentGear = 3, GetIsVehicleEngineRunning = true, GetVehicleClass = 0, GetVehicleCurrentRpm = 0.5, GetVehicleFuelLevel = 90.0, GetVehicleEngineHealth = 800.0, GetVehicleIndicatorLights = 1, VehToNet = 77, DoesEntityExist = true, NetworkGetEntityIsNetworked = true, GetPedInVehicleSeat = 1, MumbleIsPlayerTalking = false, GetSelectedPedWeapon = 5, GetMaxAmmoInClip = 17, GetWeapontypeGroup = 1, GetAmmoInPedWeapon = 65, IsPedArmed = true, GetAspectRatio = 16 / 9, GetSafeZoneSize = 1.0, RequestScaleformMovie = 1, CreateRuntimeTxd = 1, CreateRuntimeTextureFromImage = 1 }
for k, v in pairs(const) do e[k] = function() return c.natives[k] == nil and v or c.natives[k] end end
for _, k in ipairs({ 'BeginScaleformMovieMethod', 'ScaleformMovieMethodAddParamInt', 'EndScaleformMovieMethod', 'AddReplaceTexture', 'SetMinimapClipType', 'SetNuiFocus' }) do e[k] = function() end end
e.LocalPlayer = { state = state } e.Entity = function() return { state = bag } end
e.IsPedInAnyVehicle = function() return c.veh ~= 0 end e.GetVehiclePedIsIn = function() return c.veh end
e.GetEntityCoords = function() return V(0, 0, 0) end e.GetBlipInfoIdCoord = function() return V(100, 0, 0) end
e.GetHeadingFromVector_2d = function(x, y) return (math.deg(math.atan(y, x)) - 90) % 360 end
e.GetGameplayCamRot = function() return { z = -90.0 } end
e.GetStreetNameAtCoord = function() return 1, 2 end e.GetStreetNameFromHashKey = function(h) return h == 1 and 'San Andreas Ave' or 'Vespucci Blvd' end
e.GenerateDirectionsToCoord = function() return 0, 4, 0.0, 1220.0 end
e.GetVehicleLightsState = function() return 1, 1, 0 end e.GetAmmoInClip = function() return true, 14 end
e.GetActiveScreenResolution = function() return 1920, 1080 end
e.DisplayRadar = function(v) c.radar = v end e.IsRadarHidden = function() return not c.radar end
e.SetBigmapActive = function() c.bigmap = c.bigmap + 1 end e.SetMinimapComponentPosition = function(n, _, _, x, y, w, h) c.map = c.map or {} c.map[n] = { x, y, w, h } end
e.RegisterNUICallback = function(n, f) c.nui[n] = f end
local screen, notes = {}, {}
e.SendNUIMessage = function(m) if m.action == 'notify' then notes[#notes + 1] = m.data else screen[m.action] = screen[m.action] or {} for k, v in pairs(m.data) do screen[m.action][k] = v end end end
for _, f in ipairs({ 'state', 'map', 'data', 'weapon', 'notify', 'menu' }) do c.load('client/' .. f .. '.lua') end

ok(c.exp.takeNotify({ description = 'x' }) == false, 'no screen yet: ox_lib shows it')
c.nui.ready({}, function(r) ok(r.start.speedo == 'round' and r.most == 4, 'the screen gets the settings') end)
c.run(3000)
local st = screen.stats
ok(st.job == 'Police' and st.rank == 'Sergeant' and st.sign == '2L-14' and st.duty == 'On duty' and st.id == 42 and st.color == '#5aa2ff', 'job, rank, callsign, duty, ID, color')
ok(st.cash == 100 and st.bank == 2000 and st.health == 50 and st.armor == 40 and st.hunger == 80 and st.stamina == 90, 'money and body')
ok(screen.place.postal == '382' and screen.place.clock == '8:05 PM' and screen.place.weather == 'Rain' and screen.place.cross == 'Vespucci Blvd', 'postal, time, weather')
ok(screen.look.heading == 90 and screen.marks.list == '90|#ffb84d', 'looking east, waypoint east: ' .. tostring(screen.marks.list))
ok(screen.gun.on and screen.gun.clip == 14 and screen.gun.size == 17 and screen.gun.rest == 51, 'ammo')
local function hold(w, item) c.natives.GetSelectedPedWeapon = hash(w) - (hash(w) > 0x7FFFFFFF and 0x100000000 or 0) if item then item.hash, item.name, item.label, item.metadata = hash(w), w, w, item.metadata or {} end c.gun = item c.run(500) return screen.gun end
local g = hold('WEAPON_PISTOL', { ammo = 'ammo-9' }) ok(g.on and g.clip == 14 and g.rest == 51 and g.percent == -1, 'pistol')
g = hold('WEAPON_STUNGUN', { metadata = { cartridges = 1, durability = 99.9 } }) ok(not g.on, 'taser without the cartridge script: nothing')
c.res.blaze_police_extras = 'started' c.carry = { taser_cartridge = 4, WEAPON_FLARE = 3 } g = hold('WEAPON_STUNGUN', { metadata = { cartridges = 1 } }) ok(g.on and g.clip == 1 and g.size == 2 and g.rest == 4, 'taser shows cartridges')
g = hold('WEAPON_STUNGUN', {}) ok(g.on and g.clip == 0, 'empty taser')
g = hold('WEAPON_PETROLCAN', { metadata = { durability = 72.4, ammo = 72.4 } }) ok(g.percent == 73, 'jerry can') g = hold('WEAPON_FIREEXTINGUISHER', { metadata = { durability = 0 } }) ok(g.on and g.percent == 0, 'empty extinguisher')
g = hold('WEAPON_FLARE', { throwable = true }) ok(g.on and g.clip == 3 and g.size == 0 and g.percent == -1, 'things you throw')
for _, w in ipairs({ 'WEAPON_FLASHLIGHT', 'WEAPON_RADAR', 'WEAPON_K12', 'WEAPON_KGDRIPTORCH', 'WEAPON_NIGHTSTICK', 'WEAPON_RAYPISTOL' }) do ok(not hold(w, { melee = 0 }).on, w .. ' shows nothing') end
c.natives.GetWeapontypeGroup = hash('GROUP_STUNGUN') - 0x100000000 ok(not hold('WEAPON_STUNGUN').on, 'taser without ox_inventory: nothing') c.natives.GetWeapontypeGroup = nil
c.caller = 'blaze_fuel' c.natives.IsPedArmed = false c.exp.setHeld({ label = 'Jerry Can', percent = 40 }) c.run(500) ok(screen.gun.on and screen.gun.percent == 40, 'something in your hand') c.caller = 'x' c.exp.setHeld(nil) c.run(500) ok(screen.gun.on, 'only its own script puts it away') c.caller = 'blaze_fuel' c.exp.setHeld(nil) c.run(500) ok(not screen.gun.on, 'put away') c.natives.IsPedArmed = nil 
ok(screen.drive.on == false and screen.show.map, 'on foot: no speedometer, map on')
c.veh = 5 c.run(3000)
ok(screen.drive.on and screen.drive.speed == 20 and screen.drive.gear == '3' and screen.car.fuel == 40 and screen.car.engine == 80 and screen.car.belt and screen.car.left and not screen.car.right and screen.car.beam, 'vehicle')
ok(screen.car.miles >= 10 and screen.trip.turn == 4 and screen.trip.next == 120 and screen.trip.far == 1930, 'mileage and the way')
ok(c.server[1][1] == 'blaze_hud:miles', 'asks for the mileage') c.run(31000)
local drove for _, s in ipairs(c.server) do if s[1] == 'blaze_hud:drove' then drove = s end end ok(drove and drove[3] > 300 and drove[3] < 700, 'sends what it drove: ' .. tostring(drove and drove[3]))

c.caller = 'blaze_callouts'
c.events['__cfx_export_element_hud_setHudVisible'][1](function(f) f(false) end) c.run(300)
ok(not screen.show.hud and not screen.show.map and not screen.show.car and screen.show.notes and c.exp.getHudState().externallyHidden and not c.radar, 'hidden through element_hud\'s name')
c.exp.keepMinimap(true) c.exp.keepVehicle(true) c.run(300) ok(screen.show.map and screen.show.car and not screen.show.hud and c.radar, 'the missions keep the map and speedometer')
e.TriggerEvent('onClientResourceStop', 'blaze_callouts') c.run(300) ok(screen.show.hud and screen.show.map, 'a script that stops lets go') c.exp.setHudVisible(false) c.run(300) ok(not screen.show.map and not screen.show.car, 'and what it kept is let go too') c.exp.setHudVisible(true) c.run(300)
ok(screen.show.hud, 'and the HUD is back')
c.exp.setHudVisible(false) c.caller = 'blaze_fuel' c.exp.setHudVisible(false) c.exp.setHudVisible(true) c.run(300) ok(not screen.show.hud, 'two hide it, one lets go: still hidden')
c.caller = 'blaze_callouts' c.exp.setHudVisible(true) c.run(300) ok(screen.show.hud and c.radar, 'back when the last one lets go')
c.natives.GetRenderingCam = 12 c.run(300) ok(not screen.show.hud and not screen.show.map, 'gone while a camera has the screen') c.exp.keepMinimap(true) c.run(300) ok(screen.show.map, 'the map can stay for a camera') c.exp.keepMinimap(false) c.natives.GetRenderingCam = nil c.run(300) ok(screen.show.hud, 'back after the camera')
ok(c.exp.toggleHud() == false and c.exp.toggleHud() == true, 'toggleHud flips')
state.invOpen = true c.run(300) ok(not screen.show.hud, 'inventory open') state.invOpen = false
c.natives.IsPauseMenuActive = true c.run(300) ok(not screen.show.hud and not screen.show.notes, 'pause menu') c.natives.IsPauseMenuActive = nil
c.cmds.togglehud() c.run(300) ok(not screen.show.hud and c.kvp.off == '1', '/togglehud') c.cmds.togglehud()
c.nui.save({ map = 'car' }, function() end) c.veh = 0 c.run(300) ok(not screen.show.map, 'map only in a vehicle') c.veh = 5 c.run(300) ok(screen.show.map, 'and there it is')
c.nui.map({ left = 0.010, bottom = 0.0575, wide = 0.139, high = 0.2 }, function() end) c.run(600)
-- where the white square of mask.png ends up on the screen: it has to be exactly the frame
local function square() local m = c.map.minimap_blur local top = 1 + m[2] - m[4] return m[1] + m[3] * 0.045 / 0.265, 1 - (top + m[4] * 0.2325 / 0.295), m[3] * 0.139 / 0.265, m[4] * 0.2 / 0.295 end
local function fits(l, b, w, h) local a, d, e2, g = square() return math.abs(a - l) + math.abs(d - b) + math.abs(e2 - w) + math.abs(g - h) < 1e-6 end
ok(fits(0.010, 0.0575, 0.139, 0.2) and c.bigmap == 2, 'map at normal size')
c.nui.map({ left = 0.3, bottom = 0.4, wide = 0.139 * 1.4, high = 0.2 * 1.4 }, function() end) c.run(600) ok(fits(0.3, 0.4, 0.139 * 1.4, 0.2 * 1.4), 'moved and bigger: still in the frame')
c.res.element_hud = 'started' e.TriggerEvent('onClientResourceStart', 'element_hud') c.run(300) ok(not screen.show.hud and screen.show.notes, 'steps aside for another HUD')
local maps = c.bigmap c.nui.map({ left = 0.2, bottom = 0.1, wide = 0.139, high = 0.2 }, function() end) c.cmds.togglehud() c.run(600) ok(c.bigmap == maps and c.kvp.off ~= '1', 'touches nothing while another HUD runs')
local answered c.events['__cfx_export_element_hud_setHudVisible'][1](function() answered = true end) ok(not answered, 'and lets it answer for itself')
c.res.element_hud = nil e.TriggerEvent('onClientResourceStop', 'element_hud') c.run(1000) ok(screen.show.hud, 'comes on when that one stops')

ok(c.exp.takeNotify({ title = 'Hi', description = 'There', type = 'inform', duration = 3000 }) and notes[#notes].type == 'info' and notes[#notes].time == 3000, 'takes ox_lib notifications')
e.GlobalState.blazeNotifies = 'old' local n = #notes ok(c.exp.takeNotify({ title = 'Hi' }) == false and #notes == n, 'switch on old: leaves them alone')
ok(c.exp.notify({ message = 'Direct' }) and notes[#notes].text == 'Direct', 'exports.blaze_hud:notify always works') ok(c.exp.notify({}) == false and c.exp.notify(nil) == false, 'empty ones are refused')

local played = {} e.GetSoundId = function() return 1 end e.ReleaseSoundId = function() end e.PlaySoundFrontend = function(_, n, s) played[#played + 1] = s .. ':' .. n end
for _, k in ipairs({ 'info', 'success', 'warning', 'error', 'nonsense' }) do c.nui.sound({ type = k }, function() end) end
local seen, differ = {}, true for _, p in ipairs(played) do if seen[p] then differ = false end seen[p] = true end ok(#played == 4 and differ, 'every type has its own sound')
c.exp.notify({ title = 'x', sound = { set = 'S', name = 'N' } }) ok(notes[#notes].sound.name == 'N', 'a script can bring its own sound') c.nui.sound({ type = 'info', sound = { set = 'S', name = 'N' } }, function() end) ok(played[5] == 'S:N', 'and that one plays')

-- settings
c.nui.ready({}, function(d) ok(#d.never == 0 and d.currency == '$', 'nothing is taken away by default') end)
e.Config.clock, e.Config.postal, e.Config.fuel = 24, { resource = 'my-postal', export = 'where' }, 'LegacyFuel'
c.res['my-postal'], c.res.LegacyFuel = 'started', 'started' c.other['my-postal'] = { where = function() return 777 end } c.other.LegacyFuel = { GetFuel = function(_, v) return v == 7 and 61 or 0 end }
c.veh = 7 c.run(2500) ok(screen.place.clock == '20:05' and screen.place.postal == '777' and screen.car.fuel == 61, 'clock, postal and fuel from the config')
e.Config.postal = 'off' c.run(1500) ok(screen.place.postal == '', 'postal off')
e.Config.never, e.Config.voice = { 'map' }, 'off' c.nui.ready({}, function(d) ok(#d.never == 3 and #e.Config.never == 1, 'pieces nobody gets') end) c.run(400) ok(screen.show.map == false, 'no map when nobody gets it')
e.Config.never, e.Config.voice, e.Config.postal, e.Config.fuel, e.Config.clock = {}, 'auto', 'auto', 'auto', 12 c.nui.ready({}, function() end) c.run(400) ok(screen.show.map == true, 'and back')

-- ===================== the server =====================
local s, x = world() local cmd
x.lib = { addCommand = function(name, opt, f) cmd = f ok(name == 'notifies' and opt.restricted == 'group.admin', 'only admins') end }
x.LoadResourceFile = function() return 'nothing' end
local vbag = { set = function(self, k, v) self[k] = v end }
x.Entity = function() return { state = vbag } end x.NetworkGetEntityFromNetworkId = function() return 5 end x.DoesEntityExist = function() return true end x.GetPlayerPed = function(p) return p * 10 end
x.GetVehiclePedIsIn = function(p) return p == 10 and 5 or 0 end x.GetLastPedInVehicleSeat = function() return 10 end x.GetVehicleNumberPlateText = function() return ' ABC 123' end
s.res.oxmysql = 'started' s.other = { oxmysql = { scalar_async = function(_, _, p) return p[1] == 'ABC 123' and 1 or nil end } }
s.load('server/main.lua')
ok(x.GlobalState.blazeNotifies == 'blaze', 'starts on blaze') cmd(1, {}) ok(x.GlobalState.blazeNotifies == 'old' and s.kvp.notifies == 'old', 'flips and remembers') cmd(0, { to = 'BLAZE' }) ok(x.GlobalState.blazeNotifies == 'blaze', 'by name') cmd(1, { to = 'pizza' }) ok(x.GlobalState.blazeNotifies == 'blaze', 'nonsense changes nothing')
local function drive(src, net, meters) x.source = src s.events['blaze_hud:drove'][1](net, meters) end
drive(1, 77, 500.0) ok(s.kvp['m:ABC 123'] == 500.0, 'owned car is saved') drive(1, 77, 999999.0) drive(1, 77, -5) drive(1, 'x', 5) drive(1, 77, 0 / 0) ok(s.kvp['m:ABC 123'] == 500.0, 'cheated numbers are refused')
drive(2, 77, 100.0) ok(s.kvp['m:ABC 123'] == 500.0, 'somebody outside the car is refused')
s.run(6000) ok(s.said and s.said:find('README'), 'tells you when ox_lib misses the lines')
-- ===================== /job =====================
do
    local j, y = world()
    local jobcmd, listcmd, listopt, boss = nil, nil, nil, true
    y.lib = { addCommand = function(n, o, f) if n == 'jobinfo' then jobcmd = f elseif n == 'joblist' then listcmd, listopt = f, o end end }
    y.IsPlayerAceAllowed = function(p, a) return p == 1 and a == 'command.setjob' and boss end
    local JOBS = { police = { label = 'State Police', type = 'leo', defaultDuty = false, grades = { [0] = { name = 'Cadet', payment = 50 }, [4] = { name = 'Sergeant', payment = 110 }, [10] = { name = 'Chief', payment = 200, isboss = true } } }, tow = { label = 'Towing', grades = { ['0'] = { name = 'Driver', payment = 40 }, ['1'] = { name = 'Lead', payment = 60 } } } }
    local ppl = { [1] = { job = { name = 'police', label = 'State Police', onduty = true, payment = 110, grade = { name = 'Sergeant', level = 4 } }, jobs = { police = 4, tow = 1 }, gang = { name = 'none' }, charinfo = {} }, [2] = { job = { name = 'gone', label = 'Old Job', payment = 0, grade = { name = 'X', level = 3 } }, charinfo = { firstname = 'Mara', lastname = 'Quinn' }, gang = { name = 'ballas', label = 'Ballas', grade = { name = 'OG', level = 2 } } } }
    j.other = { qbx_core = { GetPlayer = function(_, i) return ppl[i] and { PlayerData = ppl[i] } end, GetJobs = function() return JOBS end } }
    j.load('server/job.lua')
    local function see(src, who) j.client = {} local r = j.exp.showJob(src, who) local m = j.client[1] local t = {} for _, l in ipairs(m and m[3].rows or {}) do t[#t + 1] = l.h or l.k .. '=' .. l.v .. (l.on and '*' or '') end return r, m and m[1], m and (m[3].title .. ';' .. table.concat(t, ';')) or '', m and m[3].description or '' end
    local r, ev, s1 = see(1)
    ok(r and ev == 'blaze_hud:job' and s1:find('^State Police;Rank=Sergeant;Duty=On duty;Pay=%$110;'), 'job: your own')
    ok(s1:find('Job name=police', 1, true) and s1:find('0=Cadet, $50;4=Sergeant, $110*;10=Chief, $200, boss', 1, true) and s1:find('/setjob 1 police 4', 1, true), 'job: the staff part, ranks in order')
    ok(s1:find('Also works at=Towing, Lead (tow 1)', 1, true) and not s1:find('Gang'), 'job: the second job, and no gang')
    boss = false local _, _, s2 = see(1) ok(not s2:find('staff') and not s2:find('setjob') and not s2:find('tow 1', 1, true) and s2:find('Pay='), 'job: players don\'t see the staff part')
    for _, w in ipairs({ '2', 'police', 'list' }) do local a, b, _, d = see(1, w) ok(a and b == 'blaze_hud:notify' and d:find('Only staff'), 'job: players can\'t look up ' .. w) end
    boss = true
    local _, _, s3 = see(1, '2') ok(s3:find('Player=Mara Quinn, ID 2', 1, true) and s3:find('Gang=Ballas, OG (ballas 2)', 1, true) and s3:find('not in the job list'), 'job: somebody else, with a job that is gone')
    local _, _, s4 = see(1, 'TOW') ok(s4:find('^Towing;') and s4:find('0=Driver, $40;1=Lead, $60', 1, true) and s4:find('/setjob ID tow 0', 1, true) and not s4:find('*', 1, true), 'job: a job by name, ranks written as text')
    local _, _, s5 = see(1, 'list') ok(s5 == 'All jobs;police=State Police;tow=Towing', 'job: the list')
    local _, b6, _, d6 = see(1, 'nope') ok(b6 == 'blaze_hud:notify' and d6:find('nope'), 'job: a wrong name') local _, _, _, d7 = see(1, 99) ok(d7:find('Nobody'), 'job: a wrong ID')
    ok(see(0) == false and see(5) == false and see('x') == false, 'job: the console, or somebody still loading, gets the old answer')
    j.client = {} jobcmd(1, { who = 'police' }) ok(j.client[1] and j.client[1][3].title == 'State Police', 'job: the command')
    ok(listopt.restricted == 'group.admin', 'joblist: only admins') j.client = {} listcmd(2, {}) ok(j.client[1][3].title == 'All jobs', 'joblist: all of them') j.client = {} listcmd(2, { job = 'tow' }) ok(j.client[1][3].title == 'Towing', 'joblist: one job')
    j.client = {} j.exp.showJob(2, 'list', true) ok(j.client[1][1] == 'blaze_hud:notify', 'job: another script can\'t skip the staff check by accident')
    j.res.qbx_core = nil ok(see(1) == false, 'job: no framework')
    j.res['qb-core'] = 'started' j.other['qb-core'] = { GetCoreObject = function() return { Functions = { GetPlayer = function(i) return ppl[i] and { PlayerData = ppl[i] } end }, Shared = { Jobs = JOBS } } end }
    local _, _, s8 = see(1) ok(s8 == s1, 'job: the same on QBCore')
end
-- ===================== other seatbelt and postal scripts =====================
do
    local belt = function() c.run(700) return screen.car.belt end
    local post = function() c.run(31500) return screen.place.postal end
    c.veh = 5 c.run(1000)
    state.seatbelt = nil ok(belt() == false, 'no seatbelt script: no warning')
    c.res['qb-smallresources'] = 'started' local q = { on = false, h = false } c.other['qb-smallresources'] = { HasSeatbeltOn = function() return q.on end, HasHarness = function() return q.h end }
    ok(belt() == true, 'qb-smallresources: off') q.on = true ok(belt() == false, 'qb-smallresources: on') q.on, q.h = false, true ok(belt() == false, 'qb-smallresources: harness') c.res['qb-smallresources'] = nil
    c.res.mst_seatbelt = 'started' c.other.mst_seatbelt = { HasSeatbelt = function() return q.on end } q.on = false ok(belt() == true, 'mst_seatbelt: off') q.on = true ok(belt() == false, 'mst_seatbelt: on') c.res.mst_seatbelt = nil
    state.seatbelt = false ok(belt() == true, 'state: off') state.seatbelt = true ok(belt() == false, 'state: on') state.seatbelt = false state.harness = true ok(belt() == false, 'state: harness') state.seatbelt, state.harness = nil, nil
    e.Config.seatbelt = { resource = 'my-belt', export = 'IsBeltOn' } c.res['my-belt'] = 'started' c.other['my-belt'] = { IsBeltOn = function() return q.on end } ok(belt() == false, 'your own: on') q.on = false ok(belt() == true, 'your own: off') e.Config.seatbelt = 'auto'
    e.TriggerEvent('seatbelt:client:ToggleSeatbelt') ok(belt() == false, 'event: on') e.TriggerEvent('seatbelt:client:ToggleSeatbelt') ok(belt() == true, 'event: off') e.TriggerEvent('seatbelt:client:ToggleSeatbelt', true) ok(belt() == false, 'event with the answer') c.veh = 0 c.run(700) c.veh = 5 ok(belt() == true, 'getting out takes it off')
    e.Config.seatbelt = function() return q.on end q.on = false ok(belt() == true, 'own code: belt off') q.on = true ok(belt() == false, 'own code: belt on') q.on = nil ok(belt() == false, 'own code: nobody knows')
    e.Config.fuel = function(v) return v == 5 and 33.4 end c.run(700) ok(screen.car.fuel == 33, 'own code: fuel') e.Config.fuel = 'auto'
    e.Config.postal = function() return { code = 12 } end ok(post() == '12', 'own code: postal') e.Config.postal = 'auto'
    local n, say = 0, e.print e.print = function(s) if s:find('mistake') then n = n + 1 end end e.Config.seatbelt = function() error('oops') end ok(belt() == false and n == 1, 'own code with a mistake: said once, HUD goes on') c.run(2000) ok(n == 1, 'still once') e.Config.fuel = function() error('x') end c.run(700) ok(screen.car.fuel == 40, 'fuel falls back') e.Config.fuel = 'auto' e.print = say
    e.Config.fuel = 'not-running' c.run(700) ok(screen.car.fuel == 40, 'a fuel script that is not running') e.Config.fuel = 'auto'
    e.Config.seatbelt = 'off' ok(belt() == false, 'seatbelt off: no warning') e.Config.seatbelt = 'auto' state.seatbelt = false

    local was = e.json.decode
    e.json.decode = function(s) if s == 'LIST' then return { { x = 900, y = 0, code = 'far' }, { x = '20', y = 5, code = 101 }, { y = 1 } } elseif s == 'BAD' then error('bad json') end return was(s) end
    c.res['jc-postal'] = nil ok(post() == '', 'no postal script: nothing')
    c.files = { ['some-postals'] = { named = 'p.json', ['p.json'] = '\239\187\191LIST' }, broken = { named = 'x.json', ['x.json'] = 'BAD' }, plain = { ['data/a.json'] = 'LIST' } }
    c.res.broken = 'started' ok(post() == '', 'a broken file: nothing, no error') c.res['some-postals'] = 'started' ok(post() == '101', 'any script with a postal_file, the closest one')
    c.res['some-postals'] = 'stopped' ok(post() == '', 'gone when it stops') c.res.plain = 'started' e.Config.postal = { resource = 'plain', file = 'data/a.json' } ok(post() == '101', 'your own file')
    c.res.fst, c.files.fst = 'started', { ['p.lua'] = 'return {\n [001] = vec2(900.5, 0.0),\n [007] = vec2(20.1, -5.0),\n}' } e.Config.postal = { resource = 'fst', file = 'p.lua' } ok(post() == '007', 'a Lua list, the zeros stay')
    c.res['some-postals'] = 'started' e.Config.postal = 'some-postals' ok(post() == '101', 'only the name of the script') e.Config.postal = 'auto' c.res['some-postals'] = nil
    local FST, set = 'fst_enhanced_minimap_v2', '-- pick one\n postalCodes = { enabled = true, dataset = \'%s\' },\n' c.res[FST] = 'started'
    c.files[FST] = { ['data/postals.lua'] = '[1000] = vec2(1.0, 1.0)', ['data/postals_ocrp.lua'] = '[10] = vec2(1.0, 1.0)', ['data/postals_oulsen.lua'] = '[001] = vec2(1.0, 1.0)' }
    for name, code in pairs({ ocrp = '10', oulsen = '001', fourdigits = '1000' }) do c.files[FST]['config.lua'] = set:format(name) e.TriggerEvent('onClientResourceStart', FST) ok(post() == code, 'FST: the list from its config, ' .. name) end
    c.files[FST]['config.lua'] = nil e.TriggerEvent('onClientResourceStart', FST) ok(post() == '10', 'FST: a config we cannot read')
    c.res[FST] = 'stopped' ok(post() == '', 'FST: gone when it stops') c.res[FST] = nil c.res['some-postals'] = 'started'
    state.postal = 'S1' ok(post() == 'S1', 'a script that sets the state') state.postal = nil
    c.res['some-postals'], c.res['jc-postal'] = nil, 'started' ok(post() == '382', 'jc-postal again') e.json.decode = was c.veh = 0
end

-- ===================== another minimap script =====================
for _, how in ipairs({ 'other', 'off', 'blaze' }) do
    local o, z = world()
    z.Config.minimap = how
    local calls, hidden, last = 0, false, nil
    z.LocalPlayer = { state = { isLoggedIn = true } }
    z.DisplayRadar = function(v) calls = calls + 1 hidden = not v end z.IsRadarHidden = function() return hidden end
    z.IsPauseMenuActive = function() return false end z.GetRenderingCam = function() return -1 end z.SetNuiFocus = function() end z.PlayerPedId = function() return 1 end z.IsPedInAnyVehicle = function() return false end
    z.SendNUIMessage = function(m) if m.action == 'show' and m.data.map ~= nil then last = m.data.map end end
    z.RegisterNUICallback = function(n, f) o.nui[n] = f end z.GetActiveScreenResolution = function() return 1920, 1080 end z.GetSafeZoneSize = function() return 1.0 end z.GetAspectRatio = function() return 16 / 9 end
    local touched = 0
    for _, n in ipairs({ 'CreateRuntimeTxd', 'CreateRuntimeTextureFromImage', 'AddReplaceTexture', 'SetMinimapClipType', 'SetMinimapComponentPosition', 'SetBigmapActive', 'RequestScaleformMovie', 'BeginScaleformMovieMethod', 'ScaleformMovieMethodAddParamInt', 'EndScaleformMovieMethod' }) do z[n] = function() touched = touched + 1 end end
    for _, f in ipairs({ 'state', 'map', 'menu' }) do o.load('client/' .. f .. '.lua') end
    local got o.nui.ready({}, function(d) got = d end) o.nui.map({ left = 0.016, bottom = 0.0575, wide = 0.139, high = 0.2 }, function() end)
    o.run(2000)
    if how == 'other' then
        ok(calls == 0 and touched == 0 and not hidden and last == false, 'other minimap: the map is never touched') ok(got.room == true and got.never[1] == 'map', 'other minimap: the spot stays free')
        z.H.toggle(false) o.run(500) z.H.toggle(true) o.run(500) for _, f in ipairs(o.events.onClientResourceStop) do f('blaze_hud') end ok(calls == 0, 'other minimap: also not when the HUD goes away or stops')
    elseif how == 'off' then ok(hidden and last == false and got.room == false, 'no minimap: it is hidden')
    else ok(calls == 1 and not hidden and touched > 0 and last == true and got.room == false and #got.never == 0, 'our own minimap: like before') end
end
-- ===================== Ryder's Map =====================
for _, how in ipairs({ 'there', 'later', 'old config', 'blaze' }) do
    local o, z = world()
    ok(z.Config.minimap == 'auto', 'auto is the default') if how == 'old config' then z.Config.minimap, z.Config.mapScripts = nil, nil elseif how == 'blaze' then z.Config.minimap = 'blaze' end
    local touched, hidden, last, room = 0, false, nil, nil
    z.LocalPlayer = { state = { isLoggedIn = true } }
    z.DisplayRadar = function(v) touched = touched + 1 hidden = not v end z.IsRadarHidden = function() return hidden end
    z.IsPauseMenuActive = function() return false end z.GetRenderingCam = function() return -1 end z.SetNuiFocus = function() end z.PlayerPedId = function() return 1 end z.IsPedInAnyVehicle = function() return false end
    z.SendNUIMessage = function(m) if m.action == 'show' and m.data.map ~= nil then last = m.data.map elseif m.action == 'room' and m.data.on ~= nil then room = m.data.on end end
    z.RegisterNUICallback = function(n, f) o.nui[n] = f end z.GetActiveScreenResolution = function() return 1920, 1080 end z.GetSafeZoneSize = function() return 1.0 end z.GetAspectRatio = function() return 16 / 9 end
    for _, n in ipairs({ 'CreateRuntimeTxd', 'CreateRuntimeTextureFromImage', 'AddReplaceTexture', 'SetMinimapClipType', 'SetMinimapComponentPosition', 'SetBigmapActive', 'RequestScaleformMovie', 'BeginScaleformMovieMethod', 'ScaleformMovieMethodAddParamInt', 'EndScaleformMovieMethod' }) do z[n] = function() touched = touched + 1 end end
    if how ~= 'later' then o.res.ryders_map = 'started' end
    for _, f in ipairs({ 'state', 'map', 'menu' }) do o.load('client/' .. f .. '.lua') end
    local got o.nui.ready({}, function(d) got = d end) o.nui.map({ left = 0.016, bottom = 0.0575, wide = 0.139, high = 0.2 }, function() end)
    o.run(2000)
    ok(got.space == 0, 'space for the map: auto') z.Config.mapSpace = 25 o.nui.ready({}, function(d) ok(d.space == 25, 'space for the map: 25') end)
    if how == 'blaze' then ok(last == true and touched > 0 and got.room == false, "'blaze' keeps our own map")
    elseif how ~= 'later' then ok(touched == 0 and last == false and got.room == true, "Ryder's Map has the map: " .. how)
    else
        ok(last == true and touched > 0 and got.room == false, 'our map while it is not there')
        o.res.ryders_map = 'started' z.TriggerEvent('onClientResourceStart', 'ryders_map') o.run(600) touched = 0 o.run(2000) ok(touched == 0 and last == false and room == true, 'it starts later: we let go')
        local b o.other = { ryders_map = { GetMinimapBounds = function() return b end } }
        local edge local was = z.SendNUIMessage z.SendNUIMessage = function(m) if m.action == 'room' and m.data.edge then edge = m.data.edge end was(m) end
        b = { x = 0.022, y = 0.77, width = 0.169, height = 0.175 } o.run(1100) ok(edge == 19.1, 'where that map ends') b.width = 0.1875 o.run(1100) ok(edge == 21, 'wider in a vehicle') b.x = 0.8 o.run(1100) ok(edge == 0, 'on the other side') b = { x = 0.02, y = 0.02, w = 0.17, h = 0.17 } o.run(1100) ok(edge == 0, 'at the top') b = 'what' o.run(1100) ok(edge == -1, 'no answer we know')
        o.res.ryders_map = 'stopped' z.TriggerEvent('onClientResourceStop', 'ryders_map') o.run(2000) ok(touched > 0 and last == true and room == false, 'it stops: our map is back')
    end
end
print(('%d passed, %d failed'):format(pass, fail))
