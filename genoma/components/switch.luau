--!strict
-- A switch (components/Switch.qml): off, a well with a knob in the faint
-- text; on, the primary's light with a knob in the background colour, the
-- knob travelling between them.
local g = require("@genoma")
local called = require("components/called")
local theme = require("core/theme")
local colour = require("core/colour")
local metrics_mod = require("core/metrics")
local timing = require("core/timing")

local M = {}

-- `t`: on(), factor(), on_toggle(on), settling() for a change on its way
-- (a radio powering up): faint and deaf until it has arrived, and dimmed()
-- for one that cannot be moved now (the last monitor on): fainter, and
-- deaf, as a dimmed option in a segmented control.
function M.new(t: { [string]: any }): any
    local function f(): number return t.factor() end
    local function w(): number return 42 * f() end
    local function h(): number return 24 * f() end
    local function knob(): number return 16 * f() end
    local function inset(): number return (h() - knob()) / 2 end
    local name = called.new(t.name, "Switch")
    return called.keep(g.capsule {
        role = "switch",
        name = name.read,
        checked = t.on,
        disabled = t.dimmed,
        width = w,
        height = h,
        radius = function() return metrics_mod.shaped(h() / 2) end,
        fill = function()
            return if t.on() then theme.gradient_top(theme.primary())
                else colour.alpha(theme.lift(theme.background(), -0.01), 0.9)
        end,
        fill_bottom = function()
            return if t.on() then theme.gradient_bottom(theme.primary())
                else colour.alpha(theme.lift(theme.background(), -0.01), 0.9)
        end,
        rim_top = function() return if t.on() then "#00000000" else theme.control_edge() end,
        rim_bottom = function() return if t.on() then "#00000000" else theme.control_edge() end,
        opacity = function()
            if t.dimmed and t.dimmed() then return 0.45 end
            return if t.settling and t.settling() then 0.6 else 1
        end,
        on_click = function()
            if t.settling and g.untracked(t.settling) then return end
            if t.dimmed and g.untracked(t.dimmed) then return end
            t.on_toggle(not g.untracked(t.on))
        end,
        transition = { fill = "transition", fill_bottom = "transition", rim_top = "transition", rim_bottom = "transition", opacity = "transition" },
        g.capsule {
            overlay = true,
            attach = "corner",
            width = knob,
            height = knob,
            radius = function() return metrics_mod.shaped(knob() / 2) end,
            offset_x = function() return if t.on() then w() - knob() - inset() else inset() end,
            offset_y = inset,
            fill = function() return if t.on() then theme.background() else colour.alpha(theme.text(), 0.45) end,
            -- The knob hops across and settles (core/timing.luau, motion).
            transition = { offset_x = function() return timing.motion("hop", "transition") end, fill = "transition" },
        },
    }, name)
end

return M
