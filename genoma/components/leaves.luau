--!strict
-- Leaves on the wallpaper, blown by the machine's fans (Settings → Appearance
-- → LEAVES, off unless chosen; Akusen's idea, 2026-12-26): the wind of the
-- cilia organism (organisms/cilia.luau) over the whole desktop.
--
-- Every motion is the fans. At their idle speed the leaves lie along the foot
-- of the screen, still, and nothing is drawn again. As the fans rise a gust
-- lifts one, then more, and carries them across from left to right, further
-- and quicker the harder they blow; what leaves on the right comes back on
-- the left. As they slow the leaves come down, rocking, and lie where they
-- land. Where no fan says its speed, the processor's heat stands in.
--
-- Near ones are larger, quicker and out of focus; far ones small and faint.
-- They wear the theme's colours, and move with the wallpaper's depth. Each is
-- drawn out along its way as far as it is quick, as a camera would see it.
--
-- Its datum is not idle time, so it goes with the mycelium or the colour
-- cycling. It stops while windows cover the screen; in performance mode and
-- in focus mode it is not there.
local g = require("@genoma")
local colour = require("core/colour")
local config = require("core/config")
local performance = require("core/performance")
local focus_mode = require("core/focus_mode")
local paths = require("core/paths")
local theme = require("core/theme")
local timing = require("core/timing")
local fans = require("services/fans")
local system = require("services/system_monitor")
local mycelium = require("components/mycelium")

local M = {}

local SHADER = paths.root .. "/genoma/components/leaves.wgsl"

-- Constants of the simulation, not durations: rates per second, and lengths
-- in logical units.
local P = {
    -- A leaf for so much of the screen's width, within these.
    every = 64, least = 16, most = 56,
    -- How soon the air takes a new speed, as the cilia's.
    inertia = 0.9,
    slow = 0.5, quick = 2.2, -- the gusts' turning
    lifts = 0.9, -- how often a gust takes up a leaf that would fly
    first = 0.05, last = 0.8, -- the wind the lightest and the heaviest fly in
    breeze = 70, gale = 480, -- how fast it carries them
    falls = 74, -- how fast one comes down in still air
    away = 1.2, -- how long one may stay out of sight, at most
    -- How long the eye holds one, in seconds: its blur is as long as the way
    -- it makes in that time.
    shutter = 0.025,
}
-- From the back: how long a leaf is, how fast it seems, how solid, how soft.
local DEPTHS = {
    { long = 27, speed = 0.7, solid = 0.7, soft = 0.8 },
    { long = 44, speed = 1, solid = 0.92, soft = 0 },
    { long = 78, speed = 1.45, solid = 0.85, soft = 3 },
}
-- Mostly middling, few near: the picture stays the subject.
local PLACED = { 2, 1, 2, 1, 3, 2, 1 }

function M.on(): boolean return config.get("appearance.leaves", false) == true end

-- The same leaves every time: spread by a number, never by chance.
local function spread(i: number, salt: number): number
    local v = math.sin(i * 127.1 + salt * 311.7) * 43758.5453
    return v - math.floor(v)
end

-- 0 still air, 1 the fans at their most; the heat's range is the cilia's.
local function blowing(): number
    if fans.known() then return fans.wind() end
    if not system.cpu_temperature_known() then return 0 end
    return math.clamp((system.cpu_temperature() - 48) / (90 - 48), 0, 1)
end

