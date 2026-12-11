--!strict
-- Performance mode (core/Performance.qml at 11bb81e): the shell stepping
-- back, by hand or while something that wants the machine runs.
--
-- By hand is the configuration's `performance.manual`, shared with Bioma on
-- Quickshell, so the two step back together. Turned off by hand while a
-- trigger holds it, it stays off until that trigger ends. Each lever is
-- chosen in Settings (`performance.suspend.<lever>`); the ones that have
-- something to act on here are read where they act: motion (timing and
-- the live indicators), blur, transitions, polling. The organisms and the
-- wallpaper are still Quickshell's.
local g = require("@genoma")
local config = require("core/config")
local workload = require("services/workload")

local M = {}

function M.manual(): boolean return config.get("performance.manual", false) == true end
function M.triggers(): { any } return workload.triggers() end
function M.triggered(): boolean return #workload.triggers() > 0 end

local refused = g.signal(false)
g.watch(M.triggered, function(on: boolean) if not on then refused.value = false end end)
function M.refused(): boolean return refused.value end

function M.active(): boolean return M.manual() or (M.triggered() and not refused.value) end

function M.lever(name: string): boolean
    return M.active() and config.get("performance.suspend." .. name, true) ~= false
end
function M.still(): boolean return M.lever("motion") end
function M.flat(): boolean return M.lever("blur") end
-- The desktop's own "reduce animations": GNOME's enable-animations, which
-- GTK, the accessibility panels and most settings tools write. Off, every
-- transition is instant, as the performance lever makes them, springs
-- included; an indicator whose motion is a value keeps moving, since that
-- motion is the reading (Akusen, 2026-11-04, Piano UI 11). Read once and
-- then followed, never polled.
local animations = g.signal(true)
local function heard(line: string)
    if string.find(line, "true") then animations.value = true
    elseif string.find(line, "false") then animations.value = false end
end
g.process { command = { "gsettings", "get", "org.gnome.desktop.interface", "enable-animations" }, on_line = heard }
g.process { command = { "gsettings", "monitor", "org.gnome.desktop.interface", "enable-animations" }, on_line = heard }
function M.reduced(): boolean return not animations.value end
-- The same, said from here, where the programs hear it too; its newer
-- name with it, where the desktop's schemas have it.
function M.set_reduced(on: boolean)
    animations.value = not on
    g.lasting(function() return g.process { command = { "gsettings", "set", "org.gnome.desktop.interface", "enable-animations", if on then "false" else "true" } } end)
    g.lasting(function() return g.process {
        command = { "gsettings", "set", "org.gnome.desktop.a11y.interface", "reduced-motion", if on then "reduce" else "no-preference" },
        -- A schema without the key says so, and that is all.
        on_error_line = function() end,
    } end)
end

function M.instant(): boolean return M.lever("transitions") or M.reduced() end
function M.sparse(): boolean return M.lever("polling") end
-- What a shape blurs behind it: the configuration's choice, unless the
-- blur lever is pulled.
function M.blurred(): boolean return config.get("cell.blur", true) == true and not M.flat() end
function M.vitals_interval(): number return math.max(2000, config.get("performance.vitals_interval", 10000)) end

function M.on()
    refused.value = false
    if not g.untracked(M.manual) and not g.untracked(M.triggered) then config.set("performance.manual", true) end
end
function M.off()
    if g.untracked(M.manual) then config.set("performance.manual", false) end
    if g.untracked(M.triggered) then refused.value = true end
end
function M.toggle() if g.untracked(M.active) then M.off() else M.on() end end

function M.reason(): string
    if not M.active() then return "" end
    if M.manual() then return "by hand" end
    local games, names = false, {}
    for _, t in M.triggers() do
        if t.kind == "game" then games = true elseif t.kind == "app" then table.insert(names, t.name) end
    end
    local parts = {}
    if games then table.insert(parts, "a game runs") end
    if #names > 0 then table.insert(parts, table.concat(names, ", ") .. (if #names == 1 then " is" else " are") .. " open") end
    return if #parts > 0 then "while " .. table.concat(parts, " and ") else ""
end

return M
