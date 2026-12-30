--!strict
-- Newer versions of the suite's installed packages, on the AUR (Akusen,
-- 2026-12-27): said once in a notification, whose Update opens a terminal on
-- the system's own update. Nothing is ever installed from here.
--
-- Asked a few minutes after the start, then every six hours
-- (scripts/suite-updates: one request, the same for everyone, and none where
-- nothing of the suite is a package). One that finds no network is tried
-- again at the next look. A version is announced once, kept in
-- $XDG_STATE_HOME/bioma/updates.json: a restart, or Bioma's own after an
-- upgrade, does not say it again.
--
-- `updates.check: false` asks nothing; CHECK NOW on Settings → About still does.
local g = require("@genoma")
local config = require("core/config")
local paths = require("core/paths")
local proxy = require("services/proxy")

local M = {}

local FIRST = 3 * 60
local LOOK = 30 * 60
local EVERY = 6 * 3600

local NAMES: { [string]: string } = {
    ["bioma-shell"] = "Bioma", filloma = "Filloma", fitocromo = "Fitocromo", floema = "Floema", genoma = "Genoma",
    meristema = "Meristema", rizoma = "Rizoma", sinestesia = "Sinestesia", ["soma-monitor"] = "Soma", stigma = "Stigma", stroma = "Stroma",
}

export type Update = { package: string, name: string, from: string, to: string, installed: string, version: string }

local pending = g.signal({} :: { Update })
local checking = g.signal(false)
-- "" before the first, "ok", "none" (nothing of the suite is a package) or
-- "unreachable".
local outcome = g.signal("")
local checked_at = 0

function M.pending(): { Update } return pending.value end
function M.checking(): boolean return checking.value end
function M.outcome(): string return outcome.value end
function M.enabled(): boolean return config.get("updates.check", true) ~= false end
function M.set_enabled(on: boolean) config.set("updates.check", on) end

-- pacman's 1.0.0beta116-1 as the releases write it, 1.0.0-beta.116.
local function written(version: string): string
    return (string.gsub(string.gsub(version, "%-[^%-]+$", ""), "(%d)beta(%d)", "%1-beta.%2"))
end

-- ---- What was announced --------------------------------------------------------------

local state = (g.env("XDG_STATE_HOME") or ((g.env("HOME") or "") .. "/.local/state")) .. "/bioma"
local file = g.file { path = state .. "/updates.json", watch = false }

local function announced(): { [string]: string }
    local ok, parsed = pcall(function() return g.json.decode(file:read() or "{}") end)
    return if ok and type(parsed) == "table" then parsed else {}
end
local function remember(list: { Update })
    local all = {}
    for _, u in list do all[u.package] = u.version end
    local text = g.json.encode(all)
    g.process {
        command = { "mkdir", "-p", state },
        on_exit = function() pcall(function() file:write(text) end) end,
    }
end

-- The terminal is a service of its own (scripts/launch), not the shell's
-- child: Bioma restarts itself halfway, once its new version is in place.
function M.update()
    g.process { command = { paths.script("launch"), "--id", "bioma-update", "--", paths.script("terminal"), paths.script("update-system") } }
end

local function announce(list: { Update })
    local before = announced()
    local new = false
    for _, u in list do new = new or before[u.package] ~= u.version end
    if not new then return end
    remember(list)
    local words, stroma = {}, false
    for _, u in list do
        table.insert(words, u.name .. " " .. u.to)
        stroma = stroma or u.package == "stroma"
    end
    local title, body
    if #list == 1 then
        title, body = words[1] .. " is available", "Installed: " .. list[1].from .. "."
    else
        title, body = #list .. " updates available", table.concat(words, ", ") .. "."
    end
    if stroma then body ..= " Stroma's new version runs from the next login." end
    g.process {
        command = { "notify-send", "--app-name=Bioma", "--icon=software-update-available", "--action=update=Update", title, body },
        on_line = function(line: string) if line == "update" then M.update() end end,
    }
end

-- ---- Asking --------------------------------------------------------------------------

function M.check()
    if g.untracked(M.checking) then return end
    checking.value = true
    local count, list = 0, {} :: { Update }
    g.process {
        command = { paths.script("suite-updates") },
        env = g.untracked(proxy.environment),
        on_line = function(line: string)
            local parts = string.split(line, "\t")
            if parts[1] == "installed" then
                count = tonumber(parts[2]) or 0
            elseif #parts == 3 then
                local from, to = written(parts[2]), written(parts[3])
                -- The same version packaged again: told apart by its release.
                if from == to then from, to = parts[2], parts[3] end
                table.insert(list, { package = parts[1], name = NAMES[parts[1]] or parts[1], from = from, to = to,
                    installed = parts[2], version = parts[3] })
            end
        end,
        on_exit = function(code: number)
            g.batch(function()
                checking.value = false
                if code ~= 0 then
                    outcome.value = "unreachable"
                    return
                end
                checked_at = os.time()
                outcome.value = if count == 0 then "none" else "ok"
                pending.value = list
            end)
            if code == 0 and #list > 0 then announce(list) end
        end,
    }
end

local started = false
function M.start()
    if started then return end
    started = true
    g.lasting(function()
        local function look()
            -- By the clock, not by the ticks: a night suspended counts.
            if g.untracked(M.enabled) and os.time() - checked_at >= EVERY then M.check() end
        end
        g.after(FIRST, look)
        g.timer { every = LOOK, on_tick = look }
        -- What is updated leaves the list at once: pacman keeps a folder a
        -- package, named for its version.
        g.effect(function()
            if #pending.value == 0 then return end
            local installed = g.folder { path = "/var/lib/pacman/local" }
            g.effect(function()
                local there: { [string]: boolean } = {}
                local any = false
                for _, e in installed.entries do
                    there[e.name] = true
                    any = true
                end
                if not any then return end
                local list = g.untracked(M.pending)
                local left = {}
                for _, u in list do
                    if there[u.package .. "-" .. u.installed] then table.insert(left, u) end
                end
                if #left < #list then pending.value = left end
            end)
        end)
    end)
end

return M
