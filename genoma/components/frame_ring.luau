--!strict
-- The game session's ring (docs/design/CELLS.md §24): the vitals' ring
-- family, open where the game falls short of the monitor. Its arc is the
-- frames shown over the refresh, from twelve o'clock clockwise; a game held
-- at the refresh closes it. Each second that held a stutter kinks it once
-- near its head, out and back: the stutters are seen as they come, and a
-- steady game is a still ring.
--
-- One outline of a fixed number of points, so the arc's growth and the
-- kink are both one shape morphing into the next.
local g = require("@genoma")
local performance = require("core/performance")
local theme = require("core/theme")
local timing = require("core/timing")

local M = {}

local POINTS = 48

-- `t`: size(), arc() (0…1), jolts() (counted up per stutter), load()
-- (0…1, the colour), present().
function M.new(t: { [string]: any }): any
    local function unit(): number return t.size() / 64 end
    local function radius(): number return 24 * unit() end
    local function stroke(): number return math.max(1, 1.5 * unit()) end
    local function base(): string return theme.state_for(t.load()) end

    local kink = g.signal(0)
    local kinking = g.signal(false)
    g.watch(t.jolts, function()
        if performance.still() then return end
        kinking.value = true
        kink.value = 1
        g.after(timing.seconds.jolt, function()
            kink.value = 0
            g.after(timing.seconds.jolt, function() kinking.value = false end)
        end)
    end)

    local function outline(): string
        local c = t.size() / 2
        local r = radius()
        local arc = math.clamp(t.arc(), 0.002, 1)
        local sweep = arc * 2 * math.pi
        local bump = kink.value * 3 * unit()
        local parts = table.create(POINTS + 1, "")
        for i = 0, POINTS do
            local a = sweep * i / POINTS
            -- The kink stands near the head of the arc, a tenth of the
            -- circle wide.
            local from_head = (sweep - a) / (2 * math.pi)
            local k = math.exp(-(from_head * 10) ^ 2)
            local rr = r + bump * k
            local x = c + math.sin(a) * rr
            local y = c - math.cos(a) * rr
            parts[i + 1] = string.format("%s%.2f %.2f", if i == 0 then "M" else "L", x, y)
        end
        return table.concat(parts, " ")
    end

    return g.box {
        width = t.size,
        height = t.size,
        present = t.present,
        justify = "center",
        align = "center",
        -- The track: the whole circle, faint.
        g.capsule {
            overlay = true,
            width = function() return 2 * radius() + stroke() end,
            height = function() return 2 * radius() + stroke() end,
            stroke = stroke,
            rim_top = theme.line,
            rim_bottom = theme.line,
            transition = { rim_top = "theme", rim_bottom = "theme" },
        },
        g.path {
            overlay = true,
            width = t.size,
            height = t.size,
            d = outline,
            stroke = stroke,
            color = function() return theme.gradient_top(base()) end,
            cap = "round",
            join = "round",
            transition = {
                d = function() return if kinking.value then "jolt" else "reflow" end,
                color = "theme",
            },
        },
    }
end

return M
