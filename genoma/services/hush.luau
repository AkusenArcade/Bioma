--!strict
-- Do not disturb by itself: while a game has the focus, or while the screen
-- is being shared or recorded, each a choice of its own and off until it is
-- made (Settings, Modes). What arrives meanwhile is held, silent, and comes
-- when that ends, as in focus mode (services/notifications.luau); a
-- critical one still comes.
--
-- The game is the one in focus, as for keeping the screens lit
-- (services/awake.luau): no compositor tells a shell which window is
-- fullscreen, and a game left for another window is not being played.
local g = require("@genoma")
local config = require("core/config")
local compositor = require("services/compositor")
local privacy = require("services/privacy")
local workload = require("services/workload")

local M = {}

function M.in_games(): boolean return config.get("notifications.quiet_game", false) == true end
function M.set_in_games(on: boolean) config.set("notifications.quiet_game", on) end
function M.in_sharing(): boolean return config.get("notifications.quiet_sharing", false) == true end
function M.set_in_sharing(on: boolean) config.set("notifications.quiet_sharing", on) end

-- What each watches is read only while it is asked for.
--
-- A cell opened over the game, or the launcher, takes the keyboard and
-- leaves no window in focus: the last one that had it still counts, while
-- its workspace is the one shown.
local last = g.signal("")
g.watch(function(): string
    if not M.in_games() then return "" end
    local w = compositor.focused_window()
    return if w then w.id else ""
end, function(id: string) if id ~= "" then last.value = id end end)
local playing = g.computed(function(): boolean
    if not M.in_games() then return false end
    local w = compositor.focused_window()
    if not w then
        w = compositor.windows()[last.value]
        local ws = if w then compositor.workspaces()[w.workspace_id] else nil
        if not ws or not ws.is_active then return false end
    end
    return workload.is_game(w.app_id)
end)
local sharing = g.computed(function(): boolean return M.in_sharing() and privacy.sharing() end)

function M.for_game(): boolean return playing.value end
function M.for_sharing(): boolean return sharing.value end
function M.active(): boolean return playing.value or sharing.value end

return M
