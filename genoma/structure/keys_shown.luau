--!strict
-- The keys pressed, shown for a video (Akusen, 2026-12-17; off unless
-- chosen, STROMA → SHOW THE KEYS PRESSED): each combination pressed with
-- Super, Ctrl or Alt held, a button with them or the wheel's notches, said
-- by the on-screen display (services/osd.luau) with what it does where a
-- bind says. Stroma's alone: on Wayland only the compositor sees the keys,
-- and Stroma tells them to the shell only, never plain typing and never
-- while the screen is locked. Elsewhere, or with a Genoma before
-- `compositor.combo`, the row is not offered.
local g = require("@genoma")
local config = require("core/config")
local compositor = require("services/compositor")

local M = {}

function M.offered(): boolean return compositor.can_show_keys() end
function M.on(): boolean return config.get("keys_shown.on", false) == true end

local started = false
function M.start()
    if started or not M.offered() then return end
    started = true
    g.watch(M.on, function(on: boolean) compositor.show_keys(on) end)
end

return M
