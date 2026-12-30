--!strict
-- What every settings page is built from (the `Section`, `Line` and row
-- components each page of cells/settings/ declares for itself).
--
-- A page is wells, one per thing a person decides, each with its label in
-- the technical face, perhaps its control on the same line, then a line in
-- IBM Plex Serif saying what the current choice does: a page of bare rows says
-- nothing a person can check against (Akusen, 2026-09-29).
local g = require("@genoma")
local called = require("components/called")
local colour = require("core/colour")
local metrics_mod = require("core/metrics")
local theme = require("core/theme")
local typography = require("core/typography")
local field_mod = require("components/field")
local hint_mod = require("components/hint")
local config = require("core/config")
local timing = require("core/timing")

local M = {}

-- `t`: metrics(), width(). The helpers are measured from both.
function M.new(t: { [string]: any }): any
    local p = {}
    local function m(): any return t.metrics() end
    local function f(): number return m().factor end
    function p.factor(): number return f() end
    function p.inset(): number return 14 * f() end
    function p.header(): number return 28 * f() end
    -- The width inside a well.
    function p.inner(): number return t.width() - p.inset() * 2 end

    -- What a person reads, so the human voice. `color` for a line that
    -- warns.
    function p.line(text: () -> string, color: (() -> string)?): any
        return g.text {
            text = text,
            color = color or theme.text,
            font = typography.expressive,
            size = function() return m().font_secondary end,
            max_width = p.inner,
            wrap = true,
        }
    end

    -- A small label in the technical face, faint: what a row is for.
    function p.label(text: string | () -> string): any
        return g.text {
            text = text,
            color = theme.text_faint,
            font = typography.technical,
            size = function() return m().font_meta end,
            tracking = typography.label_tracking,
        }
    end

    -- A row inside a well: what it is for on the left, its control on the
    -- right.
    function p.row(label: string | () -> string, control: any): any
        called.by(control, label)
        return g.box {
            width = p.inner,
            direction = "row",
            align = "center",
            justify = "between",
            p.label(label),
            control,
        }
    end

    -- ---- The search ------------------------------------------------------------
    --
    -- A page that can be searched (the compositor's, NIRI's: Akusen,
    -- 2026-12-12) shows `p.search_bar()` at its top and hands its keys
    -- through `p.keyed`: the wells stay whose label, or the words given to
    -- `section`, hold every word typed. Typing on the page starts it.
    local query = g.signal("")
    local searching = g.signal(false)
    local registered: { any } = {}
    local function asked(): { string }
        local out = {}
        for w in string.gmatch(string.lower(query.value), "%S+") do table.insert(out, w) end
        return out
    end
    local function finds(label: string | () -> string, words: string?): boolean
        local ws = asked()
        if #ws == 0 then return true end
        local said = if type(label) == "function" then label() else label
        local hay = string.lower(said .. " " .. (words or ""))
        for _, w in ws do
            if not string.find(hay, w, 1, true) then return false end
        end
        return true
    end

    -- A well: its label, perhaps its control on the same line, then what
    -- it means. `present` for a well that is there only sometimes; `words`,
    -- what else a search finds it by (what its rows are about).
    function p.section(label: string | () -> string, trailing: any?, body: { any }, present: (() -> boolean)?, words: string?): any
        local function there(): boolean return present == nil or present() end
        table.insert(registered, { there = there, label = label, words = words })
        called.by(trailing, label)
        for _, node in body do called.by(node, label) end
        local well: { [any]: any } = {
            role = "group",
            name = label,
            present = function() return there() and finds(label, words) end,
            width = t.width,
            padding = p.inset,
            direction = "column",
            align = "start",
            gap = function() return m().gap_row end,
            radius = function() return metrics_mod.inner_radius(m().radius_panel, 10 * f()) end,
            fill = function() return colour.alpha(theme.lift(theme.background(), -0.01), 0.8) end,
            rim_top = "#00000000",
            rim_bottom = "#00000000",
            g.box {
                width = p.inner,
                height = p.header,
                direction = "row",
                align = "center",
                justify = "between",
                g.text {
                    role = "heading",
                    text = label,
                    color = theme.text,
                    font = typography.technical,
                    size = function() return m().font_secondary end,
                    tracking = typography.label_tracking,
                },
                trailing,
            },
        }
        for _, node in body do table.insert(well, node) end
        return g.capsule(well)
    end

    local function chip_height(): number return 28 * f() end
    local function meta_text(text: string | () -> string, color: any): any
        return g.text {
            text = text,
            color = color,
            font = typography.technical,
            size = function() return m().font_meta end,
            tracking = typography.label_tracking,
        }
    end

    -- A place for something not there yet: dashed, a plus and its name.
    function p.offer(label: string, on_click: () -> ()): any
        local hovered = g.signal(false)
        local function ink(): string return if hovered.value then theme.primary() else theme.text() end
        local function edge(): string return if hovered.value then theme.primary() else colour.alpha(theme.control_edge(), 0.7) end
        return g.capsule {
            role = "button",
            name = label,
            height = chip_height,
            padding_left = function() return 11 * f() end,
            padding_right = function() return 15 * f() end,
            direction = "row",
            align = "center",
            gap = function() return 7 * f() end,
            radius = function() return metrics_mod.radius_for(chip_height(), m()) end,
            rim_top = edge,
            rim_bottom = edge,
            dash = 3,
            dash_gap = 3,
            on_hover = function(on: boolean) hovered.value = on end,
            on_click = on_click,
            g.icon { width = function() return 9 * f() end, height = function() return 9 * f() end, icon = "plus", color = ink },
            meta_text(label, ink),
        }
    end

    -- The press that takes a row away for good, asking once before it
    -- does (components/RemoveTool.qml): the trash at rest; the first press
    -- grows the question out of it toward the row, alert, the second
    -- answers; leaving withdraws the question. Red only while it asks.
    function p.remove(on_confirm: () -> (), visible: (() -> boolean)?, question: string?, of: (string | () -> string)?): any
        local asking = g.signal(false)
        local hovered = g.signal(false)
        local words = question or "REMOVE?"
        local function side(): number return 22 * f() end
        local function size(): number return math.round(11 * f()) end
        local function word_width(): number
            return g.text_width {
                text = words, font = typography.technical(), size = size(),
                weight = typography.weight_label, tracking = typography.label_tracking,
            }
        end
        local name = called.new(of, "")
        return called.keep(g.capsule {
            role = "button",
            name = function()
                if asking.value then return words end
                local what = name.read()
                return if what ~= "" then "Remove " .. what else "Remove"
            end,
            opacity = function()
                if visible == nil or asking.value or hovered.value then return 1 end
                return if visible() then 1 else theme.tool_rest
            end,
            width = function() return if asking.value then side() + word_width() + 12 * f() else side() end,
            height = side,
            radius = function() return side() / 2 end,
            clip = true,
            direction = "row",
            align = "center",
            justify = "end",
            fill = function() return if asking.value then colour.alpha(theme.alert(), 0.12) else "#00000000" end,
            rim_top = "#00000000",
            rim_bottom = "#00000000",
            transition = { width = "transition", opacity = "fade", fill = "colour" },
            on_hover = function(on: boolean)
                hovered.value = on
                if not on then asking.value = false end
            end,
            on_click = function()
                if not g.untracked(function() return asking.value end) then
                    asking.value = true
                    return
                end
                asking.value = false
                on_confirm()
            end,
            g.text {
                opacity = function() return if asking.value then 1 else 0 end,
                text = words,
                color = theme.alert,
                font = typography.technical,
                size = size,
                weight = typography.weight_label,
                tracking = typography.label_tracking,
            },
            g.box {
                width = side,
                height = side,
                align = "center",
                justify = "center",
                g.icon {
                    width = function() return 14 * f() end,
                    height = function() return 14 * f() end,
                    icon = "trash",
                    color = function()
                        if asking.value then return theme.alert() end
                        return if hovered.value then theme.primary() else theme.text()
                    end,
                },
            },
            -- Its name under the hand; quiet while it asks.
            hint_mod.new {
                text = "Remove",
                over = function() return hovered.value end,
                quiet = function() return asking.value end,
                factor = f,
            },
        }, name)
    end

    -- A small press on a row, with no words: an icon, its name under the
    -- hand (components/hint.luau), dimmed where it cannot act (the first
    -- row's step up). `busy()` holds it while something is being written.
    function p.tool(icon: string, name: string, dimmed: () -> boolean, on_click: () -> (), busy: (() -> boolean)?): any
        local hovered = g.signal(false)
        return g.box {
            role = "button",
            name = name,
            disabled = dimmed,
            width = function() return 22 * f() end,
            height = function() return 22 * f() end,
            align = "center",
            justify = "center",
            on_hover = function(on: boolean) hovered.value = on end,
            on_click = function()
                if g.untracked(dimmed) or (busy and g.untracked(busy)) then return end
                on_click()
            end,
            g.icon {
                width = function() return 11 * f() end,
                height = function() return 11 * f() end,
                icon = icon,
                color = function()
                    local c = if hovered.value and not dimmed() then theme.primary() else theme.text()
                    return colour.alpha(c, if dimmed() then 0.3 else 1)
                end,
            },
            hint_mod.new { text = name, over = function() return hovered.value and not dimmed() end, factor = f },
        }
    end

    -- An application: its icon, its name, and a detail in the technical
    -- face at the far end (the app-id, OPEN NOW). `t`: icon() (a path or
    -- ""), name(), detail(), on_choose (a press on the whole row chooses
    -- it), trailing (nodes at the end), hovered (a signal it keeps), width().
    function p.app(a: { [string]: any }): any
        local hovered = a.hovered or g.signal(false)
        local function side(): number return 20 * f() end
        local row: { [any]: any } = {
            role = if a.on_choose then "button" else nil,
            width = a.width or p.inner,
            height = function() return 30 * f() end,
            padding_left = function() return 8 * f() end,
            padding_right = function() return 4 * f() end,
            direction = "row",
            align = "center",
            gap = function() return 10 * f() end,
            radius = function() return metrics_mod.radius_for(30 * f(), m()) end,
            fill = function()
                return if hovered.value and a.on_choose then colour.alpha(theme.text(), 0.06) else "#00000000"
            end,
            rim_top = "#00000000",
            rim_bottom = "#00000000",
            on_hover = function(on: boolean) hovered.value = on end,
            on_click = a.on_choose,
            g.icon {
                present = function() return a.icon() ~= "" end,
                width = side,
                height = side,
                icon = a.icon,
            },
            g.icon {
                present = function() return a.icon() == "" end,
                width = side,
                height = side,
                icon = "app-fallback",
                color = theme.text_muted,
            },
            g.text {
                text = a.name,
                color = theme.text,
                font = typography.expressive,
                size = function() return m().font_secondary end,
                max_width = function() return p.inner() * 0.5 end,
            },
            g.box { grow = 1 },
            meta_text(a.detail, theme.text_muted),
        }
        for _, node in a.trailing or {} do table.insert(row, node) end
        return g.capsule(row)
    end

    -- A key on a keycap: outlined, its name in the technical face; faint
    -- for a bind written down but overridden.
    function p.keycap(label: string | () -> string, faint: (() -> boolean)?, height: (() -> number)?): any
        local function h(): number return if height then height() else 26 * f() end
        local function ink(): string return if faint and faint() then theme.text_faint() else theme.text() end
        return g.capsule {
            height = h,
            min_width = h,
            padding_x = function() return 7 * f() end,
            align = "center",
            justify = "center",
            radius = function() return 6 * f() end,
            fill = "#00000000",
            rim_top = theme.control_edge,
            rim_bottom = theme.control_edge,
            g.text {
                text = label,
                color = ink,
                font = typography.technical,
                size = function() return m().font_meta end,
                tracking = 0.04,
            },
        }
    end

    -- A one-line field, outlined, in the human voice. Returns the node and
    -- the field's handle (key, set). `t`: text (a signal), placeholder,
    -- taking().
    function p.field(a: { [string]: any }): (any, any)
        local node, handle = field_mod.new {
            text = a.text,
            width = function() return p.inner() - 28 * f() end,
            font = typography.expressive,
            size = function() return m().font_secondary end,
            name = a.name,
            placeholder = a.placeholder,
            taking = a.taking,
        }
        local function edge(): string return if a.taking() then theme.primary() else theme.control_edge() end
        return g.capsule {
            width = p.inner,
            height = chip_height,
            padding_x = function() return 14 * f() end,
            direction = "row",
            align = "center",
            justify = "start",
            radius = function() return metrics_mod.radius_for(chip_height(), m()) end,
            fill = "#00000000",
            rim_top = edge,
            rim_bottom = edge,
            node,
        }, handle
    end

    -- A setting a slider moves: its value at once, under the hand, and the
    -- override written at most once a debounce while it moves and once
    -- more when it rests. A write per step rewrote the whole override at
    -- every motion and a quick drag fell behind. `write(v)` for a setting
    -- that is not one key (default: config.set at `path`).
    function p.live(path: string, fallback: any, write: ((any) -> ())?): (() -> any, (any) -> ())
        local held = g.signal(nil :: any)
        local timer: any = nil
        local function put(v: any) if write then write(v) else config.set(path, v) end end
        local function value(): any
            local h = held.value
            if h ~= nil then return h end
            return config.get(path, fallback)
        end
        local function set(v: any)
            if v == g.untracked(value) then return end
            held.value = v
            if timer then return end
            put(v)
            timer = g.after(timing.seconds.debounce, function()
                timer = nil
                local last = g.untracked(function() return held.value end)
                if last == nil then return end
                put(last)
                -- Let go once the file has been read back, not before: the
                -- control would step back to the old value for a moment.
                g.after(timing.seconds.debounce, function()
                    if timer == nil and g.untracked(function() return held.value end) == last then held.value = nil end
                end)
            end)
        end
        return value, set
    end

    -- Chips that go on to the next line when the row is full (Qt's Flow),
    -- laid out by Genoma's `flow`: `items()`, `key(item)`, and `chip(item)`
    -- building one from a getter. `gap` between chips; the lines are a row
    -- of controls apart (`gap_row`), as the rows of a well.
    function p.flow(a: { [string]: any }): any
        return g.each {
            direction = "row",
            flow = true,
            align = "start",
            width = a.width or p.inner,
            gap = function() return if a.gap then a.gap() else 6 * f() end,
            gap_lines = function() return m().gap_row end,
            items = a.items,
            key = a.key,
            row = a.chip,
        }
    end

    -- ---- The setup's pieces (components/Setup*.qml) ------------------------------

    -- A fact and its state: a dot, the name in Orbitron, and beside it what
    -- it is. Calm when in place, muted when not yet, active when it wants
    -- attention, alert when it failed. `a`: label (string or getter),
    -- detail(), state(), trailing (a node), present().
    function p.fact(a: { [string]: any }): any
        called.by(a.trailing, a.label)
        local function dot_colour(): string
            local s = a.state()
            if s == "calm" then return theme.calm() end
            if s == "active" then return theme.active() end
            if s == "alert" then return theme.alert() end
            return theme.text_faint()
        end
        local function trailing_room(): number return if a.trailing then (a.trailing_width or 110) * f() else 0 end
        return g.box {
            present = a.present,
            width = p.inner,
            direction = "row",
            align = "center",
            gap = function() return 8 * f() end,
            g.capsule {
                width = function() return 7 * f() end,
                height = function() return 7 * f() end,
                fill = dot_colour,
                rim_top = "#00000000",
                rim_bottom = "#00000000",
            },
            g.box {
                width = function() return 150 * f() end,
                padding_left = function() return 2 * f() end,
                g.text {
                    text = a.label,
                    color = theme.text,
                    font = typography.technical,
                    size = function() return m().font_meta end,
                    tracking = typography.label_tracking,
                    max_width = function() return 148 * f() end,
                },
            },
            g.text {
                text = a.detail,
                color = theme.text_muted,
                font = typography.expressive,
                size = function() return m().font_secondary end,
                wrap = true,
                max_width = function() return p.inner() - 7 * f() - 150 * f() - 24 * f() - trailing_room() end,
            },
            g.box { grow = 1 },
            -- Nothing when there is nothing: an empty box takes a gap,
            -- and what ends the row no longer meets the right edge.
            a.trailing,
        }
    end

    -- One answer among several: a ring that fills when it is the one
    -- chosen, the answer in Orbitron, what it means in IBM Plex Serif under it.
    -- `a`: label(), line(), chosen(), busy(), on_click.
    function p.option(a: { [string]: any }): any
        local hovered = g.signal(false)
        local function ring(): number return 12 * f() end
        local function edge(): string return if a.chosen() then theme.primary() else colour.alpha(theme.control_edge(), 0.7) end
        local sweep = require("components/sweep")
        return g.capsule {
            role = "radio",
            checked = a.chosen,
            width = p.inner,
            padding_x = function() return 14 * f() end,
            padding_y = function() return 10 * f() end,
            direction = "row",
            align = "center",
            justify = "start",
            gap = function() return 12 * f() end,
            radius = function() return m().radius_well end,
            fill = function() return if hovered.value then colour.alpha(theme.text(), 0.06) else "#00000000" end,
            rim_top = edge,
            rim_bottom = edge,
            on_hover = function(on: boolean) hovered.value = on end,
            on_click = a.on_click,
            g.box {
                width = function() return 16 * f() end,
                height = function() return 16 * f() end,
                align = "center",
                justify = "center",
                g.capsule {
                    present = function() return not a.busy() end,
                    width = ring,
                    height = ring,
                    align = "center",
                    justify = "center",
                    stroke = 1,
                    rim_top = function() return if a.chosen() then theme.primary() else theme.text_muted() end,
                    rim_bottom = function() return if a.chosen() then theme.primary() else theme.text_muted() end,
                    g.capsule {
                        opacity = function() return if a.chosen() then 1 else 0 end,
                        width = function() return ring() * 0.5 end,
                        height = function() return ring() * 0.5 end,
                        fill = theme.primary,
                        rim_top = "#00000000",
                        rim_bottom = "#00000000",
                    },
                },
                sweep.new { size = 16 * f(), present = a.busy, running = a.busy },
            },
            g.box {
                direction = "column",
                align = "start",
                gap = function() return 3 * f() end,
                g.text {
                    text = a.label,
                    color = function() return if a.chosen() then theme.primary() else theme.text() end,
                    font = typography.technical,
                    size = function() return math.round(12 * f()) end,
                    weight = function() return if a.chosen() then typography.weight_title else typography.weight_label end,
                    tracking = 0.04,
                },
                g.text {
                    text = a.line,
                    color = theme.text_muted,
                    font = typography.expressive,
                    size = function() return m().font_secondary end,
                    wrap = true,
                    max_width = function() return p.inner() - 28 * f() - 16 * f() - 12 * f() end,
                },
            },
        }
    end

    -- A command for a terminal, with COPY: what the setup offers when it must
    -- not or cannot do something itself.
    function p.command(command: () -> string, present: (() -> boolean)?): any
        local copied = g.signal(false)
        g.watch(command, function() copied.value = false end)
        local choice = require("components/choice")
        return g.capsule {
            present = present,
            width = p.inner,
            padding_left = function() return 12 * f() end,
            padding_right = function() return 6 * f() end,
            padding_y = function() return 6 * f() end,
            direction = "row",
            align = "center",
            justify = "between",
            radius = function() return m().radius_well end,
            fill = function() return colour.alpha(theme.text(), 0.04) end,
            rim_top = theme.line,
            rim_bottom = theme.line,
            g.text {
                text = command,
                color = theme.text,
                font = typography.technical,
                size = function() return m().font_meta end,
                tracking = 0.02,
                wrap = true,
                max_width = function() return p.inner() - 18 * f() - 90 * f() end,
            },
            choice.new {
                metrics = m,
                label = function() return if copied.value then "COPIED" else "COPY" end,
                on_click = function()
                    g.process { command = { "wl-copy", "--", g.untracked(command) } }
                    copied.value = true
                end,
            },
        }
    end

    -- A row that opens on what it holds: its icon, its name, a summary, and
    -- its tools at the end (NIRI's workspaces, rules and startup lines; the
    -- compositor's startup entries). `a`: open(), openable, icon(),
    -- name(), faint(), summary(), on_click, tools, trailing.
    function p.headline(a: { [string]: any }): any
        called.by(a.trailing, a.name)
        for _, node in a.tools or {} do called.by(node, a.name) end
        local hovered = g.signal(false)
        return g.capsule {
            role = "button",
            expanded = if a.openable then a.open else nil,
            width = p.inner,
            height = function() return 34 * f() end,
            direction = "row",
            align = "center",
            gap = function() return 10 * f() end,
            padding_left = function() return 10 * f() end,
            padding_right = function() return 4 * f() end,
            radius = function() return metrics_mod.radius_for(34 * f(), m()) end,
            fill = function()
                if a.open() then return colour.alpha(theme.primary(), 0.10) end
                return if hovered.value and a.openable then colour.alpha(theme.text(), 0.05) else "#00000000"
            end,
            rim_top = "#00000000",
            rim_bottom = "#00000000",
            on_hover = function(on: boolean) hovered.value = on end,
            on_click = a.on_click,
            g.icon { present = function() return a.icon and a.icon() ~= "" end, width = function() return 18 * f() end, height = function() return 18 * f() end, icon = function() return if a.icon then a.icon() else "" end },
            g.text {
                text = a.name,
                color = function() return if a.faint and a.faint() then theme.text_faint() else theme.text() end,
                font = typography.expressive,
                size = function() return m().font_secondary end,
                max_width = function() return p.inner() * 0.4 end,
            },
            g.text {
                text = a.summary,
                color = theme.text_muted,
                font = typography.technical,
                size = function() return m().font_meta end,
                tracking = typography.label_tracking,
                max_width = function() return p.inner() * 0.35 end,
            },
            g.box { grow = 1 },
            g.box {
                direction = "row",
                align = "center",
                gap = function() return 2 * f() end,
                opacity = function() return if hovered.value or a.open() then 1 else theme.tool_rest end,
                table.unpack(a.tools or {}),
            },
            a.trailing,
        }
    end

    -- The search's lens, as the shortcuts' (cells/settings_keybinds.luau):
    -- no well of its own, how many wells it found said on the other side,
    -- and a line when none answers.
    local search_node, search_field = field_mod.new {
        text = query,
        width = function() return t.width() - 140 * f() end,
        font = typography.expressive,
        size = function() return m().font_secondary end,
        placeholder = "Search this page",
        taking = function() return searching.value end,
    }
    local function counted(): (number, number)
        local found, all = 0, 0
        for _, w in registered do
            if w.there() then
                all += 1
                if finds(w.label, w.words) then found += 1 end
            end
        end
        return found, all
    end
    function p.search_bar(): any
        return g.box {
            width = t.width,
            direction = "column",
            align = "start",
            gap = function() return 4 * f() end,
            g.box {
                role = "button",
                name = "Search this page",
                width = t.width,
                height = function() return m().field_height end,
                direction = "row",
                align = "center",
                gap = function() return 10 * f() end,
                padding_left = function() return 6 * f() end,
                padding_right = function() return 6 * f() end,
                on_click = function() searching.value = true end,
                g.icon {
                    width = function() return 16 * f() end,
                    height = function() return 16 * f() end,
                    icon = "search",
                    gradient_top = function() return theme.gradient_top(theme.primary()) end,
                    gradient_bottom = function() return theme.gradient_bottom(theme.primary()) end,
                },
                g.box { grow = 1, search_node },
                g.text {
                    present = function() return #asked() > 0 end,
                    text = function()
                        local found, all = counted()
                        return found .. " of " .. all
                    end,
                    color = theme.text_muted,
                    font = typography.technical,
                    size = function() return m().font_meta end,
                    tracking = typography.label_tracking,
                },
            },
            g.box {
                present = function() return #asked() > 0 and (counted()) == 0 end,
                padding_left = function() return 6 * f() end,
                g.text {
                    text = function() return "Nothing on this page answers to “" .. (string.match(query.value, "^%s*(.-)%s*$") or "") .. "”." end,
                    color = theme.text_muted,
                    font = typography.expressive,
                    size = function() return m().font_secondary end,
                    max_width = function() return t.width() - 12 * f() end,
                    wrap = true,
                },
            },
        }
    end

    -- The page's keys: its own fields first (`handler`), then the search,
    -- which a letter typed anywhere on the page starts. Escape empties it,
    -- then lets the keys go; Enter, Up and Down let them go too.
    function p.keyed(handler: (string, string?, { [string]: any }) -> boolean)
        t.keyed(function(name: string, typed: string?, mods: { [string]: any }): boolean
            if handler(name, typed, mods) == true then
                searching.value = false
                return true
            end
            if not g.untracked(function() return searching.value end) then
                local plain = not (mods.ctrl or mods.alt or mods.logo)
                if not (plain and typed and string.match(typed, "^[%w%p]")) then return false end
                searching.value = true
            end
            if name == "Escape" then
                if g.untracked(function() return query.value end) ~= "" then search_field.set("") else searching.value = false end
                return true
            end
            if name == "Return" or name == "KP_Enter" or name == "Up" or name == "Down" or name == "Tab" or name == "ISO_Left_Tab" then
                searching.value = false
                return name == "Return" or name == "KP_Enter"
            end
            return search_field.key(name, typed, mods)
        end)
    end

    -- The page itself: its wells in a column, ten apart.
    function p.column(wells: { any }): any
        local out: { [any]: any } = {
            width = t.width,
            direction = "column",
            align = "start",
            gap = function() return 10 * f() end,
        }
        for _, node in wells do table.insert(out, node) end
        return g.box(out)
    end

    return p
end

return M
