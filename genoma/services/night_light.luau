--!strict
-- Night light: the screens warmer in the evening, through Genoma's gamma
-- service (wlr-gamma-control), which niri, Hyprland, Umbriel and Stroma all
-- offer. Off until it is asked for (Settings, Modes).
--
-- By itself it follows the sun, or two hours. With the sun it goes by how
-- far down it is, not by a clock: from sunset to the end of civil twilight
-- (6 degrees under) the light warms as the sky darkens, and the same way
-- back at dawn; so it is right at any latitude and season, a night without
-- dark or a day without sun included. The place is the weather's city
-- (services/weather.luau). With hours it takes half an hour from the one
-- to warm, and the half hour before the other to go.
--
-- By hand (its key, `ipc nightlight toggle`, a quick action) it is there or
-- gone at once, and that holds until the next time it would have come or
-- gone by itself: put off tonight, it is back tomorrow. Where nothing is
-- automatic it holds until the hand undoes it, for the session.
--
-- Whatever moves it, the colour goes there over a moment, never in a jump.
-- The greeter runs it too, on the copied configuration, so logging in at
-- night is not a white flash (genoma/greeter.luau).
local g = require("@genoma")
local gamma = require("@genoma/gamma")
local config = require("core/config")
local timing = require("core/timing")
local sky = require("organisms/sky")

local M = {}

M.NEUTRAL = 6500
M.WARMEST, M.COOLEST = 2000, 6000
-- Where the sun is once it is dark: the end of civil twilight.
local DARK = -6
-- Minutes an hour chosen takes to warm, or to go.
local RAMP = 30

function M.available(): boolean return gamma.available end
-- Another program (wlsunset, gammastep) holds every screen it was asked for.
function M.taken(): boolean
    local any = false
    for _, held in gamma.held do
        if held ~= "failed" then return false end
        any = true
    end
    return any
end

function M.auto(): boolean return config.get("night_light.auto", false) == true end
function M.set_auto(on: boolean) config.set("night_light.auto", on) end
function M.follows(): string return if config.get("night_light.follows", "sun") == "hours" then "hours" else "sun" end
function M.temperature(): number
    return math.clamp(tonumber(config.get("night_light.temperature", 4000)) or 4000, M.WARMEST, M.COOLEST)
end

-- "21:30" as minutes from midnight.
local function minutes(path: string, fallback: number): number
    local h, m = string.match(tostring(config.get(path, "")), "^(%d%d?):(%d%d)$")
    if not h then return fallback end
    return ((tonumber(h) :: number) * 60 + (tonumber(m) :: number)) % 1440
