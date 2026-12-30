--!strict
-- Drawing over the screen (services/drawing.luau), one surface per monitor:
-- a sheet nothing shows of but what is drawn on it, and the tools in one
-- capsule low in the middle, where the on-screen display stands. While it is
-- there it takes the pointer and the keyboard: what is under stays as it is,
-- seen and not reached. Escape clears it all and leaves; Backspace or Ctrl+Z
-- takes the last mark back; 1 to 5 pick the tool, F freezes the screen under
-- the drawing or lets it go on. The right button leaves too. While a text is being written the keys are its own: Return keeps it, as
-- a press elsewhere or another tool does, and Escape drops that text alone.
--
-- Each mark carries a dark edge as wide as a hair, so it reads over a white
-- page as over a dark one; the marker, which is seen through, has none.
local g = require("@genoma")
local colour = require("core/colour")
local config = require("core/config")
local metrics_mod = require("core/metrics")
local performance = require("core/performance")
local theme = require("core/theme")
local timing = require("core/timing")
local typography = require("core/typography")
local segmented = require("components/segmented")
local capture = require("services/capture")
local drawing = require("services/drawing")

local M = {}

local LEFT, RIGHT = 272, 273
local CLEAR = "#00000000"
local EDGE = "#00000059"
-- Under a text, in the edge's place.
local SHADE = "#000000b3"

local function n(v: number): string return string.format("%.1f", v) end

-- A hand's points as one line, curved through the middles.
local function line(p: { number }): string
    local out = { "M" .. n(p[1]) .. " " .. n(p[2]) }
    if #p == 2 then table.insert(out, "L" .. n(p[1] + 0.1) .. " " .. n(p[2])) end
    for i = 3, #p - 1, 2 do
        local last = i + 2 > #p
        local mx = if last then p[i] else (p[i] + p[i + 2]) / 2
        local my = if last then p[i + 1] else (p[i + 1] + p[i + 3]) / 2
        table.insert(out, "Q" .. n(p[i]) .. " " .. n(p[i + 1]) .. " " .. n(mx) .. " " .. n(my))
    end
    return table.concat(out, " ")
end

-- A shaft widening into its head.
local function arrow(p: { number }, w: number): string
    if #p < 4 then return "" end
    local x1, y1, x2, y2 = p[1], p[2], p[3], p[4]
    local length = math.sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2)
    if length < 1 then return "" end
    local ux, uy = (x2 - x1) / length, (y2 - y1) / length
    local head = math.min(w * 4.2, length)
    local neck = length - head * 0.86
    local function at(along: number, across: number): string
        return n(x1 + ux * along - uy * across) .. " " .. n(y1 + uy * along + ux * across)
    end
    return "M" .. at(0, w * 0.22) .. " L" .. at(neck, w * 0.55) .. " L" .. at(length - head, head * 0.46)
        .. " L" .. at(length, 0) .. " L" .. at(length - head, -head * 0.46) .. " L" .. at(neck, -w * 0.55)
        .. " L" .. at(0, -w * 0.22) .. " Z"
end

local function frame(p: { number }): string
    if #p < 4 then return "" end
    local x1, y1, x2, y2 = math.min(p[1], p[3]), math.min(p[2], p[4]), math.max(p[1], p[3]), math.max(p[2], p[4])
    return `M{n(x1)} {n(y1)} L{n(x2)} {n(y1)} L{n(x2)} {n(y2)} L{n(x1)} {n(y2)} Z`
end

local function ink(role: string): string
    return if role == "secondary" then theme.secondary()
        elseif role == "alert" then theme.alert()
        elseif role == "text" then theme.text()
        else theme.primary()
end

-- A text begins where it was pressed, its first line's middle at the pointer;
-- too near the right edge for a word, further left.
local LETTER, LINE = 34, 1.3
local LOWER = 2
local function text_x(x: number, f: number, width: number): number
    return math.max(0, math.min(x, width - 220 * f))
end
local function text_y(y: number, f: number, height: number): number
    return math.clamp(y - LETTER * LINE * f / 2, 0, math.max(0, height - LETTER * LINE * f))
end

