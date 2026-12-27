-- What is on screen, and the exports other scripts use to hide it.
H = { ownMap = true, on = GetResourceKvpString('off') ~= '1', cam = false, inv = false, menu = false, ui = false, prefs = {} }
local ME = GetCurrentResourceName()
local holds, keepMap, keepCar = {}, {}, {} -- which scripts want the HUD gone, or the map or speedometer kept
local last = {}

function H.send(action, data) SendNUIMessage({ action = action, data = data }) end

--- Asks a script from the config: set = 'name' or { resource, export }. nil when it has no answer.
local told = {} -- a mistake in someone's own function is said once, not every second
function H.ask(set, names, ...)
    if type(set) == 'function' then -- your own code, from the config
        local ok, v = pcall(set, ...)
        if ok then return v end
        if not told[set] then told[set] = true print(('^1[blaze_hud]^7 your own function in config.lua has a mistake: %s'):format(v)) end
        return nil
    end
    local res = type(set) == 'table' and set.resource or set
    if type(res) ~= 'string' or GetResourceState(res) ~= 'started' then return nil end
    if type(set) == 'table' and set.export then names = { set.export } end
    for _, name in ipairs(names) do
        local ok, v = pcall(function(...) return exports[res][name](nil, ...) end, ...)
        if ok and v ~= nil then return v end
    end
    return nil -- a real nil: tonumber() of nothing at all is an error
end

--- Only sends what changed
function H.push(action, data)
    local seen, out = last[action] or {}, nil
    last[action] = seen
    for k, v in pairs(data) do
        if seen[k] ~= v then seen[k] = v out = out or {} out[k] = v end
    end
    if out then H.send(action, out) end
end
function H.forget() last = {} end

-- Another HUD that is really running. Looks at the real list of resources, because this one also answers to 'element_hud'.
local names = {}
for _, n in ipairs(Config.otherHuds) do names[n] = true end
local function findOther()
    for i = 0, GetNumResources() - 1 do
        local n = GetResourceByFindIndex(i)
        if n and names[n] and GetResourceState(n) == 'started' then return n end
    end
end
H.other = findOther()

-- Another map script (Ryder's Map and others) gets the map: then we never touch it, and keep its spot free
local mapNames = {}
for _, n in ipairs(Config.mapScripts or { 'ryders_map' }) do mapNames[n] = true end
local function ourMap()
    if Config.minimap == 'other' then return false end
    if Config.minimap == 'blaze' or Config.minimap == 'off' then return true end
    for n in pairs(mapNames) do
        local s = GetResourceState(n)
        if s == 'started' or s == 'starting' then return false end
    end
    return true
end
H.ownMap = ourMap()
local function mapCheck()
    local own = ourMap()
    if own == H.ownMap then return end
    H.ownMap = own
    if own then H.mapAgain() end
    H.send('room', { on = not own })
    H.refresh()
end

local function allowed() return H.on and not H.other and not H.inv and LocalPlayer.state.isLoggedIn and not IsPauseMenuActive() end
--- Somebody hides it, or a camera has the screen
local function away() return next(holds) ~= nil or H.cam end
function H.visible() return allowed() and not away() and true or false end
function H.carVisible() return allowed() and (not away() or next(keepCar) ~= nil) and true or false end
function H.mapVisible()
    if not allowed() or not H.ownMap or H.never and H.never.map then return false end
    if away() and next(keepMap) == nil then return false end
    local mode = H.prefs.map or Config.start.map
    return mode == 'on' or mode == 'car' and IsPedInAnyVehicle(PlayerPedId(), false) or false
end

local radar, wasShown
function H.refresh()
    H.inv = LocalPlayer.state.invOpen and true or false
    H.cam = Config.hideInCameras and GetRenderingCam() ~= -1 or false
    local map, shown = H.mapVisible(), H.visible()
    if shown ~= wasShown then wasShown = shown TriggerEvent('blaze_hud:shown', shown) end
    if H.other or not H.ownMap then radar = nil else -- the other HUD may change the map, so start over when it's gone
        -- turned on only when that changes, so a script that hides the map for a moment (a camera) can
        if map ~= radar then radar = map DisplayRadar(map) elseif not map and not IsRadarHidden() then DisplayRadar(false) end
    end
    H.push('show', { hud = shown, car = H.carVisible(), map = map and not IsRadarHidden(), notes = not IsPauseMenuActive(), low = away() })
end

CreateThread(function() while true do H.refresh() Wait(150) end end)

-- Ryder's Map tells where it is on the screen (0.0 to 1.0), and gets wider in a vehicle: our pieces follow it.
-- edge = where that map ends, in percent of the screen width. 0 = it isn't in our corner, -1 = it doesn't say.
function H.mapEdge()
    for n in pairs(mapNames) do
        local b = H.ask(n, { 'GetMinimapBounds' })
        if type(b) == 'table' then
            local x, y, w, h = tonumber(b.x), tonumber(b.y), tonumber(b.width or b.w), tonumber(b.height or b.h)
            if x and y and w and h and w > 0 and w < 1 and x >= 0 and x < 1 then
                if x > 0.4 or y + h < 0.6 then return 0 end
                return math.floor((x + w) * 1000 + 0.5) / 10
            end
        end
    end
    return -1
end
CreateThread(function()
    while true do
        if H.ui and not H.ownMap then H.push('room', { edge = H.mapEdge() }) end
        Wait(500)
    end
end)

function H.toggle(on)
    if H.other then return end -- the other HUD may use the same command
    if on == nil then on = not H.on end
    H.on = on
    SetResourceKvp('off', on and '0' or '1')
    H.refresh()
end

-- ---------- exports ----------
-- Every script holds for itself: the HUD comes back when the last one lets go, or when that script stops.
local function hold(list) return function(on) list[GetInvokingResource() or ME] = on == true or nil H.refresh() end end
local hide = hold(holds)
local function setHudVisible(on)
    if type(on) ~= 'boolean' then return false end
    hide(not on)
    return true
end

local API = {
    setHudVisible = setHudVisible,
    toggleHud = function(on) if type(on) ~= 'boolean' then on = holds[GetInvokingResource() or ME] == true end setHudVisible(on) return H.visible() end,
    isHudVisible = H.visible,
    getHudState = function()
        return { isOpen = H.visible(), externallyHidden = next(holds) ~= nil, hudDisabled = not H.on, isInvOpen = H.inv, settingsOpen = H.menu, cinematicBarsActive = false }
    end,
    hudOn = function() setHudVisible(true) end,
    hudOff = function() setHudVisible(false) end,
    keepMinimap = hold(keepMap),
    keepVehicle = hold(keepCar),
}
for name, fn in pairs(API) do
    exports(name, fn)
    -- the same under element_hud's name, unless the real one is there to answer
    AddEventHandler(('__cfx_export_element_hud_%s'):format(name), function(setCB) if H.other ~= 'element_hud' then setCB(fn) end end)
end

AddEventHandler('onClientResourceStart', function(res)
    if names[res] then H.other = findOther() end
    if mapNames[res] then mapCheck() end
end)
AddEventHandler('onClientResourceStop', function(res)
    holds[res], keepMap[res], keepCar[res] = nil, nil, nil
    if res == ME then if not H.other and H.ownMap then DisplayRadar(true) end return end
    if names[res] then SetTimeout(500, function() H.other = findOther() if not H.other then H.mapAgain() end end) end
    if mapNames[res] then SetTimeout(500, mapCheck) end
end)
