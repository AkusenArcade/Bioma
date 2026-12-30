--!strict
-- A figure chosen on a slider, for a settings page: the slider and what it
-- stands at, written once the hand rests.
local g = require("@genoma")
local called = require("components/called")
local theme = require("core/theme")
local timing = require("core/timing")
local typography = require("core/typography")
local slider = require("components/slider")

local M = {}

-- `t`: value() (nil while not known), set(v), from, to, step, unit,
-- width(), metrics(), dimmed(), and `says(v)` for words in the figure's
-- place (nil for the figure).
function M.new(t: { [string]: any }): any
    local function m(): any return t.metrics() end
    local function f(): number return m().factor end
    local held = g.signal(nil :: number?)
    local timer: any = nil
    local function shown(): number?
        local h = held.value
        if h ~= nil then return h end
        return t.value()
    end
    local function figure(): number return 64 * f() end
    local function gap(): number return 12 * f() end
    local function said(): string
        local v = shown()
        if v == nil then return "—" end
        local words = if t.says then t.says(v) else nil
        if words then return words end
        local r = math.round(v * 10) / 10
        if r == 0 then r = 0 end -- not -0
        return tostring(r) .. t.unit
    end
    local name = called.new(t.name, "Amount")
    return called.keep(g.box {
        width = t.width,
        height = function() return 28 * f() end,
        direction = "row",
        align = "center",
        gap = gap,
        slider.new {
            name = name.read,
            says = said,
            width = function() return t.width() - figure() - gap() end,
            factor = f,
            dimmed = t.dimmed,
            value = function()
                local v = shown()
                return if v then (v - t.from) / (t.to - t.from) else 0
            end,
            on_move = function(fraction: number)
                local v = math.round((t.from + fraction * (t.to - t.from)) / t.step) * t.step
                held.value = v
                if timer then timer:stop() end
                timer = g.after(timing.seconds.debounce, function()
                    timer = nil
                    t.set(v)
                    g.after(1.2, function()
                        if timer == nil and g.untracked(function() return held.value end) == v then held.value = nil end
                    end)
                end)
            end,
        },
        g.box {
            width = figure,
            justify = "end",
            g.text {
                text = said,
                color = theme.text,
                font = typography.technical,
                size = function() return m().font_secondary end,
                tabular = true,
            },
        },
    }, name)
end

return M
