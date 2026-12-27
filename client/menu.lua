-- The settings menu, and remembering what each player picked.
local function saved()
    local raw = GetResourceKvpString('prefs')
    local ok, p = pcall(json.decode, raw or '{}')
    return ok and type(p) == 'table' and p or {}
end
H.prefs = saved()

local function open(on)
    H.menu = on
    SetNuiFocus(on, on)
    H.send('menu', { on = on })
end

RegisterNUICallback('ready', function(_, cb)
    H.forget()
    H.ui = true
    local colors = {}
    for name, t in pairs(Config.notify.types) do colors[name] = t.color end
    local never = { table.unpack(Config.never) }
    if Config.voice == 'off' then never[#never + 1] = 'voice' end
    if Config.postal == 'off' then never[#never + 1] = 'postal' end
    if Config.seatbelt == 'off' then never[#never + 1] = 'belt' end
    if Config.fuel == 'off' then never[#never + 1] = 'fuel' end
    if Config.minimap == 'other' or Config.minimap == 'off' then never[#never + 1] = 'map' end
    H.never = {}
    for _, k in ipairs(never) do H.never[k] = true end
    cb({ never = never, room = not H.ownMap, space = tonumber(Config.mapSpace) or 0, currency = Config.currency, prefs = H.prefs, start = Config.start, most = Config.notify.most, colors = colors })
    H.refresh()
end)
RegisterNUICallback('save', function(p, cb)
    if type(p) == 'table' then H.prefs = p SetResourceKvp('prefs', json.encode(p)) H.refresh() end
    cb({})
end)
RegisterNUICallback('map', function(r, cb) cb({}) H.placeMap(r) end)
RegisterNUICallback('close', function(_, cb) open(false) cb({}) end)

local function settings()
    if H.menu then return open(false) end
    if H.other then return H.send('notify', { title = 'Blaze HUD is off', text = ('%s is still running, so Blaze HUD stays off.'):format(H.other), type = 'warning', time = 7000 }) end
    if not H.on then H.toggle(true) end
    open(true)
end
RegisterCommand(Config.commands.settings, settings, false)
RegisterCommand(Config.commands.toggle, function() H.toggle() end, false)
RegisterKeyMapping(Config.commands.settings, 'Open the HUD settings', 'keyboard', Config.key or '')
CreateThread(function()
    TriggerEvent('chat:addSuggestion', '/' .. Config.commands.settings, 'Open the HUD settings')
    TriggerEvent('chat:addSuggestion', '/' .. Config.commands.toggle, 'Hide or show your HUD')
    TriggerEvent('chat:addSuggestion', '/' .. Config.notify.test, 'See and hear every kind of notification')
end)
