-- Our own notifications, and taking over the ones from ox_lib when the switch says so.
local KIND = { inform = 'info', info = 'info', primary = 'info', success = 'success', warning = 'warning', warn = 'warning', error = 'error' }

local function text(v)
    if type(v) == 'string' then return v ~= '' and v or nil end
    if type(v) == 'number' then return tostring(v) end
end

--- { title, description, type = 'info' | 'success' | 'warning' | 'error', duration = ms, id }
local function show(d)
    if type(d) == 'string' then d = { description = d } end
    if type(d) ~= 'table' or not H.ui then return false end
    local title, body = text(d.title), text(d.description) or text(d.message)
    if not title and not body then return false end
    H.send('notify', { id = text(d.id), title = title, text = body, type = KIND[d.type or d.status] or 'info', time = math.max(1000, tonumber(d.duration) or Config.notify.time) })
    return true
end

exports('notify', show)
RegisterNetEvent('blaze_hud:notify', show)

-- ox_lib asks this first. true = we showed it, so ox_lib does nothing. false = ox_lib goes on like before.
exports('takeNotify', function(d)
    if (GlobalState.blazeNotifies or Config.notifies) ~= 'blaze' then return false end
    return show(d)
end)
