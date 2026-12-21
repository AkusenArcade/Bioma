--!strict
-- Bioma's own selection rectangle, one surface per monitor
-- (structure/SelectionSurface.qml at 11bb81e). PRD §9.6 asks for it rather
-- than slurp: the selector covers the whole desktop, the largest surface
-- Bioma ever draws, and another program's rectangle there is another shell
-- for as long as it is up. Only the selection is drawn here, over the
-- screen as the capture service froze it; grim took the picture, and the
-- recorder still takes its own.
--
-- It is there only while the capture service asks for a region, and holds
-- the keyboard for exactly that long, because Escape has to mean cancel.
-- The surface sits over every exclusive zone (`above_zones`): inside what
-- the other surfaces leave, its origin would not be the output's, and the
-- region handed to grim would be that much off.
--
-- The last region drawn is offered again on its monitor (kept in
-- $XDG_STATE_HOME/bioma/last-region.json, Akusen's request 2026-12-21):
-- Enter or a click inside it takes it, a drag inside moves it, a press
-- outside draws a new one.
local g = require("@genoma")
local theme = require("core/theme")
local config = require("core/config")
local colour = require("core/colour")
local metrics_mod = require("core/metrics")
local typography = require("core/typography")
local paths = require("core/paths")
local capture = require("services/capture")
local monitors = require("services/monitors")

local M = {}

local VEIL = paths.root .. "/genoma/components/veil.wgsl"

-- Linux's button codes.
local LEFT, RIGHT = 272, 273

-- A rectangle too small to be meant is a click, and a click is how someone
-- changes their mind: it cancels rather than capturing four pixels.
local MINIMUM = 6

-- ---- The last region, offered again --------------------------------------------

local state_home = g.env("XDG_STATE_HOME") or ((g.env("HOME") or "") .. "/.local/state")
local LAST_DIR = state_home .. "/bioma"
local last_file = g.file { path = LAST_DIR .. "/last-region.json", watch = false }

-- { output, x, y, width, height }, in the monitor's own logical units.
local function read_last(): { [string]: any }?
    local ok, parsed = pcall(function()
        local text = last_file:read()
        return if text and text ~= "" then g.parse_json(text) else nil
    end)
    if not ok or type(parsed) ~= "table" then return nil end
    for _, key in { "x", "y", "width", "height" } do
        if type(parsed[key]) ~= "number" then return nil end
    end
    return if type(parsed.output) == "string" then parsed else nil
end
local last = read_last()

local function remember(output: string, x: number, y: number, w: number, h: number)
    last = { output = output, x = x, y = y, width = w, height = h }
    local text = g.to_json(last)
    g.process {
        command = { "mkdir", "-p", LAST_DIR },
        on_exit = function() pcall(function() last_file:write(text) end) end,
    }
end

-- Each monitor's way to take the region it offers: Enter reaches the
-- selection surface holding the keyboard, which may be another monitor's
-- than the one the region is offered on.
local takers: { [string]: () -> boolean } = {}

function M.node(output: string, size: { width: number, height: number }): any
    local m = metrics_mod.step("normal")
    local anchor = g.signal({ x = 0, y = 0 })
    local pointer = g.signal({ x = 0, y = 0 })
    local drawing = g.signal(false)
    -- The last region, offered: shown as drawn, taken by Enter or a click.
    local offered = g.signal(false)
    -- Moving it: where the press was, and how far it has gone.
    local moving = g.signal(false)
    local grip = { x = 0, y = 0, from_x = 0, from_y = 0, ax = 0, ay = 0, px = 0, py = 0 }
    local inside = g.signal(false)

    -- Choosing a whole screen instead of drawing: the one under the pointer
    -- lights whole, a press picks it.
    local function picking(): boolean return capture.choosing() == "screen" end
    -- A spot, for its colour: no veil, a press is the choice.
    local function pointing(): boolean return capture.choosing() == "point" end
    local hovered = g.signal(false)
    local function screen_lit(): boolean return picking() and hovered.value end

    -- Each selection starts from nothing, or from the last region drawn on
    -- this monitor when it still fits.
    g.watch(capture.selecting, function(on: boolean)
        drawing.value = false
        moving.value = false
        local l = last
        local fits = on and l ~= nil and l.output == output
            and l.width >= MINIMUM and l.height >= MINIMUM
            and l.x >= 0 and l.y >= 0 and l.x + l.width <= size.width + 0.5 and l.y + l.height <= size.height + 0.5
        local region_mode = g.untracked(function() return not picking() and not pointing() end)
        if fits and region_mode and l then
            anchor.value = { x = l.x, y = l.y }
            pointer.value = { x = l.x + l.width, y = l.y + l.height }
            offered.value = true
        else
            offered.value = false
        end
    end)
    local function shown(): boolean return drawing.value or offered.value end

    local function sel(): (number, number, number, number)
        local a, p = anchor.value, pointer.value
        return math.min(a.x, p.x), math.min(a.y, p.y), math.abs(p.x - a.x), math.abs(p.y - a.y)
    end
    local function sel_x(): number local x = sel() return x end
    local function sel_y(): number local _, y = sel() return y end
    local function sel_w(): number local _, _, w = sel() return w end
    local function sel_h(): number local _, _, _, h = sel() return h end
    -- The selection now, untracked: g.untracked gives back one value, so
    -- the four come through a table.
    local function sel_now(): (number, number, number, number)
        local r = g.untracked(function() return { sel() } end)
        return r[1], r[2], r[3], r[4]
    end

    -- One radius for the hole and the border round it.
    local function corner(): number
        return math.min(m.radius_well, math.min(sel_w(), sel_h()) / 2)
    end

    -- The region in the compositor's coordinates, where this surface's
    -- origin sits on the layout: the string slurp printed.
    local function region(): string
        local o = g.untracked(function() return monitors.output_of(output) end)
        local ox, oy = if o then o.x else 0, if o then o.y else 0
        local a, p = g.untracked(function() return anchor.value end), g.untracked(function() return pointer.value end)
        local x, y = math.min(a.x, p.x), math.min(a.y, p.y)
        local w, h = math.abs(p.x - a.x), math.abs(p.y - a.y)
        return string.format("%d,%d %dx%d", math.floor(ox + x + 0.5), math.floor(oy + y + 0.5),
            math.floor(w + 0.5), math.floor(h + 0.5))
    end

    -- The region offered here taken, if one is: true when it was.
    local function take(): boolean
        if not g.untracked(function() return offered.value end) then return false end
        offered.value = false
        local x, y, w, h = sel_now()
        remember(output, x, y, w, h)
        capture.region_chosen(region())
        return true
    end
    takers[output] = take
    g.cleanup(function()
        if takers[output] == take then takers[output] = nil end
    end)

    local veil_values = g.computed(function(): { number }
        local c = colour.parse(colour.alpha(theme.background(), 0.45))
        if pointing() then return { 0, 0, 0, 0, 0, c.r, c.g, c.b, 0 } end
        if picking() then
            if hovered.value then return { 0, 0, size.width, size.height, 0, c.r, c.g, c.b, c.a } end
            return { 0, 0, 0, 0, 0, c.r, c.g, c.b, c.a }
        end
        local x, y, w, h = sel()
        if not shown() then w, h = 0, 0 end
        return { x, y, w, h, corner(), c.r, c.g, c.b, c.a }
    end)

    local readout_pad = 8 * m.factor
    local readout_height = 26 * m.factor
    local function figure(): string
        local size_words = string.format("%d × %d", math.floor(sel_w() + 0.5), math.floor(sel_h() + 0.5))
        return if offered.value and not moving.value then size_words .. " · ENTER" else size_words
    end
    local function readout_width(): number
        return g.text_width {
            text = figure(), font = typography.technical(), size = m.font_meta,
            weight = typography.weight_secondary, tabular = true,
        } + readout_pad * 2
    end
    -- Inside the rectangle when there is room, under it when there is not:
    -- it never covers the edge being drawn.
    local function below(): boolean return sel_h() < 48 * m.factor end

    return g.box {
        width = size.width,
        height = size.height,
        g.box {
            overlay = true,
            attach = "corner",
            width = size.width,
            height = size.height,
            present = capture.selecting,
            catch = capture.selecting,
            cursor = function()
                if picking() then return "pointer" end
                if moving.value then return "grabbing" end
                return if offered.value and inside.value then "grab" else "crosshair"
            end,
            on_hover = function(on: boolean) hovered.value = on end,
            on_move = function(x: number, y: number)
                local sx, sy, sw, sh = sel_now()
                local now = x >= sx and x <= sx + sw and y >= sy and y <= sy + sh
                if now ~= g.untracked(function() return inside.value end) then inside.value = now end
            end,
            on_press = function(button: number, x: number, y: number)
                if button == RIGHT then
                    capture.cancel_selection()
                    return
                end
                if button ~= LEFT then return end
                if g.untracked(picking) then
                    capture.screen_chosen(output)
                    return
                end
                if g.untracked(pointing) then
                    capture.point_chosen(output, x, y)
                    return
                end
                -- Inside the region offered: held, it moves; let go where it
                -- was pressed, it is taken.
                if g.untracked(function() return offered.value end) then
                    local sx, sy, sw, sh = sel_now()
                    if x >= sx and x <= sx + sw and y >= sy and y <= sy + sh then
                        local a, p = g.untracked(function() return anchor.value end), g.untracked(function() return pointer.value end)
                        grip = { x = x, y = y, from_x = x, from_y = y, ax = a.x, ay = a.y, px = p.x, py = p.y }
                        moving.value = true
                        return
                    end
                    offered.value = false
                end
                anchor.value = { x = x, y = y }
                pointer.value = { x = x, y = y }
                drawing.value = true
            end,
            on_drag = function(x: number, y: number)
                if moving.value then
                    -- The press's own frame: kept whole on the monitor.
                    local left, top = math.min(grip.ax, grip.px), math.min(grip.ay, grip.py)
                    local w, h = math.abs(grip.px - grip.ax), math.abs(grip.py - grip.ay)
                    local dx = math.clamp(x - grip.from_x, -left, size.width - w - left)
                    local dy = math.clamp(y - grip.from_y, -top, size.height - h - top)
                    grip.x, grip.y = x, y
                    anchor.value = { x = grip.ax + dx, y = grip.ay + dy }
                    pointer.value = { x = grip.px + dx, y = grip.py + dy }
                    return
                end
                if not drawing.value then return end
                pointer.value = { x = math.clamp(x, 0, size.width), y = math.clamp(y, 0, size.height) }
            end,
            on_release = function(button: number)
                if button == LEFT and g.untracked(function() return moving.value end) then
                    moving.value = false
                    local moved = math.abs(grip.x - grip.from_x) + math.abs(grip.y - grip.from_y)
                    if moved < MINIMUM then
                        offered.value = false
                        remember(output, g.untracked(sel_x), g.untracked(sel_y), g.untracked(sel_w), g.untracked(sel_h))
                        capture.region_chosen(region())
                    end
                    return
                end
                if button ~= LEFT or not g.untracked(function() return drawing.value end) then return end
                drawing.value = false
                -- g.untracked gives back one value.
                local w, h = g.untracked(sel_w), g.untracked(sel_h)
                if w < MINIMUM or h < MINIMUM then
                    capture.cancel_selection()
                    return
                end
                remember(output, g.untracked(sel_x), g.untracked(sel_y), w, h)
                capture.region_chosen(region())
            end,
            on_key = function(name: string)
                if name == "Escape" then capture.cancel_selection() end
                if name == "Return" or name == "KP_Enter" then
                    if take() then return end
                    for _, other in takers do
                        if other() then return end
                    end
                end
            end,

            -- The screen as it was when the region was asked for: nothing
            -- under the selection moves, or goes, while it is drawn.
            g.image {
                overlay = true,
                attach = "corner",
                width = size.width,
                height = size.height,
                present = function() return capture.frozen(output) ~= nil end,
                src = function() return capture.frozen(output) or "" end,
                fit = "fill",
            },

            g.shader {
                overlay = true,
                attach = "corner",
                src = VEIL,
                width = size.width,
                height = size.height,
                values = function() return veil_values.value end,
                follow = 0,
            },

            -- The same lit border every surface in the shell carries: the
            -- rectangle is Bioma's, and says so the one way every shape does.
            g.capsule {
                overlay = true,
                attach = "corner",
                present = shown,
                offset_x = sel_x,
                offset_y = sel_y,
                width = sel_w,
                height = sel_h,
                radius = corner,
                fill = "#00000000",
                rim_top = theme.rim,
                rim_bottom = theme.line,
            },
            -- A screen picked whole: its edge lit, and its name and size in
            -- the middle of it.
            g.capsule {
                overlay = true,
                attach = "corner",
                present = screen_lit,
                width = size.width,
                height = size.height,
                radius = 0,
                fill = "#00000000",
                rim_top = theme.rim,
                rim_bottom = theme.line,
            },
            g.box {
                overlay = true,
                attach = "corner",
                present = screen_lit,
                width = size.width,
                height = size.height,
                align = "center",
                justify = "center",
                g.capsule {
                    height = readout_height,
                    padding_x = readout_pad * 1.5,
                    radius = function() return metrics_mod.radius_for(readout_height, m) end,
                    fill = function() return colour.alpha(theme.cell(), config.get("cell.opacity", 0.72)) end,
                    rim_top = "#00000000",
                    rim_bottom = "#00000000",
                    align = "center",
                    justify = "center",
                    g.text {
                        text = function()
                            return string.format("%s · %d × %d", output, math.floor(size.width + 0.5), math.floor(size.height + 0.5))
                        end,
                        font = typography.technical,
                        size = m.font_meta,
                        weight = typography.weight_secondary,
                        tabular = true,
                        color = theme.text,
                    },
                },
            },

            -- What the region is, in the technical voice, tabular so it does
            -- not dance while the pointer moves.
            g.capsule {
                overlay = true,
                attach = "corner",
                present = shown,
                offset_x = function() return sel_x() + math.max(0, sel_w() - readout_width() - readout_pad) end,
                offset_y = function()
                    return sel_y() + (if below() then sel_h() + readout_pad else sel_h() - readout_height - readout_pad)
                end,
                width = readout_width,
                height = readout_height,
                radius = function() return metrics_mod.radius_for(readout_height, m) end,
                fill = function() return colour.alpha(theme.cell(), config.get("cell.opacity", 0.72)) end,
                rim_top = "#00000000",
                rim_bottom = "#00000000",
                align = "center",
                justify = "center",
                g.text {
                    text = figure,
                    font = typography.technical,
                    size = m.font_meta,
                    weight = typography.weight_secondary,
                    tabular = true,
                    color = theme.text,
                },
            },
        },
    }
end

return M