-- `t`: output, size, offset_x() and offset_y() (the depth's).
function M.layer(t: { [string]: any }): any
    local w, h = t.size.width, t.size.height
    local function allowed(): boolean
        return M.on() and not performance.still() and not focus_mode.active()
    end
    local function running(): boolean return allowed() and not mycelium.covered(t.output, t.size) end

    -- The fans are read only while a leaf could be seen moving.
    g.effect(function()
        if not running() then return end
        g.untracked(function() fans.hold(true) end)
        g.cleanup(function() g.untracked(function() fans.hold(false) end) end)
    end)

    -- ---- The leaves ----------------------------------------------------------------

    local leaves: { any } = {}
    local count = math.clamp(math.round(w / P.every), P.least, P.most)
    for i = 1, count do
        local depth = DEPTHS[PLACED[(i - 1) % #PLACED + 1]]
        local long = depth.long * (0.8 + 0.45 * spread(i, 1))
        local leaf = {
            depth = depth, long = long, tint = i % 4,
            bow = (spread(i, 2) - 0.5) * 0.34,
            -- The lightest go first, whatever their depth.
            wakes = P.first + (P.last - P.first) * ((i * 0.618) % 1),
            -- How high it rides, and how high it lies: nearer ones lower.
            rides = 0.08 + 0.78 * spread(i, 3),
            ground = h - 5 - long * 0.12 - (if depth.long < 30 then 14 else 5) * spread(i, 4),
            phase = spread(i, 5) * 6.28,
            stage = "down", out = 0,
            x = w * (i - 0.5 + 0.9 * (spread(i, 6) - 0.5)) / count, y = 0, vx = 0, vy = 0,
            angle = 0, turn = 0, lies = 0, lies_turn = 0,
            shown = g.signal({} :: { number }),
        }
        table.insert(leaves, leaf)
    end
    local function show(leaf: any)
        leaf.shown.value = { leaf.x, leaf.y, leaf.angle, leaf.turn, if leaf.stage == "away" then 0 else leaf.long,
            leaf.vx * P.shutter, leaf.vy * P.shutter }
    end
    -- How it comes to lie: along the ground either way, seen nearly by its
    -- edge, from the pose it is in.
    local function settle(leaf: any)
        local tilt = (spread(leaf.long, 7) - 0.5) * 0.5
        leaf.lies = math.round(leaf.angle / math.pi) * math.pi + tilt
        leaf.lies_turn = (math.floor(leaf.turn / math.pi) + 0.5) * math.pi + 0.3
    end
    for i, leaf in leaves do
        leaf.y = leaf.ground
        leaf.angle = if i % 2 == 0 then 0 else math.pi
        settle(leaf)
        leaf.angle, leaf.turn = leaf.lies, leaf.lies_turn
        show(leaf)
    end

    -- ---- The wind --------------------------------------------------------------------

    local air, phase = 0, 0
    local moving = g.signal(false)
    local function gust(x: number): number
        local at = x / w
        return 0.5 + 0.32 * math.sin(phase - at * 5) + 0.18 * math.sin(phase * 1.7 - at * 11 + 1.3)
    end
    local function step(dt: number)
        local to = g.untracked(blowing)
        air += (to - air) * math.min(1, P.inertia * dt)
        if to == 0 and air < 0.004 then air = 0 end
        phase += (P.slow + P.quick * air) * dt
        local any = air > 0 or to > 0
        for _, leaf in leaves do
            local flies = air > leaf.wakes
            leaf.phase += (1.5 + 2.6 * air) * dt
            if leaf.stage == "down" then
                -- The last of its landing.
                local left = leaf.lies - leaf.angle
                local turns = leaf.lies_turn - leaf.turn
                if math.abs(leaf.vx) + math.abs(leaf.vy) > 1 then
                    -- Its blur goes with the rest of its speed.
                    any = true
                    local k = math.max(0, 1 - 12 * dt)
                    leaf.vx *= k
                    leaf.vy *= k
                    if math.abs(leaf.vx) + math.abs(leaf.vy) <= 1 then leaf.vx, leaf.vy = 0, 0 end
                    show(leaf)
                end
                if math.abs(left) + math.abs(turns) > 0.01 then
                    any = true
                    local k = math.min(1, 5 * dt)
                    leaf.angle += left * k
                    leaf.turn += turns * k
                    leaf.y += (leaf.ground - leaf.y) * k
                    show(leaf)
                end
                if flies and math.random() < P.lifts * gust(leaf.x) ^ 2 * dt then
                    leaf.stage, leaf.vx, leaf.vy = "air", 0, 0
                end
            elseif leaf.stage == "away" then
                any = true
                leaf.out -= dt
                if leaf.out <= 0 then
                    leaf.stage = "air"
                    leaf.x = -leaf.long
                    leaf.y = h * (0.05 + 0.75 * math.random())
                    leaf.rides = 0.08 + 0.78 * math.random()
                    show(leaf)
                end
            else
                any = true
                local speed = leaf.depth.speed
                local sway = math.sin(leaf.phase)
                local along, down
                if flies then
                    local blows = gust(leaf.x)
                    along = (P.breeze + P.gale * air * (0.45 + 0.9 * blows)) * speed
                    -- Towards the height it rides at, tossed about it.
                    local lift = math.clamp((leaf.rides * h - leaf.y) * 0.55, -260, 160)
                    down = lift * (0.35 + 0.65 * air) + (40 + 110 * air) * sway
                else
                    -- Coming down as a sheet does: sideways, and slower at
                    -- the end of every swing.
                    along = (P.breeze * air * 4 + 78 * sway) * speed
                    down = P.falls * speed * (0.55 + 0.75 * math.abs(math.cos(leaf.phase)))
                end
                leaf.vx += (along - leaf.vx) * math.min(1, 1.9 * dt)
                leaf.vy += (down - leaf.vy) * math.min(1, 2.4 * dt)
                leaf.x += leaf.vx * dt
                leaf.y += leaf.vy * dt
                -- It tumbles with the air that passes it, and rocks without.
                leaf.angle += (0.5 * math.cos(leaf.phase * 0.7) + leaf.vx * 0.0022 * math.sin(leaf.phase * 0.43 + leaf.long)) * dt
                leaf.turn += (0.35 * sway + leaf.vx * 0.0065) * dt
                if leaf.x > w + leaf.long then
                    leaf.stage, leaf.out = "away", P.away * math.random()
                elseif leaf.y >= leaf.ground then
                    if flies then
                        leaf.y, leaf.vy = leaf.ground, -math.abs(leaf.vy) * 0.4
                    else
                        leaf.stage = "down"
                        settle(leaf)
                    end
                end
                show(leaf)
            end
        end
        moving.value = any
    end
    -- Sixty a second and no easing between: a transition on so many places
    -- would ask for the screen's every refresh, and this is ambient motion.
    -- On the beat all such motion keeps, so what moves is drawn together and
    -- evenly; and one timer throughout, not another at each reading of the
    -- fans, which would miss a frame.
    local awake = g.computed(function(): boolean return running() and (moving.value or blowing() > 0) end)
    g.effect(function()
        if not awake.value then return end
        local last = g.now()
        g.timer {
            every = 1 / timing.ambient_fps,
            beat = true,
            on_tick = function()
                local now = g.now()
                local dt = math.min(now - last, 0.05)
                last = now
                g.batch(function() step(dt) end)
            end,
        }
    end)

    -- ---- Drawn -----------------------------------------------------------------------

    -- A leaf's face and back, for each of the four kinds.
    local tints: { () -> { number } } = {}
    for kind = 0, 3 do
        tints[kind] = g.computed(function(): { number }
            local base = if kind % 2 == 0 then theme.primary() else theme.secondary()
            local a, b = theme.gradient_top(base), theme.gradient_bottom(base)
            local face = colour.parse(if kind < 2 then a else b)
            local back = colour.parse(if kind < 2 then b else a)
            return { face.r, face.g, face.b, back.r, back.g, back.b }
        end) :: any
    end

    local function node(leaf: any): any
        -- Room for the stem and the bow at any angle.
        local still = math.ceil(leaf.long * 1.5 + 2 * leaf.depth.soft + 2)
        -- And for its blur, in steps: a new size is a new layout.
        local size = g.computed(function(): number
            local s = leaf.shown.value
            return still + 8 * math.ceil(math.max(math.abs(s[6]), math.abs(s[7])) / 8)
        end)
        local function side(): number return size.value :: any end
        local solid = leaf.depth.solid
        return g.shader {
            overlay = true,
            attach = "corner",
            width = side,
            height = side,
            offset_x = function() return leaf.shown.value[1] - side() / 2 end,
            offset_y = function() return leaf.shown.value[2] - side() / 2 end,
            src = SHADER,
            follow = 0,
            values = function()
                local s, c = leaf.shown.value, (tints[leaf.tint] :: any).value
                return { s[3], s[4], s[5], leaf.depth.soft, c[1], c[2], c[3], solid, c[4], c[5], c[6], solid, leaf.bow, s[6], s[7] }
            end,
        }
    end

    -- The far ones first, under the near.
    local order = table.clone(leaves)
    table.sort(order, function(a: any, b: any) return a.long < b.long end)
    local layer: { [any]: any } = {
        overlay = true,
        attach = "corner",
        width = w,
        height = h,
        present = M.on,
        offset_x = t.offset_x,
        offset_y = t.offset_y,
        opacity = function() return if allowed() then 1 else 0 end,
        transition = { offset_x = "parallax", offset_y = "parallax", opacity = "fade" },
    }
    for _, leaf in order do table.insert(layer, node(leaf)) end
    return g.box(layer)
end

return M
