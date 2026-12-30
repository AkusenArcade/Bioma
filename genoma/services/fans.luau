--!strict
-- How hard the machine's fans blow: what the cilia organism's wind is made of
-- (ORGANISMS.md §18; Akusen, 2026-12-26).
--
-- Two places tell a fan's speed. The kernel's sensors (hwmon): the mainboard's
-- headers, an AMD card, most laptops. And Lian Li's daemon (lian-li-linux),
-- whose hubs the kernel does not see: a line of JSON over its own socket,
-- asked for its telemetry and nothing else, its curves left alone.
--
-- A fan is measured against itself, not against a figure: its own idle speed,
-- which is still air, and the fastest it has been seen. So a pump, which
-- hardly changes, never blows, and a header with nothing on it, always at
-- zero, is not there. The idle speed is the lowest held for some seconds in
-- the last week, kept in the state directory: a shell started while the
-- machine works does not take that for rest.
--
-- Read only while something holds it.
local g = require("@genoma")
local performance = require("core/performance")

local M = {}

local EVERY = 2 -- seconds, as the vitals
-- Samples a speed is held for before it counts as the lowest: a fan starting,
-- or a daemon restarting, says zero for a moment.
local HELD = 5
local DAYS = 7
-- A fan's speed trembles by a few parts in a hundred: this much over its idle
-- is still idle.
local DEAD = 1.08
-- How fast it is taken to go until it has been seen faster: so many times its
-- idle, or, one that stops at rest, this speed.
local RANGE = 2.4
local FROM_REST = 2500

type Fan = { samples: { number }, rpm: number, high: number, days: { [string]: number }, order: number, at: number }
local fans: { [string]: Fan } = {}

local home = g.env("XDG_STATE_HOME") or ((g.env("HOME") or "") .. "/.local/state")
local state_file = g.file { path = home .. "/bioma/fans.json", watch = false }
do
    local ok, saved = pcall(g.json.decode, state_file.text or "")
    if ok and type(saved) == "table" then
        for key, f in saved do
            if type(f) == "table" and type(f.high) == "number" and type(f.days) == "table" then
                fans[key] = { samples = {}, rpm = 0, high = f.high, days = f.days, order = 1000, at = 0 }
            end
        end
    end
end

local holders = g.signal(0)
function M.hold(on: boolean)
    holders.value = math.max(0, g.untracked(function() return holders.value end) + (if on then 1 else -1))
end

local wind = g.signal(0)
local rpm = g.signal(0)
local known = g.signal(false)
-- Whether any fan is turning, or has been seen to.
function M.known(): boolean return known.value end
-- 0 still air, 1 the fans at their most.
function M.wind(): number return wind.value end
-- The speed of the fan that blows hardest; at rest, of the one that changes
-- the most.
function M.rpm(): number return rpm.value end

local function low_of(f: Fan): number?
    local low = nil
    for _, v in f.days do if not low or v < low then low = v end end
    return low
end

local dirty = false
-- A fan not told of for this long, in seconds and at the least, is not there
-- any more (a daemon stopped), rather than blowing for ever at its last speed.
local GONE = 8
local order = 0
local function heard(key: string, speed: number)
    local f = fans[key]
    if not f then
        f = { samples = {}, rpm = 0, high = 0, days = {}, order = 1000, at = 0 }
        fans[key] = f
    end
    if f.order == 1000 then
        order += 1
        f.order = order
    end
    f.rpm = speed
    f.at = g.now()
    -- One sample alone can be wrong: twice as fast, it is not believed.
    local last = f.samples[#f.samples]
    if last and math.min(last, speed) > f.high then
        f.high = math.min(last, speed)
        dirty = true
    end
    table.insert(f.samples, speed)
    if #f.samples > HELD then table.remove(f.samples, 1) end
    if #f.samples < HELD then return end
    local held = 0
    for _, v in f.samples do held = math.max(held, v) end
    local today = os.date("%Y-%m-%d") :: string
    if f.days[today] == nil or held < f.days[today] then
        f.days[today] = held
        dirty = true
        local dates = {}
        for d in f.days do table.insert(dates, d) end
        table.sort(dates)
        while #dates > DAYS do f.days[table.remove(dates, 1) :: string] = nil end
    end
end

local every = EVERY
local function weigh()
    local since = g.now() - GONE - 2 * every
    local most, speed, any = 0, 0, false
    local reach = -1
    local first = math.huge
    for _, f in fans do
        -- Never seen turning, or not told of.
        if f.high > 0 and #f.samples > 0 and f.at > since then
            any = true
            local low = low_of(f) or f.rpm
            local high = math.max(f.high, if low > 0 then low * RANGE else FROM_REST)
            local still = low * DEAD
            local blows = math.clamp((f.rpm - still) / math.max(1, high - still), 0, 1)
            local range = (f.high - low) / f.high
            if range < 0.1 then range = 0 end
            if blows > most or (most == 0 and blows == 0 and (range > reach or (range == reach and f.order < first))) then
                speed, reach, first = f.rpm, range, f.order
            end
            most = math.max(most, blows)
        end
    end
    g.batch(function()
        wind.value = most
        rpm.value = speed
        known.value = any
    end)
end

local function keep()
    if not dirty then return end
    dirty = false
    local out = {}
    for key, f in fans do
        if f.high > 0 then out[key] = { high = f.high, days = f.days } end
    end
    state_file:write(g.json.encode(out))
end

-- ---- The kernel's -------------------------------------------------------------------
--
-- Never read here: a mainboard's chip answers after 80 ms (nct6799,
-- 2026-12-26), and the shell would stand still as long at every sample. A
-- helper of a few lines reads them all each time it is sent one, and less
-- often than the vitals are, for what it costs the machine.

