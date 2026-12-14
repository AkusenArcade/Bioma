--!strict
-- What the on-screen display is saying, and where (services/Osd.qml at
-- 8ed8892).
--
-- The shell answers a change in the volume or the brightness where
-- something already speaks for it, the audio cell, where there is one; the
-- display is for where there is none (Akusen, 2026-09-23). So it shows the
-- brightness always, having no cell, and the volume only on a monitor that
-- declares no audio cell; the keyboard's layout the same, where no keyboard
-- cell is declared (2026-10-08); performance mode going on or off both ways
-- (2026-10-24), and focus mode the same (2026-11-07). It shows on the monitor the keyboard is pointed at, where
-- the key that changed it was pressed. A room's layout or zone preset
-- changed (Stroma's) is said on the monitor that room is on, by name
-- (2026-12-15).
local g = require("@genoma")
local timing = require("core/timing")

local M = {}

-- "volume" | "brightness" | "layout" | "modifiers" | "performance" | "focus"
-- | "arrangement" (a room's layout) | "zones" (its preset) | "" while
-- nothing is said.
local kind = g.signal("")
local output = g.signal("")
-- What a room's change says: the name chosen, and whose.
local detail = g.signal({ code = "", name = "" })
function M.kind(): string return kind.value end
function M.output(): string return output.value end
function M.detail(): { code: string, name: string } return detail.value end

-- The cell that already says each kind, where there is one.
local SPEAKERS = { volume = "audio", layout = "keyboard" }

-- The values going from nothing to what they are while the services start
-- is not a change anybody made.
local settled = false
local quiet: any = nil

-- `at`: the monitor to say it on, where it is not the keyboard's.
function M.say(what: string, at: string?)
    if not settled then return end
    local compositor = require("services/compositor")
    local focus = require("structure/focus")
    local where = at or g.untracked(compositor.focused_output)
    if where == "" then return end
    local domain = SPEAKERS[what]
    if domain and focus.declared(domain, where) then return end
    g.batch(function()
        kind.value = what
        output.value = where
    end)
    if quiet then quiet:stop() end
    quiet = g.after(timing.seconds.osd, function()
        quiet = nil
        kind.value = ""
    end)
end

local started = false
function M.start()
    if started then return end
    started = true
    g.after(timing.seconds.settle, function() settled = true end)

    local audio = require("services/audio")
    local before: any = nil
    g.watch(function() return { audio.volume(), audio.muted() } end, function(now: { any })
        local was = before
        before = now
        if was and (was[1] ~= now[1] or was[2] ~= now[2]) then M.say("volume") end
    end)

    -- The first reading is not a change: over DDC the brightness is read
    -- seconds after start, later than settling, so its first known value is
    -- only remembered.
    local brightness = require("services/brightness")
    local heard = -1
    g.watch(function() return { brightness.known(), brightness.brightness() } end, function(now: { any })
        if not now[1] then return end
        local first = heard < 0
        local moved = heard ~= now[2]
        heard = now[2]
        if not first and moved then M.say("brightness") end
    end)

    local performance = require("core/performance")
    local was_active: boolean? = nil
    g.watch(performance.active, function(on: boolean)
        local was = was_active
        was_active = on
        if was ~= nil and was ~= on then M.say("performance") end
    end)

    local focus_mode = require("core/focus_mode")
    local was_focused: boolean? = nil
    g.watch(focus_mode.active, function(on: boolean)
        local was = was_focused
        was_focused = on
        if was ~= nil and was ~= on then M.say("focus") end
    end)

    -- Sticky keys: the modifiers kept, said as they change. One is let go
    -- by the key it was for, which says nothing more.
    local keyboard = require("services/keyboard")
    g.watch(function(): string
        return table.concat(keyboard.latched(), "+") .. ";" .. table.concat(keyboard.locked(), "+")
    end, function(now: string)
        if now ~= ";" then M.say("modifiers") end
    end)

    -- The keyboard reports a switch only after its first reading.
    require("services/keyboard").on_switched(function() M.say("layout") end)

    -- The room shown on each monitor: its preset or its layout changed, by
    -- a key or from Settings, is said there. Another room shown is not a
    -- change, and neither is the focus going to a zone laid out otherwise
    -- (the layout is its zone's with the focus): the focused window moves
    -- with it.
    local compositor = require("services/compositor")
    local shown: { [string]: any } = {}
    g.watch(compositor.workspace_list, function(list: { any })
        local now: { [string]: any } = {}
        for _, ws in list do
            if ws.is_active and ws.output ~= "" then now[ws.output] = ws end
        end
        for at, ws in now do
            local was = shown[at]
            shown[at] = ws
            if was and was.id == ws.id then
                local room = if ws.name ~= "" then ws.name else "room " .. ws.idx
                if was.preset ~= ws.preset then
                    detail.value = { code = if ws.preset ~= "" then string.upper(ws.preset) else "WHOLE", name = "Zones, " .. room }
                    M.say("zones", at)
                elseif was.layout ~= ws.layout and ws.layout ~= "" and was.active_window_id == ws.active_window_id then
                    detail.value = { code = string.upper(ws.layout), name = "Layout, " .. room }
                    M.say("arrangement", at)
                end
            end
        end
    end)
end

return M
