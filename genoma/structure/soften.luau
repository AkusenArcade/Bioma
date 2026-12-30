--!strict
-- The windows out of focus behind an open cell (Akusen, 2026-12-12; off
-- unless chosen, STROMA → SOFTEN BEHIND A CELL): while a cell holds the
-- attention on a monitor, the windows there blur a little, as the organisms
-- do behind it (structure/organisms.luau), without stepping back. Stroma
-- draws them, so Bioma only says how far for each monitor
-- (`compositor:windows_soften`, stroma-scene-v1 version 5) and Stroma goes there on
-- the `soften` timing, the organisms' `emerge` spring: the windows and the
-- organisms come and go together. A fullscreen window (a game) is left as
-- it is. Elsewhere nothing.
local g = require("@genoma")
local config = require("core/config")
local focus = require("structure/focus")
local compositor = require("services/compositor")
local c = require("@genoma/compositor")

local M = {}

-- As far as the organisms go behind a cell (their BEHIND_BLUR).
M.DEFAULT_BLUR = 3

function M.offered(): boolean return compositor.name() == "stroma" end
function M.on(): boolean return config.get("soften.on", false) == true end
function M.blur(): number
    local b = config.get("soften.blur", M.DEFAULT_BLUR)
    return if type(b) == "number" then math.clamp(b, 0, 16) else M.DEFAULT_BLUR
end

local started = false
function M.start()
    if started or not M.offered() then return end
    started = true
    local function tell(output: string, blur: number) c:windows_soften(output, blur) end
    -- Every monitor told once it has been: the open cell's its blur, any
    -- other none.
    local told: { [string]: number } = {}
    g.watch(function(): string
        local open = focus.open_cell()
        if not (open and M.on()) then return "" end
        return open.output .. "\t" .. tostring(M.blur())
    end, function(now: string)
        local output, blur = string.match(now, "^(.*)\t(.*)$")
        local b = tonumber(blur) or 0
        for name, was in told do
            if name ~= output and was ~= 0 then
                tell(name, 0)
                told[name] = 0
            end
        end
        if output and output ~= "" then
            tell(output, b)
            told[output] = b
        end
    end)
end

return M
