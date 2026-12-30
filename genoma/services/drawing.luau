--!strict
-- Drawing over the screen, for who is shown it (Akusen, 2026-12-26: a
-- presenter's pen, for his videos): what is drawn, with which tool, and on
-- which monitor. Drawn by structure/drawing.luau.
--
-- One monitor at a time, the one it was asked for on. What is drawn stays
-- until it is undone or all of it goes with Escape: nothing fades by itself.
-- Nothing is kept on disk but the tool, the colour and whether to freeze, as
-- they were used last.
--
-- Frozen (Akusen, 2026-12-26), the screen stays under the drawing as it was
-- when that was asked for: a picture of it, taken before anything of the
-- sheet's is on it. What runs goes on running behind.
local g = require("@genoma")
local config = require("core/config")
local timing = require("core/timing")
local capture = require("services/capture")

local M = {}

export type Mark = { id: number, tool: string, colour: string, points: { number }, text: string? }

M.TOOLS = {
    { key = "pen", name = "Pen", icon = "edit" },
    { key = "arrow", name = "Arrow", icon = "draw-arrow" },
    { key = "rect", name = "Rectangle", icon = "draw-rect" },
    { key = "marker", name = "Marker", icon = "draw-marker" },
    { key = "text", name = "Text", icon = "draw-text" },
}
-- The theme's, by role: a mark follows the theme like everything else.
M.COLOURS = { "primary", "secondary", "alert", "text" }

local output = g.signal("")
local marks = g.signal({} :: { Mark })
-- The one under the hand.
local draft = g.signal(nil :: Mark?)
-- The text being written: where, and what so far. In the colour in use.
local typing = g.signal(nil :: { x: number, y: number }?)
local typed = g.signal("")
local count = 0
-- The picture the screen is frozen as, "" while it is live.
local picture = g.signal("")
-- The sheet out of sight, for the picture not to have it.
local aside = g.signal(false)
-- What is being waited for: the last asked is the one that counts.
local asked = 0
-- The monitor about to be drawn on, once its picture is there.
local waiting = ""

local function one_of(list: { any }, value: string): string
    for _, v in list do
        local key = if type(v) == "table" then v.key else v
        if key == value then return value end
    end
    return if type(list[1]) == "table" then list[1].key else list[1]
end

-- The monitor drawn on, "" while nothing is.
function M.output(): string return output.value end
function M.marks(): { Mark } return marks.value end
function M.draft(): Mark? return draft.value end
function M.tool(): string return one_of(M.TOOLS, config.get("drawing.tool", "pen")) end
function M.colour(): string return one_of(M.COLOURS, config.get("drawing.colour", "primary")) end
function M.typing(): { x: number, y: number }? return typing.value end
function M.typed(): string return typed.value end
function M.type_text(text: string) typed.value = text end

-- What is being written stays, as a mark; one with nothing in it does not.
function M.keep_text()
    local at, text = g.untracked(M.typing), g.untracked(M.typed)
    if not at then return end
    typing.value = nil
    typed.value = ""
    if not string.find(text, "%S") then return end
    count += 1
    local list = table.clone(g.untracked(M.marks))
    table.insert(list, { id = count, tool = "text", colour = g.untracked(M.colour), points = { at.x, at.y }, text = text })
    marks.value = list
end
function M.drop_text()
    typing.value = nil
    typed.value = ""
end
function M.set_tool(key: string)
    M.keep_text()
    config.set("drawing.tool", key)
end
function M.set_colour(key: string) config.set("drawing.colour", key) end

local function clear()
    marks.value = {}
    draft.value = nil
    M.drop_text()
end
function M.freezes(): boolean return config.get("drawing.freeze", false) == true end
function M.picture(): string return picture.value end
function M.aside(): boolean return aside.value end
local function thaw()
    local path = g.untracked(M.picture)
    if path == "" then return end
    picture.value = ""
    g.process { command = { "rm", "-f", path } }
end
-- `on`'s picture after `wait` seconds, then `done`; one no longer waited for
-- is let go.
local function freeze(on: string, wait: number, done: () -> ())
    asked += 1
    local mine = asked
    g.after(wait, function()
        if mine ~= asked then return end
        capture.still(on, function(path: string?)
            if mine ~= asked then
                if path then g.process { command = { "rm", "-f", path } } end
                return
            end
            thaw()
            picture.value = path or ""
            done()
        end)
    end)
end

-- While a region of the screen is chosen over the drawing, the sheet takes
-- nothing: the selection is another whole surface on the same layer, and two
-- that both take the pointer leave it to each other, so neither had it
-- (Akusen, 2026-12-27). What is drawn stays, and is drawn on again after.
function M.taking(): boolean return output.value ~= "" and not capture.selecting() end
-- The tools stand on the screen as long as it is drawn on.
capture.in_the_way = function(): boolean return output.value ~= "" end
g.lasting(function()
    g.watch(capture.selecting, function(on: boolean)
        if not on then return end
        M.release()
        M.keep_text()
    end)
end)

-- `after_close`: asked from a cell, which is still on the screen and closing.
function M.start(on: string, after_close: boolean?)
    if on == "" or g.untracked(M.output) == on then return end
    M.finish()
    if g.untracked(M.freezes) then
        waiting = on
        freeze(on, if after_close then timing.closed() else 0, function()
            waiting = ""
            output.value = on
        end)
    else
        output.value = on
    end
end
-- All that was drawn goes, and the screen is live again.
function M.finish()
    asked += 1
    waiting = ""
    aside.value = false
    output.value = ""
    clear()
    thaw()
end
-- Frozen from now, or live again; and so the next time.
function M.toggle_freeze()
    local to = not g.untracked(M.freezes)
    config.set("drawing.freeze", to)
    local on = g.untracked(M.output)
    if on == "" then return end
    M.keep_text()
    M.release()
    if to then
        aside.value = true
        -- Two frames or three, for the sheet to have gone.
        freeze(on, 0.08, function() aside.value = false end)
    else
        asked += 1
        aside.value = false
        thaw()
    end
end
function M.toggle(on: string)
    if g.untracked(M.output) ~= "" or waiting ~= "" then M.finish() else M.start(on) end
end

function M.press(x: number, y: number)
    M.keep_text()
    if g.untracked(M.tool) == "text" then
        typing.value = { x = x, y = y }
        return
    end
    count += 1
    draft.value = { id = count, tool = g.untracked(M.tool), colour = g.untracked(M.colour), points = { x, y } }
end
-- A hand's line takes every point some way from the last; an arrow and a
-- frame are held by their two ends.
function M.drag(x: number, y: number)
    local d = g.untracked(M.draft)
    if not d then return end
    local points
    if d.tool == "pen" or d.tool == "marker" then
        local n = #d.points
        if (x - d.points[n - 1]) ^ 2 + (y - d.points[n]) ^ 2 < 4 then return end
        points = table.clone(d.points)
        table.insert(points, x)
        table.insert(points, y)
    else
        points = { d.points[1], d.points[2], x, y }
    end
    draft.value = { id = d.id, tool = d.tool, colour = d.colour, points = points }
end
function M.release()
    local d = g.untracked(M.draft)
    if not d then return end
    draft.value = nil
    -- A press let go where it was: a dot of the pen's, never an arrow or a
    -- frame with no size.
    if d.tool == "arrow" or d.tool == "rect" then
        local p = d.points
        if #p < 4 or math.abs(p[3] - p[1]) + math.abs(p[4] - p[2]) < 4 then return end
    end
    local list = table.clone(g.untracked(M.marks))
    table.insert(list, d)
    marks.value = list
end
function M.undo()
    -- Half written, it is the last thing done.
    if g.untracked(M.typing) then return M.drop_text() end
    local list = table.clone(g.untracked(M.marks))
    table.remove(list)
    marks.value = list
end

return M
