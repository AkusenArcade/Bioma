--!strict
-- Colour cycling on the wallpaper (Settings → Appearance → COLOUR CYCLING,
-- off unless chosen; Akusen's idea, 2026-12-20): Mark Ferrari's cycling,
-- made from the person's own picture. Its colours are found once per
-- picture (Genoma's g.palette: k-means in Oklab, off the frame), laid in
-- short ranges of one hue and near lightness, and each range turns, at its
-- own rate and way: water, light, leaves shimmer while the picture holds
-- still. One pass over the wallpaper draws it (components/cycling.wgsl),
-- adding to each pixel what its colours have cycled to, so the photograph
-- keeps its detail and is never banded.
--
-- The mycelium's alternative, never with it: the same datum, idle time
-- (core/idleness.luau). While the person works the cycle is faint and slow;
-- the longer nothing is touched, the wider and faster, until it is a
-- screensaver; the first input brings it back. It moves every pixel of the
-- wallpaper, which against OLED burn-in is better than streaks along a few
-- lines. It stops while windows cover the screen, in performance mode and
-- in focus mode.
local g = require("@genoma")
local config = require("core/config")
local performance = require("core/performance")
local focus_mode = require("core/focus_mode")
local paths = require("core/paths")
local timing = require("core/timing")
local idleness = require("core/idleness")
local mycelium = require("components/mycelium")

local M = {}

local SHADER = paths.root .. "/genoma/components/cycling.wgsl"

-- How many colours a picture is read into: each pixel looks at every one
-- of them, each frame.
local COLOURS = 48
-- A range: at most this many colours, at most this far apart in lightness
-- (Oklab L). A long one would carry dark into light and turn the picture
-- inside out.
local LONGEST, WIDEST = 10, 0.18
-- Hue sectors for ranges; under this chroma a colour is grey.
local HUES, GREY = 12, 0.03
-- While the person works, and at full idle: how far the colours move
-- towards their cycled ones, and the clock's rate (a range turns by about
-- a place a second at rate 1). The "too fast and jerky" of 2026-12-21 was
-- the shader's wrap reading another range's colour, not the rate; slowed
-- as far as a place every four seconds it was then hard to see (Akusen,
-- 2026-12-22). Measured on his wallpapers over 6 s at rest: a visible
-- change (over 10 of 255) on 73 % of the pixels here, against 25 %.
local FAINT, FULL = 0.6, 1
local SLOW, FAST = 0.5, 1.5
-- The cycled difference, a little more than the palette's own steps: a
-- grey picture's ranges are close, and moved only as far they barely show.
-- Much more and the picture breaks into flat patches.
local GAIN = 1.3

local can = (g :: any).palette ~= nil

-- Chosen, and not alongside the mycelium (it wins: it was there first).
function M.on(): boolean
    return can and config.get("appearance.colour_cycling", false) == true and not mycelium.on()
end
idleness.read_while(M.on)

-- ---- The picture's colours ------------------------------------------------------------

-- Per picture, shared by every screen showing it: nil until read, false for
-- a picture that cannot be.
local found: { [string]: any } = {}
local function palette(path: string): any
    local s = found[path]
    if not s then
        s = g.lasting(function() return g.signal(nil :: any) end)
        found[path] = s;
        (g :: any).palette {
            src = path,
            colours = COLOURS,
            on_done = function(colours: any)
                s.value = if colours and #colours >= 2 then colours else false
            end,
        }
    end
    return s.value
end

-- A range in lightness order made a circle: even places up, odd ones back
-- down, so its wrap is as smooth as each step.
local function circle(range: { number }): { number }
    local out = {}
    for i = 1, #range, 2 do table.insert(out, range[i]) end
    local back = {}
    for i = 2, #range, 2 do table.insert(back, range[i]) end
    for i = #back, 1, -1 do table.insert(out, back[i]) end
    return out
end

-- The shader's numbers for a palette (components/cycling.wgsl says how
-- they lie).
local function numbers(colours: { any }): { number }
    local k = #colours
    -- Colours by hue sector (greys apart), each sector in lightness order,
    -- cut into ranges.
    local sectors: { [number]: { number } } = {}
    for i, c in colours do
        local chroma = math.sqrt(c.a * c.a + c.b * c.b)
        local key = -1
        if chroma >= GREY then
            local hue = (math.atan2(c.b, c.a) + math.pi) / (2 * math.pi)
            key = math.floor(hue * HUES) % HUES
        end
        sectors[key] = sectors[key] or {}
        table.insert(sectors[key], i)
    end
    local keys = {}
    for key in sectors do table.insert(keys, key) end
    table.sort(keys)
    local ranges: { { number } } = {}
    for _, key in keys do
        local list = sectors[key]
        table.sort(list, function(x: number, y: number) return colours[x].l < colours[y].l end)
        local run: { number } = {}
        local function close()
            if #run >= 3 then table.insert(ranges, circle(run)) end
            run = {}
        end
        for _, i in list do
            if #run >= LONGEST or (#run > 0 and colours[i].l - colours[run[1]].l > WIDEST) then close() end
            table.insert(run, i)
        end
        close()
    end
    -- Each colour's range, its place in it and the range's rate; then the
    -- order. A colour in no range stands still.
    local v: { number } = table.create(4 + 9 * k, 0)
    v[1] = k
    -- Wholly cycled, a little more: the pass's opacity says how much of it
    -- is seen.
    v[2] = GAIN
    local order: { number } = {}
    local place: { [number]: any } = {}
    for r, range in ranges do
        local first = #order
        -- Each range its own rate and way, as in a hand-made scene.
        local rate = (0.7 + 0.6 * ((r * 0.618) % 1)) * (if r % 2 == 1 then 1 else -1)
        for j, i in range do
            table.insert(order, i - 1)
            place[i] = { first = first, n = #range, at = j - 1, rate = rate }
        end
    end
    for i, c in colours do
        local at = 4 + (i - 1) * 8
        local p = place[i] or { first = 0, n = 1, at = 0, rate = 0 }
        v[at + 1], v[at + 2], v[at + 3] = c.l, c.a, c.b
        v[at + 4], v[at + 5], v[at + 6], v[at + 7] = p.first, p.n, p.at, p.rate
    end
    for j, i in order do v[4 + 8 * k + j] = i end
    return v
end

-- Kept per palette: made again only for another picture.
local made: { [any]: { number } } = setmetatable({}, { __mode = "k" }) :: any
local function numbers_for(colours: { any }): { number }
    local v = made[colours]
    if not v then
        v = numbers(colours)
        made[colours] = v
    end
    return v
end

-- ---- The pass ---------------------------------------------------------------------------

-- `t`: output, size, source() (the picture's path), present(). A pass over
-- the wallpaper, its parent: what is drawn there, it draws again cycled.
function M.pass(t: { [string]: any }): any
    local function colours(): any
        if not M.on() or not t.present() then return nil end
        local path = t.source()
        if path == "" then return nil end
        return palette(path) or nil
    end
    local function running(): boolean
        if not M.on() or not t.present() then return false end
        if performance.still() or focus_mode.active() then return false end
        return not mycelium.covered(t.output, t.size)
    end
    -- Stopped, the least, as the mycelium's: a level still rising would
    -- ask a frame of the screen for each step.
    local function level(): number return if running() then idleness.level.value else 0 end
    -- Rising slowly with the idle time; falling at once to the least.
    local function ease(): string return if idleness.rising.value and running() then "mycelium_ramp" else "mycelium_wake" end
    return g.shader {
        pass = true,
        overlay = true,
        attach = "corner",
        width = t.size.width,
        height = t.size.height,
        present = function() return colours() ~= nil end,
        src = SHADER,
        -- How far the colours move is the pass's opacity over the picture
        -- (its numbers are indices too, which must never be eased): the
        -- cycled picture laid over the still one, eased as the idle level
        -- moves. A new picture's colours are there at once, under the
        -- wallpaper's own crossfade.
        opacity = function() return FAINT + (FULL - FAINT) * level() end,
        -- The ambient rate: at 30 a slow, even drift met a 165 Hz screen's
        -- frames unevenly, and stuttered.
        fps = timing.ambient_fps,
        clock = running,
        clock_rate = function() return SLOW + (FAST - SLOW) * level() end,
        transition = { clock_rate = ease, opacity = ease },
        values = function()
            local c = colours()
            if not c then return { 0 } end
            return numbers_for(c)
        end,
    }
end

return M
