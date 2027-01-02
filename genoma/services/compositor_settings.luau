--!strict
-- A few of Hyprland's, Umbriel's and Stroma's settings without opening
-- their files:
-- services/niri_settings.luau's counterpart, smaller, for the page that
-- takes NIRI's place on them (cells/settings_compositor.luau).
--
-- niri's files are read as text and rewritten where each setting stands.
-- Hyprland's are a Lua program and Umbriel's and Stroma's merge by rules of
-- their own, so here the compositor is asked what it runs with (`hyprctl
-- getoption`, `umbriel config get`, `stroma config get`), what is chosen is
-- kept in Bioma's configuration (`compositor.<name>.<setting>`), and the
-- choices are written as one file of Bioma's: `bioma-settings.lua`,
-- required last from hyprland.lua (scripts/hypr-include), or
-- `bioma-settings.toml`, included from config.toml, the same settings
-- there taken out of it (scripts/umbriel-include, scripts/stroma-include).
-- Stroma has fewer settings than the others so far: those it has not are
-- not offered (`supports`, `rule_supports`). A setting never chosen here is not written,
-- and stays whatever the compositor's own files say.
local g = require("@genoma")
local apps = require("core/apps")
local config = require("core/config")
local paths = require("core/paths")

local M = {}

local name = require("services/compositor").name()
M.name = name
local TITLES = { hyprland = "Hyprland", umbriel = "Umbriel", stroma = "Stroma" }
M.label = string.upper(name)
M.title = TITLES[name] or name
M.file = if name == "hyprland" then "bioma-settings.lua" elseif name == "umbriel" or name == "stroma" then "bioma-settings.toml" else ""

M.corners = { "top_left", "top_right", "bottom_left", "bottom_right" }

-- Each setting: its kind and, per compositor, where it is read and how it
-- is written. `hyprland.read` is getoption's name; `.write(v)` the part of
-- `hl.config` it sets. `umbriel` and `stroma` are the key, read and written
-- as it is.
local function bool(v: any): boolean
    if type(v) == "boolean" then return v end
    if type(v) == "number" then return v ~= 0 end
    if type(v) == "string" then return v == "true" or v == "1" end
    return false
end
local function number(v: any): number?
    if type(v) == "number" then return v end
    if type(v) == "string" then return tonumber(string.match(v, "^%s*(%-?[%d%.]+)")) end
    return nil
end

