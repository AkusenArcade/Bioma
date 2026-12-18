--!strict
-- What turns performance mode on by itself (services/Workload.qml at
-- 11bb81e): a game under GameMode, or an open window whose app id matches
-- one of `performance.apps` (`*` a wildcard).
--
-- GameMode's ClientCount is read once and again on every change it
-- announces; nothing polls.
local g = require("@genoma")
local config = require("core/config")
local apps = require("core/apps")
local compositor = require("services/compositor")

local M = {}

local games = g.signal(0)
local function watches_games(): boolean return config.get("performance.gamemode", true) == true end

local function count()
    g.dbus.get {
        bus = "session",
        destination = "com.feralinteractive.GameMode",
        path = "/com/feralinteractive/GameMode",
        interface = "com.feralinteractive.GameMode",
        property = "ClientCount",
        reply = function(ok: boolean, value: any)
            games.value = if ok and g.untracked(watches_games) then tonumber(value) or 0 else 0
        end,
    }
end
g.effect(function()
    if not watches_games() then
        g.untracked(function() games.value = 0 end)
        return
    end
    g.untracked(function()
        g.dbus.watch {
            bus = "session",
            sender = "com.feralinteractive.GameMode",
            path = "/com/feralinteractive/GameMode",
            on_signal = function() count() end,
        }
        count()
    end)
end)

-- `*` is any run of characters; the rest is matched as written, without
-- regard to case.
local function matcher(pattern: string): (string) -> boolean
    local escaped = string.gsub(string.lower(pattern), "[%^%$%(%)%%%.%[%]%+%-%?]", "%%%0")
    escaped = string.gsub(escaped, "%*", ".*")
    local whole = "^" .. escaped .. "$"
    return function(id: string) return string.match(string.lower(id), whole) ~= nil end
end

-- The same for an application, by any of the app-ids it may report.
local function application(pattern: string): (string) -> boolean
    local tests = {}
    for _, id in apps.window_ids(pattern) do table.insert(tests, matcher(id)) end
    return function(id: string)
        for _, test in tests do if test(id) then return true end end
        return false
    end
end

local matchers = g.computed(function(): { (string) -> boolean }
    local out = {}
    local patterns = config.get("performance.apps", {})
    if type(patterns) ~= "table" then return out end
    for _, p in patterns do
        local s = string.match(tostring(p), "^%s*(.-)%s*$") or ""
        if s ~= "" then table.insert(out, application(s)) end
    end
    return out
end)

local function matched_apps(): { string }
    local out = {}
    if #matchers.value == 0 then return out end
    for _, w in compositor.windows() do
        local id = w.app_id
        if id ~= "" then
            for _, test in matchers.value do
                if test(id) then
                    local entry = apps.entry_for(id)
                    local name = if entry and entry.name ~= "" then entry.name else id
                    if not table.find(out, name) then table.insert(out, name) end
                    break
                end
            end
        end
    end
    return out
end

-- Games registered with GameMode now (0 while it is not followed).
function M.games(): number return games.value end

-- Whether a window's app-id is a game's: Steam's (`steam_app_<id>` under
-- XWayland, `steam_proton` under Proton's Wayland driver), gamescope's, or
-- an application in `performance.apps`.
function M.is_game(id: string): boolean
    if id == "" then return false end
    if string.match(id, "^steam_app_") or id == "steam_proton" or id == "gamescope" then return true end
    for _, test in matchers.value do
        if test(id) then return true end
    end
    return false
end

-- What tells whether an app-id matches a pattern from the list (`*` for
-- anything): made once for all the ids asked of it.
M.matcher = application

function M.triggers(): { any }
    local out = {}
    if games.value > 0 then table.insert(out, { kind = "game", name = "GameMode" }) end
    for _, name in matched_apps() do table.insert(out, { kind = "app", name = name }) end
    return out
end

return M
