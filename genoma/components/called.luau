--!strict
-- What a control is called, for who cannot see it (a screen reader). A
-- switch has no words of its own: it is called by the row or the section it
-- stands in, which are told the control only once it is made.
--
--   local name = called.new(t.name, "Switch")
--   return called.keep(g.capsule { name = name.read, … }, name)
--
--   called.by(control, "NATURAL SCROLLING")
local g = require("@genoma")

local M = {}

type Name = { read: () -> string, given: boolean, by: (label: string | () -> string) -> () }

local names: { [any]: Name } = setmetatable({}, { __mode = "k" }) :: any

local function said(label: any): string
    return if type(label) == "function" then label() else label
end

-- `own` is what the control was told it is called, and wins; `fallback`
-- what it says while nothing calls it.
function M.new(own: (string | () -> string)?, fallback: string): Name
    local label: any = own
    local changed = g.signal(0)
    return {
        given = own ~= nil,
        read = function(): string
            local _ = changed.value
            local words = if label ~= nil then said(label) else ""
            return if words ~= "" then words else fallback
        end,
        by = function(words: string | () -> string)
            label = words
            changed.value = g.untracked(function() return changed.value end) + 1
        end,
    }
end

function M.keep(node: any, name: Name): any
    names[node] = name
    return node
end

-- The nearest label is the one: whoever calls it first is right, and a
-- section around a row does not call its switch again.
function M.by(node: any, label: string | () -> string)
    local name = if node ~= nil then names[node] else nil
    if name == nil or name.given then return end
    name.given = true
    name.by(label)
end

return M
