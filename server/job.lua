-- /job: what your job is. Staff also see the names and numbers they need for /setjob.
local C = Config.job

local function framework()
    if Config.framework ~= 'qb-core' and GetResourceState('qbx_core') == 'started' then return 'qbx' end
    if Config.framework ~= 'qbx_core' and GetResourceState('qb-core') == 'started' then return 'qb' end
end
local function ask(fn) local ok, v = pcall(fn) if ok then return v end end
local function playerData(src)
    local p = ask(function()
        if framework() == 'qbx' then return exports.qbx_core:GetPlayer(src) end
        return exports['qb-core']:GetCoreObject().Functions.GetPlayer(src)
    end)
    return p and p.PlayerData
end
local function allJobs()
    return ask(function()
        if framework() == 'qbx' then return exports.qbx_core:GetJobs() end
        return exports['qb-core']:GetCoreObject().Shared.Jobs
    end) or {}
end

local function money(n) return Config.currency .. tostring(math.floor(tonumber(n) or 0)) end
local function yes(v) return v and 'Yes' or 'No' end

--- The ranks in order: { n, name, pay, boss }. Their numbers can be written as 0 or '0'.
local function ranks(job)
    local out = {}
    for k, g in pairs(job.grades or {}) do
        if tonumber(k) then out[#out + 1] = { n = math.floor(tonumber(k)), name = g.name or '?', pay = g.payment, boss = g.isboss } end
    end
    table.sort(out, function(a, b) return a.n < b.n end)
    return out
end

--- The part for staff. rank = the number this player has, id = who to put behind /setjob
local function setup(rows, name, job, rank, id)
    local function add(k, v) rows[#rows + 1] = { k = k, v = v } end
    rows[#rows + 1] = { h = 'For staff' }
    add('Job name', name)
    if not job then return add('Careful', 'This job is not in the job list') end
    add('Job type', job.type or 'none')
    add('Starts on duty', yes(job.defaultDuty))
    add('Paid off duty', yes(job.offDutyPay))
    local list, known = ranks(job), false
    add('To set it', ('/setjob %s %s %s'):format(id or 'ID', name, rank or list[1] and list[1].n or 0))
    rows[#rows + 1] = { h = 'Ranks' }
    for _, g in ipairs(list) do
        if g.n == rank then known = true end
        rows[#rows + 1] = { k = tostring(g.n), v = ('%s, %s%s'):format(g.name, money(g.pay), g.boss and ', boss' or ''), on = g.n == rank }
    end
    if rank and not known then add('Careful', ('Rank %d is not in this job'):format(rank)) end
end

local function person(src, of, staff)
    local d = playerData(of)
    if not d or not d.job then return end
    local job, rows = d.job, {}
    local function add(k, v) rows[#rows + 1] = { k = k, v = v } end
    local grade = type(job.grade) == 'table' and job.grade or {}
    local rank = tonumber(grade.level)
    if of ~= src then
        local c = d.charinfo or {}
        add('Player', ('%s %s, ID %d'):format(c.firstname or '?', c.lastname or '', of))
    end
    add('Rank', (grade.name or '?') .. (job.isboss and ', boss' or ''))
    add('Duty', job.onduty and 'On duty' or 'Off duty')
    add('Pay', money(job.payment))
    local jobs, more = nil, {}
    for name, n in pairs(type(d.jobs) == 'table' and d.jobs or {}) do -- Qbox: somebody can have more than one
        if name ~= job.name then
            jobs = jobs or allJobs()
            local j = jobs[name] or {}
            local g = j.grades and (j.grades[n] or j.grades[tostring(n)]) or {}
            more[#more + 1] = ('%s, %s'):format(j.label or name, g.name or n) .. (staff and (' (%s %s)'):format(name, n) or '')
        end
    end
    table.sort(more)
    for i, v in ipairs(more) do add(i == 1 and 'Also works at' or '', v) end
    local gang = d.gang
    if gang and gang.name and gang.name ~= 'none' then
        local g = type(gang.grade) == 'table' and gang.grade or {}
        add('Gang', ('%s, %s'):format(gang.label or gang.name, g.name or '?') .. (staff and (' (%s %s)'):format(gang.name, g.level or 0) or ''))
    end
    if staff then setup(rows, job.name, (jobs or allJobs())[job.name], rank, of) end
    return job.label or job.name, rows
end

local function everything()
    local rows, names, jobs = {}, {}, allJobs()
    for name in pairs(jobs) do names[#names + 1] = name end
    table.sort(names)
    for _, name in ipairs(names) do rows[#rows + 1] = { k = name, v = jobs[name].label or '' } end
    return 'All jobs', rows
end

--- who: nothing = you. Staff can also give a player ID, a job name, or 'list'. true = it's on the screen (or they were told why not).
local function showJob(src, who, admin)
    src = tonumber(src)
    if not src or src <= 0 or not framework() then return false end
    who = who ~= nil and tostring(who):lower() or ''
    local function no(text) TriggerClientEvent('blaze_hud:notify', src, { title = 'Job', description = text, type = 'error' }) return true end
    local staff = admin or IsPlayerAceAllowed(src, C.staff)
    if who == '' and not playerData(src) then return false end
    if who ~= '' and not staff then return no('Only staff can look up other jobs.') end
    local title, rows
    if who == 'list' then title, rows = everything()
    elseif who == '' or tonumber(who) then
        title, rows = person(src, who == '' and src or math.floor(tonumber(who)), staff)
        if not title then return no('Nobody with that ID is here.') end
    else
        local job = allJobs()[who]
        if not job then return no(('There is no job called %s. Type /%s to see them all.'):format(who, C.list or 'joblist')) end
        title, rows = job.label or who, {}
        setup(rows, who, job)
    end
    TriggerClientEvent('blaze_hud:job', src, { title = title, rows = rows })
    return true
end
exports('showJob', function(src, who) return showJob(src, who) end)

if C.command and C.command ~= '' then
    lib.addCommand(C.command, {
        help = 'Your job, rank and pay',
        params = { { name = 'who', help = 'Staff: a player ID or a job name', optional = true } },
    }, function(src, args) showJob(src, args.who) end)
end

-- Its own command for admins, so players never see it while typing
if C.list and C.list ~= '' then
    lib.addCommand(C.list, {
        help = 'Every job name on the server, or one job with its ranks',
        params = { { name = 'job', help = 'A job name (leave empty for all)', optional = true } },
        restricted = C.listGroup or 'group.admin',
    }, function(src, args) showJob(src, args.job or 'list', true) end)
end