local SETTINGS: { [string]: any } = {
    gaps = {
        kind = "number", default = 8,
        hyprland = { read = "general:gaps_out", write = function(v: number) return { general = { gaps_in = math.round(v / 2), gaps_out = v } } end },
        umbriel = { key = "layout.gap" },
        stroma = { key = "layout.gap" },
    },
    -- How a workspace arranges its windows, where nothing below says otherwise.
    layout = {
        kind = "text", default = "dwindle",
        hyprland = { read = "general:layout", write = function(v: string) return { general = { layout = v } } end },
        umbriel = { key = "layout.mode" },
        stroma = { key = "layout.mode" },
    },
    border = {
        kind = "number", default = 2,
        hyprland = { read = "general:border_size", write = function(v: number) return { general = { border_size = v } } end },
        umbriel = { key = "appearance.border_width" },
    },
    follows = {
        kind = "bool", default = false,
        hyprland = { read = "input:follow_mouse", write = function(v: boolean) return { input = { follow_mouse = if v then 1 else 0 } } end },
        umbriel = { key = "input.focus.follows_mouse", from = function(v: any) return v == "sloppy" or v == "always" end,
            to = function(v: boolean) return if v then "sloppy" else "off" end },
        stroma = { key = "input.focus-follows-mouse" },
    },
    -- Stroma's own: the pointer brought to the middle of a window focused
    -- from the keyboard, the dock or the switcher. On unless told.
    warp = {
        kind = "bool", default = true,
        stroma = { key = "input.warp" },
    },
    -- Stroma's own: the programs of the last session started again, each
    -- window back in its place (crate::restore).
    restore = {
        kind = "bool", default = false,
        stroma = { key = "session.restore" },
    },
    -- Stroma's own: a title bar on each window that draws none of its own,
    -- for those who reach for the mouse first (crate::bars).
    title_bars = {
        kind = "bool", default = false,
        stroma = { key = "window.title-bars" },
    },
    -- Stroma's own: while Steam streams a monitor to another device, its
    -- picture at that device's size (crate::streaming). On unless told.
    stream_match = {
        kind = "bool", default = true,
        stroma = { key = "streaming.match-client" },
    },
    -- The size it takes whatever the device says of itself, { 1280, 800 };
    -- nil, the device's own: a Steam Deck docked to a monitor, a receiver
    -- that says something else than it shows (Akusen, 2026-12-27).
    stream_size = {
        kind = "size", default = nil,
        stroma = { key = "streaming.size" },
    },
    numlock = {
        kind = "bool", default = false,
        hyprland = { read = "input:numlock_by_default", write = function(v: boolean) return { input = { numlock_by_default = v } } end },
        umbriel = { key = "input.keyboard.numlock_toggle" },
        stroma = { key = "input.keyboard.numlock" },
    },
    mouse_speed = {
        kind = "number", default = 0,
        hyprland = { read = "input:sensitivity", write = function(v: number) return { input = { sensitivity = v } } end },
        umbriel = { key = "input.mouse.sensitivity" },
        stroma = { key = "input.mouse.accel-speed" },
    },
    mouse_flat = {
        kind = "bool", default = false,
        hyprland = { read = "input:accel_profile", from = function(v: any) return v == "flat" end,
            write = function(v: boolean) return { input = { accel_profile = if v then "flat" else "adaptive" } } end },
        umbriel = { key = "input.mouse.accel_profile", from = function(v: any) return v == "flat" end,
            to = function(v: boolean) return if v then "flat" else "adaptive" end },
        stroma = { key = "input.mouse.accel-profile", from = function(v: any) return v == "flat" end,
            to = function(v: boolean) return if v then "flat" else "adaptive" end },
    },
    -- How far a notch of the wheel scrolls, against what it sends.
    mouse_scroll = {
        kind = "number", default = 1,
        hyprland = { read = "input:scroll_factor", write = function(v: number) return { input = { scroll_factor = v } } end },
        umbriel = { key = "input.mouse.scroll_factor" },
        stroma = { key = "input.mouse.scroll-factor" },
    },
    mouse_natural = {
        kind = "bool", default = false,
        hyprland = { read = "input:natural_scroll", write = function(v: boolean) return { input = { natural_scroll = v } } end },
        umbriel = { key = "input.mouse.natural_scroll" },
        stroma = { key = "input.mouse.natural-scroll" },
    },
    mouse_left = {
        kind = "bool", default = false,
        hyprland = { read = "input:left_handed", write = function(v: boolean) return { input = { left_handed = v } } end },
        umbriel = { key = "input.mouse.left_handed" },
        stroma = { key = "input.mouse.left-handed" },
    },
    tap = {
        kind = "bool", default = true,
        hyprland = { read = "input:touchpad:tap_to_click", write = function(v: boolean) return { input = { touchpad = { tap_to_click = v } } } end },
        umbriel = { key = "input.touchpad.tap" },
        stroma = { key = "input.touchpad.tap" },
    },
    touchpad_scroll = {
        kind = "number", default = 1,
        hyprland = { read = "input:touchpad:scroll_factor", write = function(v: number) return { input = { touchpad = { scroll_factor = v } } } end },
        umbriel = { key = "input.touchpad.scroll_factor" },
        stroma = { key = "input.touchpad.scroll-factor" },
    },
    touchpad_natural = {
        kind = "bool", default = false,
        hyprland = { read = "input:touchpad:natural_scroll", write = function(v: boolean) return { input = { touchpad = { natural_scroll = v } } } end },
        umbriel = { key = "input.touchpad.natural_scroll" },
        stroma = { key = "input.touchpad.natural-scroll" },
    },
    -- The pad's two buttons swapped; a tap stays as it is (libinput).
    -- Hyprland has one switch for every pointer, `mouse_left`.
    touchpad_left = {
        kind = "bool", default = false,
        umbriel = { key = "input.touchpad.left_handed" },
        stroma = { key = "input.touchpad.left-handed" },
    },
    -- The right button pressed with two fingers anywhere (libinput's
    -- clickfinger), or in the pad's bottom right corner (button areas).
    two_finger_click = {
        kind = "bool", default = false,
        hyprland = { read = "input:touchpad:clickfinger_behavior", write = function(v: boolean) return { input = { touchpad = { clickfinger_behavior = v } } } end },
        umbriel = { key = "input.touchpad.click_method", from = function(v: any) return v == "clickfinger" end,
            to = function(v: boolean) return if v then "clickfinger" else "button_areas" end },
        stroma = { key = "input.touchpad.click-method", from = function(v: any) return v == "clickfinger" end,
            to = function(v: boolean) return if v then "clickfinger" else "button-areas" end },
    },
    typing = {
        kind = "bool", default = true,
        hyprland = { read = "input:touchpad:disable_while_typing", write = function(v: boolean) return { input = { touchpad = { disable_while_typing = v } } } end },
        umbriel = { key = "input.touchpad.disable_while_typing" },
        stroma = { key = "input.touchpad.disable-while-typing" },
    },
    -- Stroma's helps for eyes and hands (its `[accessibility]`), on the
    -- ACCESSIBILITY page.
    sticky_keys = { kind = "bool", default = false, stroma = { key = "accessibility.sticky-keys" } },
    slow_keys = { kind = "number", default = 0, stroma = { key = "accessibility.slow-keys" } },
    bounce_keys = { kind = "number", default = 0, stroma = { key = "accessibility.bounce-keys" } },
    colour_filter = { kind = "text", default = "none", stroma = { key = "accessibility.colour-filter" } },
    find_pointer = { kind = "bool", default = true, stroma = { key = "accessibility.find-pointer" } },
    reduced_motion = { kind = "bool", default = false, stroma = { key = "accessibility.reduced-motion" } },
    opacity_focused = {
        kind = "number", default = 1,
        hyprland = { read = "decoration:active_opacity", write = function(v: number) return { decoration = { active_opacity = v } } end },
        -- A window rule, which nothing is read from (`window_rules`).
        umbriel = { rule = true },
        stroma = { key = "window.opacity-focused" },
    },
    opacity_unfocused = {
        kind = "number", default = 1,
        hyprland = { read = "decoration:inactive_opacity", write = function(v: number) return { decoration = { inactive_opacity = v } } end },
        umbriel = { rule = true },
        stroma = { key = "window.opacity-unfocused" },
    },
}
for _, c in M.corners do
    SETTINGS["corner_" .. c] = {
        kind = "bool", default = false,
        umbriel = { key = "hot_corners." .. c .. ".enabled", extra = { ["hot_corners." .. c .. ".action"] = "overview-open" } },
    }
end
-- Stroma's, each monitor its own (`[hot-corners]`): read whole, written by
-- `hot_corner_lines`, never as a key of its own.
SETTINGS.hot_corners = {
    kind = "table", default = { corners = { "top-left" }, monitors = {} },
    stroma = { key = "hot-corners", own = true },
}

-- Stroma's, each monitor its own (`[[monitor]] tearing`): read with the
-- monitors, written by `tearing_lines`.
SETTINGS.tearing = {
    kind = "table", default = {},
    stroma = { key = "monitor", own = true },
}

local SCROLL = { mouse_scroll = true, touchpad_scroll = true }
local scroll_known: () -> boolean
local bars_known: () -> boolean
local streaming_known: () -> boolean
local tearing_known: () -> boolean

function M.supports(id: string): boolean
    local s = SETTINGS[id]
    -- A Stroma older than its scroll factors would refuse the file.
    if name == "stroma" and SCROLL[id] then return scroll_known() end
    if name == "stroma" and id == "title_bars" then return bars_known() end
    if name == "stroma" and (id == "stream_match" or id == "stream_size") then return streaming_known() end
    if name == "stroma" and id == "tearing" then return tearing_known() end
    return s ~= nil and s[name] ~= nil
end

-- Whether the Stroma that runs reads a piece of configuration newer than
-- the first one Bioma was written for: it would refuse the whole file over
-- it, so it is asked first (scripts/stroma-knows), and none of it is written
-- until it answers.
local function known(toml: string): () -> boolean
    local yes = g.signal(false)
    if name == "stroma" then
        g.lasting(function()
            local p = g.process {
                command = { paths.script("stroma-knows") },
                on_exit = function(code: number) yes.value = code == 0 end,
            }
            p:write(toml)
            p:close_input()
            return p
        end)
    end
    return function() return yes.value end