end
function M.from(): number return minutes("night_light.from", 21 * 60) end
function M.to(): number return minutes("night_light.to", 7 * 60) end
function M.set_hour(which: string, at: number)
    at = math.round(at) % 1440
    config.set("night_light." .. which, string.format("%02d:%02d", at // 60, at % 60))
end

-- Where the sun is looked for from: the weather's city, once it was found.
function M.place(): (number?, number?)
    local city = string.match(config.get("weather.city", "") or "", "^%s*(.-)%s*$") or ""
    if city == "" or config.get("weather.located_for", "") ~= city then return nil, nil end
    return config.get("weather.latitude", nil), config.get("weather.longitude", nil)
end

-- ---- How warm it should be ------------------------------------------------------

-- How far the light has warmed at `at` (seconds), 0 to 1, by the sun or by
-- the hours; 0 where the sun's place is not known.
local function by_sun(at: number, lat: number?, lon: number?): number
    if not lat or not lon then return 0 end
    return math.clamp((sky.HORIZON - sky.sun(at * 1000, lat, lon).altitude) / (sky.HORIZON - DARK), 0, 1)
end
-- `now`, `from` and `to` in minutes from midnight.
local function by_hours(now: number, from: number, to: number): number
    local length = (to - from) % 1440
    local into = (now - from) % 1440
    if length == 0 or into >= length then return 0 end
    local ramp = math.min(RAMP, length / 2)
    return math.clamp(math.min(into, length - into) / ramp, 0, 1)
end
M.by_sun, M.by_hours = by_sun, by_hours

local now = g.signal(os.time())
local function scheduled(): number
    if not M.auto() then return 0 end
    if M.follows() == "sun" then
        local lat, lon = M.place()
        return by_sun(now.value, lat, lon)
    end
    local t = os.date("*t", now.value) :: any
    return by_hours(t.hour * 60 + t.min + t.sec / 60, M.from(), M.to())
end
-- Whether it is there by itself: what a hand's word is held against.
local due = g.computed(function(): boolean return scheduled() > 0 end)

-- The hand's word: "on" or "off", "" for none. Kept across a reload.
local hand = g.state("night_light.hand", "")
g.watch(function(): boolean return due.value end, function() hand.value = "" end)

function M.active(): boolean return if hand.value ~= "" then hand.value == "on" else due.value end
function M.by_hand(): boolean return hand.value ~= "" end
function M.set(on: boolean)
    -- As it would be by itself, nothing has to be held.
    hand.value = if on == g.untracked(function(): boolean return due.value end) then "" else (if on then "on" else "off")
end
function M.on() M.set(true) end
function M.off() M.set(false) end
function M.toggle() M.set(not g.untracked(M.active)) end

-- A temperature being chosen while the light is away is shown a moment.
local trying = g.signal(false)
local trying_timer: any = nil
function M.set_temperature(kelvin: number)
    config.set("night_light.temperature", kelvin)
    trying.value = true
    if trying_timer then trying_timer:stop() end
    trying_timer = g.after(timing.seconds.settle, function()
        trying_timer = nil
        trying.value = false
    end)
end

-- Where the light goes, in mireds, which is how a change of colour looks
-- even: from 6500 to 5500 K as much as from 3000 to 2800.
local function mired(kelvin: number): number return 1e6 / kelvin end
local function goal(): number
    local much = if trying.value then 1 elseif hand.value == "on" then 1 elseif hand.value == "off" then 0 else scheduled()
    return mired(M.NEUTRAL) + (mired(M.temperature()) - mired(M.NEUTRAL)) * much
end

-- ---- Setting it -------------------------------------------------------------------

function M.start()
    local shown = mired(M.NEUTRAL)
    local step: any = nil
    local asked = M.NEUTRAL
    local function show(value: number)
        shown = value
        local kelvin = math.round(1e6 / value)
        if kelvin == asked then return end
        asked = kelvin
        -- Neutral lets go, and the compositor puts its own colours back.
        if kelvin >= M.NEUTRAL then gamma:reset() else gamma:set { temperature = kelvin } end
    end
    g.watch(goal, function(to: number)
        if step then step:stop() end
        step = nil
        local from, begun, length = shown, g.now(), timing.seconds.night
        step = g.timer {
            every = 1 / 30,
            on_tick = function()
                local k = math.clamp((g.now() - begun) / length, 0, 1)
                show(from + (to - from) * k * k * (3 - 2 * k))
                if k >= 1 and step then
                    step:stop()
                    step = nil
                end
            end,
        }
    end)
    -- As it should be from the start: a shell started at night does not
    -- begin in daylight.
    show(g.untracked(goal))
    -- Once a minute the sun, or the clock, is looked at again; after a
    -- sleep, at the first of them.
    g.effect(function()
        if not M.auto() then return end
        now.value = os.time()
        g.timer { every = 60, on_tick = function() now.value = os.time() end }
    end)
end

-- The city's place looked for when the sun is followed and it is not known
-- yet: the shell's to ask (the greeter has no network to count on).
function M.seek()
    local weather = require("services/weather")
    g.effect(function()
        if not M.auto() or M.follows() ~= "sun" or weather.city() == "" or M.place() ~= nil then return end
        g.untracked(weather.refresh)
        g.timer { every = 600, on_tick = weather.refresh }
    end)
end

-- When today's night begins and ends, for the page: seconds, or nil where
-- the sun does not set or the place is not known.
function M.night(): (number?, number?)
    local lat, lon = M.place()
    if not lat or not lon then return nil, nil end
    local t = os.date("*t", now.value) :: any
    local noon = now.value - (t.hour * 60 + t.min) * 60 - t.sec + 12 * 3600
    local down, up
    for _, c in sky.crossings(sky.path(sky.sun, noon * 1000, (noon + 86400) * 1000, 300000, lat, lon)) do
        if c.rising then up = up or c.time / 1000 else down = down or c.time / 1000 end
    end
    return down, up
end

return M
