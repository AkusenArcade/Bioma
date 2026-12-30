--!strict
-- The devices nearby and what moves between them and this machine, in
-- LocalSend's protocol (Genoma's @genoma/localsend, no LocalSend app). See
-- docs/design/CELLS.md §25.
--
-- Nothing touches the network until a nearby cell is built (`M.start`, by
-- the cell): a desktop without the cell never opens the port. Once started
-- it serves until the shell ends, whatever the cell does.
--
-- Config: `nearby.alias` (the name the others see; the host's name when
-- empty), `nearby.folder` (where received files go; the downloads folder
-- when empty), `nearby.receive` (false: every transfer is refused),
-- `nearby.port` (the port it serves on; 53317 when absent or 0). The PINs
-- other devices ask for are not here: Genoma keeps them in its state folder,
-- since this file is one people copy about.
local g = require("@genoma")
local formats = require("core/formats")
local config = require("core/config")
local timing = require("core/timing")
local native = require("@genoma/localsend")

local M = {}

local started = false

-- The devices, for other programs (Rizoma's "Send to"): rewritten as they
-- change, while the service runs. What sends is `genoma ipc nearby send`
-- (ipc.luau).
local runtime = g.env("XDG_RUNTIME_DIR") or "/tmp"
M.DEVICES_FILE = runtime .. "/bioma-nearby.json"
local devices_file = g.file { path = M.DEVICES_FILE, watch = false }

M.PORT = 53317
-- A port a program run by a person may open, or nil.
function M.port_of(text: string): number?
    local port = if string.match(text, "^%d+$") then tonumber(text) else nil
    return if port and port >= 1024 and port <= 65535 then port else nil
end

function M.start()
    if started then return end
    started = true
    g.effect(function()
        native:start({
            alias = config.get("nearby.alias", ""),
            folder = config.get("nearby.folder", ""),
            receive = config.get("nearby.receive", true) ~= false,
            port = M.port_of(tostring(config.get("nearby.port", 0))) or M.PORT,
        })
    end)
    g.effect(function()
        local out = {}
        for _, d in native.devices do
            table.insert(out, { id = d.id, alias = d.alias, model = d.model, type = d.type })
        end
        local text = g.json.encode({ devices = out })
        g.untracked(function() pcall(function() devices_file:write(text) end) end)
    end)
end

-- Whether a nearby cell started it: what another program can be offered.
function M.started(): boolean return started end

function M.running(): boolean return native.running end
-- Why it does not run, in words, or "".
function M.error(): string return native.error end
function M.devices(): { any } return native.devices end
function M.transfers(): { any } return native.transfers end

-- The first transfer waiting for the person here.
function M.asking(): any
    for _, t in native.transfers do
        if t.stage == "asking" then return t end
    end
    return nil
end

-- The first transfer waiting for the other device's PIN, typed here.
function M.wanting(): any
    for _, t in native.transfers do
        if t.stage == "pin" then return t end
    end
    return nil
end
function M.pin(id: number, pin: string, remember: boolean) native:pin(id, pin, remember) end

-- The devices whose PIN is kept, { id, alias }.
function M.remembered(): { any } return native.remembered end
function M.forget_pin(id: string) native:forget_pin(id) end

function M.live(t: any): boolean return t ~= nil and not t.over end

-- Bytes a second over every transfer moving.
function M.rate(): number
    local r = 0
    for _, t in native.transfers do
        if t.stage == "moving" then r += t.rate end
    end
    return r
end

function M.moving(): boolean
    for _, t in native.transfers do
        if t.stage == "moving" then return true end
    end
    return false
end

function M.send(device: string, paths: { string }): (number?, string?)
    return native:send(device, paths)
end

function M.answer(id: number, yes: boolean) native:answer(id, yes) end
function M.cancel(id: number) native:cancel(id) end
function M.forget(id: number) native:forget(id) end

-- An ended transfer leaves the list after a while, unless something holds
-- the list open (the cell, opened: what is read is not taken away).
local held = g.signal(0)
function M.hold(on: boolean) held.value = math.max(0, g.untracked(function() return held.value end) + (if on then 1 else -1)) end

local ended_at = {} :: { [number]: boolean }
-- Ended long enough ago, waiting for the list to be let go.
local due = {} :: { [number]: boolean }
g.watch(function() return held.value end, function(n: number)
    if n > 0 then return end
    for id in due do native:forget(id) end
    table.clear(due)
end)
g.effect(function()
    for _, t in native.transfers do
        if t.over and not ended_at[t.id] then
            ended_at[t.id] = true
            local id = t.id
            g.untracked(function()
                g.after(timing.seconds.nearby_dwell, function()
                    if held.value > 0 then due[id] = true else native:forget(id) end
                end)
            end)
        end
    end
end)

-- The glyph a device is drawn with.
function M.glyph_of(kind: string): string
    return if kind == "mobile" then "phone" else "screen"
end

-- Its kind, in words.
function M.kind_words(kind: string): string
    if kind == "mobile" then return "PHONE" end
    if kind == "web" then return "BROWSER" end
    if kind == "headless" or kind == "server" then return "SERVER" end
    return "COMPUTER"
end

function M.bytes(value: number): string
    if value >= 1e9 then return formats.format(if value >= 10e9 then "%.0f GB" else "%.1f GB", value / 1e9) end
    if value >= 1e6 then return string.format("%d MB", math.floor(value / 1e6 + 0.5)) end
    if value >= 1e3 then return string.format("%d KB", math.floor(value / 1e3 + 0.5)) end
    return string.format("%d B", math.floor(value + 0.5))
end

-- What a transfer carries, in a few words: its one file's name, or how
-- many and the first's folder when they share one.
function M.what(t: any): string
    local files = t.files or {}
    if #files == 1 then
        local name = files[1].name
        return name:match("([^/]+)$") or name
    end
    local top = files[1] and files[1].name:match("^([^/]+)/")
    if top then
        for _, f in files do
            if f.name:match("^([^/]+)/") ~= top then top = nil break end
        end
    end
    return if top then top else tostring(#files) .. " files"
end

return M