end
local tissues_known = known('[[tissue]]\nname = "any"\napps = []\n')
local group_known = known('[[rule]]\napp-id = "^any$"\ngroup = true\n')
scroll_known = known('[input.mouse]\nscroll-factor = 1.0\n\n[input.touchpad]\nscroll-factor = 1.0\n')
bars_known = known('[window]\ntitle-bars = false\n')
local swallow_known = known('[[rule]]\napp-id = "^any$"\nswallow = true\n')
tearing_known = known('[[monitor]]\nname = "any"\ntearing = true\n')
streaming_known = known('[streaming]\nmatch-client = true\n')

-- What a window rule can say here: Stroma's rules float a window, send it
-- to a named workspace, give its column's width or its opacity with the
-- focus, rack its dialogs, open its windows as tabs of one another and keep
-- them beside the terminal they are started from (`beside`), where one gives
-- its place. The last three are Stroma's alone.
function M.rule_supports(field: string): boolean
    if field == "group" then return group_known() end
    if field == "beside" then return swallow_known() and #M.swallowing() > 0 end
    if field == "rack" then return name == "stroma" end
    return true
end

-- ---- What the compositor runs with -------------------------------------------------

local live = g.signal({} :: { [string]: any })
local reading = false
local again = false
function M.refresh()
    if reading then
        again = true
        return
    end
    local ids, names = {}, {}
    for id, s in SETTINGS do
        local how = s[name]
        if how and not how.rule then
            table.insert(ids, id)
            table.insert(names, if name == "hyprland" then how.read else how.key)
        end
    end
    if #ids == 0 then return end
    reading = true
    local script = if name == "hyprland"
        then 'for o in "$@"; do printf "%s\\t" "$o"; hyprctl getoption "$o" -j 2>/dev/null | tr -d "\\n"; echo; done'
        else 'for k in "$@"; do printf "%s\\t" "$k"; umbriel config get "$k" 2>/dev/null | tr -d "\\n"; echo; done'
    -- Stroma answers in these words itself: a key, a tab, its JSON.
    local command = if name == "stroma" then { "stroma", "config", "get" } else { "sh", "-c", script, "read" }
    for _, n in names do table.insert(command, n) end
    local raw: { [string]: string } = {}
    g.process {
        command = command,
        on_line = function(line: string)
            local key, value = string.match(line, "^([^\t]+)\t(.*)$")
            if key then raw[key] = value end
        end,
        on_exit = function()
            reading = false
            local out = {}
            for i, id in ids do
                local text = raw[names[i]]
                local v: any = nil
                if text and text ~= "" then
                    local ok, parsed = pcall(g.json.decode, text)
                    if name == "hyprland" and ok and type(parsed) == "table" then
                        v = if parsed.custom ~= nil then parsed.custom elseif parsed.css ~= nil then parsed.css
                            elseif parsed.str ~= nil then parsed.str elseif parsed.bool ~= nil then parsed.bool
                            elseif parsed.float ~= nil then parsed.float else parsed.int
                    elseif ok then
                        v = parsed
                    else
                        v = text
                    end
                end
                local how = SETTINGS[id][name]
                if v ~= nil and how.from then v = how.from(v)
                elseif v ~= nil and SETTINGS[id].kind == "number" then v = number(v)
                elseif v ~= nil and SETTINGS[id].kind == "bool" then v = bool(v) end
                out[id] = v
            end
            live.value = out
            if again then
                again = false
                M.refresh()
            end
        end,
    }
end

local function key_of(id: string): string return "compositor." .. name .. "." .. id end

-- What is chosen here, or what the compositor runs with, or its default.
function M.value(id: string): any
    local chosen = config.get(key_of(id), nil)
    if chosen ~= nil then return chosen end
    local v = live.value[id]
    if v ~= nil then return v end
    return SETTINGS[id].default
end
function M.chosen(id: string): boolean return config.get(key_of(id), nil) ~= nil end

-- A size as a person writes it, "1280x800" or "1280 × 800": its two sides,
-- or nil and why not. Within what Stroma takes (crate::steam, `sensible`).
function M.parse_size(text: string): ({ number }?, string)
    local plain = string.gsub(string.gsub(text, "×", "x"), "[%*X,]", "x")
    local w, h = string.match(plain, "^%s*(%d+)%s*x%s*(%d+)%s*$")
    if not w then w, h = string.match(plain, "^%s*(%d+)%s+(%d+)%s*$") end
    local a, b = tonumber(w), tonumber(h)
    if not a or not b then return nil, "Width and height, as 1920 × 1080." end
    if a < 320 or a > 7680 or b < 200 or b > 7680 then return nil, "From 320 × 200 to 7680 × 7680." end
    return { a, b }, ""
end

-- ---- Writing ---------------------------------------------------------------------

local busy = g.signal(false)
local refused = g.signal("")
function M.busy(): boolean return busy.value end
function M.error(): string return refused.value end

local function number_text(v: number): string
    if v == math.floor(v) then return tostring(math.floor(v)) end
    return string.format("%.2f", v)
end

local function lua_value(v: any, indent: string): string
    if type(v) == "table" then
        local keys = {}
        for k in v do table.insert(keys, k) end
        table.sort(keys)
        local out = { "{" }
        for _, k in keys do table.insert(out, indent .. "    " .. k .. " = " .. lua_value(v[k], indent .. "    ") .. ",") end
        table.insert(out, indent .. "}")
        return table.concat(out, "\n")
    end
    if type(v) == "string" then return string.format("%q", v) end
    if type(v) == "number" then return number_text(v) end
    return tostring(v)
end
local function toml_value(v: any): string
    if type(v) == "string" then return '"' .. string.gsub(string.gsub(v, "\\", "\\\\"), '"', '\\"') .. '"' end
    if type(v) == "number" then return number_text(v) end
    if type(v) == "table" then
        local out = {}
        for _, item in v do table.insert(out, toml_value(item)) end
        return "[" .. table.concat(out, ", ") .. "]"
    end
    return tostring(v)
end

local function merge(into: { [string]: any }, part: { [string]: any })
    for k, v in part do
        if type(v) == "table" and type(into[k]) == "table" then merge(into[k], v) else into[k] = v end
    end
end

