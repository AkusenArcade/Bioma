--!strict
-- How long nothing has been touched, as a level the wallpaper's effects
-- follow (components/mycelium.luau, components/cycling.luau): 0 while the
-- person works; once IDLE_AFTER seconds pass with no input, rising to 1
-- over RAMP seconds; the first input brings it back to 0 at once. Idle is
-- watched only while an effect that reads it is on.
local g = require("@genoma")

local M = {}

-- Seconds without input before idle begins, and from then until full.
M.IDLE_AFTER, M.RAMP = 20, 300

M.level = g.signal(0)
-- Rising (slowly, with the idle time) rather than falling (at once).
M.rising = g.signal(false)

-- Those that read it: idle is watched while one of them is on.
local readers: { () -> boolean } = {}
local readers_changed = g.signal(0)
function M.read_while(on: () -> boolean)
    table.insert(readers, on)
    readers_changed.value += 1
end

g.lasting(function()
    local idle = require("@genoma/idle")
    g.effect(function()
        local _ = readers_changed.value
        local any = false
        for _, on in readers do
            if on() then any = true end
        end
        local wanted = if any then M.IDLE_AFTER else 0
        g.untracked(function() idle:watch("wallpaper", wanted) end)
    end)
    local ticking: any = nil
    g.watch(function() return idle:is_idle("wallpaper") end, function(now_idle: boolean)
        if ticking then
            ticking:stop()
            ticking = nil
        end
        if not now_idle then
            M.rising.value = false
            M.level.value = 0
            return
        end
        local began = g.now()
        M.rising.value = true
        ticking = g.lasting(function()
            return g.timer {
                every = 2,
                on_tick = function()
                    local next_level = math.clamp((g.now() - began) / M.RAMP, 0, 1)
                    M.level.value = next_level
                    if next_level >= 1 and ticking then
                        ticking:stop()
                        ticking = nil
                    end
                end,
            }
        end)
    end)
end)

return M
