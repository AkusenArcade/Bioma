--!strict
-- What the Keybinds page lists, over what the compositor's files say
-- (services/keybinds.luau): the essentials, the favourites, and the
-- functions left without keys.
--
-- A compositor's file holds no bind without its keys, so a function with
-- none is kept here, in the override, each compositor its own
-- (`keybinds.<compositor>.unbound`): one whose combination was taken or
-- removed, or one added and not yet given any. A favourite
-- (`keybinds.<compositor>.favourites`) is kept the same way. Both hold the
-- function, never its keys: `does` names it, `raw` is what its file says
-- after the keys, to write it back as it was, and `was` the last keys it
-- had.
--
-- A function kept is without keys only as long as no bind does it: given
-- keys, here or by hand in the file, its bind takes its place, and one that
-- loses one of two combinations still has the other (Akusen, 2026-12-30).
-- So nothing has to be undone when a compositor refuses a change.
local g = require("@genoma")
local config = require("core/config")
local paths = require("core/paths")
local keybinds = require("services/keybinds")
local running = require("services/compositor").name()

local M = {}

-- ---- The essentials ----------------------------------------------------------
--
-- What a person has to know to move about, the same on every compositor as
-- far as it has it (Hyprland has no overview). `does` lists every spelling
-- that answers; the first is the one written when nothing does.
type Essential = { label: string, does: { string }, action: { name: string, args: { string } } }

local function named(label: string, ...: string): Essential
    local does = { ... }
    local words = string.split(does[1], " ")
    local name = table.remove(words, 1) :: string
    return { label = label, does = does, action = { name = name, args = words } }
end
-- Hyprland's actions are Lua calls; a key runs one through hyprctl.
local function called(label: string, ...: string): Essential
    return { label = label, does = { ... }, action = { name = "spawn", args = { "hyprctl", "dispatch", (...) } } }
end

local LEFT, RIGHT = "Column on the left", "Column on the right"
local BEFORE, AFTER = "Previous workspace", "Next workspace"
local TO_BEFORE, TO_AFTER = "Move to the previous workspace", "Move to the next workspace"
local OVERVIEW, CLOSE = "Overview", "Close the window"

local ESSENTIALS: { [string]: { Essential } } = {
    stroma = {
        named(LEFT, "focus-column -1"), named(RIGHT, "focus-column 1"),
        named(BEFORE, "switch-room -1"), named(AFTER, "switch-room 1"),
        named(TO_BEFORE, "send-to-room -1"), named(TO_AFTER, "send-to-room 1"),
        named(OVERVIEW, "toggle-overview"), named(CLOSE, "close-window"),
    },
    niri = {
        named(LEFT, "focus-column-left", "focus-column-left-or-last", "focus-column-or-monitor-left"),
        named(RIGHT, "focus-column-right", "focus-column-right-or-first", "focus-column-or-monitor-right"),
        named(BEFORE, "focus-workspace-up"), named(AFTER, "focus-workspace-down"),
        named(TO_BEFORE, "move-column-to-workspace-up", "move-window-to-workspace-up"),
        named(TO_AFTER, "move-column-to-workspace-down", "move-window-to-workspace-down"),
        named(OVERVIEW, "toggle-overview", "open-overview"), named(CLOSE, "close-window"),
    },
    umbriel = {
        named(LEFT, "window-focus-left", "window-focus-or-output-left"),
        named(RIGHT, "window-focus-right", "window-focus-or-output-right"),
        named(BEFORE, "workspace-previous"), named(AFTER, "workspace-next"),
        named(TO_BEFORE, "column-move-to-workspace-previous", "window-move-to-workspace-previous"),
        named(TO_AFTER, "column-move-to-workspace-next", "window-move-to-workspace-next"),
        named(OVERVIEW, "overview-toggle", "overview-open"), named(CLOSE, "window-close"),
    },
    hyprland = {
        called("Window on the left", "hl.dsp.focus({direction=\"left\"})", "hl.dsp.focus({direction=\"l\"})"),
        called("Window on the right", "hl.dsp.focus({direction=\"right\"})", "hl.dsp.focus({direction=\"r\"})"),
        called(BEFORE, "hl.dsp.focus({workspace=\"e-1\"})", "hl.dsp.focus({workspace=\"r-1\"})", "hl.dsp.focus({workspace=\"-1\"})", "hl.dsp.focus({workspace=\"m-1\"})"),
        called(AFTER, "hl.dsp.focus({workspace=\"e+1\"})", "hl.dsp.focus({workspace=\"r+1\"})", "hl.dsp.focus({workspace=\"+1\"})", "hl.dsp.focus({workspace=\"m+1\"})"),
        called(TO_BEFORE, "hl.dsp.window.move({workspace=\"r-1\"})", "hl.dsp.window.move({workspace=\"e-1\"})", "hl.dsp.window.move({workspace=\"-1\"})"),
        called(TO_AFTER, "hl.dsp.window.move({workspace=\"r+1\"})", "hl.dsp.window.move({workspace=\"e+1\"})", "hl.dsp.window.move({workspace=\"+1\"})"),
        called(CLOSE, "hl.dsp.window.close()", "hl.dsp.window.kill()"),
    },
}
local essentials: { Essential } = table.clone(ESSENTIALS[running] or {})
if #essentials > 0 then
    -- Bioma's own, whatever path its bind spells.
    table.insert(essentials, { label = "Launcher", does = {},
        action = { name = "spawn", args = { paths.root .. "/scripts/ipc", "cell", "toggle", "launcher" } } })
