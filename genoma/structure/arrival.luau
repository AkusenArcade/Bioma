--!strict
-- The shell arriving (Stroma's plan, phase 3; Akusen 2026-12-02): when the
-- session starts, the cells do not appear in one cut. Each grows into
-- place from the middle of where it stands, as a cell summoned into the
-- middle of the screen does (structure/cell.luau), one after another: on
-- each monitor from the top down and from left to right, a stagger apart.
--
-- Once a process: a reload is not an arrival (the state survives it). The
-- cells built in its first moments wait for it; one built later (a cell
-- that comes when it has something to say) comes as it always does.
--
-- It waits first for the wallpaper (structure/wallpaper.luau says when its
-- first picture is there): on Stroma, which fades the wallpaper in from
-- black once it is drawn and lets the shell's surfaces follow, until they
-- are let through; elsewhere, a moment after it is drawn. Counted from the
-- shell's start, the cascade ran while Stroma still held everything black
-- (the picture is decoded after the cells are built) and came out of the
-- fade as one cut (Akusen, 2026-12-09). A wallpaper that never comes (none
-- chosen) is waited for as long as Stroma waits for it.
--
-- The organisms arrive in the same line as the cells, where they stand.
local g = require("@genoma")
local timing = require("core/timing")

local M = {}

local done = g.state("shell.arrived", false)
-- The cells waiting, each with where it stands and how to greet it.
local waiting: { { output: string, x: () -> number, y: () -> number, placed: () -> boolean, greet: () -> () } } = {}
local started = false
local begun = false
-- When the wallpaper was first drawn, before any cell waited.
local drawn_at: number? = nil

-- Whether a cell built now waits for the arrival.
function M.arriving(): boolean
    return not g.untracked(function() return done.value end)
end

local function begin()
    if begun then return end
    begun = true
    -- Each monitor its own line: placed cells by row, then across.
    local by_output: { [string]: { any } } = {}
    for _, w in waiting do
        if not g.untracked(w.placed) then
            w.greet()
            continue
        end
        local line = by_output[w.output] or {}
        by_output[w.output] = line
        table.insert(line, { w = w, x = g.untracked(w.x), y = g.untracked(w.y) })
    end
    local longest = 0
    for _, line in by_output do
        -- Rows a cell's height apart count as one row.
        table.sort(line, function(a: any, b: any)
            if math.abs(a.y - b.y) > 24 then return a.y < b.y end
            return a.x < b.x
        end)
        for i, item in line do
            local at = (i - 1) * timing.seconds.arrival_stagger
            longest = math.max(longest, at)
            if at <= 0 then item.w.greet() else g.after(at, item.w.greet) end
        end
    end
    waiting = {}
    g.after(longest + timing.seconds.open, function() done.value = true end)
end

-- How long after the wallpaper the cells begin.
local function after_wallpaper(): number
    local stroma = require("services/compositor").name() == "stroma"
    return if stroma then timing.seconds.arrival_wait_stroma else timing.seconds.arrival_wait
end

-- The wallpaper's first picture is there (any monitor's).
function M.wallpaper_drawn()
    if begun or drawn_at or g.untracked(function() return done.value end) then return end
    drawn_at = g.now()
    if started then g.after(after_wallpaper(), begin) end
end

-- A cell or an organism built while the shell arrives: greeted in its turn.
function M.wait(cell: { output: string, x: () -> number, y: () -> number, placed: () -> boolean, greet: () -> () })
    table.insert(waiting, cell)
    if started then return end
    started = true
    local at = drawn_at
    if at then
        g.after(math.max(0, at + after_wallpaper() - g.now()), begin)
    end
    g.after(timing.seconds.arrival_give_up + after_wallpaper(), begin)
end

return M