-- ---- Layouts by monitor and workspace -------------------------------------------
--
-- `compositor.<name>.layouts`, { monitors = { ["DP-1"] = … }, workspaces =
-- { ["3"] = … } }: Hyprland's workspace rules, Umbriel's `[output.….layout]`
-- and `[[workspace]]`, Stroma's `[layout.monitors]` and its named rooms'
-- `layout` (an unnamed room's cannot be said there). A monitor's is for every workspace on it; a workspace's
-- wins over its monitor's. A workspace is called by the name the person gave
-- it, else by Hyprland's number or, on Umbriel, its monitor and place, "DP-1:2".

M.layouts = if name == "umbriel" then { "scrolling", "dwindle", "master", "stacking" }
    elseif name == "stroma" then { "scrolling", "dwindle", "monocle" }
    else { "dwindle", "master", "scrolling", "monocle" }
-- The file a person writes, which Bioma's are included from.
M.main = if name == "umbriel" or name == "stroma" then "config.toml" else "hyprland.lua"
function M.has_layouts(): boolean return name == "hyprland" or name == "umbriel" or name == "stroma" end
local function layouts_key(): string return "compositor." .. name .. ".layouts" end
local function layouts(): any return config.get(layouts_key(), {}) end
-- `of`: "monitors" or "workspaces"; nil where none is chosen.
function M.layout_for(of: string, which: string): string? return (layouts()[of] or {})[which] end
-- Everything chosen in one of the two, by name, sorted.
function M.layout_names(of: string): { string }
    local out = {}
    for k in layouts()[of] or {} do table.insert(out, k) end
    table.sort(out)
    return out
end

-- ---- Named workspaces -------------------------------------------------------------
--
-- `compositor.<name>.workspaces`, a list of { name, output }: always there,
-- empty or not, and a name a window rule can send windows to. Umbriel's names
-- belong to a monitor each: without one, every monitor has its own.

function M.has_workspaces(): boolean return name == "hyprland" or name == "umbriel" or name == "stroma" end
local function workspaces_key(): string return "compositor." .. name .. ".workspaces" end
function M.workspaces(): { any } return config.get(workspaces_key(), {}) end
function M.workspace_of(which: string): any
    for _, ws in M.workspaces() do if ws.name == which then return ws end end
    return nil
end
-- Whether a workspace is the person's own file's to lay out: on Umbriel a
-- name belongs to one `[[workspace]]`, and the whole configuration is refused
-- when Bioma's file says a second for one that config.toml declares.
function M.workspace_is_theirs(which: string): boolean
    return name == "umbriel" and not string.match(which, ":%d+$") and M.workspace_of(which) == nil
end
-- Why a name cannot be given, or "". `except`: the one being renamed.
function M.workspace_problem(wanted: string, except: string?): string
    wanted = string.match(wanted, "^%s*(.-)%s*$") or ""
    if wanted == "" then return "A workspace needs a name." end
    if string.match(wanted, "^%d+$") then return "A number is a place, not a name." end
    if string.find(wanted, "[:\"\\%c]") then return "A name has no colon, quote or backslash." end
    for _, ws in M.workspaces() do
        if ws.name ~= except and string.lower(ws.name) == string.lower(wanted) then return "Another workspace already has this name." end
    end
    return ""
end

-- Hyprland's word for a workspace. A number is said as a range of one: a rule
-- with the same words as one in hyprland.lua is folded into it where it
-- stands, and a monitor's rule, which comes after, would win over it.
local function workspace_selector(which: string): string
    return if string.match(which, "^%d+$") then "r[" .. which .. "-" .. which .. "]" else "name:" .. which
end
local function layout_rules(): string
    local out = {}
    for _, ws in M.workspaces() do
        table.insert(out, string.format("hl.workspace_rule({ workspace = %q, persistent = true%s })", "name:" .. ws.name,
            if ws.output then string.format(", monitor = %q", ws.output) else ""))
    end
    for _, monitor in M.layout_names("monitors") do
        table.insert(out, string.format("hl.workspace_rule({ workspace = %q, layout = %q })", "m[" .. monitor .. "]", M.layout_for("monitors", monitor)))
    end
    for _, ws in M.layout_names("workspaces") do
        table.insert(out, string.format("hl.workspace_rule({ workspace = %q, layout = %q })", workspace_selector(ws), M.layout_for("workspaces", ws)))
    end
    return if #out > 0 then "\n" .. table.concat(out, "\n") .. "\n" else ""
end

-- ---- Window rules ----------------------------------------------------------------
--
-- `compositor.<name>.rules`, a list of { app, opacity, floating, width,
-- workspace, rack, group, beside }, each one application's. Bioma's own only: the rules in the
-- compositor's own file are a person's (Hyprland's a program's), and stay there.

function M.has_rules(): boolean return name == "hyprland" or name == "umbriel" or name == "stroma" end
local function rules_key(): string return "compositor." .. name .. ".rules" end
function M.rules(): { any } return config.get(rules_key(), {}) end
function M.rule_of(app: string): any
    for _, r in M.rules() do if r.app == app then return r end end
    return nil
end

local function escaped(app: string): string
    return (string.gsub(app, "[%.%^%$%*%+%?%(%)%[%]%{%}%|\\]", "\\%0"))
end
-- The rule an application has already, under any of the app-ids it may report.
function M.rule_with(app: string): any
    local ids = {}
    for _, id in apps.window_ids(app) do ids[string.lower(id)] = true end
    for _, r in M.rules() do if ids[string.lower(r.app)] then return r end end
    return nil
end

-- The windows of an application, by any of the app-ids they may report.
local function app_pattern(app: string): string
    local ids = {}
    for _, id in apps.window_ids(app) do table.insert(ids, escaped(id)) end
    return if #ids == 1 then "^" .. ids[1] .. "$" else "^(" .. table.concat(ids, "|") .. ")$"
end
local function window_rules(): string
    local out = {}
    for _, r in M.rules() do
        local parts = {}
        -- In focus only, as on niri: out of focus it follows every window's.
        -- `override`, so that it is the figure and not a share of the other.
        if r.opacity then
            table.insert(parts, string.format("opacity = \"%s override %s override\"", number_text(r.opacity), number_text(M.value("opacity_unfocused"))))
        end
        if r.floating then table.insert(parts, "float = true") end
        if r.width then table.insert(parts, "scrolling_width = " .. number_text(r.width)) end
        if r.workspace then table.insert(parts, string.format("workspace = %q", if string.match(r.workspace, "^%d+$") then r.workspace else "name:" .. r.workspace)) end
        if #parts > 0 then
            table.insert(out, string.format("hl.window_rule({ name = %q, match = { class = %q }, %s })",
                "bioma " .. r.app, app_pattern(r.app), table.concat(parts, ", ")))
        end
    end
    return if #out > 0 then "\n" .. table.concat(out, "\n") .. "\n" else ""
end

-- Umbriel's, in TOML. Its window rules are merged and the later wins, so every
-- window's opacity comes before an application's.
local function umbriel_workspaces(): { string }
    local out = {}
    -- A named one has a home, `home_output`; `output` is for the rules by
    -- index alone since Umbriel 1.0, which refuses the whole configuration
    -- over it and starts without Bioma (Akusen, 2026-12-15).
    local function rule(which: { string }, on: string, output: string?, layout: string?)
        table.insert(out, "[[workspace]]")
        for _, l in which do table.insert(out, l) end
        if output then table.insert(out, on .. " = " .. toml_value(output)) end
        if layout then table.insert(out, "layout.mode = " .. toml_value(layout)) end
        table.insert(out, "")
    end
    for _, ws in M.workspaces() do
        rule({ "name = " .. toml_value(ws.name) }, "home_output", ws.output, M.layout_for("workspaces", ws.name))
    end
    for _, which in M.layout_names("workspaces") do
        local output, index = string.match(which, "^(.*):(%d+)$")
        if output then
            rule({ "index = " .. index }, "output", output, M.layout_for("workspaces", which))
        end
    end
    return out
end
local function umbriel_rules(): { string }
    local out = {}
    local function rule(app: string?, focused: boolean?, parts: { string })
        if #parts == 0 then return end
        table.insert(out, "[[window_rule]]")
        if app then table.insert(out, "match.app_id = " .. toml_value(app_pattern(app))) end
        if focused ~= nil then table.insert(out, "match.is_focused = " .. tostring(focused)) end
        for _, part in parts do table.insert(out, part) end
        table.insert(out, "")
    end
    for _, id in { "opacity_focused", "opacity_unfocused" } do
        local v = config.get(key_of(id), nil)
        if v ~= nil then rule(nil, id == "opacity_focused", { "opacity = " .. number_text(v) }) end
    end
    for _, r in M.rules() do
        local parts = {}
        if r.floating then table.insert(parts, "default_floating = true") end
        if r.width then table.insert(parts, "default_scrolling_extent = " .. number_text(r.width)) end
        if r.workspace then
            table.insert(parts, "default_workspace = " .. (if string.match(r.workspace, "^%d+$") then r.workspace else toml_value(r.workspace)))
            local ws = M.workspace_of(r.workspace)
            if ws and ws.output then table.insert(parts, "default_output = " .. toml_value(ws.output)) end
        end
        rule(r.app, nil, parts)
        if r.opacity then rule(r.app, true, { "opacity = " .. number_text(r.opacity) }) end
    end
    return out
end

-- ---- Swallowing (Stroma) ------------------------------------------------------------
--
-- `compositor.stroma.swallow`, the terminals (a list of applications) whose
-- place a program started from them takes until it closes (crate::swallow).
-- An application's rule can refuse it (`beside`).

function M.has_swallowing(): boolean return name == "stroma" end
function M.swallow_known(): boolean return swallow_known() end
local function swallow_key(): string return "compositor." .. name .. ".swallow" end
function M.swallowing(): { string } return config.get(swallow_key(), {}) end
local function swallow_at(app: string): number?
    local ids = {}
    for _, id in apps.window_ids(app) do ids[string.lower(id)] = true end
    for i, a in M.swallowing() do if ids[string.lower(a)] then return i end end
    return nil
end
function M.swallows(app: string): boolean return swallow_at(app) ~= nil end

-- ---- Tissues (Stroma) ---------------------------------------------------------------
--
-- `compositor.stroma.tissues`, a list of { name, apps }: the applications
-- whose windows Stroma binds into one tissue by itself, side by side in the
-- order of `apps`, when two of them or more are in one workspace. The other
-- compositors have no tissues.

function M.has_tissues(): boolean return name == "stroma" end
function M.tissues_known(): boolean return tissues_known() end
local function tissues_key(): string return "compositor." .. name .. ".tissues" end
function M.tissues(): { any } return config.get(tissues_key(), {}) end
function M.tissue_of(which: string): any
    for _, t in M.tissues() do if t.name == which then return t end end
    return nil
end
-- The tissue an application is in: one at most, Stroma takes the first.
function M.tissue_with(app: string): any
    local ids = {}
    for _, id in apps.window_ids(app) do ids[string.lower(id)] = true end
    for _, t in M.tissues() do
        for _, a in t.apps do if ids[string.lower(a)] then return t end end
    end
    return nil
end
-- Why a name cannot be given, or "". `except`: the one being renamed.
function M.tissue_problem(wanted: string, except: string?): string
    wanted = string.match(wanted, "^%s*(.-)%s*$") or ""
    if wanted == "" then return "A tissue needs a name." end
    if string.find(wanted, "%c") then return "A name is one line." end
    for _, t in M.tissues() do
        if t.name ~= except and string.lower(t.name) == string.lower(wanted) then return "Another tissue already has this name." end
    end
    return ""
end

-- Stroma's, in TOML: the workspaces declared by name (Stroma's rooms), and
-- rules that float an application's windows or send them to one of them.
-- Stroma refuses a rule naming a room nobody declared: a workspace not
-- declared here is left out of the rule.
local function stroma_rooms_and_rules(): { string }
    local out = {}
    for _, ws in M.workspaces() do
        table.insert(out, "[[room]]")
        table.insert(out, "name = " .. toml_value(ws.name))
        if ws.output then table.insert(out, "monitor = " .. toml_value(ws.output)) end
        local layout = M.layout_for("workspaces", ws.name)
        if layout then table.insert(out, "layout = " .. toml_value(layout)) end
        table.insert(out, "")
    end
    for _, r in M.rules() do
        local parts = {}
        if r.floating then table.insert(parts, "floating = true") end
        if r.workspace and M.workspace_of(r.workspace) then table.insert(parts, "room = " .. toml_value(r.workspace)) end
        -- With the focus, as niri's and Umbriel's: the unfocused one stays
        -- every window's.
        if r.opacity then table.insert(parts, "opacity = " .. number_text(r.opacity)) end
        if r.width then table.insert(parts, "width = " .. number_text(r.width)) end
        if r.group and group_known() then table.insert(parts, "group = true") end
        if r.beside and swallow_known() then table.insert(parts, "swallow = false") end
        local function rule(extra: { string })
            table.insert(out, "[[rule]]")
            table.insert(out, "app-id = " .. toml_value(app_pattern(r.app)))
            for _, part in extra do table.insert(out, part) end
            table.insert(out, "")
        end
        if #parts > 0 then rule(parts) end
        -- Its dialogs alone: a plugin's windows, a palette's.
        if r.rack then rule({ 'kind = "dialog"', "rack = true" }) end
    end
    -- After the applications' own: the last rule that says a thing wins it,
    -- and a terminal that gives its place gives it.
    if swallow_known() then
        for _, app in M.swallowing() do
            table.insert(out, "[[rule]]")
            table.insert(out, "app-id = " .. toml_value(app_pattern(app)))
            table.insert(out, "swallow = true")
            table.insert(out, "")
        end
    end
    if tissues_known() then
        for _, t in M.tissues() do
            -- One application alone is bound to nothing.
            if #t.apps > 1 then
                local patterns = {}
                for _, app in t.apps do table.insert(patterns, toml_value(app_pattern(app))) end
                table.insert(out, "[[tissue]]")
                table.insert(out, "name = " .. toml_value(t.name))
                table.insert(out, "apps = [" .. table.concat(patterns, ", ") .. "]")
                table.insert(out, "")
            end
        end
    end
    return out