end
-- Named the way the services name what a bind does.
for _, e in essentials do
    for i, d in e.does do e.does[i] = keybinds.named(d) end
end

local function answers(e: Essential, does: string): boolean
    if #e.does == 0 then return string.match(does, "ipc cell toggle launcher$") ~= nil or string.match(does, "IPC cell toggle launcher$") ~= nil end
    return table.find(e.does, does) ~= nil
end

-- What a bind is called here: what a person titled it, or the essential it
-- is, or its action's words.
function M.name_of(bind: any): string
    if not bind.titled then
        for _, e in essentials do
            if answers(e, bind.does or "") then return e.label end
        end
    end
    return bind.label
end

-- ---- What is kept --------------------------------------------------------------

export type Kept = { does: string, label: string, title: string, raw: string?, was: string? }

local at = "keybinds." .. (if running ~= "" then running else "none")
local function list_of(name: string): { Kept }
    local v = config.get(at .. "." .. name, nil)
    return if type(v) == "table" then v else {}
end
local function peek(name: string): { Kept }
    return g.untracked(function(): { Kept } return list_of(name) end)
end
local function write(name: string, list: { any })
    config.set(at .. "." .. name, g.array(list))
end

-- Whether a bind does it, one overridden by another included: that one has
-- its row, faint.
local bound = g.computed(function(): { [string]: boolean }
    local out = {}
    for _, b in keybinds.binds() do out[b.does] = true end
    return out
end)

local function with(list: { Kept }, k: Kept): { Kept }
    local out = {}
    for _, o in list do
        if o.does ~= k.does then table.insert(out, o) end
    end
    table.insert(out, k)
    return out
end

local function kept_of(bind: any): Kept
    local label = M.name_of(bind)
    -- One of hyprland.lua's, written again as Bioma's: under the name it
    -- goes by here.
    local raw = if bind.call then keybinds.raw_of({ name = "spawn", args = { "hyprctl", "dispatch", bind.call } }, label) else bind.raw
    return { does = bind.does, label = label, title = bind.titled or "", raw = raw, was = bind.key }
end

-- These are about to lose their keys: remembered before the files change,
-- so that no row is missing in between. Those that have keys again go.
function M.losing(binds: { any })
    local has = g.untracked(function() return bound.value end)
    local list: { Kept } = {}
    for _, k in peek("unbound") do
        if not has[k.does] then table.insert(list, k) end
    end
    for _, b in binds do list = with(list, kept_of(b)) end
    write("unbound", list)
end

-- A function added with no keys yet, as the picker offers it. Nil when this
-- compositor cannot bind it.
function M.new(choice: any): Kept?
    local raw = keybinds.raw_of(choice.action, choice.title)
    if not raw then return nil end
    return { does = keybinds.does_of(raw), label = if choice.title ~= "" then choice.title else choice.label, title = choice.title, raw = raw }
end
function M.keep(k: Kept)
    write("unbound", with(peek("unbound"), k))
