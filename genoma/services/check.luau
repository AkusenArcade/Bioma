--!strict
-- Each service's state as it changes, with no interface: how a service is
-- verified before a cell depends on it (`BIOMA_GENOMA_CHECK=<name>
-- scripts/genoma`). Bindings first, then reads, so nothing is read before
-- its source has filled it.
local g = require("@genoma")

local M = {}

function M.compositor()
    local compositor = require("services/compositor")
    print("check compositor " .. compositor.name())
    g.effect(function()
        local parts = {}
        for _, ws in compositor.workspace_list() do
            table.insert(parts, string.format("%s:%d%s%s%s%s", ws.output, ws.idx, if ws.is_active then "*" else "",
                if ws.is_focused then "F" else "", if ws.active_window_id ~= "" then "w" else "", if ws.is_urgent then "!" else ""))
        end
        print("check compositor workspaces " .. table.concat(parts, " ") .. " focused output " .. compositor.focused_output())
    end)
    g.effect(function()
        local count, urgent = 0, 0
        for _, w in compositor.windows() do
            count += 1
            if w.is_urgent then urgent += 1 end
        end
        local w = compositor.focused_window()
        print(string.format("check compositor focused %q (%s) pid %s floating %s, %d windows, %d urgent", compositor.focused_title(),
            compositor.focused_app_id(), if w then tostring(w.pid) else "-", if w then tostring(w.is_floating) else "-", count, urgent))
    end)
    g.effect(function()
        print(string.format("check compositor gaps %s struts %s/%s/%s/%s, overview %s, layout %q",
            tostring(compositor.window_gap()), tostring(compositor.strut_for("top")), tostring(compositor.strut_for("bottom")),
            tostring(compositor.strut_for("left")), tostring(compositor.strut_for("right")), tostring(compositor.overview_open()),
            compositor.keyboard_layout()))
    end)
    g.effect(function()
        local count = 0
        for _ in compositor.casts() do count += 1 end
        print("check compositor casts " .. count)
    end)
    g.effect(function()
        local w = compositor.focused_window()
        local layout = if w then compositor.layout_for(w.id) else nil
        if layout then
            local at = layout.position_in_view
            print(string.format("check compositor focused tile %sx%s at %s, column %s row %s", tostring(layout.tile_size[1]),
                tostring(layout.tile_size[2]), if at then at[1] .. "," .. at[2] else "-", tostring(layout.column), tostring(layout.row)))
        end
    end)
    compositor.on_screenshot(function(path: string) print("check compositor screenshot " .. path) end)
end

function M.monitors()
    local monitors = require("services/monitors")
    local niri_config = require("services/niri_config")
    local screens = {}
    for _, s in g.outputs() do
        table.insert(screens, string.format("%s %q %sx%s", s.name, s.description, tostring(s.width), tostring(s.height)))
    end
    print("check monitors compositor: " .. table.concat(screens, "; ") .. " — primary " .. monitors.primary())
    g.effect(function()
        local files = {}
        for _, item in niri_config.items() do files[item.file] = (files[item.file] or 0) + 1 end
        local parts = {}
        for file, n in files do table.insert(parts, string.format("%s (%d)", file, n)) end
        print("check monitors config ready " .. tostring(niri_config.ready()) .. ": " .. table.concat(parts, ", "))
    end)
    g.effect(function()
        local parts = {}
        for _, o in monitors.outputs() do
            table.insert(parts, string.format("%s at %d,%d %dx%d @%.0f scale %s %q sections %d%s vrr %s",
                o.name, o.x, o.y, o.width, o.height, o.refresh, tostring(o.scale), o.description, #o.sections,
                if o.primary then " primary" else "", o.vrr))
        end
        for _, o in monitors.off() do
            table.insert(parts, string.format("%s OFF at %d,%d", o.name, o.x, o.y))
        end
        print("check monitors answered " .. tostring(monitors.answered()) .. ": " .. table.concat(parts, "; "))
    end)
end

