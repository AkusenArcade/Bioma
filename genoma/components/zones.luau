--!strict
-- How a workspace is divided into zones, drawn small: each zone where it
-- stands, the main one lit.
local g = require("@genoma")
local theme = require("core/theme")
local colour = require("core/colour")

local M = {}

-- Each zone's part of the whole, { x, y, w, h, main }, from 0 to 1.
-- `screen`: its size in pixels, for a zone of so many.
function M.parts(preset: any, screen: { w: number, h: number }): { any }
    local out = {}
    local function lay(split: string?, zones: { any }, x: number, y: number, w: number, h: number)
        local rows = split == "rows"
        local length = if rows then h else w
        local whole = if rows then screen.h else screen.w
        local fixed, shares = 0, 0
        local function pixels(z: any): number?
            local n = if type(z.size) == "string" then tonumber((string.gsub(z.size, "px$", ""))) else nil
            return if n then n / math.max(1, whole) else nil
        end
        for _, z in zones do
            local px = pixels(z)
            if px then fixed += px else shares += (z.size or 1) end
        end
        -- As Stroma: what is shared keeps a tenth.
        local most = if shares > 0 then length * 0.9 else length
        local k = if fixed > most then most / fixed else 1
        local at = 0
        for _, z in zones do
            local px = pixels(z)
            local len = if px then px * k else (length - math.min(fixed, most)) * (z.size or 1) / math.max(shares, 1e-6)
            local zx, zy = if rows then x else x + at, if rows then y + at else y
            local zw, zh = if rows then w else len, if rows then len else h
            if z.zones and #z.zones > 0 then
                lay(z.split, z.zones, zx, zy, zw, zh)
            else
                table.insert(out, { x = zx, y = zy, w = zw, h = zh, main = z.main == true })
            end
            at += len
        end
    end
    lay(preset.split, preset.zones or {}, 0, 0, 1, 1)
    local any = false
    for _, p in out do any = any or p.main end
    if not any and out[1] then out[1].main = true end
    return out
end

-- `t`: parts, width(), height(), gap(), radius(), lit() while it is the
-- one in use.
function M.new(t: { [string]: any }): any
    local node: { [any]: any } = { width = t.width, height = t.height }
    for _, p in t.parts do
        table.insert(node, g.capsule {
            overlay = true,
            attach = "corner",
            offset_x = function() return p.x * t.width() + t.gap() / 2 end,
            offset_y = function() return p.y * t.height() + t.gap() / 2 end,
            width = function() return math.max(1, p.w * t.width() - t.gap()) end,
            height = function() return math.max(1, p.h * t.height() - t.gap()) end,
            radius = function() return math.min(t.radius(), p.w * t.width() / 4) end,
            fill = function()
                local ink = if t.lit() then theme.primary() else theme.text()
                return colour.alpha(ink, if p.main then (if t.lit() then 0.75 else 0.32) else (if t.lit() then 0.3 else 0.13))
            end,
            rim_top = "#00000000",
            rim_bottom = "#00000000",
            transition = { fill = "colour" },
        })
    end
    return g.box(node)
end

return M