end
-- Gone for good, from the favourites too.
function M.forget(does: string)
    for _, name in { "unbound", "favourites" } do
        local out, found = {}, false
        for _, k in peek(name) do
            if k.does == does then found = true else table.insert(out, k) end
        end
        if found then write(name, out) end
    end
end

function M.is_favourite(does: string): boolean
    for _, k in list_of("favourites") do
        if k.does == does then return true end
    end
    return false
end
-- A row starred or no longer. One without keys that leaves the favourites
-- is still a function without keys.
function M.star(k: Kept)
    local out, found = {}, false
    for _, o in peek("favourites") do
        if o.does == k.does then found = true else table.insert(out, o) end
    end
    if not found then
        table.insert(out, k)
    elseif not g.untracked(function() return bound.value end)[k.does] then
        M.keep(k)
    end
    write("favourites", out)
end

-- ---- The rows --------------------------------------------------------------------
--
-- A row is what the page draws: `id`, `label`, `caps`, `shadowed`, `file`,
-- `bind` (what the service rewrites) or none, `kept` (what to write when it
-- is given keys, or to star), `essential` (never removed), and `was`, the
-- keys lost.

local function row_of(section: string, b: any, label: string?): any
    return { id = section .. ":" .. b.id, section = section, does = b.does, label = label or M.name_of(b), caps = b.caps,
        shadowed = b.shadowed, fixed = b.fixed, file = b.file, bind = b, kept = kept_of(b) }
end
local function empty_row(section: string, k: Kept, label: string?): any
    return { id = section .. ":kept#" .. k.does, section = section, does = k.does, label = label or k.label, caps = {},
        shadowed = false, fixed = k.raw == nil, file = "", kept = k, was = k.was }
end

-- The bind to show for a function that has several: one that answers, on
-- the keyboard rather than the wheel.
local function best(list: { any }): any
    local found, rank = nil, 0
    for _, b in list do
        local r = if b.shadowed then 1 elseif string.find(b.key, "Wheel", 1, true) or string.find(b.key, "Mouse", 1, true) then 2 else 3
        if r > rank then found, rank = b, r end
    end
    return if rank > 1 then found else nil
end

local rows = g.computed(function(): { [string]: { any } }
    local binds = keybinds.binds()
    local by: { [string]: { any } } = {}
    for _, b in binds do
        if not by[b.does] then by[b.does] = {} end
        table.insert(by[b.does], b)
    end
    local lost: { [string]: Kept } = {}
    for _, k in list_of("unbound") do lost[k.does] = k end

    local out = { essentials = {}, favourites = {}, unbound = {}, all = {} }
    local shown: { [string]: boolean } = {}
    for i, e in essentials do
        local mine, gone = {}, nil :: Kept?
        for _, b in binds do if answers(e, b.does) then table.insert(mine, b) end end
        for _, k in list_of("unbound") do if answers(e, k.does) then gone = k end end
        local b = best(mine)
        if b then
            table.insert(out.essentials, row_of("essentials", b, e.label))
        else
            local k = gone
            if not k or not k.raw then
                local raw = keybinds.raw_of(e.action, e.label)
                k = { does = if raw then keybinds.does_of(raw) else e.label, label = e.label, title = e.label, raw = raw, was = if gone then gone.was else nil }
            end
            table.insert(out.essentials, empty_row("essentials", k :: Kept, e.label))
            shown[(k :: Kept).does] = true
            if gone then shown[gone.does] = true end
        end
        out.essentials[i].essential = true
    end
    -- Nothing read yet: an essential is not said to be without keys.
    if #binds == 0 then out.essentials = {} end
    for _, k in list_of("favourites") do
        local list = by[k.does]
        if list then
            table.insert(out.favourites, row_of("favourites", best(list) or list[1]))
        else
            table.insert(out.favourites, empty_row("favourites", lost[k.does] or k))
            shown[k.does] = true
        end
    end
    for _, k in list_of("unbound") do
        if not by[k.does] and not shown[k.does] then table.insert(out.unbound, empty_row("unbound", k)) end
    end
    for _, b in binds do table.insert(out.all, row_of("all", b)) end
    return out
end)
function M.rows(): { [string]: { any } } return rows.value end

return M
