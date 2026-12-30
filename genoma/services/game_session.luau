--!strict
-- A game while it runs, and the report when it ends (docs/design/CELLS.md
-- §24, Akusen's 2026-12-21). One service for every cell that shows it.
--
-- A game is what services/workload.luau calls one; the session lasts from
-- its first window to its last, and a few seconds more, so a launcher
-- making way for its game is one session. Frames and input to screen are
-- Stroma's: the window followed (the focused game's) is told once a second
-- (`compositor.frames`, services/compositor.luau). The frame rate is the
-- pictures the game makes, as MangoHud counts them (`made`); with no vsync
-- it makes more than the monitor shows, and those shown are told apart
-- (`M.shown`, Akusen 2026-12-21: 132 made, 99 shown). Heat and load are
-- system_monitor's. Nothing here polls: the second is Stroma's beat.
--
-- When the session ends after a minute or more of play, its report is
-- kept (`M.report`) until the cell that shows it is closed, and the
-- session is written to the game's history, $XDG_STATE_HOME/bioma/
-- games.json, the last 50 for each game.
local g = require("@genoma")
local apps = require("core/apps")
local compositor = require("services/compositor")
local system = require("services/system_monitor")
local workload = require("services/workload")

local M = {}

local GRACE = 3 -- s with no game window before the session ends
local SHORTEST = 60 -- s of play for a report and a record
local KEPT = 50 -- sessions kept for each game
local RECENT = 10 -- s of frames the pacing is judged on
local TRACE = 60 -- s the trace shows
-- The frame-time histogram the 1% low is read from: 0.1 ms bins to 100 ms;
-- longer frames are kept as they are (they are few).
local BIN = 100 -- µs
local BINS = 1000

local state_home = g.env("XDG_STATE_HOME") or ((g.env("HOME") or "") .. "/.local/state")
local HISTORY_DIR = state_home .. "/bioma"
local HISTORY = HISTORY_DIR .. "/games.json"

-- ---- The game -------------------------------------------------------------------

-- The game's windows now, the focused one first.
local game_windows = g.computed(function(): { any }
    local list = {}
    for _, w in compositor.windows() do
        if workload.is_game(w.app_id) then table.insert(list, w) end
    end
    table.sort(list, function(a: any, b: any)
        if a.is_focused ~= b.is_focused then return a.is_focused end
        return a.id < b.id
    end)
    return list
end)

local running = g.signal(false)
local app_id = g.signal("")
local title = g.signal("")
local steam_name = g.signal("")
local output = g.signal("")
local started = g.signal(0)
local minutes = g.signal(0)

-- ---- What a session gathers ------------------------------------------------------

local function fresh(): { [string]: any }
    return {
        frames = 0, frame_time = 0, -- count and µs, for the average
        shown = 0, shown_time = 0, -- the same of those on screen
        bins = table.create(BINS, 0), long = {} :: { number },
        inputs = 0, input_time = 0,
        cpu = 0, gpu = 0, -- the hottest, °C
        measured = false,
    }
end
local gathered = fresh()

local fps = g.signal(0)
local shown = g.signal(0) -- on screen a second
local refresh = g.signal(0) -- µs
local low = g.signal(0)
local input_ms = g.signal(0) -- 0: none heard lately
local pacing = g.signal(0) -- 0…1: 1% frame time against the median
local jolts = g.signal(0)
local trace = g.signal({} :: { number }) -- the worst frame of each second, ms
local recent: { { number } } = {}
local recent_inputs: { { number } } = {}

-- The 1% low as frames a second: the slowest 1% of the frames, averaged.
local function one_percent_low(): number
    local total = gathered.frames
    if total < 100 then return 0 end
    local want = math.max(1, math.floor(total / 100))
    local count, sum = 0, 0
    table.sort(gathered.long, function(a, b) return a > b end)
    for _, v in gathered.long do
        if count >= want then break end
        count += 1
        sum += v
    end
    local i = BINS
    while count < want and i >= 1 do
        local n = math.min(gathered.bins[i], want - count)
        count += n
        sum += n * ((i - 0.5) * BIN)
        i -= 1
    end
    return if sum > 0 then 1e6 * count / sum else 0
