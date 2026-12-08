--!strict
-- A program waiting for a source to share (Stroma's ScreenCast and
-- RemoteDesktop portal, Akusen 2026-12-08): the source is chosen in
-- Stroma's overview, a press on a window, a room or a screen, and the share
-- cell says who asks and what it takes. See docs/design/CELLS.md §23.
--
-- Shown, Stroma is told so and its own field in the overview goes; CANCEL
-- (or closing the cell) shares nothing. Only Stroma asks: elsewhere the
-- portal's own picker does (niri's is GNOME's, Hyprland's its Qt one), and
-- a Genoma from before `compositor.picking` reads none.
local g = require("@genoma")
local c = require("@genoma/compositor")
local apps = require("core/apps")

local M = {}

local picking = g.computed(function(): any
    local ok, p = pcall(function() return c.picking end)
    return if ok then p else nil
end)

function M.asking(): any return picking.value end

-- The program's own name, from its desktop entry, else the last word of
-- its app id.
function M.name(p: any): string
    local id = p and p.app_id or ""
    if id == "" then return "A program" end
    local entry = apps.entry_for(id)
    if entry and entry.name ~= "" then return entry.name end
    return string.match(id, "([^%.]+)$") or id
end

function M.icon(p: any): string
    local id = p and p.app_id or ""
    return if id ~= "" then apps.icon_for(id) else ""
end

-- What it takes, said as a sentence ends.
function M.what(p: any): string
    if p and p.windows and not p.monitors then return "a window" end
    if p and p.monitors and not p.windows then return "a screen" end
    return "a window or a screen"
end

-- How to choose it in the overview.
function M.how(p: any): string
    if p and p.windows and not p.monitors then return "Press the window to share in the overview." end
    if p and p.monitors and not p.windows then return "Press a room to share it, or anywhere else on a screen to share that screen." end
    return "Press a window to share it, a room to share the room, or anywhere else on a screen to share that screen."
end

function M.cancel()
    if not g.untracked(M.asking) then return end
    pcall(function() c:cancel_pick() end)
end

-- Summoned where the keyboard is, taken away from the same screen.
-- Required by the shell at start.
function M.start()
    local focus = require("structure/focus")
    local compositor = require("services/compositor")
    local output: string? = nil
    g.watch(function() return M.asking() ~= nil end, function(asking: boolean)
        if asking then
            pcall(function() c:showing_pick() end)
            local focused = g.untracked(compositor.focused_output)
            output = if focused ~= "" then focused else nil
            local cell = focus.cell_for("share", output)
            if not (cell and g.untracked(cell.shown)) then focus.invoke("share", output) end
        else
            focus.retire("share", output)
            output = nil
        end
    end)
end

return M
