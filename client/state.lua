-- What is on screen, and the exports other scripts use to hide it.
H = { on = GetResourceKvpString('off') ~= '1', hidden = false, inv = false, menu = false, ui = false, prefs = {} }
local ME = GetCurrentResourceName()
local keepMap, keepCar = {}, {}
local last = {}

function H.send(action, data) SendNUIMessage({ action = action, data = data }) end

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
local function findOther()
    local names = {}
    for _, n in ipairs(Config.otherHuds) do names[n] = true end
    for i = 0, GetNumResources() - 1 do
        local n = GetResourceByFindIndex(i)
        if n and names[n] and GetResourceState(n) == 'started' then return n end
    end
end
H.other = findOther()

local function allowed() return H.on and not H.other and not H.inv and LocalPlayer.state.isLoggedIn and not IsPauseMenuActive() end
function H.visible() return allowed() and not H.hidden and true or false end
function H.carVisible() return allowed() and (not H.hidden or next(keepCar) ~= nil) and true or false end
function H.mapVisible()
    if not allowed() then return false end
    if H.hidden then return next(keepMap) ~= nil end
    local mode = H.prefs.map or Config.start.map
    return mode == 'on' or mode == 'car' and IsPedInAnyVehicle(PlayerPedId(), false) or false
end

local radar
function H.refresh()
    H.inv = LocalPlayer.state.invOpen and true or false
    local map = H.mapVisible()
    if not H.other then
        -- turned on only when that changes, so a script that hides the map for a moment (a camera) can
        if map ~= radar then radar = map DisplayRadar(map) elseif not map and not IsRadarHidden() then DisplayRadar(false) end
    end
    H.push('show', { hud = H.visible(), car = H.carVisible(), map = map and not IsRadarHidden(), notes = not IsPauseMenuActive(), low = H.hidden })
end

CreateThread(function() while true do H.refresh() Wait(150) end end)

function H.toggle(on)
    if H.other then return end -- the other HUD may use the same command
    if on == nil then on = not H.on end
    H.on = on
    SetResourceKvp('off', on and '0' or '1')
    H.refresh()
end

-- ---------- exports ----------
local function setHudVisible(on)
    if type(on) ~= 'boolean' then return false end
    H.hidden = not on
    H.refresh()
    return true
end
local function hold(list) return function(on) list[GetInvokingResource() or ME] = on == true or nil H.refresh() end end

local API = {
    setHudVisible = setHudVisible,
    toggleHud = function(on) if type(on) ~= 'boolean' then on = H.hidden end setHudVisible(on) return H.visible() end,
    isHudVisible = H.visible,
    getHudState = function()
        return { isOpen = H.visible(), externallyHidden = H.hidden, hudDisabled = not H.on, isInvOpen = H.inv, settingsOpen = H.menu, cinematicBarsActive = false }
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

AddEventHandler('onClientResourceStart', function() H.other = findOther() end)
AddEventHandler('onClientResourceStop', function(res)
    keepMap[res], keepCar[res] = nil, nil
    if res == ME then if not H.other then DisplayRadar(true) end return end
    SetTimeout(500, function() H.other = findOther() end)
end)