end

-- ---- Zones (Stroma) -----------------------------------------------------------------
--
-- A workspace divided into zones by a preset (Stroma's `[presets.NAME]`,
-- its own among them), given to one that is open; how one is divided now,
-- saved by name. Nothing of it is Bioma's to keep: Stroma writes
-- `presets.toml` itself.

function M.has_zones(): boolean return name == "stroma" end
local presets = g.signal({} :: { any })
-- { name, split, zones }, by name.
function M.presets(): { any } return presets.value end
function M.refresh_presets()
    if not M.has_zones() then return end
    local text = ""
    g.process {
        command = { "stroma", "config", "get", "presets" },
        on_line = function(line: string) text = string.match(line, "^presets\t(.*)$") or text end,
        on_exit = function()
            local ok, all = pcall(g.json.decode, text)
            if not ok or type(all) ~= "table" then return end
            local list = {}
            for n, p in all do table.insert(list, { name = n, split = p.split, zones = p.zones or {} }) end
            table.sort(list, function(a, b) return a.name < b.name end)
            presets.value = list
        end,
    }
end
local function act(...: string)
    local command = { "stroma", "msg", "action", ... }
    g.lasting(function() return g.process { command = command } end)
end
-- The workspace takes the focus first: Stroma divides the one that has it.
local function to(workspace: string, ...: string)
    act("show-room", workspace)
    act(...)
