--!strict
-- Settings → Appearance (cells/settings/SettingsAppearance.qml at
-- 11bb81e): how the shell looks, the handful of numbers the whole of it is
-- drawn from.
--
-- Every row writes straight into the override, and every surface is bound
-- to those values: a slider moved here is the desktop changing under the
-- hand, not a preview of one, which is why there is no apply button.
-- Sliders are controls, so they keep the primary for their whole travel.
--
-- Under the numbers, the palettes: Bioma's and the user's own, chosen with
-- a press, and the user's edited in place (a name and the four interface
-- roles, each by its hex, by hue, saturation and value, or by niri's
-- eyedropper).
local g = require("@genoma")
local colour = require("core/colour")
local config = require("core/config")
local metrics_mod = require("core/metrics")
local theme = require("core/theme")
local typography = require("core/typography")
local page = require("components/page")
local hint_mod = require("components/hint")
local segmented = require("components/segmented")
local formats = require("core/formats")
local slider = require("components/slider")
local switch = require("components/switch")
local choice_mod = require("components/choice")
local dropdown = require("components/dropdown")
local field_mod = require("components/field")
local palettes = require("services/palettes")
local light = require("components/light")

local M = {}

local CLEAR = "#00000000"

-- Each row: what it is called, where it is kept, its range, and how it
-- says itself. `step` snaps a travel to values that mean something.
local ROWS = {
    { label = "OPACITY", key = "cell.opacity", from = 0.3, to = 1, step = 0.01, unit = "%", scale = 100, fallback = 0.72 },
    { label = "RADIUS", key = "appearance.radius", from = 0, to = 100, step = 1, unit = "%", scale = 1, fallback = 100 },
    { label = "EDGE", key = "appearance.edge", from = 0, to = 32, step = 1, unit = " px", scale = 1, fallback = 12 },
    { label = "TISSUE", key = "tissue.padding", from = 2, to = 12, step = 1, unit = " px", scale = 1, fallback = 2 },
    { label = "GAP", key = "appearance.gap", from = 8, to = 48, step = 1, unit = " px", scale = 1, fallback = 24 },
}

local ROLE_LABELS = { background = "BACKGROUND", text = "TEXT", primary = "PRIMARY", secondary = "SECONDARY" }
local ROLE_LINES = {
    background = "The glass of every cell and tissue, and what the surfaces, the outlines and the shadows are made from. Light or dark follows it.",
    text = "Everything that is read: content, labels, figures.",
    primary = "Icons, controls, selections, and the indicators that have no state to say.",
    secondary = "The supporting accent, beside the primary.",
}

