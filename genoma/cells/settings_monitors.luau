--!strict
-- Settings → Monitors (cells/settings/SettingsMonitors.qml at 11bb81e):
-- where the monitors are, relative to each other.
--
-- Each output is a rectangle drawn to scale, with its name and its mode on
-- two lines in the middle. Dragged and snapped, one below the other too:
-- while a rectangle moves, the edges and centres it could line up with
-- pull it in, and the line it has snapped to is drawn across the area (the
-- guide is the snap, there only while something is snapping). Let go and
-- the layout is written, the top-left monitor at the origin; the
-- rectangles are then drawn from what niri reports, not from where the
-- hand left them. Two monitors may not overlap, so a drop that overlaps
-- goes back.
--
-- Below the area, the chosen monitor in a well of its own, as every
-- settings page has them: its name and its power at the head, then its
-- settings in rows, labels on the left, controls ending on one right edge.
-- ROLE (the one focused at startup, niri's only notion of a primary) and
-- SCALE, chosen among the usual ones (and the one it runs at, when that is
-- another); ROTATION, how far it is turned clockwise (the transform that
-- turns the picture back; a mirrored one stays mirrored) and HDR where it
-- can be told; its COLOUR PROFILE, an ICC file imported here, named once
-- it is and switched off and on beside its name; then the REFRESH rates at its size and its VARIABLE
-- REFRESH, offered only where the monitor can. On demand waits for a
-- window rule that asks for it, and the row says so while none does;
-- GAMES puts Bioma's own rule for games in place, or takes it back. The
-- well is as tall whichever monitor is chosen, so the drawing keeps its
-- size. A monitor switched off stays in the drawing as an outline, and is
-- not dragged. With more than one there is MIRROR too: whose picture it
-- shows. One that mirrors is an outline that says so, where it will be when
-- it stops, and has nothing else to set.
local g = require("@genoma")
local called = require("components/called")
local formats = require("core/formats")
local colour = require("core/colour")
local metrics_mod = require("core/metrics")
local theme = require("core/theme")
local typography = require("core/typography")
local segmented = require("components/segmented")
local slider = require("components/slider")
local timing = require("core/timing")
local switch = require("components/switch")
local monitors = require("services/monitors")
local picker = require("services/picker")
local focus = require("structure/focus")
local place = require("cells/settings_place")
local page = require("components/page")

local M = {}

local CLEAR = "#00000000"

-- `t`: metrics(), width(), height(), keyed(handler).
function M.new(t: { [string]: any }): any
    local function m(): any return t.metrics() end
    local function f(): number return m().factor end
    local p = page.new(t)
    -- The chosen monitor's well, always as tall: the drawing above keeps
    -- its size whichever monitor is chosen, and whether it is on.
    local function row_height(): number return 28 * f() end
    local function row_gap(): number return m().gap_row end
    local function several(): boolean return #monitors.outputs() + #monitors.off() + #monitors.mirroring() > 1 end
    local function rows_height(): number
        local n = if several() then 7 else 6
        return row_height() * n + row_gap() * (n - 1)
    end
    local function footer_height(): number return p.inset() * 2 + p.header() + m().gap_row + rows_height() end
    -- Between the area and the well under it: the well is the chosen
    -- monitor's, not the drawing's.
    local function footer_gap(): number return 14 * f() end
    local function margin(): number return 36 * f() end
    local function snap_distance(): number return 12 * f() end
    local function area_width(): number return t.width() end
    local function area_height(): number return t.height() - footer_height() - footer_gap() end

    -- The ones that are on, which are the layout, and every one, which is
    -- what is drawn.
    local function all(): { any }
        local out = table.clone(monitors.outputs())
        for _, o in monitors.mirroring() do table.insert(out, o) end
        for _, o in monitors.off() do table.insert(out, o) end
        return out
    end

    local function chosen(): string
        local wanted = place.monitor.value
        local list = all()
        for _, o in list do
            if o.name == wanted then return wanted end
        end
        return if #list > 0 then list[1].name else ""
    end
    local function chosen_output(): any return monitors.output_of(chosen()) end
    local function choose(name: string) place.monitor.value = name end

    monitors.refresh()

    -- ---- The layout, as drawn ------------------------------------------------

    -- Where each monitor is while the hand has it, in logical units; empty
    -- otherwise: at rest, everything is drawn from what niri reports.
    local moving = g.signal({} :: { [string]: { x: number, y: number } })
    local held = g.signal("")
    local refusal = g.signal("")

    local function position_of(o: any): (number, number)
        local moved = moving.value[o.name]
        if moved then return moved.x, moved.y end
        return o.x, o.y
    end

    -- The scale and offset from logical units to the area. Frozen while
    -- something is carried: a canvas that refits itself under the pointer
    -- moves the very thing being aimed at.
    local frozen = g.signal(nil :: any)
    local fit = g.computed(function(): any
        if frozen.value then return frozen.value end
        local list = all()
        if #list == 0 or area_width() <= 0 then return { scale = 1, x = 0, y = 0, min_x = 0, min_y = 0 } end
        local min_x, min_y, max_x, max_y = math.huge, math.huge, -math.huge, -math.huge
        for _, o in list do
            min_x = math.min(min_x, o.x)
            min_y = math.min(min_y, o.y)
            max_x = math.max(max_x, o.x + o.width)
            max_y = math.max(max_y, o.y + o.height)
        end
        local w, h = max_x - min_x, max_y - min_y
        local scale = math.min((area_width() - 2 * margin()) / w, (area_height() - 2 * margin()) / h)
        return {
            scale = scale,
            x = (area_width() - w * scale) / 2,
            y = (area_height() - h * scale) / 2,
            min_x = min_x,
            min_y = min_y,
        }
    end)
    local function to_area(x: number, y: number): (number, number)
        local q = fit.value
        return q.x + (x - q.min_x) * q.scale, q.y + (y - q.min_y) * q.scale
    end
    local function to_logical(x: number, y: number): (number, number)
        local q = g.untracked(function() return fit.value end)
        return (x - q.x) / q.scale + q.min_x, (y - q.y) / q.scale + q.min_y
    end

    -- ---- Snapping ----------------------------------------------------------------
    --
    -- Per axis, the nearest of: this edge against that edge, this edge in
    -- line with that edge, centre in line with centre. Within reach it
    -- wins; the guide is where it snapped.
    local guide_x = g.signal(nil :: number?)
    local guide_y = g.signal(nil :: number?)

    local function snapped(name: string, x: number, y: number): (number, number)
        local on = g.untracked(monitors.outputs)
        local me = nil
        for _, o in on do if o.name == name then me = o end end
        if not me then return math.round(x), math.round(y) end
        local reach = g.untracked(snap_distance) / g.untracked(function() return fit.value end).scale
        local best_x, best_y = nil :: any, nil :: any
        local function consider(best: any, value: number, target: number): any
            local d = target - value
            if math.abs(d) <= reach and (best == nil or math.abs(d) < math.abs(best.delta)) then
                return { delta = d, line = target }
            end
            return best
        end
        for _, other in on do
            if other.name ~= name then
                local left, right, middle = other.x, other.x + other.width, other.x + other.width / 2
                local top, bottom, centre = other.y, other.y + other.height, other.y + other.height / 2
                best_x = consider(best_x, x, right)
                best_x = consider(best_x, x + me.width, left)
                best_x = consider(best_x, x, left)
                best_x = consider(best_x, x + me.width, right)
                best_x = consider(best_x, x + me.width / 2, middle)
                best_y = consider(best_y, y, bottom)
                best_y = consider(best_y, y + me.height, top)
                best_y = consider(best_y, y, top)
                best_y = consider(best_y, y + me.height, bottom)
                best_y = consider(best_y, y + me.height / 2, centre)
            end
        end
        guide_x.value = if best_x then best_x.line else nil
        guide_y.value = if best_y then best_y.line else nil
        return math.round(x + (if best_x then best_x.delta else 0)), math.round(y + (if best_y then best_y.delta else 0))
    end

    local function overlaps(positions: { [string]: any }): boolean
        local boxes = {}
        for _, o in g.untracked(monitors.outputs) do
            local at = positions[o.name]
            table.insert(boxes, { x = at.x, y = at.y, w = o.width, h = o.height })
        end
        for i = 1, #boxes do
            for j = i + 1, #boxes do
                local a, b = boxes[i], boxes[j]
                if a.x < b.x + b.w and b.x < a.x + a.w and a.y < b.y + b.h and b.y < a.y + a.h then return true end
            end
        end
        return false
    end

    local function take(name: string)
        frozen.value = g.untracked(function() return fit.value end)
        held.value = name
        refusal.value = ""
        choose(name)
    end

    local function carry(name: string, x: number, y: number)
        local next = table.clone(g.untracked(function() return moving.value end))
        local sx, sy = snapped(name, x, y)
        next[name] = { x = sx, y = sy }
        moving.value = next
    end

    local function settle()
        moving.value = {}
        frozen.value = nil
    end

    -- Let go: the whole layout, moved so its top-left is the origin, and
    -- written if anything actually moved.
    local function drop()
        local positions = {}
        local on = g.untracked(monitors.outputs)
        for _, o in on do
            local moved = g.untracked(function() return moving.value end)[o.name]
            positions[o.name] = if moved then { x = moved.x, y = moved.y } else { x = o.x, y = o.y }
        end
        held.value = ""
        guide_x.value = nil
        guide_y.value = nil
        if overlaps(positions) then
            refusal.value = "Monitors cannot overlap"
            settle()
            return
        end
        local min_x, min_y = math.huge, math.huge
        for _, at in positions do
            min_x = math.min(min_x, at.x)
            min_y = math.min(min_y, at.y)
        end
        local moved = false
        for _, o in on do
            local at = positions[o.name]
            at.x -= min_x
            at.y -= min_y
            if at.x ~= o.x or at.y ~= o.y then moved = true end
        end
        -- Put back where it was: nothing to write.
        if not moved then
            settle()
            return
        end
        monitors.place(positions)
    end

    -- What niri reports next is the layout from then on.
    g.watch(monitors.outputs, function()
        if g.untracked(function() return held.value end) == "" then settle() end
    end)
    g.watch(monitors.error, function(e: string)
        if e ~= "" and g.untracked(function() return held.value end) == "" then settle() end
    end)

    -- ---- The area ----------------------------------------------------------------

    local function technical(text: string | () -> string, size: () -> number, color: any, weight: any?): any
        return g.text {
            text = text,
            color = color,
            font = typography.technical,
            size = size,
            weight = weight,
            tracking = typography.label_tracking,
        }
    end

    local function monitor(o: () -> any): any
        local function name(): string return o().name end
        local function is_chosen(): boolean return chosen() == name() end
        local function lit(): boolean return o().on and o().mirror == nil end
        local function carried(): boolean return held.value == name() end
        local function at(): (number, number) return to_area(position_of(o())) end
        local function w(): number return o().width * fit.value.scale end
        local function h(): number return o().height * fit.value.scale end
        -- Where the press landed, and where the monitor was then: a drag is
        -- told from the node as it was at the press.
        local grab_x, grab_y = 0, 0
        local from_x, from_y = 0, 0
        local pressed = false
        local function inset(): number return 2 * f() end
        return g.box {
            role = "button",
            selected = is_chosen,
            overlay = true,
            attach = "corner",
            offset_x = function() local x = at() return x end,
            offset_y = function() local _, y = at() return y end,
            width = w,
            height = h,
            -- Settling where niri put it, not jumping there.
            transition = {
                offset_x = function() return if carried() then "instant" else "transition" end,
                offset_y = function() return if carried() then "instant" else "transition" end,
            },
            on_press = function(button: number, x: number, y: number)
                if button ~= 272 then return end
                choose(g.untracked(name))
                if not g.untracked(lit) or g.untracked(monitors.busy) then return end
                pressed = true
                grab_x, grab_y = x, y
                from_x = g.untracked(function() local v = at() return v end)
                from_y = g.untracked(function() local _, v = at() return v end)
            end,
            -- Carried from where it was touched, not by its middle.
            on_drag = function(x: number, y: number)
                if not pressed then return end
                local n = g.untracked(name)
                if g.untracked(function() return held.value end) ~= n then take(n) end
                local lx, ly = to_logical(from_x + x - grab_x, from_y + y - grab_y)
                carry(n, lx, ly)
            end,
            on_release = function()
                if not pressed then return end
                pressed = false
                if g.untracked(function() return held.value end) ~= "" then drop() end
            end,
            on_click = function() end,
            -- Inset, so two monitors that touch read as two and not as one
            -- shape with a line through it.
            g.capsule {
                overlay = true,
                attach = "corner",
                offset_x = inset,
                offset_y = inset,
                width = function() return w() - inset() * 2 end,
                height = function() return h() - inset() * 2 end,
                radius = function() return 10 * f() end,
                fill = function()
                    if not lit() then return CLEAR end
                    return colour.alpha(theme.lift(theme.background(), if is_chosen() then 0.06 else 0.02), 0.9)
                end,
                rim_top = function() return if is_chosen() then theme.primary() else theme.control_edge() end,
                rim_bottom = function() return if is_chosen() then theme.primary() else theme.control_edge() end,
                stroke = function() return if is_chosen() then 1.5 else 1 end,
                transition = { fill = "transition", rim_top = "transition", rim_bottom = "transition" },
            },
            g.box {
                overlay = true,
                width = w,
                height = h,
                direction = "column",
                align = "center",
                justify = "center",
                gap = function() return 4 * f() end,
                technical(name, function() return m().font_secondary end, function()
                    if not lit() then return theme.text_faint() end
                    return if is_chosen() then theme.text() else theme.text_muted()
                end, function() return if is_chosen() then typography.weight_title else typography.weight_label end),
                -- The mode on two lines, so a monitor standing on its side
                -- still says it whole: its size, then its rate and its turn.
                g.text {
                    text = function()
                        local x = o()
                        return x.mode_width .. " × " .. x.mode_height
                    end,
                    color = function() return if lit() then theme.text_muted() else theme.text_faint() end,
                    font = typography.technical,
                    size = function() return m().font_meta end,
                    tabular = true,
                    max_width = function() return w() - 8 * f() end,
                },
                g.text {
                    text = function()
                        local x = o()
                        if x.mirror then return "Mirrors " .. x.mirror end
                        local turn = string.gsub(x.transform or "normal", "^flipped%-?", "")
                        local turned = if turn ~= "normal" and turn ~= "" then " · " .. turn .. "°" else ""
                        return math.round(x.refresh) .. " Hz" .. turned
                    end,
                    color = function() return if lit() then theme.text_muted() else theme.text_faint() end,
                    font = typography.technical,
                    size = function() return m().font_meta end,
                    tabular = true,
                    max_width = function() return w() - 8 * f() end,
                },
            },
        }
    end

    local function guide(vertical: boolean): any
        return g.capsule {
            overlay = true,
            attach = "corner",
            present = function() return (if vertical then guide_x.value else guide_y.value) ~= nil end,
            offset_x = function()
                if not vertical then return 0 end
                local x = to_area(guide_x.value or 0, 0)
                return math.round(x)
            end,
            offset_y = function()
                if vertical then return 0 end
                local _, y = to_area(0, guide_y.value or 0)
                return math.round(y)
            end,
            width = function() return if vertical then 1 else area_width() end,
            height = function() return if vertical then area_height() else 1 end,
            crisp = true,
            fill = function() return colour.alpha(theme.primary(), 0.6) end,
            rim_top = CLEAR,
            rim_bottom = CLEAR,
        }
    end

    local area = g.capsule {
        width = area_width,
        height = area_height,
        radius = function() return metrics_mod.inner_radius(m().radius_panel, 6 * f()) end,
        fill = function() return colour.alpha(theme.lift(theme.background(), -0.01), 0.8) end,
        rim_top = CLEAR,
        rim_bottom = CLEAR,
        guide(true),
        guide(false),
        g.each {
            overlay = true,
            attach = "corner",
            items = all,
            key = function(o: any) return o.name end,
            row = monitor,
        },
        g.text {
            overlay = true,
            present = function() return #all() == 0 end,
            text = "Asking the compositor…",
            color = theme.text_faint,
            font = typography.expressive,
            size = function() return m().font_secondary end,
        },
    }

    -- ---- The chosen one ------------------------------------------------------
    --
    -- One well, as every settings page has them: the monitor's name and its
    -- power at the head, then its settings in rows whose labels are on the
    -- left and whose controls end on the well's right edge (Akusen,
    -- 2026-12-07: they were all out of line). Two columns where the
    -- controls are short, the whole width where they are long.

    local function power_lit(): boolean local o = chosen_output() return o ~= nil and o.on end
    local function mirror_of(): string? local o = chosen_output() return if o then o.mirror else nil end
    local function its_own(): boolean return power_lit() and mirror_of() == nil end
    local function role_fixed(): boolean return monitors.busy() or not power_lit() end
    local function vrr_offered(): boolean local o = chosen_output() return power_lit() and o.vrr_supported == true end
    local function vrr_mode(): string return if power_lit() then chosen_output().vrr else "off" end
    -- 1, 1.25, 1.5: two decimals at most, none that say nothing.
    local function scale_text(v: number): string
        local text = string.format("%.2f", v)
        text = string.gsub(text, "0+$", "")
        return (string.gsub(text, "%.$", ""))
    end
    -- What is shown of it: the decimal separator FORMATS chose. The choice's
    -- key stays `scale_text`, which tonumber reads back.
    local function scale_label(v: number): string
        local text = scale_text(v)
        return if formats.comma() then (string.gsub(text, "%.", ",")) else text
    end
    local function quiet(text: string | () -> string, color: any?, present: (() -> boolean)?, small: boolean?): any
        return g.text {
            present = present,
            text = text,
            color = color or theme.text_faint,
            font = typography.expressive,
            size = function() return if small then m().font_meta else m().font_secondary end,
        }
    end
    local function choices(options: () -> { any }, current: () -> string, on_choose: (string) -> (), name: string?): any
        return segmented.new {
            name = name,
            metrics = m,
            font_size = function() return m().font_meta end,
            button_height = function() return 26 * f() end,
            options = options,
            current = current,
            on_choose = on_choose,
        }
    end

    -- A row: its label on the left, its control at its right edge.
    local function column_gap(): number return 28 * f() end
    local function half(): number return (p.inner() - column_gap()) / 2 end
    local function cell(label: string, width: () -> number, control: any): any
        called.by(control, label)
        return g.box {
            width = width,
            height = row_height,
            direction = "row",
            align = "center",
            justify = "between",
            gap = function() return 16 * f() end,
            p.label(label),
            control,
        }
    end
    local function pair(left: any, right: any): any
        return g.box { width = p.inner, direction = "row", gap = column_gap, left, right }
    end

    -- ROLE: the one focused at startup (niri's primary).
    local role = choices(function()
        return {
            { key = "primary", label = "Primary", dimmed = role_fixed() },
            { key = "secondary", label = "Secondary", dimmed = role_fixed() },
        }
    end, function() local o = chosen_output() return if o and o.primary then "primary" else "secondary" end, function(key: string)
        if g.untracked(role_fixed) then return end
        local o = g.untracked(chosen_output)
        if not o then return end
        if key == "primary" then monitors.make_primary(o.name)
        elseif o.primary then monitors.make_primary("") end
    end)

    local scale = choices(function()
        local fixed = monitors.busy()
        local out = {}
        for _, v in monitors.scales(chosen()) do
            table.insert(out, { key = scale_text(v), label = scale_label(v), dimmed = fixed })
        end
        return out
    end, function()
        local o = chosen_output()
        return if o and o.on then scale_text(o.scale) else ""
    end, function(key: string)
        if g.untracked(monitors.busy) or key == g.untracked(function() return scale_text(chosen_output().scale) end) then return end
        local v = tonumber(key)
        if v then monitors.set_scale(g.untracked(chosen), v) end
    end)

    -- ROTATION: how far the monitor is turned clockwise to stand as it
    -- does (the transform that turns the picture back). A mirrored one
    -- stays mirrored.
    local function turn_of(transform: string): string return (string.gsub(transform, "^flipped%-?", "")) end
    local function turn_key(): string
        local t = turn_of(monitors.transform(chosen()))
        return if t == "" then "normal" else t
    end
    local rotation = choices(function()
        local fixed = monitors.busy()
        local out = {}
        for _, t in monitors.TURNS do
            table.insert(out, { key = t, label = (if t == "normal" then "0" else t) .. "°", dimmed = fixed })
        end
        return out
    end, turn_key, function(key: string)
        if g.untracked(monitors.busy) or key == g.untracked(turn_key) then return end
        local name = g.untracked(chosen)
        local flipped = string.find(g.untracked(function() return monitors.transform(name) end), "^flipped") ~= nil
        local t = if flipped then (if key == "normal" then "flipped" else "flipped-" .. key) else key
        monitors.set_transform(name, t)
    end)

    -- HDR: on a monitor whose EDID says it can and a compositor that can be
    -- told (Hyprland, Umbriel; services/monitors.luau). On, how bright the
    -- desktop's white is, in nits, written once the hand rests.
    local held_white = g.signal(nil :: any)
    local white_rest: any = nil
    local function white(): number
        local h = held_white.value
        if h and h.name == chosen() then return h.nits end
        return monitors.white(chosen())
    end
    local function move_white(fraction: number)
        local name = g.untracked(chosen)
        local nits = math.round((monitors.white_from + fraction * (monitors.white_to - monitors.white_from)) / 5) * 5
        held_white.value = { name = name, nits = nits }
        if white_rest then white_rest:stop() end
        white_rest = g.after(timing.seconds.debounce, function()
            white_rest = nil
            monitors.set_white(name, nits)
            held_white.value = nil
        end)
    end
    local HDR_LABELS = { off = "Off", on = "On", auto = "Auto", fullscreen = "Fullscreen" }
    local hdr = g.box {
        direction = "row",
        align = "center",
        gap = function() return 10 * f() end,
        quiet(monitors.hdr_note, nil, function() return not monitors.hdr_supported(chosen()) end),
        -- Hyprland's auto is one setting for the whole desktop.
        quiet(monitors.hdr_auto_note, nil, function()
            return monitors.hdr_supported(chosen()) and monitors.hdr(chosen()) == "auto" and monitors.hdr_auto_note() ~= ""
        end, true),
        g.box {
            present = function() return monitors.hdr_supported(chosen()) and monitors.hdr(chosen()) ~= "off" end,
            direction = "row",
            align = "center",
            gap = function() return 6 * f() end,
            slider.new {
                name = "Brightness of white",
                says = function() return math.round(white()) .. " nit" end,
                width = function() return 84 * f() end,
                factor = f,
                dimmed = function() return false end,
                value = function() return (white() - monitors.white_from) / (monitors.white_to - monitors.white_from) end,
                on_move = move_white,
            },
            g.box {
                width = function() return 46 * f() end,
                justify = "end",
                g.text {
                    text = function() return math.round(white()) .. " nit" end,
                    color = theme.text,
                    font = typography.technical,
                    size = function() return m().font_meta end,
                    tabular = true,
                },
            },
        },
        g.box {
            present = function() return monitors.hdr_supported(chosen()) end,
            choices(function()
                local fixed = monitors.busy()
                local out = {}
                for _, mode in monitors.hdr_modes() do
                    table.insert(out, { key = mode, label = HDR_LABELS[mode] or mode, dimmed = fixed })
                end
                return out
            end, function() return monitors.hdr(chosen()) end, function(key: string)
                if g.untracked(monitors.busy) or key == g.untracked(function() return monitors.hdr(chosen()) end) then return end
                monitors.set_hdr(g.untracked(chosen), key)
            end, "HDR"),
        },
    }

    -- COLOUR PROFILE: an ICC file, brought in with IMPORT; once there is one
    -- its own name, and OFF and ON, so what it does can be seen. What was
    -- wrong with a file is said in the well's head, where errors are.
    local function has_profile(): boolean return monitors.icc_offered() and monitors.icc_name(chosen()) ~= "" end
    local function import_profile()
        if picker.busy() or g.untracked(monitors.busy) then return end
        local name = g.untracked(chosen)
        refusal.value = ""
        local function choose_file(done: (() -> ())?)
            picker.choose {
                title = "Choose an ICC profile",
                filters = { { "ICC profiles (*.icc *.icm)", { "*.icc", "*.icm", "*.ICC", "*.ICM" } } },
                on_chosen = function(path: string?)
                    if path then monitors.import_icc(name, path, function(why: string) refusal.value = why end) end
                    if done then done() end
                end,
            }
        end
        -- The chooser is a window: the settings step out of its way, and
        -- come back to show what was chosen.
        local c = focus.open_cell()
        if c then focus.aside(c, choose_file) else choose_file() end
    end
    local profile = g.box {
        direction = "row",
        align = "center",
        gap = function() return 10 * f() end,
        quiet(function() return monitors.icc_note(chosen()) end, nil, function() return monitors.icc_note(chosen()) ~= "" end, true),
        g.text {
            present = has_profile,
            text = function() return monitors.icc_name(chosen()) end,
            color = function() return if monitors.icc_on(chosen()) then theme.text() else theme.text_muted() end,
            font = typography.expressive,
            size = function() return m().font_secondary end,
            max_width = function() return p.inner() * 0.3 end,
        },
        g.box {
            present = has_profile,
            choices(function()
                local fixed = monitors.busy()
                return { { key = "off", label = "Off", dimmed = fixed }, { key = "on", label = "On", dimmed = fixed } }
            end, function() return if monitors.icc_on(chosen()) then "on" else "off" end, function(key: string)
                if not g.untracked(monitors.busy) then monitors.set_icc(g.untracked(chosen), key == "on") end
            end, "Colour profile"),
        },
        g.box { present = monitors.icc_offered, p.offer("IMPORT", import_profile) },
    }

    -- REFRESH: the rates at the size the monitor runs at; the one it runs
    -- at, said, where there is no choice. The unit is in the label, so the
    -- rates end on the right edge as every control does.
    local function rate_key(v: number): string return string.format("%.3f", v) end
    local function current_rate(): string
        local o = chosen_output()
        if not o or not o.on then return "" end
        local best, gap = nil, math.huge
        for _, v in monitors.rates(chosen()) do
            local d = math.abs(v - (o.refresh or 0))
            if d < gap then best, gap = v, d end
        end
        return if best then rate_key(best) else ""
    end
    local function rated(): boolean return power_lit() and #monitors.rates(chosen()) > 1 end
    local refresh = g.box {
        direction = "row",
        align = "center",
        gap = function() return 8 * f() end,
        g.box {
            present = rated,
            choices(function()
                local fixed = monitors.busy()
                local out = {}
                for _, v in monitors.rates(chosen()) do
                    table.insert(out, { key = rate_key(v), label = tostring(math.round(v)), dimmed = fixed })
                end
                return out
            end, current_rate, function(key: string)
                if g.untracked(monitors.busy) or key == g.untracked(current_rate) then return end
                local v = tonumber(key)
                if v then monitors.set_rate(g.untracked(chosen), v) end
            end, "Refresh rate"),
        },
        g.text {
            present = function() return power_lit() and not rated() end,
            text = function() local o = chosen_output() return if o then tostring(math.round(o.refresh or 0)) else "" end,
            color = theme.text,
            font = typography.technical,
            size = function() return m().font_meta end,
            tabular = true,
        },
    }

    -- VARIABLE REFRESH: on demand waits for a window rule that asks for it,
    -- and the row says so while none does; GAMES puts Bioma's own rule for
    -- games in place, or takes it back.
    local function demanding(): boolean return vrr_offered() and vrr_mode() == "demand" end
    local variable = g.box {
        direction = "row",
        align = "center",
        gap = function() return 10 * f() end,
        quiet("No variable refresh on this monitor", nil, function() return power_lit() and not vrr_offered() end),
        quiet("No rule asks for it yet", theme.alert, function() return demanding() and not monitors.vrr_rule() end, true),
        g.box {
            present = function() return demanding() and monitors.games_offered() end,
            direction = "row",
            align = "center",
            gap = function() return 8 * f() end,
            p.label("GAMES"),
            switch.new {
                name = "Games",
                on = monitors.games_rule,
                factor = f,
                settling = monitors.busy,
                on_toggle = function(value: boolean)
                    if not g.untracked(monitors.busy) then monitors.set_games(value) end
                end,
            },
        },
        g.box {
            present = vrr_offered,
            choices(function()
                local fixed = monitors.busy()
                return {
                    { key = "off", label = "Off", dimmed = fixed },
                    { key = "demand", label = "On demand", dimmed = fixed },
                    { key = "on", label = "Always", dimmed = fixed },
                }
            end, vrr_mode, function(key: string)
                if g.untracked(monitors.busy) or key == g.untracked(vrr_mode) then return end
                monitors.set_vrr(g.untracked(chosen), key)
            end, "Variable refresh"),
        },
    }

    -- MIRROR: whose picture it shows, its own or another's.
    local mirror = g.box {
        direction = "row",
        align = "center",
        gap = function() return 10 * f() end,
        quiet(monitors.mirror_note, nil, function() return monitors.mirror_note() ~= "" end, true),
        g.box {
            present = monitors.mirror_offered,
            choices(function()
                local fixed = monitors.busy()
                local out = { { key = "", label = "Off", dimmed = fixed } }
                for _, o in monitors.outputs() do
                    if o.name ~= chosen() then table.insert(out, { key = o.name, label = o.name, dimmed = fixed }) end
                end
                return out
            end, function() return mirror_of() or "" end, function(key: string)
                if g.untracked(monitors.busy) or key == g.untracked(function() return mirror_of() or "" end) then return end
                monitors.set_mirror(g.untracked(chosen), if key ~= "" then key else nil)
            end, "Mirror"),
        },
    }

    local rows = g.box {
        width = p.inner,
        height = rows_height,
        direction = "column",
        gap = row_gap,
        g.box {
            present = function() return power_lit() and several() end,
            cell("MIRROR", p.inner, mirror),
        },
        g.box {
            present = its_own,
            direction = "column",
            gap = row_gap,
            pair(cell("ROLE", half, role), cell("ROTATION", half, rotation)),
            cell("SCALE", p.inner, scale),
            cell("HDR", p.inner, hdr),
            cell("COLOUR PROFILE", p.inner, profile),
            cell("REFRESH (HZ)", p.inner, refresh),
            cell("VARIABLE REFRESH", p.inner, variable),
        },
        quiet(function() return "It shows " .. (mirror_of() or "") .. "'s picture: MIRROR off to set the rest" end, nil, function() return mirror_of() ~= nil end),
        quiet("Switched off: switch it on to set it", nil, function() return not power_lit() end),
    }

    local well = p.section(chosen, g.box {
        direction = "row",
        align = "center",
        gap = function() return 14 * f() end,
        -- What went wrong, in the one place that says anything here.
        g.text {
            text = function() return if refusal.value ~= "" then refusal.value else monitors.error() end,
            color = theme.alert,
            font = typography.expressive,
            size = function() return m().font_meta end,
            max_width = function() return p.inner() * 0.5 end,
        },
        switch.new {
            name = function() return "Monitor " .. chosen() end,
            on = power_lit,
            factor = f,
            settling = monitors.busy,
            dimmed = function() return its_own() and monitors.count() <= 1 end,
            on_toggle = function(value: boolean)
                if not g.untracked(chosen_output) or g.untracked(monitors.busy) then return end
                refusal.value = if monitors.power(g.untracked(chosen), value) then "" else "The last monitor stays on"
            end,
        },
    }, { rows })

    return g.box {
        width = area_width,
        height = t.height,
        direction = "column",
        gap = footer_gap,
        area,
        well,
    }
end

return M