end
function M.give_preset(workspace: string, preset: string) to(workspace, "room-preset", preset) end
-- Why a preset cannot be called so, or "".
function M.preset_problem(wanted: string): string
    if not string.match(wanted, "^[%w_-]+$") then return "A name has letters, figures, - and _." end
    if wanted == "none" or wanted == "next" or wanted == "prev" then return "That word is one of Stroma's." end
    return ""
end
function M.save_preset(workspace: string, wanted: string)
    if M.preset_problem(wanted) ~= "" then return end
    to(workspace, "save-preset", wanted)
    -- Once Stroma has read it back.
    g.after(1.2, M.refresh_presets)
end

-- ---- Hot corners by monitor (Stroma) ----------------------------------------------
--
-- `compositor.stroma.hot_corners`, { corners = { "top_left", … }?, monitors =
-- { ["HDMI-A-1"] = { … } } }: the corners on every monitor, and a monitor's
-- own over them (an empty list, none). Each part left out stays what
-- Stroma's own files say: they win over Bioma's, key by key.

function M.has_hot_corners_by_monitor(): boolean return M.supports("hot_corners") end
local function hot_key(): string return key_of("hot_corners") end
local function hot_chosen(): any return config.get(hot_key(), {}) end
local function from_stroma(list: any): { string }
    local out = {}
    for _, c in list or {} do table.insert(out, (string.gsub(c, "-", "_"))) end
    return out
end
-- The corners hot on this monitor (nil: on every monitor), as Bioma names
-- them: what is chosen here, else what Stroma runs with.
function M.hot_corners(monitor: string?): { string }
    local chosen = hot_chosen()
    local now = live.value.hot_corners or SETTINGS.hot_corners.default
    if monitor then
        local own = (chosen.monitors or {})[monitor]
        if own then return own end
        local running = (now.monitors or {})[monitor]
        if running then return from_stroma(running) end
    end
    return chosen.corners or from_stroma(now.corners)
end
-- Whether every monitor has the same corners: no monitor has its own. One
-- answer for the whole desktop, not one per monitor.
function M.hot_corners_same(): boolean
    local chosen = hot_chosen()
    if chosen.monitors ~= nil then return next(chosen.monitors) == nil end
    return next((live.value.hot_corners or {}).monitors or {}) == nil
end
function M.hot_corners_chosen(): boolean
    local chosen = hot_chosen()
    return chosen.corners ~= nil or next(chosen.monitors or {}) ~= nil
end
local function stroma_corners(list: { string }): string
    local out = {}
    for _, c in M.corners do
        if table.find(list, c) then table.insert(out, toml_value((string.gsub(c, "_", "-")))) end
    end
    return "[" .. table.concat(out, ", ") .. "]"
end
local function hot_corner_lines(): { string }
    local chosen = hot_chosen()
    local names = {}
    for n in chosen.monitors or {} do table.insert(names, n) end
    table.sort(names)
    if chosen.corners == nil and #names == 0 then return {} end
    local out = { "[hot-corners]" }
    if chosen.corners then table.insert(out, "corners = " .. stroma_corners(chosen.corners)) end
    if #names > 0 then
        local parts = {}
        for _, n in names do table.insert(parts, toml_value(n) .. " = " .. stroma_corners(chosen.monitors[n])) end
        table.insert(out, "monitors = { " .. table.concat(parts, ", ") .. " }")
    end
    table.insert(out, "")
    return out
end

-- ---- Tearing by monitor (Stroma) ----------------------------------------------------
--
-- `compositor.stroma.tearing`, { ["DP-1"] = true }: the monitors where a
-- fullscreen game that does not wait for them may tear (crate::tearing).
-- Stroma joins the `[[monitor]]` entries of one name key by key, so these
-- stand beside the ones of the MONITORS page.