-- A mark as it is now; none draws nothing.
local function drawn(mark: () -> drawing.Mark?, f: number, size: { width: number, height: number }): any
    local function tool(): string local m = mark() return if m then m.tool else "" end
    local function d(): string
        local m = mark()
        if not m or m.tool == "text" then return "" end
        if m.tool == "arrow" then return arrow(m.points, 7 * f) end
        if m.tool == "rect" then return frame(m.points) end
        return line(m.points)
    end
    local function paint(): string local m = mark() return if m then ink(m.colour) else CLEAR end
    local function wide(): number return if tool() == "marker" then 22 * f elseif tool() == "arrow" then 0 else 4.5 * f end
    local function stroke_of(present: () -> boolean, color: () -> string, more: number): any
        return g.path {
            overlay = true, attach = "corner", width = 1, height = 1,
            present = present,
            d = d,
            fill = function() return if tool() == "arrow" and more == 0 then color() else CLEAR end,
            color = color,
            stroke = function() return wide() + more end,
            join = "round",
            cap = "round",
        }
    end
    return g.box {
        overlay = true, attach = "corner", width = 1, height = 1,
        stroke_of(function() return tool() ~= "" and tool() ~= "marker" and tool() ~= "text" end, function() return EDGE end, 2.5 * f),
        stroke_of(function() return tool() ~= "" and tool() ~= "marker" and tool() ~= "text" end, paint, 0),
        -- The marker drawn whole and then seen through, as one thing: a line
        -- faded by itself shows darker wherever its own edges meet.
        g.box {
            overlay = true, attach = "corner", width = size.width, height = size.height,
            present = function() return tool() == "marker" end,
            isolate = true,
            opacity = 0.42,
            stroke_of(function() return tool() == "marker" end, paint, 0),
        },
        g.text {
            overlay = true, attach = "corner",
            present = function() return tool() == "text" end,
            offset_x = function() local m = mark() return if m then text_x(m.points[1], f, size.width) else 0 end,
            -- Where the field had it: no jump as it is kept.
            offset_y = function() local m = mark() return if m then text_y(m.points[2], f, size.height) + LOWER * f else 0 end,
            max_width = function()
                local m = mark()
                return if m then size.width - text_x(m.points[1], f, size.width) - 8 * f else 0
            end,
            wrap = true,
            font = typography.expressive,
            weight = 600,
            size = LETTER * f,
            color = paint,
            shadow = SHADE,
            shadow_blur = 4 * f,
            text = function() local m = mark() return if m and m.text then m.text else "" end,
        },
    }
end

