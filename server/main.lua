-- ---------- the notification switch ----------
local function current() return GlobalState.blazeNotifies end
local function set(to) GlobalState.blazeNotifies = to SetResourceKvp('notifies', to) end
do
    local was = GetResourceKvpString('notifies')
    GlobalState.blazeNotifies = (was == 'blaze' or was == 'old') and was or Config.notifies == 'old' and 'old' or 'blaze'
end

lib.addCommand(Config.notify.command, {
    help = 'Switch all notifications: blaze or old',
    params = { { name = 'to', type = 'string', help = 'blaze or old (leave empty to flip it)', optional = true } },
    restricted = Config.notify.group,
}, function(src, args)
    local to = args.to and args.to:lower() or (current() == 'blaze' and 'old' or 'blaze')
    if to ~= 'blaze' and to ~= 'old' then to = nil end
    if to then set(to) end
    local say = to == 'blaze' and 'Everybody now gets the Blaze notifications.' or to == 'old' and 'Everybody now gets the notifications from before.' or 'Use: blaze or old'
    if src == 0 then return print('[blaze_hud] ' .. say) end
    SetTimeout(300, function() TriggerClientEvent('ox_lib:notify', src, { title = 'Notifications', description = say, type = to and 'success' or 'error' }) end)
end)
exports('getNotifies', current)
exports('notify', function(src, d) TriggerClientEvent('blaze_hud:notify', src, d) end)

-- ---------- mileage ----------
if Config.mileage then
    local owned, last = {}, {}
    local function plateOf(veh) return (GetVehicleNumberPlateText(veh) or ''):gsub('^%s+', ''):gsub('%s+$', '') end

    -- only cars somebody owns are saved, so street cars don't fill the storage
    local function isOwned(plate)
        if owned[plate] == nil or owned[plate] == false and math.random() < 0.1 then
            if GetResourceState('oxmysql') ~= 'started' then return false end
            local ok, row = pcall(function() return exports.oxmysql:scalar_async('SELECT 1 FROM player_vehicles WHERE plate = ? LIMIT 1', { plate }) end)
            owned[plate] = ok and row ~= nil
        end
        return owned[plate]
    end

    -- the vehicle this player really sits in, or nothing
    local function mine(src, net, driving)
        if type(net) ~= 'number' then return end
        local veh = NetworkGetEntityFromNetworkId(net)
        if not veh or veh == 0 or not DoesEntityExist(veh) then return end
        local ped = GetPlayerPed(src)
        if GetVehiclePedIsIn(ped, false) ~= veh and GetVehiclePedIsIn(ped, true) ~= veh then return end
        if driving and GetLastPedInVehicleSeat(veh, -1) ~= ped then return end
        return veh
    end

    local function load(veh)
        local st = Entity(veh).state
        if st.blazeMeters == nil then st:set('blazeMeters', GetResourceKvpFloat('m:' .. plateOf(veh)) or 0.0, true) end
        return st
    end

    RegisterNetEvent('blaze_hud:miles', function(net)
        local veh = mine(source, net)
        if veh then load(veh) end
    end)

    RegisterNetEvent('blaze_hud:drove', function(net, meters)
        local src = source
        local now = GetGameTimer()
        local gone = math.min(60, (now - (last[src] or now - 35000)) / 1000)
        if type(meters) ~= 'number' or meters ~= meters or meters <= 0 or meters > gone * 150 + 200 then return end -- faster than any car
        local veh = mine(src, net, true)
        if not veh then return end
        last[src] = now
        local st, plate = load(veh), plateOf(veh)
        local total = (st.blazeMeters or 0.0) + meters
        st:set('blazeMeters', total, true)
        if isOwned(plate) then SetResourceKvpFloat('m:' .. plate, total + 0.0) end
    end)
    AddEventHandler('playerDropped', function() last[source] = nil end)
end

-- ---------- a hint at the start ----------
CreateThread(function()
    Wait(5000)
    local names = {}
    for _, n in ipairs(Config.otherHuds) do names[n] = true end
    for i = 0, GetNumResources() - 1 do
        local n = GetResourceByFindIndex(i)
        if n and names[n] and GetResourceState(n) == 'started' then
            print(('^3[blaze_hud] %s is running too, so Blaze HUD stays off. Take %s out to use Blaze HUD. Notifications work either way.^7'):format(n, n))
        end
    end
    local hook = LoadResourceFile('ox_lib', 'resource/interface/client/notify.lua')
    if hook and not hook:find('blaze_hud', 1, true) then
        print('^3[blaze_hud] ox_lib doesn\'t have the Blaze HUD lines yet, so the notification switch does nothing. See README.md.^7')
    end
end)