local function tearing_chosen(): any return config.get(key_of("tearing"), {}) end
function M.tears(monitor: string): boolean
    local chosen = tearing_chosen()[monitor]
    if chosen ~= nil then return chosen end
    for _, o in live.value.tearing or {} do
        if o.name == monitor then return o.tearing == true end
    end
    return false
end
local function tearing_lines(): { string }
    if not tearing_known() then return {} end
    local names, out = {}, {}
    for n in tearing_chosen() do table.insert(names, n) end
    table.sort(names)
    for _, n in names do
        table.insert(out, "[[monitor]]")
        table.insert(out, "name = " .. toml_value(n))
        table.insert(out, "tearing = " .. tostring(tearing_chosen()[n]))
        table.insert(out, "")
    end
    return out
end

-- The whole file, from every choice made.
local function body(): string?
    local head = "Written by Bioma's settings cell (" .. M.label .. "). Changing a setting there rewrites it."
    if name == "hyprland" then
        local all = {}
        for id, s in SETTINGS do
            local v = config.get(key_of(id), nil)
            if v ~= nil and s.hyprland then merge(all, s.hyprland.write(v)) end
        end
        return "-- " .. head .. "\n\nhl.config(" .. lua_value(all, "") .. ")\n" .. layout_rules() .. window_rules()
    end
    if name == "umbriel" or name == "stroma" then
        local tables: { [string]: { [string]: any } } = {}
        local function put(key: string, v: any)
            local path, leaf = string.match(key, "^(.*)%.([^%.]+)$")
            if not path then return end
            tables[path :: string] = tables[path :: string] or {}
            tables[path :: string][leaf :: string] = v
        end
        for id, s in SETTINGS do
            local v = config.get(key_of(id), nil)
            local how = s[name]
            if v ~= nil and how and how.key and not how.own then
                put(how.key, if how.to then how.to(v) else v)
                for k, extra in how.extra or {} do put(k, extra) end
            end
        end
        if name == "umbriel" then
            for _, monitor in M.layout_names("monitors") do
                put("output." .. monitor .. ".layout.mode", M.layout_for("monitors", monitor))
            end
        elseif name == "stroma" then
            -- A table of its own: the person's [[monitor]] entries stay theirs.
            for _, monitor in M.layout_names("monitors") do
                put("layout.monitors." .. monitor, M.layout_for("monitors", monitor))
            end
        end
        local paths_list = {}
        for p in tables do table.insert(paths_list, p) end
        table.sort(paths_list)
        local out = { "# " .. head, "" }
        for _, p in paths_list do
            table.insert(out, "[" .. p .. "]")
            local leaves = {}
            for k in tables[p] do table.insert(leaves, k) end
            table.sort(leaves)
            for _, k in leaves do table.insert(out, k .. " = " .. toml_value(tables[p][k])) end
            table.insert(out, "")
        end
        if name == "stroma" then
            for _, l in hot_corner_lines() do table.insert(out, l) end
            for _, l in tearing_lines() do table.insert(out, l) end
            for _, l in stroma_rooms_and_rules() do table.insert(out, l) end
        else
            for _, l in umbriel_workspaces() do table.insert(out, l) end
            for _, l in umbriel_rules() do table.insert(out, l) end
        end
        return table.concat(out, "\n")
    end
    return nil
end

