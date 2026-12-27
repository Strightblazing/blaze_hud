-- Our own notifications, and taking over the ones from ox_lib when the switch says so.
local KIND = { inform = 'info', info = 'info', primary = 'info', success = 'success', warning = 'warning', warn = 'warning', error = 'error' }

local function text(v)
    if type(v) == 'string' then return v ~= '' and v or nil end
    if type(v) == 'number' then return tostring(v) end
end

-- { bank, set, name }, the way ox_lib and Lation write it
local function sound(s)
    if type(s) == 'table' and text(s.set) and text(s.name) then return { bank = text(s.bank), set = s.set, name = s.name } end
end

--- { title, description, type = 'info' | 'success' | 'warning' | 'error', duration = ms, id }
local function show(d)
    if type(d) == 'string' then d = { description = d } end
    if type(d) ~= 'table' or not H.ui then return false end
    local title, body = text(d.title), text(d.description) or text(d.message)
    if not title and not body then return false end
    H.send('notify', { id = text(d.id), title = title, text = body, type = KIND[d.type or d.status] or 'info', time = math.max(1000, tonumber(d.duration) or Config.notify.time), sound = sound(d.sound) })
    return true
end

exports('notify', show)
RegisterNetEvent('blaze_hud:notify', show)

-- /job: one big notification with rows. It shows even for players who turned notifications off, because they asked for it.
RegisterNetEvent('blaze_hud:job', function(d)
    if type(d) ~= 'table' or not H.ui then return end
    H.send('notify', { id = 'job', title = text(d.title) or 'Job', rows = d.rows, type = 'info', time = Config.job.time, force = true })
end)

-- The screen asks for the sound, because it knows if the player wants to see and hear this one
RegisterNUICallback('sound', function(d, cb)
    cb({})
    local s = sound(d.sound) or sound((Config.notify.types[d.type] or {}).sound)
    if not s then return end
    if s.bank then lib.requestAudioBank(s.bank) end
    local id = GetSoundId()
    PlaySoundFrontend(id, s.name, s.set, true)
    ReleaseSoundId(id)
    if s.bank then ReleaseNamedScriptAudioBank(s.bank) end
end)

RegisterCommand(Config.notify.test, function() H.send('samples', {}) end, false)

-- ox_lib asks this first. true = we showed it, so ox_lib does nothing. false = ox_lib goes on like before.
exports('takeNotify', function(d)
    if (GlobalState.blazeNotifies or Config.notifies) ~= 'blaze' then return false end
    return show(d)
end)
