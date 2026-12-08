--!strict
-- Programs' questions to the compositor (Stroma's [permissions], Akusen
-- 2026-12-08): a program waits to copy what the screen shows, or to type
-- and move the pointer as a device would, until it is answered. Bioma and
-- what it starts never ask (Stroma trusts the shell's processes); anything
-- else does, once: ALLOW ONCE until the program ends, ALWAYS for good by
-- its path, DENY. See docs/design/CELLS.md §22.
--
-- The oldest open question summons the permission cell into the middle of
-- the screen the keyboard is on, as polkit's does, and Stroma is told it is
-- shown, so it does not draw its own. Closing the cell is "no". Only Stroma
-- asks; a Genoma from before `compositor.permissions` reads none, and Stroma
-- then asks with a dialog of its own.
local g = require("@genoma")
local c = require("@genoma/compositor")

local M = {}

local asks = g.computed(function(): { any }
    local ok, list = pcall(function() return c.permissions end)
    return if ok and type(list) == "table" then list else {}
end)

-- The question shown: the oldest open one.
function M.asking(): any
    local list = asks.value
    return list[1]
end

-- How many more wait behind it.
function M.waiting(): number return math.max(0, #asks.value - 1) end

-- What a program asks to do, said as a sentence ends.
function M.what(power: string): string
    if power == "capture" then return "copy what the screen shows" end
    if power == "input" then return "type and move the pointer" end
    return power
end

local answered: { [number]: boolean } = {}

-- "once", "always" or "deny".
function M.answer(answer: string)
    local a = g.untracked(M.asking)
    if not a or answered[a.id] then return end
    answered[a.id] = true
    local ok, e = pcall(function() c:answer_permission(a.id, answer) end)
    if not ok then print("Bioma: a permission's answer: " .. tostring(e)) end
end

-- Summoned where the keyboard is, taken away from the same screen.
-- Required by the shell at start.
function M.start()
    local focus = require("structure/focus")
    local compositor = require("services/compositor")
    local output: string? = nil
    local told: { [number]: boolean } = {}
    g.watch(function()
        local a = M.asking()
        return if a then a.id else 0
    end, function(id: number)
        if id ~= 0 then
            if not told[id] then
                told[id] = true
                pcall(function() c:showing_permission(id) end)
            end
            if not output then
                local focused = g.untracked(compositor.focused_output)
                output = if focused ~= "" then focused else nil
            end
            local cell = focus.cell_for("permission", output)
            if not (cell and g.untracked(cell.shown)) then focus.invoke("permission", output) end
        else
            focus.retire("permission", output)
            output = nil
        end
    end)
end

return M
