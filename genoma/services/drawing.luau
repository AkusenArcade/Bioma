--!strict
-- Drawing over the screen, for who is shown it (Akusen, 2026-12-26: a
-- presenter's pen, for his videos): what is drawn, with which tool, and on
-- which monitor. Drawn by structure/drawing.luau.
--
-- One monitor at a time, the one it was asked for on. What is drawn stays
-- until it is undone or all of it goes with Escape: nothing fades by itself.
-- Nothing is kept on disk but the tool and the colour used last.
local g = require("@genoma")
local config = require("core/config")

local M = {}

export type Mark = { id: number, tool: string, colour: string, points: { number }, text: string? }

M.TOOLS = {
    { key = "pen", icon = "edit" },
    { key = "arrow", icon = "draw-arrow" },
    { key = "rect", icon = "draw-rect" },
    { key = "marker", icon = "draw-marker" },
    { key = "text", icon = "draw-text" },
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
function M.start(on: string)
    if on == "" then return end
    if g.untracked(M.output) ~= on then clear() end
    output.value = on
end
-- All that was drawn goes.
function M.finish()
    output.value = ""
    clear()
end
function M.toggle(on: string)
    if g.untracked(M.output) ~= "" then M.finish() else M.start(on) end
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