-- `t`: metrics(), width(), height(), keyed(handler).
function M.new(t: { [string]: any }): any
    local p = page.new(t)
    local f, line, section = p.factor, p.line, p.section
    local function m(): any return t.metrics() end
    local function row_height(): number return 44 * f() end
    local function label_width(): number return 92 * f() end
    -- The figures are right-aligned in a column of their own, and the
    -- sliders run from the labels to it: a longer travel is a finer control.
    local function value_width(): number return 56 * f() end
    local function slider_width(): number return math.max(0, t.width() - label_width() - value_width() - 24 * f()) end
    local function chip_height(): number return 28 * f() end

    local function label(text: string): any
        return g.text {
            width = label_width,
            text = text,
            color = theme.text,
            font = typography.technical,
            size = function() return m().font_secondary end,
            tracking = typography.label_tracking,
        }
    end
    -- The figure is a measurement: the machine's voice, tabular numerals.
    local function figure(text: () -> string, opacity: (() -> number)?): any
        return g.box {
            width = value_width,
            justify = "end",
            opacity = opacity,
            g.text {
                text = text,
                color = theme.text,
                font = typography.technical,
                size = function() return m().font_secondary end,
                tabular = true,
            },
        }
    end
    local function plain_row(children: { any }): any
        local out: { [any]: any } = { width = t.width, height = row_height, direction = "row", align = "center", gap = function() return 12 * f() end }
        for _, c in children do table.insert(out, c) end
        return g.box(out)
    end

    local function number_row(r: any): any
        local value, set = p.live(r.key, r.fallback)
        local span = r.to - r.from
        return plain_row {
            label(r.label),
            slider.new {
                name = r.label,
                says = function() return math.round(value() * r.scale) .. r.unit end,
                width = slider_width,
                factor = f,
                value = function() return (value() - r.from) / span end,
                dimmed = function() return false end,
                on_move = function(fraction: number)
                    local raw = r.from + fraction * span
                    local snapped = math.round(raw / r.step) * r.step
                    set(math.round(snapped * 1000) / 1000)
                end,
            },
            figure(function() return math.round(value() * r.scale) .. r.unit end),
        }
    end

    -- Scale is a membrane property, not a global one, so this moves every
    -- membrane together, and the floating tissues with them; the
    -- per-membrane choice is the Structure page's.
    local function density(): string
        for _, membrane in config.get("membranes", {}) do
            if membrane.scale then return membrane.scale end
        end
        return "normal"
    end
    local function set_density(name: string)
        local membranes = config.copy_list(g.untracked(function() return config.get("membranes", {}) end))
        for _, membrane in membranes do membrane.scale = name end
        local floats = config.copy_list(g.untracked(function() return config.get("floating", {}) end))
        for _, tissue in floats do tissue.scale = name end
        config.set_many({ { "membranes", membranes }, { "floating", floats } })
    end

    -- The glass's strength is a step written into niri's configuration
    -- (services/looks.luau).
    local function glass(): boolean return config.get("cell.blur", true) == true end
    local blur_value, blur_set = p.live("cell.blurStrength", 5, function(step: any)
        require("services/looks").set_blur(step)
    end)
    local steps = #metrics_mod.blur_steps
    local function strength(): number return math.clamp(math.floor(blur_value() + 0.5), 1, steps) end

    local numbers = {}
    for _, r in ROWS do table.insert(numbers, number_row(r)) end
    -- Whether the cells are glass at all, and how strong the glass is: one
    -- row, because the strength of glass that is off means nothing.
    table.insert(numbers, plain_row {
        label("BLUR"),
        switch.new { name = "Blur", on = glass, factor = f, on_toggle = function(value: boolean) config.set("cell.blur", value) end },
        slider.new {
            name = "Blur strength",
            says = function() return tostring(strength()) end,
            width = function() return slider_width() - 42 * f() - 12 * f() end,
            factor = f,
            dimmed = function() return not glass() end,
            value = function() return (strength() - 1) / (steps - 1) end,
            on_move = function(fraction: number) blur_set(1 + math.round(fraction * (steps - 1))) end,
        },
        figure(function() return tostring(strength()) end, function() return if glass() then 1 else 0.45 end),
    })
    -- The density step: three values, not a range.
    table.insert(numbers, plain_row {
        label("SCALE"),
        segmented.new {
            name = "Scale",
            metrics = m,
            font_size = function() return m().font_meta end,
            options = function()
                return { { key = "compact", label = "Compact" }, { key = "normal", label = "Normal" }, { key = "comfortable", label = "Comfortable" } }
            end,
            current = density,
            on_choose = set_density,
        },
    })
    -- One set of durations, moved together: the shell has a tempo.
    table.insert(numbers, plain_row {
        label("TIMING"),
        segmented.new {
            name = "Timing",
            metrics = m,
            font_size = function() return m().font_meta end,
            options = function()
                return { { key = "slow", label = "Slow" }, { key = "normal", label = "Normal" }, { key = "fast", label = "Fast" } }
            end,
            current = function()
                local speed = config.get("timing.speed", 1)
                return if speed > 1.15 then "slow" elseif speed < 0.85 then "fast" else "normal"
            end,
            on_choose = function(key: string)
                config.set("timing.speed", if key == "slow" then 1.4 elseif key == "fast" then 0.7 else 1)
            end,
        },
    })
    -- How things move, as well as how fast: organic, what travels arrives
    -- on a spring and goes a little past, threads sway behind what they
    -- hold; classic, every movement eases in and stops (core/timing.luau).
    table.insert(numbers, plain_row {
        label("MOTION"),
        segmented.new {
            name = "Motion",
            metrics = m,
            font_size = function() return m().font_meta end,
            options = function()
                return { { key = "classic", label = "Classic" }, { key = "organic", label = "Organic" } }
            end,
            current = function() return if config.get("appearance.motion", "organic") == "classic" then "classic" else "organic" end,
            on_choose = function(key: string) config.set("appearance.motion", key) end,
        },
    })

    -- The installed families a font row offers, each named in its own face,
    -- without symbol and bitmap faces nobody writes in. `keep` sees each
    -- family with the names already found, once they all are.
    local function families(query: { string }, keep: (name: string, found: { [string]: boolean }) -> boolean)
        local list = g.signal({} :: { { key: string, label: string } })
        local found: { [string]: boolean } = {}
        local names: { string } = {}
        pcall(function()
            g.process {
                command = query,
                on_line = function(line: string)
                    -- fc-list prints a spacing only for faces that declare
                    -- one: 90 and up are dual, mono and charcell.
                    local name, spacing = string.match(line, "^([^,\t]+)[^\t]*\t?(%d*)")
                    if name == nil or found[name] then return end
                    if spacing ~= nil and (tonumber(spacing) or 0) >= 90 then return end
                    if string.find(name, "%.pcf$") or string.find(name, "Emoji") or string.find(name, "Symbols")
                        or string.find(name, "SignWriting") or string.find(name, "Powerline") then
                        return
                    end
                    found[name] = true
                    table.insert(names, name)
                end,
                on_exit = function()
                    local kept: { { key: string, label: string } } = {}
                    table.sort(names, function(a: string, b: string) return string.lower(a) < string.lower(b) end)
                    for _, n in names do
                        if keep(n, found) then table.insert(kept, { key = n, label = n }) end
                    end
                    list.value = kept
                end,
            }
        end)
        return list
    end

    -- A dropdown over `list`, with the face in use first when it is not
    -- among them (a family since uninstalled, or typed into the override).
    -- `fallback`: the default's family, always there and always first.
    local function font_row(name: string, list: any, now: () -> string, key: string, fallback: string?): any
        local node = dropdown.new {
            name = name,
            metrics = m,
            width = function() return 220 * f() end,
            rows = 8,
            options = function()
                local options = list.value
                if fallback then
                    local ordered = { { key = fallback, label = fallback } }
                    for _, o in options do
                        if o.key ~= fallback then table.insert(ordered, o) end
                    end
                    options = ordered
                end
                local current = now()
                for _, o in options do
                    if o.key == current then return options end
                end
                local with = table.clone(options)
                table.insert(with, 1, { key = current, label = current })
                return with
            end,
            current = now,
            face = function(family: string) return family end,
            on_choose = function(family: string) config.set(key, family) end,
        }
        return plain_row { label(name), node }
    end

    -- The technical voice: what the machine measured, labels and figures
    -- (core/typography.luau). Orbitron is the design's and heads the list;
    -- any family that writes Latin may stand in, a monospaced one too. The
    -- lock screen and the greeter follow it, as they do the serif.
    local technicals = families({ "fc-list", ":lang=en", "--format", "%{family[0]}\n" },
        function(n: string): boolean return not string.find(n, "Nerd Font") end)
    table.insert(numbers, font_row("TECHNICAL", technicals, typography.technical, "fonts.technical", "Orbitron"))

    -- The expressive voice: what came from a person (core/typography.luau).
    -- Proportional families that write Latin; the lock screen and the
    -- greeter follow it (scripts/greeter-sync copies the face).
    local serifs = families({ "fc-list", ":lang=en", "--format", "%{family[0]}\t%{spacing}\n" },
        function(n: string): boolean
            return not string.find(n, "Nerd Font") and not string.find(n, "Mono")
        end)
    table.insert(numbers, font_row("SERIF", serifs, typography.expressive, "fonts.expressive"))

    -- What a grid of letters is set in: not the shell's, which has its two
    -- voices, but every terminal's on Genoma (Floema), through the
    -- desktop's theme file. The monospaced families installed.
    local monos = families({ "fc-list", ":spacing=mono", "family" }, function(n: string, found: { [string]: boolean }): boolean
        -- A Nerd Font's proportional-icon twin of its Mono one.
        return not (string.find(n, "Nerd Font$") and found[n .. " Mono"])
    end)
    table.insert(numbers, font_row("MONO", monos, typography.mono, "fonts.mono"))

    -- ---- Effects -------------------------------------------------------------------
    --
    -- Light and depth the design does not draw on its own (components/light.luau,
    -- structure/organisms.luau): each a switch, off unless chosen, each
    -- following something live. The lock screen and the greeter take the
    -- lights too.

    -- `instead`: the key of an effect it never runs with; switching this
    -- one on switches that one off.
    local function effect(title: string, key: string, said: () -> string, extra: any?, instead: string?): any
        local function on(): boolean return config.get(key, false) == true end
        local body = {}
        if extra then table.insert(body, extra(on)) end
        table.insert(body, line(said, theme.text_muted))
        return p.section(title, switch.new {
            on = on,
            factor = f,
            on_toggle = function(value: boolean)
                if value and instead and config.get(instead, false) == true then config.set(instead, false) end
                config.set(key, value)
            end,
        }, body)
    end
    -- How strong the light at the pointer is: a percentage of the drawn
    -- one, dimmed while the light is off.
    local function strength_row(on: () -> boolean): any
        local r = light.STRENGTH
        local value, set = p.live("appearance.pointer_light_strength", r.fallback)
        local span = r.to - r.from
        local function shown(): number return math.clamp(value(), r.from, r.to) end
        return g.box {
            width = p.inner,
            height = row_height,
            direction = "row",
            align = "center",
            gap = function() return 12 * f() end,
            g.box { width = label_width, p.label("STRENGTH") },
            slider.new {
                name = "Strength",
                says = function() return math.round(shown()) .. "%" end,
                width = function() return math.max(0, p.inner() - label_width() - value_width() - 24 * f()) end,
                factor = f,
                dimmed = function() return not on() end,
                value = function() return (shown() - r.from) / span end,
                on_move = function(fraction: number)
                    set(math.round((r.from + fraction * span) / r.step) * r.step)
                end,
            },
            figure(function() return math.round(shown()) .. "%" end, function() return if on() then 1 else 0.45 end),
        }
    end
    -- Depth on windows too: no program hears the pointer over another's
    -- window, so there the focused window stands in for it
    -- (structure/depth.luau).
    local function depth_windows_row(on: () -> boolean): any
        local function chosen(): boolean return config.get("appearance.depth_windows", false) == true end
        return g.box {
            width = p.inner,
            direction = "column",
            align = "start",
            gap = function() return 4 * f() end,
            g.box {
                width = p.inner,
                height = row_height,
                direction = "row",
                align = "center",
                justify = "between",
                opacity = function() return if on() then 1 else 0.45 end,
                p.label("ON WINDOWS"),
                switch.new {
                    name = "On windows",
                    on = chosen,
                    factor = f,
                    on_toggle = function(value: boolean) config.set("appearance.depth_windows", value) end,
                },
            },
            line(function()
                return "Over a window the pointer cannot be followed, so the focused window stands in for it: with focus following the mouse, close to the hand."
            end, theme.text_muted),
        }
    end
    -- The light's look, and how strong it is: one block under its switch.
    local function pointer_rows(on: () -> boolean): any
        return g.box {
            width = p.inner,
            direction = "column",
            align = "start",
            g.box {
                width = p.inner,
                height = row_height,
                direction = "row",
                align = "center",
                gap = function() return 12 * f() end,
                opacity = function() return if on() then 1 else 0.45 end,
                g.box { width = label_width, p.label("STYLE") },
                segmented.new {
                    name = "Style",
                    metrics = m,
                    font_size = function() return m().font_meta end,
                    options = function()
                        return { { key = "soft", label = "Soft" }, { key = "bioluminescent", label = "Bioluminescent" } }
                    end,
                    current = light.pointer_style,
                    on_choose = function(key: string) config.set("appearance.pointer_light_style", key) end,
                },
            },
            strength_row(on),
        }
    end
    local effects = {
        effect("LIGHT AT THE POINTER", "appearance.pointer_light", function()
            return if light.pointer_style() == "bioluminescent"
                then "A living light under the pointer, in the glass's own hue, on the cell or panel it is over and nowhere else. The hand stirs it: it flows as the pointer moves and is still when it stops."
                else "A soft light under the pointer, on the cell or panel it is over and nowhere else. It moves only when the pointer does."
        end, pointer_rows),
        effect("INNER LIGHT", "appearance.inner_light", function()
            return "The glass of every cell and panel catches light along its top edge, inside the rim. Drawn once; nothing moves."
        end),
        effect("DEPTH", "appearance.depth", function()
            return "The desktop gains depth under the pointer: the organisms and the wallpaper move against it, the organisms faster, as nearer things do, every screen together. For that, the desktop takes the pointer where no window is."
        end, depth_windows_row),
        effect("MYCELIUM", "appearance.mycelium", function()
            return "Streaks of light run out along the outlines of the wallpaper and divide at every branch, as a mould spreads. A few faint ones while you work; the longer nothing is touched, the more of them, brighter and faster, until they are a screensaver. They stop while windows cover the screen. A heavy effect: recommended only on a powerful computer. Never with colour cycling."
        end, nil, "appearance.colour_cycling"),
        effect("COLOUR CYCLING", "appearance.colour_cycling", function()
            return "The wallpaper's own colours turn in place, as in the colour-cycling pictures of old games: water, light and leaves shimmer while the picture holds still. Faint and slow while you work; the longer nothing is touched, the wider and faster, until it is a screensaver. It stops while windows cover the screen. It moves every pixel, which spares an OLED screen better than the mycelium. Never with the mycelium."
        end, nil, "appearance.mycelium"),
        effect("LEAVES", "appearance.leaves", function()
            return "Leaves in the theme's colours, blown across the wallpaper by the machine's fans. At their idle speed the leaves lie still along the foot of the screen; as the fans rise they are lifted and carried off, more of them and faster, and come down again as the fans slow. With no fan to read, the processor's temperature is the wind. They stop while windows cover the screen."
        end),
        effect("SHADOWS", "appearance.shadows", function()
            return "An open cell casts a soft shadow on what is under it, its panel and everything that buds out of it, so it reads as standing above the desktop. Only while it is open; not on the lock screen or the greeter."
        end),
        effect("ALERT GLOW", "appearance.alert_glow", function()
            return "A cell in alert glows in the alert colour outside its pill, stronger the further past its threshold: the vitals near their limit, a critical notification."
        end),
    }

    -- ---- The palettes ------------------------------------------------------------

    local function meta(text: string | () -> string, color: any): any
        return g.text {
            text = text,
            color = color or theme.text,
            font = typography.technical,
            size = function() return m().font_meta end,
            tracking = typography.label_tracking,
        }
    end
    local function dot(fill: () -> string, size: () -> number): any
        return g.capsule {
            width = size,
            height = size,
            radius = function() return size() / 2 end,
            fill = fill,
            rim_top = theme.line,
            rim_bottom = theme.line,
        }
    end

    -- A palette to choose: its four colours and its name.
    local function swatches(item: () -> any): any
        local hovered = g.signal(false)
        local function chosen(): boolean local c = palettes.current() return c ~= nil and c.file == item().file end
        local function edge(): string
            if chosen() then return theme.primary() end
            return if hovered.value then theme.text() else theme.control_edge()
        end
        local dots: { [any]: any } = { direction = "row", gap = function() return -3 * f() end }
        for _, role in palettes.roles do
            table.insert(dots, dot(function()
                local c = (item().colours or {})[role]
                return if type(c) == "string" and c ~= "" then c else CLEAR
            end, function() return 12 * f() end))
        end
        return g.capsule {
            role = "radio",
            checked = chosen,
            height = chip_height,
            direction = "row",
            align = "center",
            gap = function() return 8 * f() end,
            padding_left = function() return 10 * f() end,
            padding_right = function() return 12 * f() end,
            radius = function() return metrics_mod.radius_for(chip_height(), m()) end,
            fill = function() return if chosen() then theme.selection() else CLEAR end,
            rim_top = edge,
            rim_bottom = edge,
            on_hover = function(on: boolean) hovered.value = on end,
            on_click = function() palettes.choose(g.untracked(item).file) end,
            g.box(dots),
            meta(function() return string.upper(tostring(item().name or "")) end),
        }
    end

    -- ---- Your palette: the fields ------------------------------------------------

    local role = g.signal("primary")
    local typing = g.signal("") -- "name", a role, or ""
    local name_text = g.signal("")
    local name_node, name_field = field_mod.new {
        text = name_text,
        width = function() return p.inner() - 28 * f() end,
        font = typography.expressive,
        size = function() return m().font_secondary end,
        placeholder = "A name for the theme cell's list",
        taking = function() return typing.value == "name" end,
    }
    local function shown_name(): string return tostring(palettes.colours().name or "") end
    local function name_problem(): string
        local name = string.match(if typing.value == "name" then name_text.value else shown_name(), "^%s*(.-)%s*$") or ""
        if name == "" then return "A palette needs a name." end
        if palettes.name_taken(name) then return "Another palette already has this name." end
        return ""
    end

    local hex_text: { [string]: any } = {}
    local hex_field: { [string]: any } = {}
    local hex_node: { [string]: any } = {}
    for _, r in palettes.roles do
        hex_text[r] = g.signal("")
        hex_node[r], hex_field[r] = field_mod.new {
            text = hex_text[r],
            width = function() return 112 * f() - 28 * f() end,
            font = typography.technical,
            size = function() return m().font_meta end,
            taking = function() return typing.value == r end,
        }
        -- Each keystroke that makes a whole colour is the desktop changing.
        g.watch(function() return hex_text[r].value end, function(text: string)
            if g.untracked(function() return typing.value end) == r then palettes.set_role(r, text) end
        end)
    end

    local function release()
        local which = g.untracked(function() return typing.value end)
        if which == "name" then palettes.rename(g.untracked(function() return name_text.value end)) end
        typing.value = ""
    end
    local function start(which: string)
        release()
        typing.value = which
        if which == "name" then
            name_field.set(g.untracked(shown_name))
        else
            role.value = which
            hex_field[which].set(tostring(g.untracked(palettes.colours)[which] or ""))
        end
    end

    t.keyed(function(name: string, typed: string?, mods: { [string]: boolean }): boolean
        if name == "Escape" and g.untracked(function() return mono.open.value end) then
            mono.close()
            return true
        end
        local which = g.untracked(function() return typing.value end)
        if which == "" then return false end
        if name == "Escape" then
            typing.value = ""
            return true
        end
        if name == "Return" or name == "KP_Enter" then
            release()
            return true
        end
        if which ~= "name" then
            -- A hex is seven characters at most.
            local text = g.untracked(function() return hex_text[which].value end)
            if typed and typed ~= "" and #text >= 7 and not (mods.ctrl) then return true end
            return hex_field[which].key(name, typed, mods)
        end
        return name_field.key(name, typed, mods)
    end)

    local deleting = g.signal(false)
    g.watch(function() local c = palettes.current() return if c then c.file else "" end, function()
        deleting.value = false
        typing.value = ""
    end)

    local function outlined(node: any, width: () -> number, which: string, wrong: () -> boolean): any
        local function edge(): string
            if wrong() then return theme.alert() end
            return if typing.value == which then theme.primary() else theme.control_edge()
        end
        return g.capsule {
            role = "button",
            name = if which == "name" then "The palette's name" else ROLE_LABELS[which] .. " colour",
            description = if which == "name" then nil else function() return tostring(palettes.colours()[which] or "") end,
            width = width,
            height = chip_height,
            padding_x = function() return 14 * f() end,
            direction = "row",
            align = "center",
            justify = "start",
            radius = function() return metrics_mod.radius_for(chip_height(), m()) end,
            fill = CLEAR,
            rim_top = edge,
            rim_bottom = edge,
            on_click = function() start(which) end,
            node,
        }
    end

    -- An error lives where it happened, under the field, in IBM Plex Serif.
    local function problem(text: () -> string): any
        return g.box {
            present = function() return text() ~= "" end,
            direction = "row",
            align = "center",
            gap = function() return 6 * f() end,
            g.icon { width = function() return 12 * f() end, height = function() return 12 * f() end, icon = "error", color = theme.alert },
            g.text { text = text, color = theme.alert, font = typography.expressive, size = function() return m().font_secondary end },
        }
    end

    local function role_row(r: string): any
        local hovered = g.signal(false)
        local tool_hovered = g.signal(false)
        local function chosen(): boolean return role.value == r end
        local function hex(): string return tostring(palettes.colours()[r] or "") end
        local function hex_wrong(): boolean
            local text = if typing.value == r then hex_text[r].value else hex()
            return #string.gsub(text, "#", "") >= 6 and palettes.parse(text) == ""
        end
        return g.capsule {
            role = "button",
            selected = chosen,
            width = p.inner,
            height = function() return 34 * f() end,
            direction = "row",
            align = "center",
            gap = function() return 12 * f() end,
            padding_left = function() return 10 * f() end,
            padding_right = function() return 6 * f() end,
            radius = function() return metrics_mod.radius_for(34 * f(), m()) end,
            fill = function()
                if chosen() then return colour.alpha(theme.primary(), 0.10) end
                return if hovered.value then colour.alpha(theme.text(), 0.05) else CLEAR
            end,
            rim_top = CLEAR,
            rim_bottom = CLEAR,
            on_hover = function(on: boolean) hovered.value = on end,
            on_click = function() role.value = r end,
            dot(function() local h = hex() return if h ~= "" then h else CLEAR end, function() return 18 * f() end),
            meta(ROLE_LABELS[r]),
            g.box { grow = 1 },
            outlined(g.box {
                g.text {
                    present = function() return typing.value ~= r end,
                    text = hex,
                    color = theme.text,
                    font = typography.technical,
                    size = function() return m().font_meta end,
                    tracking = typography.label_tracking,
                },
                g.box { present = function() return typing.value == r end, hex_node[r] },
            }, function() return 112 * f() end, r, hex_wrong),
            g.box {
                role = "button",
                name = "Pick " .. string.lower(ROLE_LABELS[r]) .. " from the screen",
                width = function() return 22 * f() end,
                height = function() return 22 * f() end,
                align = "center",
                justify = "center",
                on_hover = function(on: boolean) tool_hovered.value = on end,
                on_click = function()
                    role.value = r
                    palettes.pick(r)
                end,
                g.icon {
                    width = function() return 13 * f() end,
                    height = function() return 13 * f() end,
                    icon = "picker",
                    color = function() return if tool_hovered.value or palettes.picking() == r then theme.primary() else theme.text() end,
                },
                hint_mod.new { text = "Pick from the screen", over = function() return tool_hovered.value end, factor = f },
            },
        }
    end

    -- One of hue, saturation and value: its name, the travel, the figure.
    -- A grey has no hue of its own; the one it last had is kept, so taking
    -- the saturation down and back up does not turn the colour red.
    local kept_hue = g.signal(0)
    g.effect(function()
        local h = palettes.hsv(role.value)
        if h >= 0 then g.untracked(function() kept_hue.value = h end) end
    end)
    -- And the three as the hand set them, for as long as the colour is still
    -- the one they made: read back from the hex, a dark colour has only a
    -- few saturations and hues to give (at a value of 2 %, six), and the
    -- sliders of a near-black background moved in steps (Akusen,
    -- 2026-11-16). A colour that came from elsewhere (typed, picked, another
    -- palette) is read from itself again.
    local held: any = g.signal(nil)
    local function hsv(): (number, number, number)
        local k = held.value
        local c = palettes.colours()[role.value]
        if k and k.role == role.value and type(c) == "string" and palettes.hex(c) == k.hex then
            return k.h, k.s, k.v
        end
        local h, s, v = palettes.hsv(role.value)
        return (if h >= 0 then h else kept_hue.value), s, v
    end
    local function channel(name: string, which: number, scale: number, unit: string): any
        local function value(): number
            local h, s, v = hsv()
            return if which == 1 then h elseif which == 2 then s else v
        end
        return g.box {
            width = p.inner,
            height = chip_height,
            direction = "row",
            align = "center",
            gap = function() return 0 end,
            g.box { width = label_width, meta(name) },
            slider.new {
                name = name,
                width = function() return p.inner() - label_width() - value_width() - 12 * f() end,
                factor = f,
                dimmed = function() return false end,
                value = value,
                on_move = function(fraction: number)
                    local r = g.untracked(function() return role.value end)
                    -- g.untracked hands back one value: the three go through a table.
                    local packed = g.untracked(function() return table.pack(hsv()) end)
                    local h, s, v = packed[1], packed[2], packed[3]
                    if which == 1 then
                        h = math.min(fraction, 0.999)
                        kept_hue.value = h
                    elseif which == 2 then s = fraction
                    else v = fraction end
                    held.value = { role = r, h = h, s = s, v = v,
                        hex = palettes.hex(colour.format(colour.hsva(h, s, v, 1))) }
                    palettes.set_hsv(r, h, s, v)
                end,
            },
            g.box { width = function() return 12 * f() end },
            figure(function() return math.round(value() * scale) .. unit end),
        }
    end

    local roles = {}
    for _, r in palettes.roles do table.insert(roles, role_row(r)) end

    local palette_well = section("PALETTE", nil, {
        p.flow {
            items = function()
                local out = {}
                for _, palette in theme.palettes() do table.insert(out, { kind = "palette", palette = palette }) end
                table.insert(out, { kind = "new" })
                return out
            end,
            key = function(item: any) return if item.kind == "new" then "new" else item.palette.file end,
            chip = function(item: () -> any): any
                if g.untracked(item).kind == "new" then return p.offer("NEW", palettes.create) end
                return swatches(function() return item().palette end)
            end,
        },
        line(function()
            if theme.source() == "matugen" then
                return "The colours on screen come from the wallpaper. A palette chosen here sets them by hand instead; NEW keeps the wallpaper's as a palette of your own, to change."
            end
            if palettes.editable() then
                return "Yours, kept in ~/.config/bioma/palettes/" .. palettes.current().file .. ".json: a file you can copy to somebody else."
            end
            return "Bioma's own palettes are kept as they ship. NEW starts one of your own from the colours on screen now."
        end),
    })

    local yours = section("YOUR PALETTE", choice_mod.new {
        label = function() return if deleting.value then "DELETE?" else "DELETE" end,
        kind = function() return if deleting.value then "alert" else "plain" end,
        metrics = m,
        on_click = function()
            if not g.untracked(function() return deleting.value end) then
                deleting.value = true
                return
            end
            deleting.value = false
            palettes.remove()
        end,
    }, {
        outlined(g.box {
            g.text {
                present = function() return typing.value ~= "name" end,
                text = function() local n = shown_name() return if n ~= "" then n else "A name for the theme cell's list" end,
                color = function() return if shown_name() ~= "" then theme.text() else theme.text_faint() end,
                font = typography.expressive,
                size = function() return m().font_secondary end,
            },
            g.box { present = function() return typing.value == "name" end, name_node },
        }, p.inner, "name", function() return name_problem() ~= "" end),
        problem(name_problem),
        g.box { direction = "column", gap = function() return 2 * f() end, table.unpack(roles) },
        channel("HUE", 1, 360, "°"),
        channel("SATURATION", 2, 100, "%"),
        channel("VALUE", 3, 100, "%"),
        line(function() return ROLE_LINES[role.value] end, theme.text_muted),
    }, palettes.editable)

    -- How times, dates and numbers are written, everywhere: the shell, the
    -- lock, the greeter (core/formats.luau). Each choice is shown as what it
    -- writes; Auto is what the system's locale says, spelled out under them.
    local function format_row(name: string, options: () -> { any }, current: () -> string, key: string): any
        return g.box {
            width = p.inner,
            height = row_height,
            direction = "row",
            align = "center",
            gap = function() return 12 * f() end,
            label(name),
            segmented.new {
                name = name,
                metrics = m,
                font_size = function() return m().font_meta end,
                options = options,
                current = current,
                on_choose = function(choice: string) config.set(key, choice) end,
            },
        }
    end
    local function auto_said(): string
        return "Auto follows the system: "
            .. (if formats.system_twelve() then "2:05 PM" else "14:05") .. ", "
            .. (if formats.system_month_first() then "December 22" else "22 December") .. ", "
            .. (if formats.system_comma() then "1,5" else "1.5")
    end
    local formats_well = section("FORMATS", nil, {
        format_row("TIME", function()
            return { { key = "auto", label = "Auto" }, { key = "24h", label = "14:05" }, { key = "12h", label = "2:05 PM" } }
        end, formats.time_choice, "formats.time"),
        format_row("DATE", function()
            return { { key = "auto", label = "Auto" }, { key = "day_month", label = "22 Dec" }, { key = "month_day", label = "Dec 22" } }
        end, formats.date_choice, "formats.date"),
        format_row("NUMBERS", function()
            return { { key = "auto", label = "Auto" }, { key = "point", label = "1.5" }, { key = "comma", label = "1,5" } }
        end, formats.numbers_choice, "formats.numbers"),
        line(auto_said, theme.text_muted),
    }, nil, "time date clock 12 24 hour am pm month day decimal comma point number locale region format")

    local column: { any } = {}
    table.insert(column, g.box { direction = "column", table.unpack(numbers) })
    table.insert(column, formats_well)
    for _, well in effects do table.insert(column, well) end
    table.insert(column, palette_well)
    table.insert(column, yours)
    return p.column(column)
end

return M
