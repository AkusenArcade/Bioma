--!strict
-- Settings → Hyprland, Umbriel or Stroma: the page that stands where NIRI does when
-- another compositor runs (cells/settings_niri.luau is niri's), with what
-- that compositor can be told from here (services/compositor_settings.luau):
-- the gaps, the border, the focus following the pointer, the hot corners
-- (Stroma's by monitor), num lock, the mouse and the touchpad, the layouts (everywhere, by
-- monitor and by workspace), the window opacity and the window rules; on
-- Stroma, the title bars, the monitors where a game may tear (TEARING), the terminals that give their place to what they start (SWALLOWING), the resolution while Steam streams (STEAM REMOTE PLAY), the applications that bind into a tissue by themselves (TISSUES)
-- and the programs allowed for good to capture or type (PERMISSIONS);
-- what starts with the session (AT STARTUP, SERVICES:
-- cells/settings_startup.luau). A search at the top keeps the wells that
-- answer to what is typed (components/page.luau).
-- What the compositor running cannot be told (Stroma has no border, mouse
-- or touchpad settings yet) is not shown.
--
-- One well per setting, as on NIRI, and a line in IBM Plex Serif saying what the
-- current choice does. Every choice is written into one file of Bioma's,
-- which wins over the same setting in the compositor's own files; a
-- setting never touched here is left to them.
local g = require("@genoma")
local called = require("components/called")
local theme = require("core/theme")
local typography = require("core/typography")
local page = require("components/page")
local amount_mod = require("components/amount")
local zones_mod = require("components/zones")
local switch = require("components/switch")
local choice_mod = require("components/choice")
local segmented = require("components/segmented")
local field_mod = require("components/field")
local colour = require("core/colour")
local metrics_mod = require("core/metrics")
local apps = require("core/apps")
local compositor = require("services/compositor")
local monitors = require("services/monitors")
local settings = require("services/compositor_settings")
local startup_mod = require("cells/settings_startup")
local WORDS = require("cells/settings_words")
local soften = require("structure/soften")
local keys_shown = require("structure/keys_shown")
local config = require("core/config")

local M = {}

local CLEAR = "#00000000"

local CORNER_LABELS = { top_left = "TOP LEFT", top_right = "TOP RIGHT", bottom_left = "BOTTOM LEFT", bottom_right = "BOTTOM RIGHT" }

-- `t`: metrics(), width(), height(), keyed(handler).
function M.new(t: { [string]: any }): any
    local p = page.new(t)
    local f, line = p.factor, p.line
    -- Each well found by the search by its label and what it is about.
    local function section(label: string, trailing: any?, body: { any }, present: (() -> boolean)?): any
        return p.section(label, trailing, body, present, WORDS[label])
    end
    local function m(): any return t.metrics() end
    local function busy(): boolean return settings.busy() end
    local function meta(text: string | () -> string, color: any): any
        return g.text {
            text = text,
            color = color or theme.text,
            font = typography.technical,
            size = function() return m().font_meta end,
            tracking = typography.label_tracking,
        }
    end
    -- Where the choice is: Bioma's file once one is made here, the
    -- compositor's own files until then.
    local function written(...: string): string
        for _, id in { ... } do
            if settings.chosen(id) then return "Written in " .. settings.file .. "." end
        end
        return "As " .. settings.title .. "'s own files say; a change here goes in " .. settings.file .. "."
    end

    local function amount_of(value: () -> number?, set: (number) -> (), from: number, to: number, step: number, unit: string, width: (() -> number)?): any
        return amount_mod.new {
            value = value, set = set, from = from, to = to, step = step, unit = unit,
            width = width or p.inner, metrics = m, dimmed = busy,
        }
    end
    local function amount(id: string, from: number, to: number, step: number, unit: string, scale: number?): any
        local k = scale or 1
        return amount_of(function()
            local v = settings.value(id)
            return if type(v) == "number" then v * k else nil
        end, function(v: number) settings.set(id, v / k) end, from, to, step, unit)
    end
    local function on(id: string): boolean return settings.value(id) == true end
    local function toggle(id: string): any
        return switch.new {
            on = function() return on(id) end,
            factor = f,
            dimmed = busy,
            on_toggle = function(value: boolean) settings.set(id, value) end,
        }
    end
    local function labelled(label: string, body: any): any
        called.by(body, label)
        return g.box {
            direction = "column",
            gap = function() return 6 * f() end,
            g.box { width = p.inner, direction = "row", meta(label, theme.text_muted) },
            body,
        }
    end

    local error_line = g.box {
        present = function() return settings.error() ~= "" end,
        line(function() return settings.error() end, theme.alert),
    }

    local gaps = section("GAPS", nil, {
        amount("gaps", 0, 48, 1, " px"),
        line(function()
            local n = settings.value("gaps") or 0
            return (if n == 0 then "Windows touch each other and the edges of the screen. "
                else n .. " px between windows, and between them and the edges of the screen. ") .. written("gaps")
        end),
    })

    local border = section("BORDER", nil, {
        amount("border", 0, 8, 1, " px"),
        line(function()
            local n = settings.value("border") or 0
            return (if n == 0 then "No border marks the focused window. " else n .. " px around every window, lit on the focused one. ") .. written("border")
        end),
    }, function() return settings.supports("border") end)

    local follows = section("FOCUS FOLLOWS THE POINTER", toggle("follows"), {
        line(function()
            return (if on("follows")
                then "The window under the pointer takes the focus as soon as the pointer is on it, without a click. "
                else "A window takes the focus when it is clicked, or reached from the keyboard. ") .. written("follows")
        end),
    })

    -- Off while the focus follows the pointer, the pointer is left over
    -- another window, which takes the focus back at the next move: said.
    local warp = section("POINTER GOES WITH THE FOCUS", toggle("warp"), {
        line(function()
            return (if on("warp")
                then "The pointer moves to the middle of a window reached from the keyboard, the dock or the switcher. "
                elseif on("follows")
                then "The pointer stays where it is. The focus follows it, so moving it over another window takes the focus from the one just reached. "
                else "The pointer stays where it is when a window is reached from the keyboard, the dock or the switcher. ") .. written("warp")
        end),
    }, function() return settings.supports("warp") end)

    -- The four corners, standing where they are: Umbriel's on every
    -- monitor at once; Stroma's the same on every monitor or, with "same on
    -- every monitor" off (one switch for the desktop), each monitor its own
    -- (`corners_of`, the monitor shown).
    local by_monitor = settings.has_hot_corners_by_monitor()
    local corners_of = g.signal("")
    local function same(): boolean return not by_monitor or settings.hot_corners_same() end
    local function names(): { string }
        local out = {}
        for _, o in monitors.outputs() do table.insert(out, o.name) end
        return out
    end
    local function scope(): string?
        if same() then return nil end
        local all = names()
        if table.find(all, corners_of.value) then return corners_of.value end
        return all[1]
    end
    local function hot(corner: string): boolean
        if by_monitor then return table.find(settings.hot_corners(scope()), corner) ~= nil end
        return on("corner_" .. corner)
    end
    local function flip(corner: string)
        if not by_monitor then
            local id = "corner_" .. corner
            settings.set(id, not g.untracked(function() return on(id) end))
            return
        end
        local where = g.untracked(scope)
        local list = table.clone(g.untracked(function() return settings.hot_corners(where) end))
        local at = table.find(list, corner)
        if at then table.remove(list, at) else table.insert(list, corner) end
        settings.set_hot_corners(where, list)
    end
    local function corner_chip(corner: string): any
        return choice_mod.new {
            chosen = true,
            id = "corner-" .. corner,
            label = CORNER_LABELS[corner],
            kind = function() return if hot(corner) then "primary" else "plain" end,
            metrics = m,
            dimmed = busy,
            on_click = function() flip(corner) end,
        }
    end
    local function corner_column(top: string, bottom: string, align: string): any
        return g.box { direction = "column", align = align, gap = function() return 6 * f() end, corner_chip(top), corner_chip(bottom) }
    end
    local function corners_written(): string
        if by_monitor then
            return if settings.hot_corners_chosen() then "Written in " .. settings.file .. "."
                else "As " .. settings.title .. "'s own files say; a change here goes in " .. settings.file .. "."
        end
        return written("corner_top_left", "corner_top_right", "corner_bottom_left", "corner_bottom_right")
    end
    local hot_corners = section("HOT CORNERS", nil, {
        g.box {
            present = function() return by_monitor end,
            p.row("SAME ON EVERY MONITOR", switch.new {
                on = same,
                factor = f,
                dimmed = busy,
                on_toggle = function(to: boolean) settings.set_hot_corners_same(to, g.untracked(names)) end,
            }),
        },
        g.box {
            present = function() return not same() end,
            segmented.new {
                name = "Monitor",
                metrics = m,
                font_size = function() return m().font_meta end,
                button_height = function() return 26 * f() end,
                button_padding = function() return 10 * f() end,
                options = function()
                    local out = {}
                    for _, n in names() do table.insert(out, { key = n, label = n }) end
                    return out
                end,
                current = function() return scope() or "" end,
                on_choose = function(key: string) corners_of.value = key end,
            },
        },
        g.box {
            width = p.inner,
            direction = "row",
            justify = "between",
            corner_column("top_left", "bottom_left", "start"),
            corner_column("top_right", "bottom_right", "end"),
        },
        line(function()
            local names = {}
            for _, c in settings.corners do
                if hot(c) then table.insert(names, string.lower(CORNER_LABELS[c])) end
            end
            local screen = if scope() then scope() :: string else "a screen"
            if #names == 0 then
                return (if scope() then "No corner of " .. screen .. " opens the overview" else "No corner opens the overview")
                    .. "; its key still does. " .. corners_written()
            end
            local list = if #names == 1 then names[1] else table.concat(names, ", ", 1, #names - 1) .. " or " .. names[#names]
            return "Pushing the pointer into the " .. list .. " corner of " .. screen .. " opens the overview. "
                .. (if by_monitor and not scope() then "A monitor below or beside another may want its own (\"same on every monitor\" off): the pointer crosses its corners on the way. " else "")
                .. corners_written()
        end),
    }, function() return settings.supports("corner_top_left") or by_monitor end)

    local restore = section("RESTORE THE SESSION", toggle("restore"), {
        line(function()
            return (if on("restore")
                then "The programs whose windows were open when the session ended start again, each window back in its room, at its size, as wide. "
                else "Each session starts with only what starts with it. ")
                .. written("restore")
        end),
    }, function() return settings.supports("restore") end)

    -- Stroma's windows out of focus behind an open cell
    -- (structure/soften.luau): off unless chosen, then how far.
    local function softening(): boolean return soften.on() end
    local softened = section("SOFTEN BEHIND A CELL", switch.new {
        on = softening,
        factor = f,
        on_toggle = function(value: boolean) config.set("soften.on", value) end,
    }, {
        g.box {
            present = softening,
            amount_of(soften.blur, function(v: number) config.set("soften.blur", v) end, 1, 10, 1, " px"),
        },
        line(function()
            return if soften.on()
                then "While a cell is open, the windows on its monitor go " .. math.round(soften.blur()) .. " px out of focus, with the organisms, and come back as it closes. A fullscreen window is left as it is."
                else "The windows stay sharp while a cell is open in front of them."
        end),
    }, soften.offered)

    -- The keys pressed said on the screen, for a video
    -- (structure/keys_shown.luau): Stroma's alone.
    local shown_keys = section("SHOW THE KEYS PRESSED", switch.new {
        on = keys_shown.on,
        factor = f,
        on_toggle = function(value: boolean) config.set("keys_shown.on", value) end,
    }, {
        line(function()
            return if keys_shown.on()
                then "Each combination pressed with Super, Ctrl or Alt, a click or the wheel with them, is shown low in the middle of the screen with what it does. Typing is never shown, nor anything while the screen is locked."
                else "The keys pressed are not shown. On, each combination is, for a video or a presentation."
        end),
    }, keys_shown.offered)

    local numlock = section("NUM LOCK AT START", toggle("numlock"), {
        line(function()
            return (if on("numlock")
                then "The keypad types figures from the moment the session starts. "
                else "The keypad moves the cursor until num lock is pressed. ") .. written("numlock")
        end),
    })

    local mouse = section("MOUSE", nil, {
        labelled("SPEED", amount("mouse_speed", -1, 1, 0.1, "")),
        g.box {
            present = function() return settings.supports("mouse_scroll") end,
            labelled("SCROLLING SPEED", amount("mouse_scroll", 0.1, 3, 0.1, "×")),
        },
        p.row("FLAT ACCELERATION", toggle("mouse_flat")),
        p.row("NATURAL SCROLLING", toggle("mouse_natural")),
        p.row("LEFT-HANDED", toggle("mouse_left")),
        line(function()
            local speed = settings.value("mouse_speed") or 0
            return (if speed == 0 then "At libinput's own speed" elseif speed > 0 then "Faster than libinput's own speed" else "Slower than libinput's own speed")
                .. (if on("mouse_flat") then ", the pointer moving as far as the hand does at any pace. " else ", the pointer going further when the hand moves fast. ")
                .. (if on("mouse_natural") then "Scrolling is reversed: the content moves with the hand. " else "Scrolling down goes down the page. ")
                .. (if on("mouse_left") then "The buttons are swapped for the left hand. " else "")
                .. written("mouse_speed", "mouse_scroll", "mouse_flat", "mouse_natural", "mouse_left")
        end),
    }, function() return settings.supports("mouse_speed") end)

    local touchpad = section("TOUCHPAD", nil, {
        p.row("TAP TO CLICK", toggle("tap")),
        p.row("RIGHT CLICK WITH TWO FINGERS", toggle("two_finger_click")),
        g.box {
            present = function() return settings.supports("touchpad_scroll") end,
            labelled("SCROLLING SPEED", amount("touchpad_scroll", 0.1, 3, 0.1, "×")),
        },
        p.row("NATURAL SCROLLING", toggle("touchpad_natural")),
        g.box {
            present = function() return settings.supports("touchpad_left") end,
            p.row("LEFT-HANDED", toggle("touchpad_left")),
        },
        p.row("OFF WHILE TYPING", toggle("typing")),
        line(function()
            return (if on("tap") then "A tap clicks. " else "Only a press clicks. ")
                .. (if on("two_finger_click") then "Pressed with two fingers anywhere, it is the right button. "
                    else "Pressed in its bottom right corner, it is the right button. ")
                .. (if on("touchpad_natural") then "Scrolling is reversed: the content moves with the fingers. " else "Scrolling down goes down the page. ")
                .. (if on("touchpad_left") then "The buttons are swapped for the left hand; a tap is not. " else "")
                .. (if on("typing") then "It goes quiet while the keyboard is in use. " else "")
                .. written("tap", "two_finger_click", "touchpad_scroll", "touchpad_natural", "touchpad_left", "typing")
        end),
    }, function() return settings.has_touchpad() and settings.supports("tap") end)

    local title_bars = section("TITLE BARS", toggle("title_bars"), {
        line(function()
            return (if on("title_bars")
                then "A window that draws no bar of its own gets one: its program's icon and title, and buttons to send it to the scratchpad, make it fullscreen and close it. Drag the bar to move the window, double-click it to maximize. "
                else "Windows have no title bar; the keys and the overview move and close them. ") .. written("title_bars")
        end),
    }, function() return settings.supports("title_bars") end)

    -- Each monitor its own: one may be for games and the other not.
    local tearing = section("TEARING", nil, {
        g.each {
            direction = "column",
            gap = function() return m().gap_row end,
            items = names,
            key = function(n: string) return n end,
            row = function(item: () -> string)
                local monitor = g.untracked(item)
                return p.row(monitor, switch.new {
                    name = "Tearing on " .. monitor,
                    on = function() return settings.tears(monitor) end,
                    factor = f,
                    dimmed = busy,
                    on_toggle = function(value: boolean) settings.set_tears(monitor, value) end,
                })
            end,
        },
        line(function()
            local some = false
            for _, n in names() do some = some or settings.tears(n) end
            return (if some
                then "A fullscreen game with its vertical sync off shows each frame the moment it is ready: a little sooner, with a line across the picture where two frames meet. "
                else "Every frame waits for the monitor, so a picture is never cut in two. On, a fullscreen game with its vertical sync off answers a little sooner. ")
                .. "Written in " .. settings.file .. "."
        end),
    }, function() return settings.supports("tearing") end)

    local swallowing = section("SWALLOWING", nil, {
        g.each {
            direction = "column",
            gap = function() return m().gap_row end,
            items = apps.terminals,
            key = function(e: any) return e.id end,
            row = function(item: () -> any)
                local e = g.untracked(item)
                return p.row(string.upper(e.name), switch.new {
                    name = "Swallowing in " .. e.name,
                    on = function() return settings.swallows(e.id) end,
                    factor = f,
                    dimmed = busy,
                    on_toggle = function(value: boolean) settings.set_swallows(e.id, value) end,
                })
            end,
        },
        line(function()
            local all, some = apps.terminals(), false
            if #all == 0 then return "No terminal is installed." end
            for _, e in all do some = some or settings.swallows(e.id) end
            return (if some
                then "A window opened by a program started from the terminal takes the terminal's place, tabs and all, and gives it back when it closes. A window rule can keep a program beside it. "
                else "A window opened from a terminal stands beside it. On, it takes the terminal's place until it closes. ")
                .. "Written in " .. settings.file .. "."
        end),
    }, function() return settings.has_swallowing() and settings.swallow_known() end)

    -- A size of one's own for the stream, typed; nothing typed, the device's.
    local sizing = g.signal(false)
    local size_text = g.signal("")
    local size_node, size_field = p.field {
        text = size_text,
        placeholder = "Automatic",
        name = "Resolution",
        taking = function() return sizing.value end,
    }
    local function size_words(v: any): string
        return if type(v) == "table" and v[1] and v[2] then string.format("%d × %d", v[1], v[2]) else ""
    end
    local function stream_size(): string return size_words(settings.value("stream_size")) end
    local function typed_size(): string return string.match(size_text.value, "^%s*(.-)%s*$") or "" end
    local function size_problem(): string
        if not sizing.value or typed_size() == "" then return "" end
        local _, why = settings.parse_size(typed_size())
        return why
    end
    -- What is kept, in the field: while it is not being typed in.
    g.effect(function()
        local kept = stream_size()
        if not sizing.value then g.untracked(function() size_field.set(kept) end) end
    end)
    local function commit_size()
        if not g.untracked(function() return sizing.value end) then return end
        local wanted = g.untracked(typed_size)
        if g.untracked(size_problem) == "" and wanted ~= g.untracked(stream_size) then
            settings.set("stream_size", if wanted == "" then nil else (settings.parse_size(wanted)))
        end
        sizing.value = false
    end
    local rest: () -> ()

    local streaming = section("STEAM REMOTE PLAY", toggle("stream_match"), {
        g.box {
            present = function() return on("stream_match") end,
            direction = "column",
            align = "start",
            gap = function() return 6 * f() end,
            meta("RESOLUTION", theme.text_muted),
            g.box {
                id = "stream-size",
                cursor = "text",
                on_click = function()
                    if g.untracked(function() return sizing.value or busy() end) then return end
                    rest()
                    sizing.value = true
                end,
                size_node,
            },
            g.box {
                present = function() return size_problem() ~= "" end,
                line(size_problem, theme.alert),
            },
        },
        line(function()
            local size = stream_size()
            return (if not on("stream_match")
                then "Steam sends the monitor at its own resolution, whatever the device's shape. "
                elseif size ~= ""
                then "While Steam streams to another device, the monitor it sends takes " .. size .. ", whatever the device says of itself, and has its own back as the stream ends. Empty the field for the device's own. "
                else "While Steam streams to another device, a Steam Deck or a phone, the monitor it sends takes that device's resolution, whole in the middle of the panel, and has its own back as the stream ends. A device that does not say its resolution is taken as 16:9. Write one here for a device that says the wrong one, such as a Steam Deck on an external monitor. ")
                .. written("stream_match", "stream_size")
        end),
    }, function() return settings.supports("stream_match") end)

    local opacity = section("WINDOW OPACITY", nil, {
        labelled("IN FOCUS", amount("opacity_focused", 10, 100, 5, "%", 100)),
        labelled("OUT OF FOCUS", amount("opacity_unfocused", 10, 100, 5, "%", 100)),
        line(function() return "Every window's opacity, with and without the focus. " .. written("opacity_focused", "opacity_unfocused") end),
    }, function() return settings.supports("opacity_focused") end)

    -- ---- Layouts -----------------------------------------------------

    local LAYOUT_LABELS = { dwindle = "Dwindle", master = "Master", scrolling = "Scrolling", monocle = "Monocle", stacking = "Stacking" }
    local LAYOUT_SAYS = {
        dwindle = "each new window halves the one in focus",
        master = "one large window, the others stacked beside it",
        scrolling = "columns in a strip that scrolls, as on niri",
        monocle = "one window at a time, filling the screen",
        stacking = "windows where they are put, one over another",
    }
    local function layout_choice(current: () -> string, choose: (string) -> (), same: boolean, name: (() -> string)?): any
        return segmented.new {
            name = name,
            metrics = m,
            font_size = function() return m().font_meta end,
            button_height = function() return 26 * f() end,
            button_padding = function() return 10 * f() end,
            options = function()
                local out = {}
                if same then table.insert(out, { key = "", label = "Same" }) end
                for _, key in settings.layouts do table.insert(out, { key = key, label = LAYOUT_LABELS[key] }) end
                return out
            end,
            current = current,
            on_choose = function(key: string) if key ~= g.untracked(current) then choose(key) end end,
        }
    end
    -- `theirs`: whether one is laid out by the person's own file alone.
    local function layout_rows(of: string, names: () -> { string }, label: ((string) -> string)?, theirs: ((string) -> boolean)?): any
        return g.each {
            direction = "column",
            gap = function() return 6 * f() end,
            items = names,
            key = function(which: string) return which end,
            row = function(which: () -> string)
                local function own(): boolean return theirs ~= nil and theirs(which()) end
                return p.row(function() return if label then label(which()) else which() end, g.box {
                    g.box {
                        present = function() return not own() end,
                        layout_choice(
                            function() return settings.layout_for(of, which()) or "" end,
                            function(key: string) settings.set_layout(of, g.untracked(which), if key ~= "" then key else nil) end,
                            true, function() return "Layout of " .. (if label then label(which()) else which()) end),
                    },
                    g.box {
                        present = own,
                        g.text {
                            text = "declared in your " .. settings.main .. ": its layout is set there",
                            color = theme.text_muted,
                            font = typography.expressive,
                            size = function() return m().font_secondary end,
                        },
                    },
                })
            end,
        }
    end
    -- What can be chosen for: there now, or chosen before.
    local function named(of: string, here: () -> { string }): () -> { string }
        local list = g.computed(function(): { string }
            local out = here()
            for _, n in settings.layout_names(of) do
                if not table.find(out, n) then table.insert(out, n) end
            end
            table.sort(out, function(a, b)
                local x, y = tonumber(a), tonumber(b)
                if x and y then return x < y end
                if x or y then return x ~= nil end
                return a < b
            end)
            return out
        end)
        return function() return list.value end
    end
    -- A workspace by the name it has, or else by Hyprland's number for it, which
    -- is not the place it has on its monitor, or by its monitor and place on
    -- Umbriel ("DP-1:2"), whose own ids are not places either.
    local function workspace_key(ws: any): string
        if ws.name ~= "" then return ws.name end
        return if settings.name == "umbriel" then ws.output .. ":" .. ws.idx else ws.id
    end
    local function workspace_names(): { string }
        local out = {}
        for _, ws in compositor.workspace_list() do
            local n = workspace_key(ws)
            if not table.find(out, n) and string.sub(n, 1, 8) ~= "special:" then table.insert(out, n) end
        end
        return out
    end
    -- Where it is now, beside it.
    local function workspace_label(which: string): string
        local output, index = string.match(which, "^(.*):(%d+)$")
        if output then return index .. "  ·  " .. output end
        for _, ws in compositor.workspace_list() do
            if workspace_key(ws) == which then return which .. "  ·  " .. ws.output end
        end
        return which
    end
    local function layout_shown(): string return tostring(settings.value("layout") or "dwindle") end

    local layout = section("LAYOUT", nil, {
        p.row("EVERYWHERE", layout_choice(layout_shown, function(key: string) settings.set("layout", key) end, false)),
        line(function()
            return (LAYOUT_LABELS[layout_shown()] or layout_shown()) .. ": " .. (LAYOUT_SAYS[layout_shown()] or "a layout of " .. settings.title .. "'s own") .. ". " .. written("layout")
        end),
        labelled("BY MONITOR", layout_rows("monitors", named("monitors", function()
            local out = {}
            for _, o in monitors.outputs() do table.insert(out, o.name) end
            return out
        end))),
        labelled("BY WORKSPACE", layout_rows("workspaces", named("workspaces", workspace_names), workspace_label, settings.workspace_is_theirs)),
        line(function()
            return "A workspace's own wins over its monitor's, and a monitor's over everywhere's. A workspace is here while it is open. Written in " .. settings.file .. "."
        end, theme.text_muted),
    }, settings.has_layouts)

    -- ---- Window rules --------------------------------------------------

    local adding = g.signal(false)
    -- The workspace whose name is being typed, and what is open.
    local naming = g.signal("")
    local open_ws = g.signal("")
    local ws_text = g.signal("")
    local ws_node, ws_field = field_mod.new {
        text = ws_text,
        width = function() return p.inner() - 80 * f() end,
        font = typography.expressive,
        size = function() return m().font_secondary end,
        placeholder = "A name",
        taking = function() return naming.value ~= "" end,
    }
    local function ws_problem(): string
        if naming.value == "" then return "" end
        return settings.workspace_problem(ws_text.value, naming.value)
    end
    local function commit_name()
        local which = g.untracked(function() return naming.value end)
        if which == "" then return end
        local wanted = string.match(g.untracked(function() return ws_text.value end), "^%s*(.-)%s*$") or ""
        if g.untracked(ws_problem) == "" and wanted ~= which then
            settings.rename_workspace(which, wanted)
            open_ws.value = wanted
        end
        naming.value = ""
    end
    local function start_naming(which: string)
        rest()
        naming.value = which
        ws_field.set(which)
    end
    local open_rule = g.signal("")
    -- An application to choose: a field, and what answers to it. The windows
    -- open now first (their class is read, not guessed), then the installed
    -- applications (cells/settings_niri.luau's). `a`: taking(), width(),
    -- chose(app_id), and taken(app_id): why one cannot be chosen, or "";
    -- such a one answers to its name, dimmed, and is not offered unasked.
    local function app_picker(a: { [string]: any }): any
        local query = g.signal("")
        local query_node, query_field = field_mod.new {
            text = query,
            width = function() return a.width() - 80 * f() end,
            font = typography.expressive,
            size = function() return m().font_secondary end,
            placeholder = "Search open windows and applications",
            taking = a.taking,
        }
        local matches = g.computed(function(): { any }
            if not a.taking() then return {} end
            local wanted = string.lower(string.match(query.value, "^%s*(.-)%s*$") or "")
            local function fits(...: string): boolean
                if wanted == "" then return true end
                for _, w in { ... } do if string.find(string.lower(w or ""), wanted, 1, true) then return true end end
                return false
            end
            local seen, out, installed = {}, {}, {}
            local function taken(id: string): string return if a.taken then a.taken(id) else "" end
            local function offered(id: string): boolean
                return id ~= "" and not seen[string.lower(id)] and (wanted ~= "" or taken(id) == "")
            end
            for _, w in compositor.windows() do
                local id = w.app_id or ""
                if offered(id) then
                    local entry = apps.entry_for(id)
                    if fits(id, if entry then entry.name else "") then
                        for _, same in apps.window_ids(id) do seen[string.lower(same)] = true end
                        table.insert(out, { app_id = id, taken = taken(id), open = true, name = if entry then entry.name else id, icon = if entry then entry.icon else "" })
                    end
                end
            end
            for _, e in apps.entries() do
                local id = if e.startup_class ~= "" then e.startup_class else e.id
                if offered(id) and fits(e.name, e.id) then
                    for _, same in apps.window_ids(id) do seen[string.lower(same)] = true end
                    table.insert(installed, { app_id = id, taken = taken(id), open = false, name = e.name, icon = e.icon })
                end
            end
            table.sort(installed, function(x, y) return string.lower(x.name) < string.lower(y.name) end)
            for _, e in installed do
                if #out >= 6 then break end
                table.insert(out, e)
            end
            while #out > 6 do table.remove(out) end
            return out
        end)
        local node = g.box {
            present = a.taking,
            direction = "column",
            gap = function() return m().gap_row end,
            g.capsule {
                width = a.width,
                height = function() return 28 * f() end,
                padding_x = function() return 14 * f() end,
                direction = "row",
                align = "center",
                justify = "start",
                radius = function() return metrics_mod.radius_for(28 * f(), m()) end,
                fill = CLEAR,
                rim_top = theme.primary,
                rim_bottom = theme.primary,
                query_node,
            },
            g.each {
                direction = "column",
                items = function() return matches.value end,
                key = function(c: any) return c.app_id end,
                row = function(c: () -> any)
                    return g.box { opacity = function() return if c().taken ~= "" then 0.45 else 1 end, p.app {
                        width = a.width,
                        icon = function() return if c().icon ~= "" then (g.icon_path(c().icon) or "") else "" end,
                        name = function() return c().name end,
                        detail = function()
                            if c().taken ~= "" then return c().taken end
                            return if c().open then "OPEN NOW" else ""
                        end,
                        on_choose = function()
                            local choice = g.untracked(c)
                            if choice.taken == "" then a.chose(choice.app_id) end
                        end,
                    } }
                end,
            },
        }
        return {
            node = node,
            clear = function() query_field.set("") end,
            -- Enter takes the first that can be; Escape is its owner's.
            key = function(key: string, typed: string?, mods: { [string]: any }): boolean
                if key == "Return" or key == "KP_Enter" then
                    for _, c in g.untracked(function() return matches.value end) do
                        if c.taken == "" then
                            a.chose(c.app_id)
                            break
                        end
                    end
                    return true
                end
                return query_field.key(key, typed, mods)
            end,
        }
    end
    local rule_picker = app_picker {
        taking = function() return adding.value end,
        width = p.inner,
        chose = function(app: string)
            adding.value = false
            settings.add_rule(app)
            local rule = g.untracked(function() return settings.rule_with(app) end)
            open_rule.value = if rule then rule.app else app
        end,
    }

    -- The tissue open, the one being renamed, the one an application is
    -- being added to, by name; and the application chosen in the open one.
    local open_tissue = g.signal("")
    local naming_tissue = g.signal("")
    local adding_to = g.signal("")
    local chosen_app = g.signal("")
    -- Each row's own field and picker, by tissue: the keys go to the one
    -- in use.
    local tissue_keys: { [string]: any } = {}
    local function commit_tissue()
        local which = g.untracked(function() return naming_tissue.value end)
        if which == "" then return end
        naming_tissue.value = ""
        local wanted = string.match(g.untracked(tissue_keys[which].name), "^%s*(.-)%s*$") or ""
        if wanted ~= which and g.untracked(function() return settings.tissue_problem(wanted, which) end) == "" then
            settings.rename_tissue(which, wanted)
            if g.untracked(function() return open_tissue.value end) == which then open_tissue.value = wanted end
        end
    end
    -- What else was being typed, ended: one thing takes the keys at a time.
    function rest()
        adding.value = false
        adding_to.value = ""
        commit_name()
        commit_tissue()
        commit_size()
    end

    -- ---- Zones (Stroma) -------------------------------------------------
    --
    -- The workspace this page is over, divided by a preset or whole; how
    -- it is divided now, saved by name.
    local saving = g.signal(false)
    local preset_text = g.signal("")
    local preset_node, preset_field = field_mod.new {
        text = preset_text,
        width = function() return p.inner() - 120 * f() end,
        font = typography.expressive,
        size = function() return m().font_secondary end,
        placeholder = "A name",
        taking = function() return saving.value end,
    }
    local function here(): any return compositor.active_workspace_for_output(t.output) end
    local function wanted_name(): string return string.match(preset_text.value, "^%s*(.-)%s*$") or "" end
    local function save_preset()
        local ws, wanted = g.untracked(here), g.untracked(wanted_name)
        if not ws or settings.preset_problem(wanted) ~= "" then return end
        settings.save_preset(ws.id, wanted)
        saving.value = false
    end
    local function screen(): { w: number, h: number }
        for _, o in monitors.outputs() do
            if o.name == t.output then return { w = o.mode_width or 1920, h = o.mode_height or 1080 } end
        end
        return { w = 1920, h = 1080 }
    end
    local function card(item: () -> any): any
        local preset = g.untracked(item)
        local whole = preset.name == ""
        local function chosen(): boolean
            local ws = here()
            return ws ~= nil and ws.preset == preset.name
        end
        local hovered = g.signal(false)
        local function wide(): number return 118 * f() end
        return g.capsule {
            id = "preset-" .. preset.name,
            role = "radio",
            name = if whole then "Whole" else preset.name,
            checked = chosen,
            width = wide,
            padding = function() return 8 * f() end,
            direction = "column",
            align = "center",
            gap = function() return 7 * f() end,
            radius = function() return m().radius_well end,
            fill = function() return if hovered.value then colour.alpha(theme.text(), 0.05) else CLEAR end,
            rim_top = function() return if chosen() then theme.primary() else colour.alpha(theme.control_edge(), 0.7) end,
            rim_bottom = function() return if chosen() then theme.primary() else colour.alpha(theme.control_edge(), 0.7) end,
            on_hover = function(on_: boolean) hovered.value = on_ end,
            on_click = function()
                local ws = g.untracked(here)
                if ws then settings.give_preset(ws.id, if whole then "none" else preset.name) end
            end,
            zones_mod.new {
                parts = if whole then { { x = 0, y = 0, w = 1, h = 1, main = true } } else zones_mod.parts(preset, g.untracked(screen)),
                width = function() return wide() - 16 * f() end,
                height = function() return 52 * f() end,
                gap = function() return 3 * f() end,
                radius = function() return 4 * f() end,
                lit = chosen,
            },
            g.text {
                text = if whole then "WHOLE" else string.upper(preset.name),
                color = function() return if chosen() then theme.primary() else theme.text() end,
                font = typography.technical,
                size = function() return m().font_meta end,
                tracking = typography.label_tracking,
                max_width = function() return wide() - 16 * f() end,
            },
        }
    end
    local zones = section("ZONES", nil, {
        line(function()
            local ws = here()
            local which = if ws == nil then "" elseif ws.name ~= "" then ws.name else tostring(ws.idx)
            return "How workspace " .. which .. " of " .. t.output .. " is divided. A line between two zones is dragged to give one more room."
        end),
        p.flow {
            width = p.inner,
            items = function()
                local out = { { name = "", zones = {} } }
                for _, preset in settings.presets() do table.insert(out, preset) end
                return out
            end,
            -- Drawn again when what it says changes.
            key = function(preset: any) return preset.name .. g.json.encode(preset.zones) end,
            chip = card,
        },
        g.box {
            width = p.inner,
            direction = "row",
            align = "center",
            justify = "between",
            g.box { present = function() return saving.value end, preset_node },
            g.box { present = function() return not saving.value end, p.label("AS IT IS NOW") },
            choice_mod.new {
                label = function() return if saving.value then "SAVE" else "SAVE AS" end,
                kind = function() return if saving.value then "primary" else "plain" end,
                metrics = m,
                dimmed = function() return saving.value and settings.preset_problem(wanted_name()) ~= "" end,
                on_click = function()
                    if g.untracked(function() return saving.value end) then
                        save_preset()
                    else
                        rest()
                        preset_field.set("")
                        saving.value = true
                    end
                end,
            },
        },
        g.box {
            present = function() return saving.value and wanted_name() ~= "" and settings.preset_problem(wanted_name()) ~= "" end,
            line(function() return settings.preset_problem(wanted_name()) end, theme.alert),
        },
    }, settings.has_zones)

    -- AT STARTUP and SERVICES (cells/settings_startup.luau); their fields
    -- take the keys before the page's.
    local starting = startup_mod.new(p, m, settings.name)

    p.keyed(function(key: string, typed: string?, mods: { [string]: any }): boolean
        if starting.key(key, typed, mods) then return true end
        if g.untracked(function() return sizing.value end) then
            if key == "Escape" then
                sizing.value = false
                return true
            end
            if key == "Return" or key == "KP_Enter" then
                if g.untracked(size_problem) == "" then commit_size() end
                return true
            end
            return size_field.key(key, typed, mods)
        end
        if g.untracked(function() return saving.value end) then
            if key == "Escape" then
                saving.value = false
                return true
            end
            if key == "Return" or key == "KP_Enter" then
                save_preset()
                return true
            end
            return preset_field.key(key, typed, mods)
        end
        if g.untracked(function() return naming.value end) ~= "" then
            if key == "Escape" then
                naming.value = ""
                return true
            end
            if key == "Return" or key == "KP_Enter" then
                commit_name()
                return true
            end
            return ws_field.key(key, typed, mods)
        end
        local named = g.untracked(function() return naming_tissue.value end)
        if named ~= "" then
            if key == "Escape" then
                naming_tissue.value = ""
                return true
            end
            if key == "Return" or key == "KP_Enter" then
                commit_tissue()
                return true
            end
            return tissue_keys[named].field.key(key, typed, mods)
        end
        local to = g.untracked(function() return adding_to.value end)
        if to ~= "" then
            if key == "Escape" then
                adding_to.value = ""
                return true
            end
            return tissue_keys[to].picker.key(key, typed, mods)
        end
        if not g.untracked(function() return adding.value end) then return false end
        if key == "Escape" then
            adding.value = false
            return true
        end
        return rule_picker.key(key, typed, mods)
    end)

    local function rule_row(item: () -> string): any
        local app = g.untracked(item)
        local entry = apps.entry_for(app)
        local function rule(): any return settings.rule_of(app) or { app = app } end
        local function open(): boolean return open_rule.value == app end
        local hovered = g.signal(false)
        local function inner(): number return p.inner() - 34 * f() end
        local function set(field: string, value: any) settings.set_rule(app, field, value) end
        local function summary(): string
            local r, out = rule(), {}
            if r.opacity then table.insert(out, math.round(r.opacity * 100) .. "% opaque in focus") end
            if r.floating then table.insert(out, "floating") end
            if r.rack and settings.rule_supports("rack") then table.insert(out, "dialogs in a rack") end
            if r.group and settings.rule_supports("group") then table.insert(out, "in tabs") end
            if r.beside and settings.rule_supports("beside") then table.insert(out, "beside the terminal") end
            if r.width then table.insert(out, math.round(r.width * 100) .. "% wide") end
            if r.workspace then table.insert(out, "on " .. r.workspace) end
            return if #out > 0 then table.concat(out, " · ") else "nothing set yet"
        end
        -- A line as wide as what is under a rule, not as the well.
        local function said(text: string): any
            return g.text {
                text = text,
                color = theme.text_muted,
                font = typography.expressive,
                size = function() return m().font_secondary end,
                max_width = inner,
                wrap = true,
            }
        end
        local function setting(label: string, body: any, field: string?): any
            return g.box {
                direction = "column",
                align = "start",
                gap = function() return 6 * f() end,
                g.box {
                    width = inner,
                    direction = "row",
                    align = "center",
                    meta(label, theme.text_muted),
                    g.box { grow = 1 },
                    g.box {
                        present = function() return field ~= nil and rule()[field] ~= nil end,
                        choice_mod.new { label = "CLEAR", metrics = m, dimmed = busy, on_click = function() set(field :: string, nil) end },
                    },
                },
                body,
            }
        end
        return g.box {
            direction = "column",
            align = "start",
            gap = function() return m().gap_row end,
            g.capsule {
                role = "button",
                expanded = open,
                width = p.inner,
                height = function() return 34 * f() end,
                direction = "row",
                align = "center",
                gap = function() return 10 * f() end,
                padding_left = function() return 10 * f() end,
                padding_right = function() return 4 * f() end,
                radius = function() return metrics_mod.radius_for(34 * f(), m()) end,
                fill = function()
                    if open() then return colour.alpha(theme.primary(), 0.10) end
                    return if hovered.value then colour.alpha(theme.text(), 0.05) else CLEAR
                end,
                rim_top = CLEAR,
                rim_bottom = CLEAR,
                on_hover = function(over: boolean) hovered.value = over end,
                on_click = function() open_rule.value = if g.untracked(open) then "" else app end,
                g.icon {
                    present = function() return entry ~= nil and entry.icon ~= "" end,
                    width = function() return 18 * f() end,
                    height = function() return 18 * f() end,
                    icon = if entry and entry.icon ~= "" then (g.icon_path(entry.icon) or "") else "",
                },
                g.text {
                    text = if entry then entry.name else app,
                    color = theme.text,
                    font = typography.expressive,
                    size = function() return m().font_secondary end,
                    max_width = function() return p.inner() * 0.4 end,
                },
                g.text {
                    text = summary,
                    color = theme.text_muted,
                    font = typography.technical,
                    size = function() return m().font_meta end,
                    tracking = typography.label_tracking,
                    max_width = function() return p.inner() * 0.4 end,
                },
                g.box { grow = 1 },
                g.box {
                    opacity = function() return if hovered.value or open() then 1 else theme.tool_rest end,
                    p.remove(function() settings.remove_rule(app) end, nil, nil, if entry then entry.name else app),
                },
            },
            g.box {
                present = open,
                direction = "column",
                align = "start",
                gap = function() return 10 * f() end,
                padding_left = function() return 34 * f() end,
                g.box {
                    present = function() return settings.rule_supports("opacity") end,
                    setting("OPACITY IN FOCUS",
                        amount_of(function() local o = rule().opacity return if o then o * 100 else nil end,
                            function(v: number) set("opacity", v / 100) end, 10, 100, 5, "%", inner),
                        "opacity"),
                },
                g.box {
                    present = function() return settings.rule_supports("rack") end,
                    width = inner,
                    direction = "row",
                    align = "center",
                    meta("DIALOGS IN A RACK", theme.text_muted),
                    g.box { grow = 1 },
                    switch.new {
                        name = "Dialogs in a rack",
                        on = function() return rule().rack == true end,
                        factor = f,
                        dimmed = busy,
                        on_toggle = function(value: boolean) set("rack", if value then true else nil) end,
                    },
                },
                g.box {
                    present = function() return settings.rule_supports("group") end,
                    direction = "column",
                    align = "start",
                    gap = function() return 4 * f() end,
                    g.box {
                        width = inner,
                        direction = "row",
                        align = "center",
                        meta("NEW WINDOWS AS TABS", theme.text_muted),
                        g.box { grow = 1 },
                        switch.new {
                            name = "New windows as tabs",
                            on = function() return rule().group == true end,
                            factor = f,
                            dimmed = busy,
                            on_toggle = function(value: boolean) set("group", if value then true else nil) end,
                        },
                    },
                    said("A window opened while another of the application is in the workspace joins it as a tab."),
                },
                g.box {
                    present = function() return settings.rule_supports("beside") and not settings.swallows(app) end,
                    direction = "column",
                    align = "start",
                    gap = function() return 4 * f() end,
                    g.box {
                        width = inner,
                        direction = "row",
                        align = "center",
                        meta("BESIDE THE TERMINAL", theme.text_muted),
                        g.box { grow = 1 },
                        switch.new {
                            name = "Beside the terminal",
                            on = function() return rule().beside == true end,
                            factor = f,
                            dimmed = busy,
                            on_toggle = function(value: boolean) set("beside", if value then true else nil) end,
                        },
                    },
                    said("Started from a terminal that gives its place (SWALLOWING), it opens beside it all the same."),
                },
                g.box {
                    width = inner,
                    direction = "row",
                    align = "center",
                    meta("FLOATING", theme.text_muted),
                    g.box { grow = 1 },
                    switch.new {
                        name = "Floating",
                        on = function() return rule().floating == true end,
                        factor = f,
                        dimmed = busy,
                        on_toggle = function(value: boolean) set("floating", if value then true else nil) end,
                    },
                },
                g.box {
                    present = function() return settings.rule_supports("width") end,
                    setting("WIDTH WHEN IT OPENS", g.box {
                        direction = "column",
                        align = "start",
                        gap = function() return 4 * f() end,
                        amount_of(function() local w = rule().width return if w then w * 100 else nil end,
                            function(v: number) set("width", v / 100) end, 10, 100, 5, "%", inner),
                        said("A share of the screen, where the layout is scrolling."),
                    }, "width"),
                },
                setting("OPENS ON", p.flow {
                    width = inner,
                    items = function()
                        local out = { "" }
                        -- Stroma sends windows only to the workspaces declared here.
                        if settings.name == "stroma" then
                            for _, ws in settings.workspaces() do table.insert(out, ws.name) end
                            return out
                        end
                        for i = 1, 9 do table.insert(out, tostring(i)) end
                        for _, ws in settings.workspaces() do table.insert(out, ws.name) end
                        for _, n in workspace_names() do
                            if not string.match(n, ":%d+$") and not table.find(out, n) then table.insert(out, n) end
                        end
                        local chosen = rule().workspace
                        if chosen and not table.find(out, chosen) then table.insert(out, chosen) end
                        return out
                    end,
                    key = function(n: string) return if n == "" then "where" else n end,
                    chip = function(n: () -> string)
                        return choice_mod.new {
                            chosen = true,
                            label = function() return if n() ~= "" then string.upper(n()) else "WHERE IT IS OPENED" end,
                            kind = function() return if (rule().workspace or "") == n() then "primary" else "plain" end,
                            metrics = m,
                            dimmed = busy,
                            on_click = function()
                                local chosen = g.untracked(n)
                                set("workspace", if chosen ~= "" then chosen else nil)
                            end,
                        }
                    end,
                }),
                said("For windows whose class is " .. app .. ", as they open" .. (if settings.rule_supports("opacity") then " (opacity at once)" else "")
                    .. ". Written in " .. settings.file .. "."),
            },
        }
    end

    -- A rule's or a workspace's own row, opening on what it holds.
    local function headline(a: { [string]: any }): any
        for _, node in a.tools or {} do called.by(node, a.name) end
        local hovered = g.signal(false)
        return g.capsule {
            role = "button",
            expanded = a.open,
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
                return if hovered.value then colour.alpha(theme.text(), 0.05) else CLEAR
            end,
            rim_top = CLEAR,
            rim_bottom = CLEAR,
            on_hover = function(over: boolean) hovered.value = over end,
            on_click = a.on_click,
            g.text {
                text = a.name,
                color = theme.text,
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
                max_width = function() return p.inner() * 0.4 end,
            },
            g.box { grow = 1 },
            g.box {
                direction = "row",
                align = "center",
                gap = function() return 2 * f() end,
                opacity = function() return if hovered.value or a.open() then 1 else theme.tool_rest end,
                table.unpack(a.tools),
            },
        }
    end

    -- ---- Named workspaces ----------------------------------------------------------

    local function workspace_row(item: () -> any): any
        local which = g.untracked(item).name
        local function ws(): any return settings.workspace_of(which) or { name = which } end
        local function open(): boolean return open_ws.value == which end
        local function inner(): number return p.inner() - 34 * f() end
        local anywhere = if settings.name == "umbriel" then "EVERY MONITOR" elseif settings.name == "stroma" then "THE FIRST MONITOR" else "ANY MONITOR"
        -- No order to change: Umbriel and Hyprland put them where they will.
        local tools: { any } = { p.remove(function()
            if g.untracked(function() return naming.value end) == which then naming.value = "" end
            settings.remove_workspace(which)
        end) }
        local function edge(): string
            if naming.value == which and ws_problem() ~= "" then return theme.alert() end
            return if naming.value == which then theme.primary() else theme.control_edge()
        end
        return g.box {
            direction = "column",
            align = "start",
            gap = function() return m().gap_row end,
            headline {
                open = open,
                name = which,
                summary = function() return if ws().output then string.upper(ws().output) else "" end,
                on_click = function() open_ws.value = if g.untracked(open) then "" else which end,
                tools = tools,
            },
            g.box {
                present = open,
                direction = "column",
                align = "start",
                gap = function() return m().gap_row end,
                padding_left = function() return 34 * f() end,
                g.capsule {
                    role = "button",
                    name = "Rename " .. which,
                    width = inner,
                    height = function() return 28 * f() end,
                    padding_x = function() return 14 * f() end,
                    direction = "row",
                    align = "center",
                    justify = "start",
                    radius = function() return metrics_mod.radius_for(28 * f(), m()) end,
                    fill = CLEAR,
                    rim_top = edge,
                    rim_bottom = edge,
                    on_click = function() if g.untracked(function() return naming.value end) ~= which then start_naming(which) end end,
                    g.text {
                        present = function() return naming.value ~= which end,
                        text = which,
                        color = theme.text,
                        font = typography.expressive,
                        size = function() return m().font_secondary end,
                    },
                    g.box { present = function() return naming.value == which end, ws_node },
                },
                g.box { present = function() return naming.value == which and ws_problem() ~= "" end, line(ws_problem, theme.alert) },
                p.flow {
                    width = inner,
                    items = function()
                        local out = { "" }
                        for _, o in monitors.outputs() do table.insert(out, o.name) end
                        local now = ws().output
                        if now and not table.find(out, now) then table.insert(out, now) end
                        return out
                    end,
                    key = function(n: string) return if n == "" then "any" else n end,
                    chip = function(n: () -> string)
                        return choice_mod.new {
                            chosen = true,
                            label = function() return if n() ~= "" then n() else anywhere end,
                            kind = function() return if (ws().output or "") == n() then "primary" else "plain" end,
                            metrics = m,
                            dimmed = busy,
                            on_click = function()
                                local chosen = g.untracked(n)
                                settings.set_workspace_output(which, if chosen ~= "" then chosen else nil)
                            end,
                        }
                    end,
                },
            },
        }
    end
    local workspaces = section("WORKSPACES", nil, {
        g.box {
            present = function() return #settings.workspaces() == 0 end,
            line(function() return "None named: " .. settings.title .. " makes a workspace as soon as one is needed. A named one is always there, and window rules can send windows to it." end),
        },
        g.each {
            direction = "column",
            gap = function() return 4 * f() end,
            items = function() return settings.workspaces() end,
            key = function(w: any) return w.name end,
            row = workspace_row,
        },
        p.offer("NEW", function()
            if g.untracked(busy) then return end
            rest()
            local made = settings.add_workspace()
            open_ws.value = made
            start_naming(made)
        end),
        line(function() return "Renaming one renames it in the window rules here. Written in " .. settings.file .. "." end, theme.text_muted),
    }, settings.has_workspaces)

    local rules = section("WINDOW RULES", nil, {
        g.box {
            present = function() return #settings.rules() == 0 end,
            line(function()
                return if settings.rule_supports("opacity")
                    then "No rules for an application yet. A rule can give its windows their own opacity in focus, open them floating or at a width, or send them to a workspace."
                    else "No rules for an application yet. A rule can open its windows floating, or send them to a workspace named here."
            end),
        },
        g.each {
            direction = "column",
            gap = function() return 4 * f() end,
            items = function()
                local out = {}
                for _, r in settings.rules() do table.insert(out, r.app) end
                return out
            end,
            key = function(app: string) return app end,
            row = rule_row,
        },
        rule_picker.node,
        p.offer("APPLICATION", function()
            local open = g.untracked(function() return adding.value end)
            rest()
            rule_picker.clear()
            adding.value = not open
        end),
        line(function() return "The rules of your own in " .. settings.main .. " are left to it." end, theme.text_muted),
    }, settings.has_rules)

    -- ---- Tissues (Stroma) -----------------------------------------------
    --
    -- The applications whose windows bind by themselves. Opened, a tissue
    -- is drawn as it will stand: its applications side by side in a tray,
    -- in their order; the one pressed is moved or taken out by the tools
    -- under it.

    local function app_name(app: string): string
        local entry = apps.entry_for(app)
        return if entry then entry.name else app
    end
    local function tissue_row(item: () -> any): any
        local which = g.untracked(item).name
        local function tissue(): any return settings.tissue_of(which) or { name = which, apps = {} } end
        local function open(): boolean return open_tissue.value == which end
        local function renaming(): boolean return naming_tissue.value == which end
        local function inner(): number return p.inner() - 34 * f() end
        local function chosen_at(): number? return table.find(tissue().apps, chosen_app.value) end
        local name_text = g.signal("")
        local name_node, name_field = field_mod.new {
            text = name_text,
            width = function() return inner() - 46 * f() end,
            font = typography.expressive,
            size = function() return m().font_secondary end,
            placeholder = "A name",
            taking = renaming,
        }
        local picker = app_picker {
            taking = function() return adding_to.value == which end,
            width = inner,
            -- One tissue each: Stroma takes the first that names it.
            taken = function(app: string): string
                local t_ = settings.tissue_with(app)
                return if t_ then "IN " .. string.upper(t_.name) else ""
            end,
            chose = function(app: string)
                settings.add_to_tissue(which, app)
                chosen_app.value = app
                adding_to.value = ""
            end,
        }
        tissue_keys[which] = { name = function() return name_text.value end, field = name_field, picker = picker }
        local function problem(): string return if renaming() then settings.tissue_problem(name_text.value, which) else "" end
        local function edge(): string
            if problem() ~= "" then return theme.alert() end
            return if renaming() then theme.primary() else theme.control_edge()
        end
        local function cell(app_of: () -> string): any
            local app = g.untracked(app_of)
            local entry = apps.entry_for(app)
            local hovered = g.signal(false)
            local function chosen(): boolean return chosen_app.value == app end
            return g.capsule {
                role = "radio",
                name = app_name(app),
                checked = chosen,
                height = function() return 34 * f() end,
                padding_x = function() return 12 * f() end,
                direction = "row",
                align = "center",
                gap = function() return 8 * f() end,
                radius = function() return metrics_mod.radius_for(34 * f(), m()) end,
                fill = function()
                    if chosen() then return colour.alpha(theme.primary(), 0.10) end
                    return colour.alpha(theme.lift(theme.background(), if hovered.value then 0.06 else 0), 0.8)
                end,
                rim_top = function() return if chosen() then theme.primary() else theme.control_edge() end,
                rim_bottom = function() return if chosen() then theme.primary() else theme.control_edge() end,
                on_hover = function(over: boolean) hovered.value = over end,
                on_click = function() chosen_app.value = if g.untracked(chosen) then "" else app end,
                g.icon {
                    width = function() return 18 * f() end,
                    height = function() return 18 * f() end,
                    icon = if entry and entry.icon ~= "" then (g.icon_path(entry.icon) or "app-fallback") else "app-fallback",
                },
                g.text {
                    text = app_name(app),
                    color = theme.text,
                    font = typography.expressive,
                    size = function() return m().font_secondary end,
                    max_width = function() return inner() * 0.4 end,
                },
            }
        end
        local function step(by: number): () -> boolean
            return function()
                local at = chosen_at()
                return at == nil or at + by < 1 or at + by > #tissue().apps
            end
        end
        local function move(by: number): () -> ()
            return function() settings.move_in_tissue(which, g.untracked(function() return chosen_app.value end), by) end
        end
        return g.box {
            direction = "column",
            align = "start",
            gap = function() return m().gap_row end,
            p.headline {
                open = open,
                openable = true,
                name = which,
                summary = function()
                    local names = {}
                    for _, app in tissue().apps do table.insert(names, app_name(app)) end
                    return if #names == 0 then "nothing in it yet" else table.concat(names, " · ")
                end,
                on_click = function()
                    local shut = g.untracked(open)
                    rest()
                    chosen_app.value = ""
                    open_tissue.value = if shut then "" else which
                end,
                tools = { p.remove(function()
                    if g.untracked(renaming) then naming_tissue.value = "" end
                    if g.untracked(function() return adding_to.value end) == which then adding_to.value = "" end
                    settings.remove_tissue(which)
                end) },
            },
            g.box {
                present = open,
                direction = "column",
                align = "start",
                gap = function() return m().gap_row end,
                padding_left = function() return 34 * f() end,
                g.capsule {
                    role = "button",
                    name = "Rename " .. which,
                    width = inner,
                    height = function() return 28 * f() end,
                    padding_x = function() return 14 * f() end,
                    direction = "row",
                    align = "center",
                    justify = "start",
                    radius = function() return metrics_mod.radius_for(28 * f(), m()) end,
                    fill = CLEAR,
                    rim_top = edge,
                    rim_bottom = edge,
                    on_click = function()
                        if g.untracked(renaming) then return end
                        rest()
                        naming_tissue.value = which
                        name_field.set(which)
                    end,
                    g.text {
                        present = function() return not renaming() end,
                        text = which,
                        color = theme.text,
                        font = typography.expressive,
                        size = function() return m().font_secondary end,
                    },
                    g.box { present = renaming, name_node },
                },
                g.box { present = function() return problem() ~= "" end, line(problem, theme.alert) },
                g.capsule {
                    present = function() return #tissue().apps > 0 end,
                    width = inner,
                    padding = function() return 6 * f() end,
                    direction = "column",
                    align = "start",
                    -- The cells' corners inside its own.
                    radius = function() return metrics_mod.radius_for(34 * f(), m()) + 6 * f() end,
                    fill = function() return colour.alpha(theme.primary(), 0.08) end,
                    rim_top = CLEAR,
                    rim_bottom = CLEAR,
                    p.flow {
                        width = function() return inner() - 12 * f() end,
                        items = function() return tissue().apps end,
                        key = function(app: string) return app end,
                        chip = cell,
                    },
                },
                g.box {
                    present = function() return #tissue().apps < 2 end,
                    line(function() return if #tissue().apps == 0 then "Two applications make a tissue." else "One more application, and they bind." end, theme.text_muted),
                },
                g.box {
                    width = inner,
                    direction = "row",
                    align = "center",
                    justify = "between",
                    p.offer("APPLICATION", function()
                        local taking = g.untracked(function() return adding_to.value end) == which
                        rest()
                        picker.clear()
                        adding_to.value = if taking then "" else which
                    end),
                    g.box {
                        present = function() return chosen_at() ~= nil end,
                        direction = "row",
                        align = "center",
                        gap = function() return 2 * f() end,
                        p.tool("chevron-left", "Move left", step(-1), move(-1), busy),
                        p.tool("chevron-right", "Move right", step(1), move(1), busy),
                        p.remove(function()
                            local app = g.untracked(function() return chosen_app.value end)
                            chosen_app.value = ""
                            settings.take_from_tissue(which, app)
                        end),
                    },
                },
                picker.node,
            },
        }
    end
    -- The monitors whose workspace shown lays its windows out some other way.
    local function not_scrolling(): string
        local out = {}
        for _, o in monitors.outputs() do
            local ws = compositor.active_workspace_for_output(o.name)
            if ws and ws.layout ~= "" and ws.layout ~= "scrolling" then table.insert(out, o.name .. " (" .. ws.layout .. ")") end
        end
        return table.concat(out, ", ")
    end
    local tissues = section("TISSUES", nil, {
        g.box {
            present = function() return not settings.tissues_known() end,
            line(function() return "Needs a newer " .. settings.title .. ": update, then log in again." end),
        },
        g.box {
            present = settings.tissues_known,
            direction = "column",
            align = "start",
            gap = function() return m().gap_row end,
            line(function()
                return "Applications that belong together: when two of them or more are open in one workspace, their windows bind into a tissue, side by side in the order given here."
            end),
            g.each {
                present = function() return #settings.tissues() > 0 end,
                direction = "column",
                gap = function() return 4 * f() end,
                items = function() return settings.tissues() end,
                key = function(t_: any) return t_.name end,
                row = tissue_row,
            },
            p.offer("NEW", function()
                if g.untracked(busy) then return end
                rest()
                chosen_app.value = ""
                open_tissue.value = settings.add_tissue()
            end),
            g.box {
                present = function() return not_scrolling() ~= "" end,
                line(function() return "Only where the layout is scrolling: not on " .. not_scrolling() .. " as it is now." end),
            },
            line(function()
                return "The first window of each application, dialogs apart. Unbound by hand they stay apart until one is closed and opened again. Written in " .. settings.file .. "."
            end, theme.text_muted),
        },
    }, settings.has_tissues)

    -- Stroma's questions (services/permissions.luau): what was allowed for
    -- good, each taken back by its own FORGET.
    local permissions = require("services/permissions")
    local POWERS = { capture = "CAPTURE", input = "INPUT" }
    local allowed = section("PERMISSIONS", nil, {
        line(function()
            return "A program asks before it copies what the screen shows or types and moves the pointer; "
                .. "Bioma and what it starts never ask. ALWAYS keeps it here, and a program forgotten asks again the next time it runs."
        end),
        g.each {
            direction = "column",
            gap = function() return m().gap_row end,
            items = permissions.allowed,
            key = function(a: any) return a.power .. ":" .. a.path end,
            row = function(a: () -> any)
                return p.fact {
                    label = function() return POWERS[a().power] or string.upper(a().power) end,
                    detail = function() return a().path end,
                    state = function() return "calm" end,
                    trailing = p.remove(function()
                        local now = g.untracked(a)
                        permissions.forget(now.power, now.path)
                    end, nil, "FORGET?"),
                    trailing_width = 30,
                }
            end,
        },
        g.box {
            present = function() return #permissions.allowed() == 0 end,
            line(function() return "No program is allowed for good." end, theme.text_muted),
        },
    }, function() return settings.name == "stroma" end)

    settings.look()
    return p.column { p.search_bar(), error_line, gaps, border, follows, warp, layout, zones, hot_corners, restore, softened, shown_keys, starting.startup, starting.services, numlock, mouse, touchpad, title_bars, tearing, swallowing, streaming, opacity, workspaces, rules, tissues, allowed }
end

return M
