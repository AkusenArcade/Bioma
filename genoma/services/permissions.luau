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

-- ---- Allowed for good -------------------------------------------------------
--
-- ALWAYS is kept by Stroma, by path, in $XDG_STATE_HOME/stroma/allowed.toml
-- (`capture = [...]`, `input = [...]`): the STROMA settings page lists it,
-- and a line taken out asks again the next time that program runs.
local state_home = g.env("XDG_STATE_HOME") or ((g.env("HOME") or "") .. "/.local/state")
local allowed_file = g.file { path = state_home .. "/stroma/allowed.toml", watch = true }

local function read_allowed(text: string): { [string]: { string } }
    local out: { [string]: { string } } = { capture = {}, input = {} }
    for _, power in { "capture", "input" } do
        local list = string.match(text, "\n%s*" .. power .. "%s*=%s*(%b[])") or string.match(text, "^%s*" .. power .. "%s*=%s*(%b[])")
        if list then
            -- Paths as TOML quotes them; one holding a quote is not expected.
            for path in string.gmatch(list, '"([^"]*)"') do
                table.insert(out[power], path)
            end
        end
    end
    return out
end
local allowed = g.computed(function(): { [string]: { string } } return read_allowed(allowed_file.text or "") end)

-- { { power, path, program } }, capture first.
function M.allowed(): { any }
    local out = {}
    for _, power in { "capture", "input" } do
        for _, path in allowed.value[power] do
            table.insert(out, { power = power, path = path, program = string.match(path, "([^/]+)$") or path })
        end
    end
    return out
end

-- That program asks again next time: its line taken out, the file written
-- as Stroma writes it.
function M.forget(power: string, path: string)
    local now = g.untracked(function() return allowed.value end)
    local function quoted(list: { string }): string
        local items = {}
        for _, p in list do
            if not (list == now[power] and p == path) then
                table.insert(items, '"' .. p .. '"')
            end
        end
        return "[" .. table.concat(items, ", ") .. "]"
    end
    local text = "# Programs allowed for good from Stroma's question (ALWAYS), by path.\n# Take a line out to be asked again.\n"
        .. "capture = " .. quoted(now.capture) .. "\ninput = " .. quoted(now.input) .. "\n"
    allowed_file:write(text)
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
