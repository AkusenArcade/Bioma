--!strict
-- What starts with the session, as wells for a settings page
-- (services/autostart.luau; Akusen, 2026-12-12):
--
-- AT STARTUP, the XDG autostart entries, on the page of Hyprland, Umbriel
-- and Stroma (NIRI's has its own AT STARTUP, niri's spawn-at-startup): the
-- applications and command lines a person added, and the system's, each on
-- or off; an application's own "start at login" shows here too.
--
-- SERVICES, the user's systemd services that can start with the session,
-- on every page: on or off from the next login, never started or stopped
-- now; the dot says whether it runs. Only the user's: the system's would
-- need a password, and a switch could take the network or the greeter away.
local g = require("@genoma")
local theme = require("core/theme")
local typography = require("core/typography")
local metrics_mod = require("core/metrics")
local field_mod = require("components/field")
local switch = require("components/switch")
local apps = require("core/apps")
local autostart = require("services/autostart")
local WORDS = require("cells/settings_words")

local M = {}

local CLEAR = "#00000000"

local function icon_file(icon: string): string
    if icon == "" then return "" end
    if string.sub(icon, 1, 1) == "/" then return icon end
    return g.icon_path(icon) or ""
end
local function file_name(path: string): string return string.match(path, "([^/]+)$") or path end

