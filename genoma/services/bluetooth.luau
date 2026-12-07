--!strict
-- Bluetooth: the adapter and its devices (services/Bluetooth.qml at
-- 11bb81e), on Genoma's BlueZ domain.
--
-- Discovery runs only while something asks for it (a list on screen): an
-- adapter that is always discovering spends radio and battery to show a
-- list nobody is looking at.
local g = require("@genoma")
local bluez = require("@genoma/bluetooth")
local timing = require("core/timing")

local M = {}

local adapter = g.computed(function(): any return bluez.adapter end)
local devices = g.computed(function(): { any } return bluez.devices end)

function M.available(): boolean return adapter.value ~= nil end
function M.adapter_name(): string local a = adapter.value return if a then a.name else "" end
function M.enabled(): boolean local a = adapter.value return a ~= nil and a.powered end

-- Between asking for power and BlueZ reporting it, the switch is settling:
-- a second press then would undo the first.
local wanted = g.signal(nil :: boolean?)
function M.settling(): boolean
    local w = wanted.value
    return w ~= nil and w ~= M.enabled()
end
g.watch(M.enabled, function(on: boolean)
    if g.untracked(function() return wanted.value end) == on then wanted.value = nil end
end)
function M.set_enabled(on: boolean)
    if not g.untracked(M.available) then return end
    wanted.value = on
    bluez:set_powered(on)
end

local discovering = g.signal(false)
function M.discovering(): boolean return discovering.value end
function M.set_discovering(on: boolean)
    if g.untracked(function() return discovering.value end) == on then return end
    discovering.value = on
    bluez:set_discovering(on)
end
-- What the adapter itself reports, which is what the glyph shows.
function M.scanning(): boolean local a = adapter.value return a ~= nil and a.discovering end

local function where(test: (any) -> boolean): { any }
    local out = {}
    for _, d in devices.value do
        if test(d) then table.insert(out, d) end
    end
    return out
end
local connected = g.computed(function() return where(function(d) return d.connected end) end)
local paired = g.computed(function() return where(function(d) return d.paired end) end)
-- Discovered and unpaired, named: a bare address is a device that has not
-- said what it is, and a list of MAC addresses is noise.
local found = g.computed(function()
    return where(function(d)
        if d.paired then return false end
        local name = if d.name ~= "" then d.name else d.device_name or ""
        return name ~= "" and not string.match(name, "^%x%x[-:]%x%x[-:]%x%x[-:]%x%x[-:]%x%x[-:]%x%x$")
    end)
end)
function M.connected_devices(): { any } return connected.value end
function M.paired_devices(): { any } return paired.value end
function M.found_devices(): { any } return found.value end
function M.any_connected(): boolean return #connected.value > 0 end
function M.device_at(address: string): any
    for _, d in devices.value do
        if d.address == address then return d end
    end
    return nil
end
function M.primary(): any return connected.value[1] end

-- Genoma names the call in flight ("pairing", "connecting"…), or "".
function M.is_busy(d: any): boolean return d ~= nil and (d.busy or "") ~= "" end
function M.is_pairing(d: any): boolean return d ~= nil and d.busy == "pairing" end
function M.describe(d: any): string
    if not d then return "" end
    if d.name ~= "" then return d.name end
    if (d.device_name or "") ~= "" then return d.device_name end
    return d.address or ""
end
function M.icon(d: any): string return if d then d.icon or "" else "" end
function M.has_battery(d: any): boolean return d ~= nil and d.battery ~= nil end
function M.battery_percent(d: any): number
    local v = if d and d.battery then d.battery else 0
    return math.floor((if v <= 1 then v * 100 else v) + 0.5)
end

function M.connect_device(d: any) if d then bluez:connect(d.address) end end
function M.disconnect_device(d: any) if d then bluez:disconnect(d.address) end end
function M.forget(d: any) if d then bluez:forget(d.address) end end
function M.set_trusted(d: any, on: boolean) if d then bluez:set_trusted(d.address, on) end end
function M.cancel_pair(d: any) if d then bluez:cancel_pair(d.address) end end

-- ---- Pairing ----------------------------------------------------------------------
--
-- Pairing, then trusting, then connecting: what a person means by pressing
-- a device they have never used. The address of one that failed is kept,
-- so its row can say so.
local pending = g.signal("")
local failed = g.signal("")
function M.failed_address(): string return failed.value end

