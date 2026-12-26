--!strict
-- Cilia: the wind of the machine's fans, seen in what it bends. See
-- docs/design/ORGANISMS.md §18.
--
-- Every motion is the fans. At their idle speed the air is still and so is
-- the grass: nothing is drawn. As they rise it leans and gusts cross it from
-- left to right, further and quicker the harder they blow. Close to their
-- most, a leaf lets go of its stem now and then, is carried off, and grows
-- again. Where no fan says its speed, the processor's heat stands in, which
-- is what drives one.
--
-- The blades and the leaves are placed here, thirty times a second while
-- anything moves (components/stepper.luau), and drawn by cilia.wgsl.
local g = require("@genoma")
local colour = require("core/colour")
local performance = require("core/performance")
local theme = require("core/theme")
local typography = require("core/typography")
local fans = require("services/fans")
local system = require("services/system_monitor")
local stepper = require("components/stepper")

local SOURCE = require("core/paths").root .. "/genoma/organisms/cilia.wgsl"
-- The glass's outline: what bleeds stays inside it (plankton.luau).
local RIM = 2

-- Constants of the simulation, not durations: rates per second, and lengths
-- in units.
local P = {
    -- How soon the air takes a new speed: a fan has weight, and so has grass.
    inertia = 0.9,
    slow = 0.7, quick = 5.2, -- the gusts' turning, at a breath and at most
    lets_go = 0.6, -- the wind a leaf lets go above
    falls = 0.8, -- leaves a second, at most
    grows = 0.5, settles = 1.6, bare = 6,
    leaf = 13,
}
-- Rows from the back: how many, how tall, how wide.
local ROWS = { { 22, 64, 112, 3.4 }, { 18, 50, 88, 4.2 }, { 13, 34, 64, 5.2 } }
local STEMS, LEAVES = 5, 4

-- The same meadow every time: spread by a number, never by chance.
local function spread(i: number, salt: number): number
    local v = math.sin(i * 127.1 + salt * 311.7) * 43758.5453
    return v - math.floor(v)
end

type Blade = { at: number, h: number, w: number, row: number, rest: number, flex: number, turn: number }