local READ = 6 -- seconds
local sensors: { string } = {}
local helper: any = nil
-- 0 not looked for yet, 1 looking, 2 found or not there.
local looked = 0
local function start_helper(paths: { string })
    local command = { "sh", "-c", "while read -r _; do n=0; for i do n=$((n+1)); v=0; "
        .. "read -r v 2>/dev/null <\"$i\"; echo \"$n ${v:-0}\"; done; echo .; done", "fans" }
    for _, path in paths do table.insert(command, path) end
    g.lasting(function()
        local mine: any
        mine = g.process {
            command = command,
            on_line = function(line: string)
                -- A card asleep refuses to say, and is zero: it is not blowing.
                local n, v = string.match(line, "^(%d+) (%d+)")
                if n then
                    heard(sensors[tonumber(n) :: number], tonumber(v) :: number)
                else
                    weigh()
                end
            end,
            on_exit = function() if helper == mine then helper = nil end end,
        }
        helper = mine
    end)
end
local paths: { string } = {}
local asked = -math.huge
local function ask_sensors(now: number)
    if looked == 0 then
        looked = 1
        g.lasting(function()
            g.process {
                command = { "sh", "-c", "for i in /sys/class/hwmon/hwmon*/fan*_input; do [ -e \"$i\" ] || continue; "
                    .. "printf '%s\\t%s\\t%s\\n' \"$(cat \"${i%/*}/name\" 2>/dev/null)\" \"$(cat \"${i%_input}_label\" 2>/dev/null)\" \"$i\"; done" },
                on_line = function(line: string)
                    local name, label, path = string.match(line, "^([^\t]*)\t([^\t]*)\t(.*)$")
                    -- Which hwmon is which changes between boots: the name
                    -- and the fan's own number are what stays.
                    if path and not string.find(string.lower(label :: string), "pump", 1, true) then
                        table.insert(sensors, name .. " " .. (string.match(path, "(fan%d+)_input$") or ""))
                        table.insert(paths, path)
                    end
                end,
                on_exit = function() looked = 2 end,
            }
        end)
    end
    if looked < 2 or #paths == 0 or now - asked < READ - 0.5 then return end
    asked = now
    if not helper then start_helper(paths) end
    if helper then pcall(function() helper:write("\n") end) end
end

-- ---- Lian Li's ------------------------------------------------------------------------

local daemon: any = nil
local wait = 0
local function read_daemon(line: string)
    local ok, answer = pcall(g.json.decode, line)
    local data = if ok and type(answer) == "table" then answer.data else nil
    if type(data) ~= "table" or type(data.fan_rpms) ~= "table" then return end
    local pumps = if type(data.pump_rpms) == "table" then data.pump_rpms else {}
    for device, speeds in data.fan_rpms do
        if type(speeds) == "table" and pumps[device] == nil then
            for i, speed in speeds do
                if type(speed) == "number" then heard("lianli " .. device .. " " .. i, speed) end
            end
        end
    end
end
local function ask_daemon()
    if not daemon then
        -- Not there, or gone: looked for again now and then.
        wait -= 1
        if wait > 0 then return end
        wait = 15
        g.lasting(function()
            for _, path in { (g.env("XDG_RUNTIME_DIR") or "/tmp") .. "/lianli-daemon.sock", "/run/lianli/lianli-daemon.sock" } do
                if daemon then break end
                local mine: any
                local ok, socket = pcall(g.socket, {
                    path = path,
                    on_line = read_daemon,
                    on_close = function() if daemon == mine then daemon = nil end end,
                })
                if ok then mine = socket end
                if ok then daemon = socket end
            end
        end)
    end
    if daemon and not pcall(function() daemon:send('{"method":"GetTelemetry"}\n') end) then daemon = nil end
end

-- ---- Sampling ---------------------------------------------------------------------------

local function sample()
    ask_daemon()
    ask_sensors(g.now())
    weigh()
    keep()
end

g.effect(function()
    if holders.value == 0 then
        if daemon then
            daemon:close()
            daemon = nil
        end
        if helper then
            helper:kill()
            helper = nil
        end
        wait = 0
        asked = -math.huge
        return
    end
    every = if performance.sparse() then math.max(EVERY, performance.vitals_interval() / 1000) else EVERY
    g.timer { every = every, on_tick = sample }
    g.untracked(sample)
end)

return M