-- BlueZ's questions come to Bioma (Genoma's agent): without an agent a
-- device that shows a code, or wants one, cannot pair at all. The shell
-- serves it, not the lock screen or the greeter.
--
-- Answered here without asking, as Blueman does, wherever the person has
-- nothing to add (Akusen, 2026-12-07):
-- - a PIN for a device with no keys to type it on (headphones, a mouse, a
--   pad): the PIN such devices are made with, 0000, then 1234 on a new
--   attempt if that one is refused;
-- - a keyboard's PIN: one made up here, shown, to be typed on it — the
--   one question that still reaches the panel, as a code to type;
-- - a code to confirm, or a device asking to pair or use a service, while
--   a pairing started from the panel is under way: pressing the device
--   was the yes.
-- What is left — a passkey a device shows and wants typed here, anything
-- from a device nobody here asked for — is the panel's to ask.
local PINS = { "0000", "1234" }
local pin_tried: { [string]: number } = {}
-- A code made up for a keyboard, by address, while its pairing lasts.
local made_up = g.signal({} :: { [string]: string })

local function is_keyboard(address: string): boolean
    local d = M.device_at(address)
    return d ~= nil and string.find(string.lower(d.icon or ""), "keyboard") ~= nil
end

-- What to answer `p` with, without asking: the text (or "" for a yes),
-- or nil to ask.
local function automatic(p: any): string?
    local ours = p.address == g.untracked(function() return pending.value end)
    if p.kind == "pin" then
        if is_keyboard(p.address) then return string.format("%06d", math.random(0, 999999)) end
        return PINS[(pin_tried[p.address] or 0) + 1]
    end
    if (p.kind == "confirm" or p.kind == "authorize") and ours then return "" end
    return nil
end

local function settle(address: string)
    pin_tried[address] = nil
    local all = g.untracked(function() return made_up.value end)
    if all[address] then
        local left = table.clone(all)
        left[address] = nil
        made_up.value = left
    end
end
-- A keyboard paired, whoever started it: its code has been typed.
g.watch(function()
    local done = {}
    for address in made_up.value do
        local d = M.device_at(address)
        if d and d.paired then table.insert(done, address) end
    end
    return done
end, function(done: { string }) for _, address in done do settle(address) end end)

local raw = g.computed(function(): any return bluez.prompt end)
-- The question the panel asks: BlueZ's when nothing here answers it, or
-- the code made up for a keyboard while it pairs.
-- { id, address, name, kind, code, service }: kind "confirm" (does the
-- device show `code`), "display" (type `code` on it), "pin" and "passkey"
-- (typed here), "authorize" (may it pair or connect at all).
local shown = g.computed(function(): any
    local p = raw.value
    if p and g.untracked(function() return automatic(p) end) == nil then return p end
    for address, code in made_up.value do
        local d = M.device_at(address)
        return { id = 0, address = address, name = M.describe(d), kind = "display", code = code, service = "" }
    end
    return nil
end)
function M.prompt(): any return shown.value end
g.watch(function() return raw.value end, function(p: any)
    if not p then return end
    local answer = automatic(p)
    if answer == nil then return end
    if p.kind == "pin" then
        if is_keyboard(p.address) then
            local all = table.clone(g.untracked(function() return made_up.value end))
            all[p.address] = answer
            made_up.value = all
            local address = p.address
            g.after(timing.seconds.pairing_code, function()
                if g.untracked(function() return made_up.value end)[address] == answer then settle(address) end
            end)
        else
            pin_tried[p.address] = (pin_tried[p.address] or 0) + 1
        end
    end
    bluez:accept(p.id, answer)
end)

function M.serve_agent() bluez:serve_agent() end
function M.accept(text: string?)
    local p = g.untracked(M.prompt)
    if p and p.id ~= 0 then bluez:accept(p.id, text) end
end
function M.reject()
    local p = g.untracked(M.prompt)
    if not p then return end
    -- A code shown has nothing to answer: the pairing itself is called off.
    if p.kind == "display" then
        bluez:cancel_pair(p.address)
        settle(p.address)
    else
        bluez:reject(p.id)
    end
end

function M.pair_and_connect(d: any)
    if not d then return end
    failed.value = ""
    settle(d.address)
    pending.value = d.address
    bluez:pair(d.address)
end
g.watch(function()
    local address = pending.value
    if address == "" then return nil end
    for _, d in devices.value do
        if d.address == address then return { address = address, paired = d.paired, busy = M.is_busy(d) } end
    end
    return nil
end, function(state: any)
    if not state then return end
    if state.paired then
        settle(state.address)
        bluez:set_trusted(state.address, true)
        bluez:connect(state.address)
        pending.value = ""
    elseif not state.busy then
        -- Not paired and no longer pairing: it failed, or was refused.
        local f = g.untracked(function() return bluez.failure end)
        if f and f.address == state.address then
            -- A PIN guessed and refused: the next one, on a new attempt.
            local tried = pin_tried[state.address]
            if tried and tried < #PINS then
                bluez:pair(state.address)
                return
            end
            settle(state.address)
            failed.value = state.address
            pending.value = ""
        end
    end
end)

return M
