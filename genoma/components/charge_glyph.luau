--!strict
-- A device whose battery is low: its own glyph, lit from the left as far
-- as the charge goes and faint beyond it, in the alert colour — the
-- battery's direction, as in the vitals (STYLE_GUIDE, domains). The extent
-- runs over the drawing, not over its 24-unit square: a mouse is narrow,
-- and a fifth of the square would be empty air beside it.
local g = require("@genoma")
local theme = require("core/theme")

local M = {}

-- Where each drawing begins and ends, stroke included, in its 24 units
-- (assets/icons).
local EXTENT: { [string]: { number } } = {
    headphones = { 2.45, 21.55 },
    mouse = { 6.25, 17.75 },
    keyboard = { 2, 22 },
    phone = { 6, 18 },
    ["action-game"] = { 1.75, 22.25 },
    ["wireless-link"] = { 3.25, 20.75 },
}
local FAINT = 0.4

-- `t`: icon(), size(), level() (0…1).
function M.new(t: { [string]: any }): any
    local function drawing(opacity: number): any
        return g.icon {
            overlay = true,
            attach = "corner",
            width = t.size,
            height = t.size,
            icon = t.icon,
            opacity = opacity,
            gradient_top = function() return theme.gradient_top(theme.alert()) end,
            gradient_bottom = function() return theme.gradient_bottom(theme.alert()) end,
        }
    end
    return g.box {
        width = t.size,
        height = t.size,
        drawing(FAINT),
        g.box {
            overlay = true,
            attach = "corner",
            width = function()
                local span = EXTENT[t.icon()] or { 0, 24 }
                return t.size() * (span[1] + (span[2] - span[1]) * math.clamp(t.level(), 0, 1)) / 24
            end,
            height = t.size,
            clip = true,
            transition = { width = "transition" },
            drawing(1),
        },
    }
end

return M