function M.system_monitor()
    local sm = require("services/system_monitor")
    g.effect(function()
        print(string.format("check vitals cpu %.1f%% clock %.0f MHz (raw %.0f, %d cores, range %.0f–%.0f, fraction %.2f) "
            .. "ram %.1f%% %s/%s GB swap %.1f%%",
            sm.cpu_percent(), sm.cpu_clock(), sm.cpu_clock_raw(), sm.cores(), sm.cpu_clock_min, sm.cpu_clock_max,
            sm.cpu_clock_fraction(), sm.ram_percent(), tostring(sm.ram_used_gb()), tostring(sm.ram_total_gb()), sm.swap_percent()))
    end)
    g.effect(function()
        print(string.format("check vitals gpu %s %s %.0f%% (busy %.0f%%) clock %.0f MHz fraction %.2f%s vram %.1f%% temp %s %.1f°C",
            tostring(sm.gpu_present()), sm.gpu_name(), sm.gpu_percent(), sm.gpu_busy_percent(), sm.gpu_clock(), sm.gpu_clock_fraction(),
            if sm.gpu_asleep() then " asleep" else "", sm.vram_percent(), tostring(sm.cpu_temperature_known()), sm.cpu_temperature()))
    end)
    g.effect(function()
        print(string.format("check vitals net %s in %.0f B/s out %.0f B/s", tostring(sm.net_known()), sm.net_in(), sm.net_out()))
    end)
    g.effect(function()
        print(string.format("check vitals battery has %s level %.2f state %s detail %q on battery %s mains full %s inflow %.1f W",
            tostring(sm.has_battery()), sm.battery_level(), sm.battery_state(), sm.battery_detail(), tostring(sm.on_battery()),
            tostring(sm.battery_mains_full()), sm.battery_inflow()))
    end)
    g.effect(function()
        local list = sm.processes()
        if #list > 0 then
            print(string.format("check vitals processes %d, top %s pid %d cpu %.1f mem %d MB", #list, list[1].name, list[1].pid,
                list[1].cpu, list[1].mem_mb))
        end
    end)
    g.after(5, function() sm.set_list_processes(true) end)
    g.after(9, function() sm.set_list_processes(false) end)
end

-- The timer is started and stopped well before it would ring: ringing is a
-- critical notification and a sound on the desktop of whoever is using it.
function M.time()
    local time = require("services/time")
    g.effect(function()
        local parts = {}
        for _, zone in time.zones() do
            local t = time.in_zone(zone)
            table.insert(parts, string.format("%s (%s) %s", time.city_of(zone), time.utc_label(zone),
                if t then string.format("%02d:%02d", t.hour, t.min) else "?"))
        end
        print("check time zones " .. table.concat(parts, ", ") .. string.format(" — here %s", os.date("%H:%M")))
    end)
    g.effect(function()
        print(string.format("check time timer %d/%d running %s paused %s fraction %.3f", time.left(), time.length(),
            tostring(time.running()), tostring(time.paused()), time.fraction_left()))
    end)
    g.effect(function()
        local a = time.alarm()
        print(string.format("check time alarm %02d:%02d %s", a.hour, a.minute, if a.on then "on" else "off"))
    end)
    g.after(1, function() time.start() end)
    g.after(4.2, function() time.pause() end)
    g.after(5.5, function() time.reset() end)
    g.after(6, function()
        time.ask_known()
    end)
    g.effect(function()
        local known = time.known()
        if #known > 0 then print("check time known zones " .. #known .. ", first " .. known[1]) end
    end)
end