end

-- The same of a list of frame times (µs), as frames a second.
local function slowest_percent(list: { number }): number
    if #list < 100 then return 0 end
    local copy = table.clone(list)
    table.sort(copy, function(a, b) return a > b end)
    local want = math.max(1, math.floor(#copy / 100))
    local sum = 0
    for i = 1, want do sum += copy[i] end
    return if sum > 0 then 1e6 * want / sum else 0
end

local function median(list: { number }): number
    if #list == 0 then return 0 end
    local copy = table.clone(list)
    table.sort(copy)
    return copy[math.floor((#copy + 1) / 2)]
end

local function take_second(f: { [string]: any })
    local on_screen: { number } = f.frames or {}
    -- The pictures made; a Stroma that does not tell them, those shown.
    local frames: { number } = if f.made and #f.made > 0 then f.made else on_screen
    refresh.value = f.refresh or 0
    gathered.measured = true
    local shown_sum = 0
    for _, v in on_screen do shown_sum += v end
    gathered.shown += #on_screen
    gathered.shown_time += shown_sum
    shown.value = if shown_sum > 0 then 1e6 * #on_screen / shown_sum else 0
    local sum, worst = 0, 0
    for _, v in frames do
        sum += v
        if v > worst then worst = v end
        gathered.frames += 1
        gathered.frame_time += v
        local bin = math.floor(v / BIN) + 1
        if bin <= BINS then gathered.bins[bin] += 1 else table.insert(gathered.long, v) end
    end
    fps.value = if sum > 0 then 1e6 * #frames / sum else 0
    for _, v in f.inputs or {} do
        gathered.inputs += 1
        gathered.input_time += v
    end

    -- The last seconds, for the pacing and the input heard lately.
    table.insert(recent, frames)
    if #recent > RECENT then table.remove(recent, 1) end
    table.insert(recent_inputs, f.inputs or {})
    if #recent_inputs > 5 then table.remove(recent_inputs, 1) end
    local all = {}
    for _, second in recent do table.move(second, 1, #second, #all + 1, all) end
    -- The 1% low of the last seconds, as MangoHud's: a loading screen
    -- minutes ago is no part of it (the report's is the whole session's).
    low.value = slowest_percent(all)
    table.sort(all)
    if #all >= 10 then
        local mid = all[math.floor((#all + 1) / 2)]
        local p99 = all[math.max(1, math.floor(#all * 0.99))]
        -- A 1% frame twice the median, the 1% low half the frame rate,
        -- reaches the alert colour.
        pacing.value = math.clamp((p99 / mid - 1) / 1.25, 0, 1)
    else
        pacing.value = 0
    end
    local heard, count = 0, 0
    for _, second in recent_inputs do
        for _, v in second do
            heard += v
            count += 1
        end
    end
    input_ms.value = if count > 0 then heard / count / 1000 else 0

    -- A stutter: a frame more than twice the second's median.
    local mid = median(frames)
    if mid > 0 and worst > 2 * mid then jolts.value += 1 end

    local t = table.clone(trace.value)
    table.insert(t, worst / 1000)
    if #t > TRACE then table.remove(t, 1) end
    trace.value = t
end

-- ---- History ---------------------------------------------------------------------

local history_file = g.file { path = HISTORY, watch = false }

local function history(): { [string]: any }
    local text = history_file:read()
    if not text or text == "" then return {} end
    local ok, parsed = pcall(g.json.decode, text)
    return if ok and type(parsed) == "table" then parsed else {}
end

local function averaged(list: { any }, key: string): number?
    local sum, count = 0, 0
    for _, s in list do
        if type(s[key]) == "number" and s[key] > 0 then
            sum += s[key]
            count += 1
        end
    end
    return if count > 0 then sum / count else nil
end

local function record(r: { [string]: any })
    local all = history()
    local earlier = all[r.app_id] or {}
    r.usual = if #earlier > 0 then {
        fps = averaged(earlier, "fps"), low = averaged(earlier, "low"), input = averaged(earlier, "input"),
        cpu = averaged(earlier, "cpu"), gpu = averaged(earlier, "gpu"), seconds = averaged(earlier, "seconds"),
    } else nil
    table.insert(earlier, {
        date = os.time(), seconds = r.seconds, fps = r.fps or 0, low = r.low or 0, input = r.input or 0,
        cpu = r.cpu or 0, gpu = r.gpu or 0,
    })
    while #earlier > KEPT do table.remove(earlier, 1) end
    all[r.app_id] = earlier
    local text = g.json.encode(all)
    g.process {
        command = { "mkdir", "-p", HISTORY_DIR },
        on_exit = function()
            pcall(function() history_file:write(text) end)
        end,
    }
end

-- ---- The session's life ----------------------------------------------------------

local report = g.signal(nil :: { [string]: any }?)
local reports = 0

local function name_of(id: string, fallback: string): string
    local entry = apps.entry_for(id)
    if entry and entry.name ~= "" then return entry.name end
    return fallback
end

-- A Steam game's name from its manifest, in any of Steam's libraries.
local function ask_steam(id: string)
    local number = string.match(id, "^steam_app_(%d+)$")
    if not number then return end
    g.process {
        command = { "sh", "-c", "for d in \"$HOME/.local/share/Steam\" "
            .. "$(sed -n 's/^[[:space:]]*\"path\"[[:space:]]*\"\\(.*\\)\"/\\1/p' \"$HOME/.local/share/Steam/steamapps/libraryfolders.vdf\" 2>/dev/null); do "
            .. "f=\"$d/steamapps/appmanifest_$1.acf\"; [ -e \"$f\" ] || continue; "
            .. "sed -n 's/^[[:space:]]*\"name\"[[:space:]]*\"\\(.*\\)\"/\\1/p' \"$f\"; break; done", "sh", number },
        on_line = function(line: string)
            if line ~= "" then steam_name.value = line end
        end,
    }
end

local function begin(w: any)
    gathered = fresh()
    recent, recent_inputs = {}, {}
    fps.value, low.value, input_ms.value, pacing.value, refresh.value, shown.value = 0, 0, 0, 0, 0, 0
    trace.value = {}
    app_id.value = w.app_id
    title.value = w.title
    steam_name.value = ""
    started.value = os.time()
    minutes.value = 0
    report.value = nil
    running.value = true
    ask_steam(w.app_id)
end

function M.name(): string
    if steam_name.value ~= "" then return steam_name.value end
    return name_of(app_id.value, if title.value ~= "" then title.value else app_id.value)
end

local function finish()
    running.value = false
    compositor.watch_frames(nil)
    local seconds = os.time() - started.value
    if seconds < SHORTEST then return end
    local measured = gathered.measured and gathered.frames > 0
    local r: { [string]: any } = {
        n = 0, app_id = app_id.value, name = M.name(), output = output.value, seconds = seconds,
        measured = measured,
        fps = if measured then 1e6 * gathered.frames / gathered.frame_time else nil,
        shown = if measured and gathered.shown_time > 0 then 1e6 * gathered.shown / gathered.shown_time else nil,
        hz = if refresh.value > 0 then 1e6 / refresh.value else nil,
        low = if measured then one_percent_low() else nil,
        input = if gathered.inputs > 0 then gathered.input_time / gathered.inputs / 1000 else nil,
        cpu = if gathered.cpu > 0 then gathered.cpu else nil,
        gpu = if gathered.gpu > 0 then gathered.gpu else nil,
    }
    record(r)
    reports += 1
    r.n = reports
    report.value = r
end

-- The window followed: the focused game's, else the first.
local followed = ""
local ending: any = nil
g.effect(function()
    local list = game_windows.value
    local first = list[1]
    g.untracked(function()
        if first then
            if ending then
                ending:stop()
                ending = nil
            end
            if not running.value then begin(first) end
            if first.title ~= "" and first.app_id == app_id.value then title.value = first.title end
            local ws = compositor.workspaces()[first.workspace_id]
            local on = if first.output ~= "" then first.output elseif ws then ws.output else ""
            if on ~= "" then output.value = on end
            if first.id ~= followed then
                followed = first.id
                compositor.watch_frames(first.id)
            end
        elseif running.value and not ending then
            followed = ""
            ending = g.after(GRACE, function()
                ending = nil
                finish()
            end)
        end
    end)
end)

-- Each second Stroma tells.
g.watch(function()
    local f = compositor.window_frames()
    return if f then f.n else 0
end, function()
    if not g.untracked(function() return running.value end) then return end
    local f = compositor.window_frames()
    if f and f.window == followed then take_second(f) end
end)

-- The hottest the machine got while the game ran, at the vitals' pace.
g.effect(function()
    if not running.value then return end
    local cpu, gpu = system.cpu_temperature(), system.gpu_temperature()
    g.untracked(function()
        if cpu > gathered.cpu then gathered.cpu = cpu end
        if gpu > gathered.gpu then gathered.gpu = gpu end
    end)
end)

g.effect(function()
    if not running.value then return end
    g.timer { every = 60, on_tick = function()
        minutes.value = math.floor((os.time() - g.untracked(function() return started.value end)) / 60)
    end }
end)

-- ---- What the cells read ---------------------------------------------------------

-- A game is running.
function M.running(): boolean return running.value end
-- Frames are measured here: Stroma, on a Genoma that asks it.
function M.measured(): boolean return compositor.can_watch_frames() end
-- The output the game is on ("" unknown).
function M.output(): string return output.value end
function M.minutes(): number return minutes.value end
-- The pictures the game made a second (MangoHud's figure).
function M.fps(): number return fps.value end
-- Those that reached the screen a second: fewer than made when the game,
-- with no vsync, makes two in one refresh.
function M.shown(): number return shown.value end
function M.hz(): number return if refresh.value > 0 then 1e6 / refresh.value else 0 end
function M.low(): number return low.value end
-- Input to screen, ms, over the last seconds; 0 while none was heard.
function M.input_ms(): number return input_ms.value end
function M.refresh_ms(): number return refresh.value / 1000 end
-- The frames shown over the monitor's refresh, 0…1.
function M.arc(): number
    if refresh.value <= 0 then return 0 end
    return math.clamp(shown.value * refresh.value / 1e6, 0, 1)
end
-- Counted up each second that held a stutter.
function M.jolts(): number return jolts.value end
function M.trace(): { number } return trace.value end

-- How hot a part is, 0…1: 50 °C cold, its critical point full (CPU 100 °C;
-- a card's own, else 100). A game warms a machine: the active colour from
-- about 65 °C, the alert from 90 (a card at 110 critical, 98).
local function heat(t: number, critical: number): number
    if t <= 0 then return 0 end
    return math.clamp((t - 50) / (critical - 50), 0, 1)
end
function M.heat(): number
    local gpu_critical = system.gpu_temperature_critical()
    return math.max(heat(system.cpu_temperature(), 100),
        heat(system.gpu_temperature(), if gpu_critical > 50 then gpu_critical else 100))
end
-- The state the colour says: the worse of the pacing and the heat.
function M.load(): number
    return math.max(if M.measured() then pacing.value else 0, M.heat())
end

-- { n, app_id, name, output, seconds, measured, fps?, shown?, hz?, low?,
-- input?, cpu?, gpu?, usual? } once a session of a minute or more has ended, until it is
-- dismissed; `usual` the game's earlier sessions' averages, nil the first
-- time.
function M.report(): { [string]: any }? return report.value end
function M.dismiss() report.value = nil end

return M
