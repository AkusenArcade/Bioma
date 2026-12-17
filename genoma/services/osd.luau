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
-- (2026-12-15). Stroma's configuration (2026-12-17, as niri says its
-- own): a file it could not read is said until one is, and a reading
-- after a change by hand, or the first after a failure, for a moment;
-- what Bioma's Settings write (bioma-*.toml) says nothing. And the keys
-- pressed, where chosen (structure/keys_shown.luau): each combination
-- with what it does, where a bind says.
local g = require("@genoma")
local timing = require("core/timing")

local M = {}

-- "volume" | "brightness" | "layout" | "modifiers" | "performance" | "focus"
-- | "arrangement" (a room's layout) | "zones" (its preset) | "config"
-- (Stroma's configuration read, or not) | "keys" (a combination pressed)
-- | "" while nothing is said.
local kind = g.signal("")
local output = g.signal("")
-- What a room's change says: the name chosen, and whose.
local detail = g.signal({ code = "", name = "" })
function M.kind(): string return kind.value end
function M.output(): string return output.value end
function M.detail(): { code: string, name: string } return detail.value end

-- Stroma's configuration: whether the last reading worked, and what to
-- say of it.
local config_word = g.signal({ ok = true, text = "" })
function M.config_word(): { ok: boolean, text: string } return config_word.value end
-- A combination pressed: its keycaps, what it does ("" where nothing is
-- bound), and how many times in a row.
local combo_word = g.signal({ code = "", name = "", times = 1 })
function M.combo_word(): { code: string, name: string, times: number } return combo_word.value end

-- The cell that already says each kind, where there is one.
local SPEAKERS = { volume = "audio", layout = "keyboard" }

-- The values going from nothing to what they are while the services start
-- is not a change anybody made.
local settled = false
local quiet: any = nil
-- The monitor a configuration that could not be read is said on, until one
-- is: what else is said meanwhile goes back to it.
local held: string? = nil
-- What is kept said, asked before the shell settled: said once it has.
local early: { what: string, at: string? }? = nil

-- `at`: the monitor to say it on, where it is not the keyboard's. `keep`:
-- said until `M.release`, not for a moment (a configuration not read, said
-- from the start too).
function M.say(what: string, at: string?, keep: boolean?)
    if not settled then
        if keep then early = { what = what, at = at } end
        return
    end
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
    quiet = nil
    if keep then
        held = where
        return
    end
    quiet = g.after(timing.seconds.osd, function()
        quiet = nil
        local back = held
        g.batch(function()
            kind.value = if back then "config" else ""
            if back then output.value = back end
        end)
    end)
end

-- What was kept said (`keep`) is no longer: gone at once, unless something
-- else is being said for its moment.
function M.release()
    held = nil
    early = nil
    if not quiet and kind.value == "config" then kind.value = "" end
end

-- A combination as Stroma tells it ({ "Super", "Shift", "f" }) as a bind
-- names it ("Super+Shift+f"): the wheel as niri's words.
local WHEEL = { WheelUp = "WheelScrollUp", WheelDown = "WheelScrollDown", WheelLeft = "WheelScrollLeft", WheelRight = "WheelScrollRight" }
function M.chord(keys: { string }): string
    local out = table.clone(keys)
    local last = out[#out]
    if last and WHEEL[last] then out[#out] = WHEEL[last] end
    return table.concat(out, "+")
end

local started = false
function M.start()
    if started then return end
    started = true
    g.after(timing.seconds.settle, function()
        settled = true
        local e = early
        early = nil
        if e then M.say(e.what, e.at, true) end
    end)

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

    -- Stroma's configuration read again, or not. A reading is new by its
    -- count; the first known is the start's, said only if it failed.
    local compositor = require("services/compositor")
    local seen = -1
    local was_wrong = false
    local waiting = false
    g.watch(function() return { compositor.config_read(), compositor.focused_output() } end, function(now: { any })
        local read = now[1]
        if not read then return end
        if read.reloads == seen then
            -- A failure said before any monitor was known: said now.
            if waiting and now[2] ~= "" then
                waiting = false
                M.say("config", nil, true)
            end
            return
        end
        local first = seen < 0
        seen = read.reloads
        local wrong = read.error ~= nil
        local by_hand = #read.changed == 0
        for _, file in read.changed do
            if string.sub(file, 1, 6) ~= "bioma-" then by_hand = true end
        end
        if wrong then
            config_word.value = { ok = false, text = read.error :: string }
            waiting = now[2] == ""
            M.say("config", nil, true)
        elseif was_wrong or (not first and by_hand) then
            M.release()
            waiting = false
            config_word.value = { ok = true, text = "Stroma's configuration read" }
            M.say("config")
        end
        was_wrong = wrong
    end)

    -- The keys pressed, where shown: each combination, what it does where
    -- a bind says, and the same one again counted. What Stroma said last
    -- before this shell started is no new press.
    local last_n = -1
    local primed = false
    g.watch(compositor.combo, function(combo: any)
        local first = not primed
        primed = true
        if not combo or combo.n == last_n then return end
        last_n = combo.n
        if first then return end
        local chord = M.chord(combo.keys)
        local caps = require("services/niri_kdl").keycaps(chord)
        local code = string.upper(table.concat(caps, " + "))
        local bind = require("services/keybinds_stroma").owner(chord)
        local name = if bind then bind.label else ""
        local was = combo_word.value
        local again = kind.value == "keys" and was.code == code
        combo_word.value = { code = code, name = name, times = if again then was.times + 1 else 1 }
        M.say("keys")
    end)

    -- The keyboard reports a switch only after its first reading.
    require("services/keyboard").on_switched(function() M.say("layout") end)

    -- The room shown on each monitor: its preset or its layout changed, by
    -- a key or from Settings, is said there. Another room shown is not a
    -- change, and neither is the focus going to a zone laid out otherwise
    -- (the layout is its zone's with the focus): the focused window moves
    -- with it.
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