-- Counts only: the events are someone's own.
function M.calendar()
    local calendar = require("services/calendar")
    g.effect(function()
        local nxt = calendar.next()
        print(string.format("check calendar sources %d, %d events read %s, today %d, ongoing %d, next %s, problems %q",
            #calendar.sources(), #calendar.events(), if calendar.read_at() > 0 then os.date("%H:%M:%S", calendar.read_at() // 1000) else "never",
            #calendar.today(), #calendar.ongoing(), if nxt then os.date("%d/%m %H:%M", nxt.start // 1000) else "none", calendar.problem()))
    end)
    print(string.format("check calendar today starts %s, ends %s", os.date("%d/%m %H:%M", calendar.today_start() // 1000),
        os.date("%d/%m %H:%M", calendar.today_end() // 1000)))
end

function M.apps()
    local apps = require("core/apps")
    print("check apps entries " .. #apps.entries())
    for _, name in { "Alacritty", "xwayland-satell", "steamwebhelp", "zen-bin", "firefox", "nvim", "niri", "x" } do
        local entry = apps.entry_for(name)
        print(string.format("check apps %s → %s icon %q", name, if entry then entry.id else "nothing", apps.icon_for(name)))
    end
    local entry = apps.entry_for("Alacritty")
    if entry then print("check apps command " .. table.concat(apps.command_of(entry), " | ")) end
end

function M.media()
    local media = require("services/media")
    local audio = require("services/audio")
    local sinestesia = require("services/sinestesia")
    g.effect(function()
        local names = {}
        for _, p in media.players() do table.insert(names, p.identity .. "/" .. p.status) end
        print(string.format("check media players [%s] chosen %s: %q by %q, playing %s, length %s, art %s",
            table.concat(names, ", "), media.identity(), media.title(), media.artist(), tostring(media.playing()),
            media.format_time(media.length()), tostring(media.has_art())))
    end)
    g.effect(function()
        print(string.format("check media position %s (%.2f)", media.format_time(media.position()), media.progress()))
    end)
    local seen = 0
    g.effect(function()
        local p = audio.peak()
        if p > 0 and seen < 3 then
            seen += 1
            print(string.format("check audio peak %.3f", p))
        end
    end)
    local frames = 0
    g.effect(function()
        local l = sinestesia.left()
        if #l > 0 then
            frames += 1
            if frames % 60 == 1 then
                print(string.format("check sinestesia frame %d: %d bands a side, level %.3f, folded to 7: %s", frames, #l,
                    sinestesia.level(), table.concat((function()
                        local out = {}
                        for _, v in sinestesia.fold(l, 7) do table.insert(out, string.format("%.2f", v)) end
                        return out
                    end)(), " ")))
            end
        end
    end)
    local owner = {}
    g.after(1, function() sinestesia.hold(owner, true) end)
    g.after(4, function()
        sinestesia.hold(owner, false)
        print("check sinestesia frames in 3 s: " .. frames)
    end)
end

function M.wallpaper()
    local wallpaper = require("services/wallpaper")
    g.effect(function()
        print(string.format("check wallpaper current %s, mode %s, folder %s", wallpaper.current(), wallpaper.mode(),
            wallpaper.folder()))
    end)
    g.effect(function()
        local list = wallpaper.entries()
        local hits = 0
        for _, p in list do
            if wallpaper.thumbnail(p) ~= p then hits += 1 end
        end
        print(string.format("check wallpaper %d entries, index %d, %d favourites, %d with a thumbnail; first %s",
            #list, wallpaper.index(), #wallpaper.favourites(), hits, list[1] or "-"))
        print(string.format("check wallpaper neighbours %s | %s", wallpaper.neighbour(-1), wallpaper.neighbour(1)))
    end)
end

function M.palettes()
    local theme = require("core/theme")
    g.effect(function()
        local parts = {}
        for _, p in theme.palettes() do
            table.insert(parts, string.format("%s=%q%s %s", p.file, p.name, if p.own then "*" else "", p.colours.primary or "?"))
        end
        print("check palettes " .. table.concat(parts, ", "))
        print(string.format("check palettes source %s, chosen %s (%s)", theme.source(), theme.manual_palette(), theme.palette_name()))
        print("check palettes roles " .. table.concat(theme.target_roles(), " "))
    end)
end

function M.looks()
    local looks = require("services/looks")
    local templates = require("services/templates")
    g.effect(function()
        print(string.format("check looks icons %s (%s, slotted %s) base %s, cursor %s %d, %d icon themes, %d cursors, sizes %s",
            looks.icon_theme(), looks.name_of(looks.icons(), looks.icon_theme()),
            tostring(looks.is_slotted(looks.icons(), looks.icon_theme())), looks.icon_base(), looks.cursor_theme(),
            looks.cursor_size(), #looks.icons(), #looks.cursors(), table.concat(looks.sizes(), "/")))
    end)
    g.effect(function()
        local parts = {}
        for _, t in templates.catalogue() do
            table.insert(parts, t.id .. (if templates.is_on(t.id) then "*" else "") .. (if t.installed then "" else "?"))
        end
        print("check templates " .. table.concat(parts, " "))
    end)
end

function M.audio()
    local audio = require("services/audio")
    local pipewire = require("@genoma/audio")
    local function list(nodes: { any }, describe: (any) -> string): string
        local parts = {}
        for _, n in nodes do
            table.insert(parts, string.format("%s[%d %d%%%s %s]", describe(n), n.id, math.floor(n.volume * 100 + 0.5),
                if n.muted then " muted" else "", audio.connection(n)))
        end
        return table.concat(parts, ", ")
    end
    g.effect(function()
        print(string.format("check audio sink %q %d%%%s, source %q %d%%%s",
            audio.describe(audio.sink()), audio.volume_percent(), if audio.muted() then " muted" else "",
            audio.describe(audio.source()), math.floor(audio.input_volume() * 100 + 0.5),
            if audio.input_muted() then " muted" else ""))
    end)
    g.effect(function() print("check audio outputs " .. list(audio.outputs(), audio.describe)) end)
    g.effect(function() print("check audio inputs " .. list(audio.inputs(), audio.describe)) end)
    g.effect(function()
        print(string.format("check audio streams %d: %s; recording %s", audio.stream_count(),
            list(audio.streams(), audio.describe_stream), tostring(audio.anyone_recording())))
    end)
    -- BIOMA_CHECK_SINK=<node.name>: that sink's volume and mute written and
    -- put back, never the default's.
    local target = g.env("BIOMA_CHECK_SINK")
    if target then
        local function node(): any
            for _, n in audio.outputs() do if n.name == target then return n end end
            return nil
        end
        local before: any = nil
        g.after(2, function()
            before = g.untracked(node)
            if not before then print("check audio: no sink " .. target) return end
            print(string.format("check audio writing %s from %d%%", target, math.floor(before.volume * 100 + 0.5)))
            audio.set_stream_volume(before, 0.37)
        end)
        g.after(3, function() local n = g.untracked(node) if n then audio.toggle_stream_mute(n) end end)
        g.after(4, function()
            local n = g.untracked(node)
            if n then print(string.format("check audio wrote %d%%%s", math.floor(n.volume * 100 + 0.5), if n.muted then " muted" else "")) end
            if before then
                pipewire:set_volume(before.id, before.volume)
                pipewire:set_mute(before.id, before.muted)
            end
        end)
        g.after(5, function()
            local n = g.untracked(node)
            if n then print(string.format("check audio restored %d%%%s", math.floor(n.volume * 100 + 0.5), if n.muted then " muted" else "")) end
        end)
    end
end

-- The link, the radios, the tunnels and the proxy: read only.
function M.connectivity()
    local network = require("services/network")
    local bluetooth = require("services/bluetooth")
    local vpn = require("services/vpn")
    local proxy = require("services/proxy")
    g.effect(function()
        print(string.format("check network wired %s %s %q %d Mb/s link %s; wifi present %s on %s hw %s %q %d%% bars %d; %s online %s",
            tostring(network.wired_present()), network.wired_interface(), network.wired_name(), network.wired_speed(),
            tostring(network.wired_has_link()), tostring(network.wifi_present()), tostring(network.wifi_enabled()),
            tostring(network.wifi_hardware_enabled()), network.ssid(), network.signal_percent(), network.signal_bars(),
            network.reachability(), tostring(network.online())))
    end)
    g.effect(function()
        print(string.format("check network %d visible networks, error %q", #network.visible_networks(), network.last_error()))
    end)
    g.effect(function()
        local names = {}
        for _, d in bluetooth.paired_devices() do
            local level = bluetooth.battery_level(d)
            table.insert(names, bluetooth.describe(d)
                .. (if level then string.format(" %d%%%s", math.round(level * 100), if bluetooth.battery_low(d) then " low" else "") else ""))
        end
        print(string.format("check bluetooth available %s %q on %s settling %s scanning %s, paired [%s], connected %d, found %d",
            tostring(bluetooth.available()), bluetooth.adapter_name(), tostring(bluetooth.enabled()),
            tostring(bluetooth.settling()), tostring(bluetooth.scanning()), table.concat(names, ", "),
            #bluetooth.connected_devices(), #bluetooth.found_devices()))
    end)
    g.effect(function()
        local parts = {}
        for _, p in vpn.profiles() do table.insert(parts, p.name .. " (" .. p.type .. (if p.state ~= "" then ", " .. p.state else "") .. ")") end
        print(string.format("check vpn [%s] active %d busy %s error %q", table.concat(parts, "; "), #vpn.active(),
            tostring(vpn.busy()), vpn.error()))
    end)
    g.effect(function()
        local current = proxy.current()
        print(string.format("check proxy mode %s, %d profiles, current %s, new id %s", proxy.mode(), #proxy.profiles(),
            if current then current.id else "none", proxy.new_id()))
    end)
end

-- The portal's chooser opened on a VPN profile's filter and, unless
-- BIOMA_CHECK_PICK is set (a person then chooses), closed from here.
function M.picker()
    local picker = require("services/picker")
    picker.choose {
        title = "Choose a VPN profile",
        filters = { { "OpenVPN profiles (*.ovpn *.conf)", { "*.ovpn", "*.conf" } } },
        on_chosen = function(path: string?) print("check picker chose " .. tostring(path)) end,
    }
    g.after(1, function() print("check picker busy " .. tostring(picker.busy())) end)
    if not g.env("BIOMA_CHECK_PICK") then g.after(4, picker.cancel) end
end

-- Who, the machine, the power profile: read only, no action run.
function M.system()
    local session = require("services/session")
    local machine = require("services/machine")
    local power = require("services/power")
    machine.ask()
    g.effect(function()
        print(string.format("check session %s %q uid %d avatar %q restart due %s, pending %q, lock %s",
            session.login(), session.full_name(), session.uid(), session.avatar(), tostring(session.restart_due()),
            session.pending(), tostring(session.available("lock"))))
    end)
    g.effect(function()
        local parts = {}
        for _, r in machine.rows() do table.insert(parts, r.label .. "=" .. r.value) end
        print("check machine " .. table.concat(parts, " | "))
    end)
    g.effect(function()
        print(string.format("check power present %s %s performance %s held %q", tostring(power.present()),
            power.profile(), tostring(power.performance_available()), power.held_back()))
    end)
end

-- A still of one output, its text, three seconds of it recorded and
-- discarded: what can be checked with nobody picking or speaking. The
-- output is $BIOMA_CHECK_OUTPUT (HDMI-A-1 by default).
function M.capture()
    local capture = require("services/capture")
    local dictation = require("services/dictation")
    local output = g.env("BIOMA_CHECK_OUTPUT") or "HDMI-A-1"
    print("check capture folder " .. capture.folder() .. ", videos " .. capture.video_folder())
    print("check capture encode 101x51 at 1.5: " .. capture.encode_resolution("0,0 101x51", 1.5)
        .. ", at 1: " .. capture.encode_resolution("0,0 101x51", 1))
    g.effect(function()
        print(string.format("check capture busy %s recording %s elapsed %d pending %q error %q",
            tostring(capture.busy()), tostring(capture.recording()), capture.elapsed(), capture.pending_video(),
            capture.last_error()))
    end)
    g.effect(function()
        print(string.format("check dictation %s available %s level %.2f elapsed %d",
            dictation.state(), tostring(dictation.available()), dictation.level(), dictation.elapsed()))
    end)
    capture.on("captured", function(path) print("check capture captured " .. path) end)
    capture.on("recognised", function(text) print(string.format("check capture recognised %d chars: %q", #text, string.sub(text, 1, 60))) end)
    capture.on("second", function(n) print("check capture second " .. n) end)
    capture.on("failed", function(reason) print("check capture failed " .. reason) end)
    g.after(2, function()
        print("check capture region of " .. output .. ": " .. capture.output_region(output))
        capture.capture_output(output)
    end)
    g.after(4, function() capture.recognise_region(capture.output_region(output)) end)
    g.after(8, function() capture.record_output(output) end)
    g.after(11.5, function() capture.stop_recording() end)
    g.after(13, function()
        local file = capture.pending_video()
        g.process {
            command = { "sh", "-c", 'ffprobe -v error -show_entries format=duration -of csv=p=0 "$1" 2>&1', "probe", file },
            on_line = function(line) print("check capture recorded " .. file .. " lasts " .. line) end,
            on_exit = function() capture.discard_recording() end,
        }
    end)
    if g.env("BIOMA_CHECK_LISTEN") then
        g.after(15, function() dictation.start() end)
        g.after(18, function() dictation.cancel() end)
    end
end

return M