local function write()
    local text = g.untracked(body)
    if not text then return end
    busy.value = true
    local said = {}
    local p = g.process {
        command = { paths.script(if name == "hyprland" then "hypr-include" elseif name == "stroma" then "stroma-include" else "umbriel-include"), "settings" },
        on_error_line = function(line: string) table.insert(said, line) end,
        on_exit = function(code: number)
            busy.value = false
            refused.value = if code == 0 then ""
                else M.title .. " refused it" .. (if #said > 0 then ": " .. said[1] else ".")
            -- The gaps, which Bioma's own surfaces keep to, asked again too.
            g.after(0.5, function()
                M.refresh()
                require("services/compositor").refresh()
            end)
        end,
    }
    p:write(text)
    p:close_input()
end

-- Kept, then the whole file written once the hand rests.
local pending: any = nil
local function write_soon()
    if pending then pending:stop() end
    pending = g.after(0.3, function()
        pending = nil
        write()
    end)
end
function M.set(id: string, value: any)
    if not M.supports(id) then return end
    if type(value) == "number" then value = math.round(value * 100) / 100 end
    config.set(key_of(id), value)
    write_soon()
end

-- `monitor` nil: every monitor's. `list` nil on a monitor: the same as every
-- monitor's again.
function M.set_hot_corners(monitor: string?, list: { string }?)
    if not M.has_hot_corners_by_monitor() then return end
    local all = table.clone(g.untracked(hot_chosen))
    if monitor then
        local mine = table.clone(all.monitors or {})
        mine[monitor] = if list then g.array(list) else nil
        all.monitors = mine
    else
        all.corners = if list then g.array(list) else nil
    end
    config.set(hot_key(), all)
    write_soon()
end
-- Every monitor the same corners (each monitor's own dropped), or each of
-- `outputs` its own, starting from the corners it has now.
function M.set_hot_corners_same(same: boolean, outputs: { string })
    if not M.has_hot_corners_by_monitor() then return end
    local all = table.clone(g.untracked(hot_chosen))
    local mine = {}
    if not same then
        for _, n in outputs do mine[n] = g.array(table.clone(g.untracked(function() return M.hot_corners(n) end))) end
    end
    all.monitors = mine
    config.set(hot_key(), all)
    write_soon()
end
function M.set_tears(monitor: string, on: boolean)
    if not M.supports("tearing") then return end
    local all = table.clone(g.untracked(tearing_chosen))
    all[monitor] = on
    config.set(key_of("tearing"), all)
    write_soon()
end
function M.set_swallows(app: string, on: boolean)
    if not g.untracked(swallow_known) then return end
    local list = table.clone(g.untracked(M.swallowing))
    local i = g.untracked(function() return swallow_at(app) end)
    if on == (i ~= nil) then return end
    if i then table.remove(list, i) else table.insert(list, app) end
    config.set(swallow_key(), g.array(list))
    write_soon()
end
-- One layout, or nil to leave it to what is wider.
function M.set_layout(of: string, which: string, layout: string?)
    if not M.has_layouts() then return end
    local all = table.clone(g.untracked(layouts))
    local part = table.clone(all[of] or {})
    part[which] = layout
    all[of] = part
    config.set(layouts_key(), all)
    write_soon()
end

local function set_workspaces(list: { any }, more: { { any } }?)
    local pairs_ = { { workspaces_key(), g.array(list) } }
    for _, p in more or {} do table.insert(pairs_, p) end
    config.set_many(pairs_)
    write_soon()
end
local function workspaces_now(): { any } return table.clone(g.untracked(M.workspaces)) end
local function at(list: { any }, which: string): number?
    for i, ws in list do if ws.name == which then return i end end
    return nil
end
function M.add_workspace(): string
    local list = workspaces_now()
    local n = #list + 1
    while g.untracked(function() return M.workspace_problem("Workspace " .. n, nil) end) ~= "" do n += 1 end
    local made = { name = "Workspace " .. n, output = nil :: string? }
    -- Umbriel's belong to a monitor; the one looked at is as good as any.
    local here = g.untracked(require("services/compositor").focused_output)
    if name == "umbriel" and here ~= "" then made.output = here end
    table.insert(list, made)
    set_workspaces(list)
    return made.name
end
function M.set_workspace_output(which: string, output: string?)
    local list = workspaces_now()
    local i = at(list, which)
    if not i then return end
    list[i] = { name = which, output = output }
    set_workspaces(list)
end
-- What names it goes with it: its layout, and the rules that send windows there.
local function follow(old: string, new: string?): { { any } }
    local out: { { any } } = {}
    local all = table.clone(g.untracked(layouts))
    local part = table.clone(all.workspaces or {})
    if part[old] then
        if new then part[new] = part[old] end
        part[old] = nil
        all.workspaces = part
        table.insert(out, { layouts_key(), all })
    end
    local rules, changed = {}, false
    for _, r in g.untracked(M.rules) do
        local copy = table.clone(r)
        if copy.workspace == old then
            copy.workspace = new
            changed = true
        end
        table.insert(rules, copy)
    end
    if changed then table.insert(out, { rules_key(), g.array(rules) }) end
    return out
end
function M.rename_workspace(which: string, wanted: string)
    wanted = string.match(wanted, "^%s*(.-)%s*$") or ""
    local list = workspaces_now()
    local i = at(list, which)
    if not i or wanted == which or g.untracked(function() return M.workspace_problem(wanted, which) end) ~= "" then return end
    list[i] = { name = wanted, output = list[i].output }
    set_workspaces(list, follow(which, wanted))
end
function M.remove_workspace(which: string)
    local list = workspaces_now()
    local i = at(list, which)
    if not i then return end
    table.remove(list, i)
    set_workspaces(list, follow(which, nil))
end

local function set_rules(list: { any })
    config.set(rules_key(), g.array(list))
    write_soon()
end
function M.add_rule(app: string)
    if not M.has_rules() or app == "" or g.untracked(function() return M.rule_with(app) end) then return end
    local list = table.clone(g.untracked(M.rules))
    table.insert(list, { app = app })
    set_rules(list)
end
function M.remove_rule(app: string)
    local list = {}
    for _, r in g.untracked(M.rules) do if r.app ~= app then table.insert(list, r) end end
    set_rules(list)
end
-- One thing a rule says, or nil for it not to.
function M.set_rule(app: string, field: string, value: any)
    local list = {}
    for _, r in g.untracked(M.rules) do
        local copy = table.clone(r)
        if r.app == app then copy[field] = value end
        table.insert(list, copy)
    end
    set_rules(list)
end

-- A change to the tissues: `edit` is given a copy of the list to alter.
local function change_tissues(edit: ({ any }) -> ())
    if not M.has_tissues() then return end
    local list = {}
    for _, t in g.untracked(M.tissues) do table.insert(list, { name = t.name, apps = table.clone(t.apps) }) end
    edit(list)
    for _, t in list do t.apps = g.array(t.apps) end
    config.set(tissues_key(), g.array(list))
    write_soon()
end
function M.add_tissue(): string
    local n = #g.untracked(M.tissues) + 1
    while g.untracked(function() return M.tissue_problem("Tissue " .. n, nil) end) ~= "" do n += 1 end
    change_tissues(function(list) table.insert(list, { name = "Tissue " .. n, apps = {} }) end)
    return "Tissue " .. n
end
function M.rename_tissue(which: string, wanted: string)
    wanted = string.match(wanted, "^%s*(.-)%s*$") or ""
    if wanted == which or g.untracked(function() return M.tissue_problem(wanted, which) end) ~= "" then return end
    change_tissues(function(list)
        local i = at(list, which)
        if i then list[i].name = wanted end
    end)
end
function M.remove_tissue(which: string)
    change_tissues(function(list)
        local i = at(list, which)
        if i then table.remove(list, i) end
    end)
end
function M.add_to_tissue(which: string, app: string)
    if app == "" or g.untracked(function() return M.tissue_with(app) end) then return end
    change_tissues(function(list)
        local i = at(list, which)
        if i then table.insert(list[i].apps, app) end
    end)
end
function M.take_from_tissue(which: string, app: string)
    change_tissues(function(list)
        local i = at(list, which)
        local k = i and table.find(list[i].apps, app)
        if k then table.remove(list[i].apps, k) end
    end)
end
-- One place earlier (-1) or later (1) in the order they stand side by side.
function M.move_in_tissue(which: string, app: string, by: number)
    change_tissues(function(list)
        local i = at(list, which)
        local k = i and table.find(list[i].apps, app)
        if not k or k + by < 1 or k + by > #list[i].apps then return end
        table.insert(list[i].apps, k + by, table.remove(list[i].apps, k))
    end)
end

-- ---- A touchpad ------------------------------------------------------------------

-- BIOMA_CHECK_TOUCHPAD=1 shows one where there is none, to see the page
-- (as services/niri_settings.luau).
local touchpad = g.signal(g.env("BIOMA_CHECK_TOUCHPAD") == "1")
function M.has_touchpad(): boolean return touchpad.value end
local looked = false
function M.look()
    M.refresh()
    M.refresh_presets()
    if looked or g.env("BIOMA_CHECK_TOUCHPAD") == "1" then return end
    looked = true
    local found = false
    g.lasting(function() return g.process {
        command = { "sh", "-c", "grep -ls '^E:ID_INPUT_TOUCHPAD=1' /run/udev/data/c13:* 2>/dev/null" },
        on_line = function(line: string) if line ~= "" then found = true end end,
        on_exit = function() touchpad.value = found end,
    } end)
end

return M
