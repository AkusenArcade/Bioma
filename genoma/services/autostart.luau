--!strict
-- What starts with the session (Akusen, 2026-12-12): the XDG autostart
-- entries and the user's systemd services, for the STARTUP and SERVICES
-- wells of the compositor's page (cells/settings_compositor.luau, and
-- NIRI's).
--
-- Entries are the XDG way, not a compositor's own list: the applications'
-- own "start at login" lands there too, and every session that asks for
-- xdg-desktop-autostart.target starts them (niri-session, uwsm, Stroma's
-- session target). `scripts/autostart` reads and writes them, and the
-- services through `systemctl --user`; nothing here needs a password, so
-- only the user's services are offered, never the system's.
local g = require("@genoma")
local paths = require("core/paths")

local M = {}

local SCRIPT = paths.script("autostart")

local entries = g.signal({} :: { any })
local services = g.signal({} :: { any })
local started = g.signal(true)
local busy = g.signal(false)
local refused = g.signal("")

local reading = false
local again = false
function M.refresh()
    if reading then
        again = true
        return
    end
    reading = true
    local apps, units, session = {}, {}, "active"
    -- Owned by nothing that can end before it: started from the folders'
    -- effect, a process of that effect's run was disposed when the next
    -- change re-ran it (an added entry is a copy and three rewrites), its
    -- on_exit never came, `reading` stayed set and the page never read again.
    g.lasting(function() return g.process {
        command = { SCRIPT, "list" },
        on_line = function(line: string)
            local f = string.split(line, "\t")
            if f[1] == "session" then
                session = f[2] or ""
            elseif f[1] == "app" and f[5] == "1" then
                table.insert(apps, {
                    id = f[2], origin = f[3], on = f[4] == "1",
                    name = f[6] or f[2], icon = f[7] or "", exec = f[8] or "", comment = f[9] or "",
                })
            elseif f[1] == "svc" then
                table.insert(units, { unit = f[2], on = f[3] == "1", running = f[4] == "1", description = f[5] or "" })
            end
        end,
        on_exit = function()
            reading = false
            table.sort(apps, function(a, b) return string.lower(a.name) < string.lower(b.name) end)
            table.sort(units, function(a, b) return string.lower(a.unit) < string.lower(b.unit) end)
            entries.value = apps
            services.value = units
            started.value = session == "active"
            if again then
                again = false
                M.refresh()
            end
        end,
    } end)
end

-- The entries this desktop would start, by name: { id, origin ("user",
-- "system", "override": a system one the user's folder changes), on, name,
-- icon, exec, comment }.
function M.entries(): { any } return entries.value end
-- The user's services a person can enable: { unit, on, running, description }.
function M.services(): { any } return services.value end
-- Whether this session started the entries (xdg-desktop-autostart.target
-- is active).
function M.started(): boolean return started.value end
function M.busy(): boolean return busy.value end
function M.error(): string return refused.value end
-- Whether an entry is already there for this desktop entry file's name.
function M.has(file_name: string): boolean
    for _, e in entries.value do if e.id == file_name then return true end end
    return false
end

local function run(command: { string })
    if g.untracked(function() return busy.value end) then return end
    busy.value = true
    refused.value = ""
    local said = {}
    g.lasting(function() return g.process {
        command = command,
        on_error_line = function(line: string) if line ~= "" then table.insert(said, line) end end,
        on_exit = function(code: number)
            busy.value = false
            if code ~= 0 then refused.value = if #said > 0 then said[#said] else "It could not be changed." end
            M.refresh()
        end,
    } end)
end

-- An application starts with the session: its desktop entry copied in.
function M.add(entry: any)
    if entry and entry.file and entry.file ~= "" then run { SCRIPT, "add", entry.file } end
end
-- A command line of a person's own, run by sh (kept in a script of its own,
-- `bioma-….desktop` the entry that runs it).
function M.add_command(line: string)
    local text = string.match(line, "^%s*(.-)%s*$") or ""
    if text ~= "" then run { SCRIPT, "add-command", text } end
end
-- Whether an entry is a command line added here rather than an application.
function M.is_command(id: string): boolean return string.sub(id, 1, 6) == "bioma-" end
function M.set(id: string, on: boolean) run { SCRIPT, if on then "on" else "off", id } end
-- A person's own entry taken away (a system one is only turned off).
function M.remove(id: string) run { SCRIPT, "remove", id } end
-- Enabled: started with the session from the next one; not started or
-- stopped now.
function M.set_service(unit: string, on: boolean) run { SCRIPT, if on then "enable" else "disable", unit } end

-- Read when a page shows it, and whenever an autostart folder changes.
local followed = false
function M.look()
    M.refresh()
    if followed then return end
    followed = true
    local home = g.env("HOME") or ""
    local config_home = g.env("XDG_CONFIG_HOME")
    local dirs = { (if config_home and config_home ~= "" then config_home else home .. "/.config") .. "/autostart" }
    for _, d in string.split(g.env("XDG_CONFIG_DIRS") or "/etc/xdg", ":") do
        if d ~= "" then table.insert(dirs, (string.gsub(d, "/$", "")) .. "/autostart") end
    end
    g.lasting(function()
        local folders = {}
        for _, d in dirs do table.insert(folders, g.folder { path = d }) end
        local first = true
        g.effect(function()
            for _, folder in folders do
                for _, e in folder.entries do local _ = e.name end
            end
            if first then
                first = false
                return
            end
            g.untracked(M.refresh)
        end)
    end)
end

return M
