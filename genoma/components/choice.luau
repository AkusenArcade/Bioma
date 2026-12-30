--!strict
-- A choice in a question (components/Choice.qml): Cancel, Close. Outlined
-- in the line colour when plain; filled with the primary's light, or the
-- alert's for one that cannot be undone.
local g = require("@genoma")
local theme = require("core/theme")
local colour = require("core/colour")
local typography = require("core/typography")
local metrics_mod = require("core/metrics")

local M = {}

-- `t`: label, kind ("plain" | "primary" | "alert"), metrics(), on_click(),
-- marked() (the keyboard's mark is on it), dimmed(), name when the label
-- alone does not say what it does, chosen: filled is on, plain is off.
function M.new(t: { [string]: any }): any
    -- The kind may change while it is shown: DELETE turning DELETE? asks in
    -- the alert's colour.
    local function kind(): string
        local k = t.kind
        if type(k) == "function" then return k() end
        return k or "plain"
    end
    local function filled(): boolean return kind() ~= "plain" end
    local function f(): number return t.metrics().factor end
    local function size(): number return math.round(12 * f()) end
    local function base(): string return if kind() == "alert" then theme.alert() else theme.primary() end
    local function height(): number return 26 * f() end
    return g.capsule {
        role = "button",
        id = t.id,
        name = t.name or t.label,
        checked = if t.chosen then filled else nil,
        disabled = t.dimmed,
        height = height,
        padding_x = function() return 12 * f() end,
        radius = function() return metrics_mod.radius_for(height(), t.metrics()) end,
        align = "center",
        justify = "center",
        fill = function()
            if filled() then return theme.gradient_top(base()) end
            return if t.marked and t.marked() then theme.selection() else "#00000000"
        end,
        fill_bottom = function() return if filled() then theme.gradient_bottom(base()) else "#00000000" end,
        rim_top = function() return if filled() then "#00000000" else theme.control_edge() end,
        rim_bottom = function() return if filled() then "#00000000" else theme.control_edge() end,
        -- Dimmed: shown, so what it would do is seen, but deaf.
        opacity = function() return if t.dimmed and t.dimmed() then 0.45 else 1 end,
        on_click = function()
            if t.dimmed and g.untracked(t.dimmed) then return end
            if t.on_click then t.on_click() end
        end,
        g.text {
            -- A command, so upper case, whoever wrote it: "Arrange" beside
            -- SAVE AS read as two kinds of button (Akusen, 2026-11-04,
            -- Piano UI 8). Options in a segmented control keep theirs.
            text = function()
                local label = if type(t.label) == "function" then t.label() else t.label
                return string.upper(label or "")
            end,
            font = typography.technical,
            size = size,
            weight = function() return if filled() then typography.weight_title else typography.weight_label end,
            tracking = 0.04,
            color = function() return if filled() then theme.background() else colour.alpha(theme.text(), 0.72) end,
        },
    }
end

return M