return {
    new = function(o: any)
        local function f(): number return o.metrics().factor end
        local function m(): any return o.metrics() end
        fans.hold(true)
        g.cleanup(function() fans.hold(false) end)

        local function by_heat(): boolean return o.entry().wind == "heat" or not fans.known() end
        local function present(): boolean return not by_heat() or system.cpu_temperature_known() end
        local function cold(): number return o.entry().cold or 48 end
        local function hot(): number return o.entry().hot or 90 end
        local function blowing(): number
            if not by_heat() then return fans.wind() end
            if not system.cpu_temperature_known() then return 0 end
            return math.clamp((system.cpu_temperature() - cold()) / math.max(1, hot() - cold()), 0, 1)
        end
        local function by_state(): boolean return o.entry().colour == "state" end
        local function tint(): string return if by_state() then theme.state_for(blowing()) else theme.primary() end
        local function figures(): boolean return o.entry().figures ~= false end
        local function inset(): number return 18 * f() end
        local function inner_width(): number return o.width() - 2 * RIM end
        local function inner_height(): number return o.height() - 2 * RIM end

        -- ---- The meadow ----------------------------------------------------------

        local blades: { Blade } = {}
        local stems: { Blade } = {}
        local n = 0
        for row, r in ROWS do
            local count = r[1] :: number
            for i = 1, count do
                n += 1
                table.insert(blades, {
                    at = (i - 0.5 + 0.8 * (spread(n, 1) - 0.5)) / count,
                    h = r[2] + (r[3] - r[2]) * spread(n, 2),
                    w = r[4] * (0.8 + 0.4 * spread(n, 3)),
                    row = row - 1,
                    rest = 0.3 * (spread(n, 4) - 0.45),
                    flex = 0.8 + 0.3 * spread(n, 5),
                    turn = spread(n, 6) * 6.28,
                })
            end
            -- The stems with leaves stand among the middle ones, clear of the
            -- figure.
            if row == 2 then
                for i = 1, STEMS do
                    local stem = {
                        at = 0.3 + 0.62 * (i - 0.5 + 0.5 * (spread(i, 7) - 0.5)) / STEMS,
                        h = 104 + 40 * spread(i, 8), w = 2.8, row = 1,
                        rest = 0.16 * (spread(i, 9) - 0.4), flex = 0.75, turn = i * 1.9,
                    }
                    table.insert(stems, stem)
                    table.insert(blades, stem)
                end
            end
        end
        local leaves: { any } = {}
        for s = 1, STEMS do
            for k = 1, LEAVES do
                table.insert(leaves, {
                    stem = stems[s], up = 0.46 + 0.54 * (k - 1) / (LEAVES - 1),
                    side = if k == LEAVES then 0 elseif k % 2 == 0 then 1 else -1,
                    large = 0.8 + 0.35 * spread(s * 7 + k, 10),
                    stage = "on", size = 1, x = 0, y = 0, vx = 0, vy = 0, angle = 0, spin = 0, bare = 0,
                })
            end
        end

        -- ---- The wind ------------------------------------------------------------

        local air, phase = 0, 0
        local next_fall = 1
        -- How far a blade is pushed over, and how tall that leaves it.
        local function pose(b: Blade): (number, number)
            local bend = b.rest
            if air > 0 then
                local gust = 0.5 + 0.325 * math.sin(phase - b.at * 7) + 0.175 * math.sin(phase * 1.7 - b.at * 15 + 1.3)
                local push = air ^ 0.7 * (0.35 + 0.65 * gust) + 0.05 * air * math.sin(phase * 4.3 + b.turn)
                bend += 0.9 * push * b.flex
            end
            bend = math.clamp(bend, -0.95, 0.95)
            return bend * b.h, b.h * math.sqrt(1 - 0.72 * bend * bend)
        end
        local function held(leaf: any, k: number, w: number, h: number)
            local u = leaf.up
            local bend, tall = pose(leaf.stem)
            leaf.x = leaf.stem.at * w + bend * u * u * k
            leaf.y = h - tall * u * k
            -- Out from the stem, folded along it as the wind rises.
            leaf.angle = math.atan2(-tall, 2 * bend * u) + leaf.side * (0.85 - 0.45 * air)
        end

        local shapes = g.signal({} :: { number })
        local moving = g.signal(false)
        local function draw()
            local k = g.untracked(f)
            local w, h = g.untracked(inner_width), g.untracked(inner_height)
            local out = table.create(4 * (#blades + #leaves), 0)
            local n = 0
            for _, b in blades do
                local bend, tall = pose(b)
                out[n + 1], out[n + 2], out[n + 3], out[n + 4] = b.at * w, bend * k, tall * k, b.row * 100 + b.w * k
                n += 4
            end
            for _, leaf in leaves do
                if leaf.stage == "on" or leaf.stage == "bare" then held(leaf, k, w, h) end
                out[n + 1], out[n + 2], out[n + 3] = leaf.x, leaf.y, leaf.angle
                out[n + 4] = if leaf.stage == "bare" then 0 else leaf.size * leaf.large * P.leaf * k
                n += 4
            end
            shapes.value = out
        end

        local function step(dt: number)
            local to = g.untracked(blowing)
            air += (to - air) * math.min(1, P.inertia * dt)
            if to == 0 and air < 0.004 then air = 0 end
            phase += (P.slow + P.quick * air) * dt
            local k, w, h = g.untracked(f), g.untracked(inner_width), g.untracked(inner_height)

            if air > P.lets_go then
                next_fall -= dt
                if next_fall <= 0 then
                    local on = {}
                    for _, leaf in leaves do if leaf.stage == "on" and leaf.size >= 1 then table.insert(on, leaf) end end
                    if #on > 0 then
                        local leaf = on[math.random(#on)]
                        leaf.stage = "free"
                        leaf.vx, leaf.vy = 0, 0
                        leaf.spin = (if math.random() < 0.5 then -1 else 1) * (0.7 + math.random())
                    end
                    local rate = P.falls * (air - P.lets_go) / (1 - P.lets_go)
                    next_fall = -math.log(1 - math.random()) / math.max(0.05, rate)
                end
            end

            local any = air > 0 or to > 0
            for i, leaf in leaves do
                if leaf.stage == "on" then
                    if leaf.size < 1 then
                        leaf.size = math.min(1, leaf.size + P.grows * dt)
                        any = true
                    end
                else
                    any = true
                    if leaf.stage == "free" then
                        leaf.vx += ((30 + 300 * air) * k - leaf.vx) * math.min(1, 1.8 * dt)
                        leaf.vy += ((26 - 70 * air * math.sin(phase * 1.3 + i)) * k - leaf.vy) * math.min(1, 2.5 * dt)
                        leaf.x += leaf.vx * dt
                        leaf.y = math.max(10 * k, leaf.y + leaf.vy * dt)
                        leaf.angle += leaf.spin * (0.8 + 3 * air) * dt
                        if leaf.x > w + P.leaf * k * 1.5 then
                            leaf.stage, leaf.bare = "bare", P.bare
                        elseif leaf.y > h - 3 * k then
                            leaf.stage = "down"
                        end
                    elseif leaf.stage == "down" then
                        -- Taken in by the ground it came to rest on.
                        leaf.size -= P.settles * dt
                        if leaf.size <= 0 then leaf.stage, leaf.bare = "bare", P.bare end
                    else
                        leaf.bare -= dt
                        if leaf.bare <= 0 then leaf.stage, leaf.size = "on", 0 end
                    end
                end
            end
            moving.value = any
            draw()
        end
        stepper.new {
            running = function() return present() and not performance.still() and (moving.value or blowing() > 0) end,
            step = step,
        }

        local function values(): { number }
            local out = { f(), 0, 0, 0 }
            for _, hex in { tint(), theme.gradient_top(tint()), if by_state() then theme.gradient_top(tint()) else theme.secondary() } do
                local c = colour.parse(hex)
                table.insert(out, c.r)
                table.insert(out, c.g)
                table.insert(out, c.b)
                table.insert(out, c.a)
            end
            for _, v in shapes.value do table.insert(out, v) end
            return out
        end

        return {
            bleeds = true,
            present = present,
            node = function()
                -- The first pose, and again with another size. Here, not
                -- above: the size is the whole glass only once `bleeds` is
                -- known.
                g.effect(function()
                    local _ = f() + inner_width() + inner_height()
                    g.untracked(draw)
                end)
                return g.box {
                    width = o.width,
                    height = o.height,
                    g.capsule {
                        overlay = true,
                        attach = "corner",
                        offset_x = RIM,
                        offset_y = RIM,
                        width = inner_width,
                        height = inner_height,
                        radius = function() return m().radius_panel - RIM end,
                        clip = true,
                        fill = "#00000000",
                        rim_top = "#00000000",
                        rim_bottom = "#00000000",
                        g.shader {
                            overlay = true,
                            attach = "corner",
                            src = SOURCE,
                            width = inner_width,
                            height = inner_height,
                            values = values,
                            follow = stepper.follow,
                            fps = stepper.fps,
                        },
                    },
                    g.box {
                        overlay = true,
                        attach = "corner",
                        present = function() return figures() and present() end,
                        offset_x = inset,
                        offset_y = inset,
                        direction = "column",
                        align = "start",
                        gap = function() return 2 * f() end,
                        g.text {
                            text = function() return if by_heat() then "CPU" else "FAN" end,
                            color = theme.text,
                            font = typography.technical,
                            size = function() return m().font_label end,
                            weight = typography.weight_label,
                            tracking = typography.label_tracking,
                        },
                        g.text {
                            -- In tens: a fan's last figure is only trembling.
                            text = function()
                                return if by_heat() then math.round(system.cpu_temperature()) .. "°"
                                    else math.round(fans.rpm() / 10) * 10 .. " RPM"
                            end,
                            color = function() return theme.gradient_top(tint()) end,
                            color_bottom = function() return theme.gradient_bottom(tint()) end,
                            font = typography.technical,
                            size = function() return m().font_value end,
                            weight = typography.weight_value,
                            tabular = true,
                        },
                    },
                    -- Blank: placed while arranging on a machine that says
                    -- neither.
                    g.box {
                        overlay = true,
                        attach = "corner",
                        present = function() return not present() end,
                        width = o.width,
                        height = o.height,
                        align = "center",
                        justify = "center",
                        g.text {
                            text = "No fan or temperature sensor",
                            color = theme.text_faint,
                            font = typography.technical,
                            size = function() return m().font_secondary end,
                            wrap = true,
                            text_align = "center",
                            max_width = function() return o.width() - inset() * 2 end,
                        },
                    },
                }
            end,
        }
    end,
}