-- `p`: the page (components/page.luau); `m`: metrics(); `compositor`: the
-- running one's name. Returns the two wells and `key`, the handler of the
-- fields they type into (the page hands it its keys first).
function M.new(p: any, m: () -> any, compositor: string): { [string]: any }
    local f, line = p.factor, p.line
    local function busy(): boolean return autostart.busy() end
    local function muted(text: () -> string): any return line(text, theme.text_muted) end
    autostart.look()

    -- ---- The fields: an application's search, a command line ----------------
    local typing = g.signal("") -- "app", "command" or ""
    local query = g.signal("")
    local query_node, query_field = field_mod.new {
        text = query,
        width = function() return p.inner() - 80 * f() end,
        font = typography.expressive,
        size = function() return m().font_secondary end,
        placeholder = "Search applications",
        taking = function() return typing.value == "app" end,
    }
    local command = g.signal("")
    local command_node, command_field = field_mod.new {
        text = command,
        width = function() return p.inner() - 80 * f() end,
        font = typography.expressive,
        size = function() return m().font_secondary end,
        placeholder = "A shell command",
        taking = function() return typing.value == "command" end,
    }
    local function open(which: string)
        local now = g.untracked(function() return typing.value end)
        if now == which then
            typing.value = ""
            return
        end
        typing.value = which
        if which == "app" then query_field.set("") else command_field.set("") end
    end

    -- The installed applications, by name, those already there last.
    local matches = g.computed(function(): { any }
        if typing.value ~= "app" then return {} end
        local wanted = string.lower(string.match(query.value, "^%s*(.-)%s*$") or "")
        local out = {}
        for _, e in apps.entries() do
            if e.file and e.file ~= "" and (wanted == "" or string.find(string.lower(e.name), wanted, 1, true) or string.find(string.lower(e.id or ""), wanted, 1, true)) then
                table.insert(out, { entry = e, there = autostart.has(file_name(e.file)) })
            end
        end
        table.sort(out, function(a, b)
            if a.there ~= b.there then return not a.there end
            return string.lower(a.entry.name) < string.lower(b.entry.name)
        end)
        while #out > 6 do table.remove(out) end
        return out
    end)
    local function chose(c: any)
        typing.value = ""
        if not c.there then autostart.add(c.entry) end
    end

    local function key(name: string, typed: string?, mods: { [string]: any }): boolean
        local which = g.untracked(function() return typing.value end)
        if which == "" then return false end
        if name == "Escape" then
            typing.value = ""
            return true
        end
        if name == "Return" or name == "KP_Enter" then
            if which == "app" then
                local first = g.untracked(function() return matches.value end)[1]
                if first then chose(first) end
            else
                autostart.add_command(g.untracked(function() return command.value end))
                typing.value = ""
            end
            return true
        end
        return if which == "app" then query_field.key(name, typed, mods) else command_field.key(name, typed, mods)
    end

    local function field_box(which: string, node: any): any
        return g.capsule {
            role = "button",
            name = if which == "app" then "Search applications" else "A shell command",
            width = p.inner,
            height = function() return 28 * f() end,
            padding_x = function() return 14 * f() end,
            direction = "row",
            align = "center",
            radius = function() return metrics_mod.radius_for(28 * f(), m()) end,
            fill = CLEAR,
            rim_top = function() return if typing.value == which then theme.primary() else theme.control_edge() end,
            rim_bottom = function() return if typing.value == which then theme.primary() else theme.control_edge() end,
            on_click = function() typing.value = which end,
            node,
        }
    end

    -- ---- AT STARTUP ---------------------------------------------------------
    local function entry_row(e: () -> any): any
        local function mine(): boolean return e().origin == "user" end
        return p.headline {
            open = function() return false end,
            openable = false,
            -- One without an icon of its own keeps the column: the fallback, as
            -- the picker draws it.
            icon = function() local i = icon_file(e().icon) return if i ~= "" then i else "app-fallback" end,
            name = function() return e().name end,
            faint = function() return not e().on end,
            summary = function()
                if autostart.is_command(e().id) then return "COMMAND" end
                return if mine() then "" else "SYSTEM"
            end,
            tools = {
                g.box {
                    present = mine,
                    p.remove(function() autostart.remove(g.untracked(e).id) end, nil, nil, function() return e().name end),
                },
            },
            trailing = switch.new {
                on = function() return e().on end,
                factor = f,
                dimmed = busy,
                on_toggle = function(value: boolean) autostart.set(g.untracked(e).id, value) end,
            },
        }
    end

    local startup = p.section("AT STARTUP", nil, {
        g.box {
            present = function() return autostart.error() ~= "" end,
            line(function() return autostart.error() end, theme.alert),
        },
        g.box {
            present = function() return not autostart.started() end,
            line(function()
                return "This session did not start them: it does not ask for XDG autostart"
                    .. (if compositor == "stroma" then ". Stroma asks from its next start once scripts/install-session has put its new session target."
                        elseif compositor == "hyprland" then " (Hyprland started by uwsm does)." else ".")
            end, theme.alert),
        },
        g.box {
            present = function() return #autostart.entries() == 0 end,
            line(function() return "Nothing starts with the session but Bioma." end),
        },
        g.each {
            direction = "column",
            gap = function() return 4 * f() end,
            items = autostart.entries,
            key = function(e: any) return e.id end,
            row = entry_row,
        },
        g.box {
            present = function() return typing.value == "app" end,
            direction = "column",
            gap = function() return m().gap_row end,
            field_box("app", query_node),
            g.each {
                direction = "column",
                items = function() return matches.value end,
                key = function(c: any) return c.entry.id end,
                row = function(c: () -> any)
                    return p.app {
                        icon = function() return icon_file(c().entry.icon or "") end,
                        name = function() return c().entry.name end,
                        detail = function() return if c().there then "ALREADY THERE" else "" end,
                        on_choose = function() chose(g.untracked(c)) end,
                    }
                end,
            },
        },
        g.box {
            present = function() return typing.value == "command" end,
            direction = "column",
            gap = function() return m().gap_row end,
            field_box("command", command_node),
            muted(function() return "Run by sh when the session starts. Enter adds it." end),
        },
        g.box {
            direction = "row",
            gap = function() return 6 * f() end,
            p.offer("APPLICATION", function() open("app") end),
            p.offer("COMMAND", function() open("command") end),
        },
        muted(function()
            return "Switched off, an entry is kept and not started; a system one is turned off for you alone. "
                .. "An application's own “start at login” shows here too. Changes take effect at the next login. In ~/.config/autostart."
        end),
    }, function() return compositor ~= "niri" end, WORDS["AT STARTUP"])

    -- ---- SERVICES -----------------------------------------------------------
    local services = p.section("SERVICES", nil, {
        g.box {
            present = function() return autostart.error() ~= "" and compositor == "niri" end,
            line(function() return autostart.error() end, theme.alert),
        },
        g.box {
            present = function() return #autostart.services() == 0 end,
            line(function() return "No service of yours can start with the session." end),
        },
        g.each {
            direction = "column",
            gap = function() return m().gap_row end,
            items = autostart.services,
            key = function(s: any) return s.unit end,
            row = function(s: () -> any)
                return p.fact {
                    label = function() return string.upper((string.gsub(s().unit, "%.service$", ""))) end,
                    detail = function() return s().description end,
                    state = function() return if s().running then "calm" else "" end,
                    trailing = switch.new {
                        on = function() return s().on end,
                        factor = f,
                        dimmed = busy,
                        on_toggle = function(value: boolean) autostart.set_service(g.untracked(s).unit, value) end,
                    },
                    trailing_width = 44,
                }
            end,
        },
        muted(function()
            return "Your own systemd services: switched on, one starts with the session from the next login; "
                .. "neither switch starts or stops it now. The dot is lit while it runs. The system's services are not here: they need a password."
        end),
    }, nil, WORDS["SERVICES"])

    return { startup = startup, services = services, key = key }
end

return M