function M.node(output: string, size: { width: number, height: number }): any
    local m = metrics_mod.step("normal")
    local f = m.factor
    local function here(): boolean return drawing.output() == output end
    -- Not while the screen is being photographed.
    local function seen(): boolean return not drawing.aside() end
    local function taking(): boolean return here() and drawing.taking() end
    -- The monitor gone with what is drawn on it.
    g.cleanup(function()
        if g.untracked(here) then drawing.finish() end
    end)

    -- ---- The tools -----------------------------------------------------------------

    local height, side, gap = 56 * f, 14 * f, 14 * f
    local disc, disc_gap, button = 22 * f, 10 * f, 32 * f
    local tool_size, tool_padding = 18 * f, 11 * f
    local tools_width = #drawing.TOOLS * (tool_size + tool_padding * 2) + (#drawing.TOOLS - 1) * 2 * f + 6 * f
    local colours_width = #drawing.COLOURS * disc + (#drawing.COLOURS - 1) * disc_gap
    local full = side * 2 + tools_width + colours_width + button * 3 + 8 * f + gap * 2

    local cx, cy = size.width / 2, size.height - 3 * m.cell_height - 44 * f
    local function width(): number return if here() then full else 0 end
    local function tall(): number return if here() then height else 0 end
    local function grow(): string return if here() then timing.motion("land", "open") else "close" end

    local function colour_well(role: string): any
        local function chosen(): boolean return drawing.colour() == role end
        return g.capsule {
            role = "radio",
            name = string.upper(string.sub(role, 1, 1)) .. string.sub(role, 2) .. " colour",
            checked = chosen,
            width = disc,
            height = disc,
            align = "center",
            justify = "center",
            fill = CLEAR,
            rim_top = function() return if chosen() then ink(role) else CLEAR end,
            rim_bottom = function() return if chosen() then ink(role) else CLEAR end,
            stroke = 1.5,
            on_click = function() drawing.set_colour(role) end,
            g.capsule {
                width = function() return if chosen() then disc - 8 * f else disc - 4 * f end,
                height = function() return if chosen() then disc - 8 * f else disc - 4 * f end,
                transition = { width = "transition", height = "transition" },
                fill = function() return theme.gradient_top(ink(role)) end,
                fill_bottom = function() return theme.gradient_bottom(ink(role)) end,
                rim_top = CLEAR,
                rim_bottom = CLEAR,
            },
        }
    end
    local function act(name: string, icon: string, usable: () -> boolean, on_click: () -> (), lit: (() -> boolean)?): any
        local over = g.signal(false)
        return g.capsule {
            role = "button",
            name = name,
            checked = lit,
            disabled = function() return not usable() end,
            width = button,
            height = button,
            align = "center",
            justify = "center",
            fill = function() return if (lit and lit()) or (over.value and usable()) then colour.alpha(theme.primary(), 0.13) else CLEAR end,
            rim_top = CLEAR,
            rim_bottom = CLEAR,
            transition = { fill = "transition" },
            on_hover = function(on: boolean) over.value = on end,
            on_click = function() if g.untracked(usable) then on_click() end end,
            g.icon {
                width = 18 * f,
                height = 18 * f,
                icon = icon,
                color = function()
                    return if lit and lit() then theme.primary() elseif usable() then theme.text_muted() else theme.text_faint()
                end,
            },
        }
    end

    local wells = {}
    for _, role in drawing.COLOURS do table.insert(wells, colour_well(role)) end

    return g.box {
        width = size.width,
        height = size.height,
        g.box {
            overlay = true,
            attach = "corner",
            width = size.width,
            height = size.height,
            present = here,
            -- The screen as it was, when it is frozen.
            g.image {
                overlay = true,
                attach = "corner",
                width = size.width,
                height = size.height,
                present = function() return drawing.picture() ~= "" end,
                src = drawing.picture,
                fit = "fill",
            },
            g.each {
                overlay = true,
                attach = "corner",
                width = size.width,
                height = size.height,
                present = seen,
                items = drawing.marks,
                key = function(mark: drawing.Mark) return mark.id end,
                row = function(mark: () -> drawing.Mark) return drawn(mark, f, size) end,
            },
            drawn(drawing.draft, f, size),
            -- The hand, over what is drawn: apart from it, so that it can go
            -- while a region is chosen and leave the drawing on the screen.
            g.box {
                overlay = true,
                attach = "corner",
                width = size.width,
                height = size.height,
                present = taking,
                catch = taking,
                cursor = function() return if drawing.tool() == "text" then "text" else "crosshair" end,
                on_press = function(which: number, x: number, y: number)
                    if which == RIGHT then drawing.finish() elseif which == LEFT then drawing.press(x, y) end
                end,
                on_drag = function(x: number, y: number)
                    drawing.drag(math.clamp(x, 0, size.width), math.clamp(y, 0, size.height))
                end,
                on_release = function(which: number) if which == LEFT then drawing.release() end end,
                on_key = function(name: string, _typed: string?, mods: any)
                    if g.untracked(drawing.typing) then
                        if name == "Escape" then drawing.drop_text() end
                    elseif name == "Escape" then
                        drawing.finish()
                    elseif name == "BackSpace" or (string.lower(name) == "z" and mods and mods.ctrl) then
                        drawing.undo()
                    else
                        local tool = drawing.TOOLS[tonumber(name) or 0]
                        if tool then
                            drawing.set_tool(tool.key)
                        elseif string.lower(name) == "f" then
                            drawing.toggle_freeze()
                        end
                    end
                end,
                g.box {
                    overlay = true,
                    attach = "corner",
                    present = function() return drawing.typing() ~= nil end,
                    offset_x = function() local at = drawing.typing() return if at then text_x(at.x, f, size.width) else 0 end,
                    offset_y = function() local at = drawing.typing() return if at then text_y(at.y, f, size.height) else 0 end,
                    height = LETTER * LINE * f,
                    align = "center",
                    cursor = "text",
                    -- On the text, not on the sheet: it is not a new one.
                    on_press = function(which: number) if which == RIGHT then drawing.finish() end end,
                    g.field {
                        width = function()
                            local at = drawing.typing()
                            return if at then size.width - text_x(at.x, f, size.width) - 8 * f else 0
                        end,
                        font = typography.expressive,
                        weight = 600,
                        size = LETTER * f,
                        color = function() return ink(drawing.colour()) end,
                        caret_color = function() return ink(drawing.colour()) end,
                        shadow = SHADE,
                        shadow_blur = 4 * f,
                        focused = function() return drawing.typing() ~= nil end,
                        text = drawing.typed,
                        on_change = drawing.type_text,
                        on_submit = drawing.keep_text,
                    },
                },
            },
        },
        -- Beside the sheet, not on it: a press on a tool draws nothing.
        g.capsule {
            overlay = true,
            attach = "corner",
            present = function() return seen() and not capture.selecting() and not capture.clearing() end,
            offset_x = function() return cx - width() / 2 end,
            offset_y = function() return cy - tall() / 2 end,
            width = width,
            height = tall,
            radius = function() return metrics_mod.radius_for(height, m) end,
            opacity = function() return if here() then 1 else 0 end,
            transition = { offset_x = grow, offset_y = grow, width = grow, height = grow, opacity = "depart" },
            blur = performance.blurred,
            fill = function() return colour.alpha(theme.cell(), config.get("cell.opacity", 0.72)) end,
            rim_top = theme.rim,
            rim_bottom = theme.line,
            clip = true,
            padding_x = side,
            direction = "row",
            align = "center",
            justify = "start",
            cursor = "default",
            -- Between two tools too.
            on_press = function() end,
            g.box {
                direction = "row",
                align = "center",
                gap = gap,
                opacity = function() return if here() then 1 else 0 end,
                transition = { opacity = function() return if here() then "content_enter" else "content_leave" end },
                segmented.new {
                    name = "Tool",
                    metrics = function() return m end,
                    options = function() return drawing.TOOLS end,
                    current = drawing.tool,
                    on_choose = drawing.set_tool,
                    button_height = function() return 32 * f end,
                    icon_size = function() return tool_size end,
                    icon_padding = function() return tool_padding end,
                },
                g.box { direction = "row", align = "center", gap = disc_gap, table.unpack(wells) },
                g.box {
                    direction = "row",
                    align = "center",
                    gap = 4 * f,
                    act("Freeze the screen", "draw-freeze", function() return true end, drawing.toggle_freeze, drawing.freezes),
                    act("Undo", "draw-undo", function() return #drawing.marks() > 0 or drawing.typing() ~= nil end, drawing.undo),
                    act("Close", "close", function() return true end, drawing.finish),
                },
            },
        },
    }
end

return M
