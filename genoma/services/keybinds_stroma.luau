--!strict
-- Stroma's keybinds: every `[keybinds]` line of its config.toml and of the
-- files it includes, as `stroma config binds` lists them, in the order
-- Stroma lays them down (a file's after those it includes, so of two binds
-- of one key the later wins). Stroma's own keys, under what the files
-- bind key by key, come with no file.
--
-- Stroma reads and rewrites its files itself (`stroma config rebind`,
-- `unbind`, `bind`): a bind changed where it stands, its comment (the
-- title) kept, nothing written unless the whole configuration still reads,
-- and Stroma reads a file again when it is saved. Changing one of Stroma's
-- own keys writes that change alone into config.toml (the key taken away
-- with "none", the new one bound).
--
-- A new bind goes into bioma-binds.toml, Bioma's own, beside config.toml:
-- included from it, and the same key taken out of config.toml, which would
-- win over it.
local g = require("@genoma")
local kdl = require("services/niri_kdl")
local spawn = require("services/keybinds_spawn")

local M = {}

local home = g.env("HOME") or ""
local config_path = g.env("STROMA_CONFIG") or ((g.env("XDG_CONFIG_HOME") or (home .. "/.config")) .. "/stroma/config.toml")
local dir = string.match(config_path, "^(.*)/[^/]*$") or "."
local OWN_FILE = "bioma-binds.toml"
M.main = dir .. "/" .. OWN_FILE
M.group = "STROMA"
M.where = "reads and rewrites Stroma's binds, where they are written"

-- ---- Reading ---------------------------------------------------------------

-- Each file a bind is in, watched: a save (Stroma's or a person's) and the
-- list is asked for again.
local files: { [string]: any } = {}
local opened = g.signal(0)
local function open(path: string)
    if path ~= "" and not files[path] then
        files[path] = g.file { path = path }
        opened.value += 1
    end
end
open(config_path)
open(M.main)

local listed = g.signal({} :: { any })
local reading, again = false, false
local function ask()
    if reading then
        again = true
        return
    end
    reading = true
    local out = {}
    g.process {
        command = { "stroma", "config", "binds" },
        on_line = function(line: string) table.insert(out, line) end,
        on_exit = function(code: number)
            reading = false
            if code == 0 then
                local ok, parsed = pcall(g.json.decode, table.concat(out, "\n"))
                if ok and type(parsed) == "table" then
                    listed.value = parsed
                    for _, b in parsed do open(b.file or "") end
                end
            end
            if again then
                again = false
                ask()
            end
        end,
    }
end
g.watch(function(): string
    local _ = opened.value
    local texts = {}
    for path, file in files do table.insert(texts, path .. "\0" .. (file.text or "")) end
    table.sort(texts)
    return table.concat(texts, "\0")
end, function() ask() end)

-- What a bind does, as one name whatever its quotes and spaces: how a
-- function is known without its keys (services/keybinds_rows.luau).
function M.named(action: string): string
    return (string.gsub(string.gsub(string.gsub(action, "[\"']", ""), "%s+", " "), "^%s*(.-)%s*$", "%1"))
end

local function label_of(b: any): string
    if b.title then return b.title end
    local action = b.action or ""
    local name, args = string.match(action, "^(%S+)%s*(.*)$")
    if name == "spawn" then
        local words = string.split(args or "", " ")
        local first = string.gsub(words[1] or "", "^['\"]", "")
        first = string.gsub(first, "['\"]$", "")
        local parts = string.split(first, "/")
        words[1] = parts[#parts]
        return "Run " .. table.concat(words, " ")
    end
    if name then return kdl.humanize(name) .. (if args ~= "" then " " .. args else "") end
    return b.key
end

local binds = g.computed(function(): { any }
    local found = {}
    for i, b in listed.value do
        local title = if type(b.title) == "string" and b.title ~= "" then b.title else nil
        local bind = {
            id = (b.file or "") .. "#" .. i .. "#" .. b.chord,
            file = b.file or "",
            key = b.chord,
            action = b.action,
            title = title,
            titled = title,
            does = M.named(b.action or b.chord),
            raw = b.action,
            caps = kdl.keycaps(b.chord),
            norm = kdl.normalize(b.chord),
            shadowed = false,
            fixed = false,
        }
        bind.label = label_of(bind)
        table.insert(found, bind)
    end
    local last = {}
    for i, b in found do last[b.norm] = i end
    for i, b in found do b.shadowed = last[b.norm] ~= i end
    return found
end)
function M.binds(): { any } return binds.value end
function M.count(): number return #binds.value end

-- Every bind of a combination, in the order they are read (the last is the
-- one that answers), but the one being edited.
function M.takers(key: string, except: string?): { any }
    local norm = kdl.normalize(key)
    local out = {}
    for _, b in binds.value do
        if b.norm == norm and b.id ~= except then table.insert(out, b) end
    end
    return out
end
function M.owner(key: string, except: string?): any
    local list = M.takers(key, except)
    return list[#list]
end

function M.keycaps(key: string): { string } return kdl.keycaps(key) end
-- An action with its words ("focus-column -1"): the name said, the words kept.
function M.humanize(name: string): string
    local word, rest = string.match(name, "^(%S+)%s+(.+)$")
    if word then return kdl.humanize(word) .. " " .. rest end
    return kdl.humanize(name)
end

-- ---- Writing ---------------------------------------------------------------------

local busy = g.signal(false)
local refused = g.signal("")
function M.busy(): boolean return busy.value end
function M.error(): string return refused.value end

-- One change at a time, Stroma's own command; `after` once it is made.
local function change(words: { string }, after: (() -> ())?)
    if g.untracked(function() return busy.value end) then
        refused.value = "Still writing the last change."
        return
    end
    busy.value = true
    local said = {}
    local command = { "stroma", "config" }
    for _, w in words do table.insert(command, w) end
    g.process {
        command = command,
        on_error_line = function(line: string) table.insert(said, (string.gsub(line, "^error:%s*", ""))) end,
        on_exit = function(code: number)
            busy.value = false
            refused.value = if code == 0 then "" elseif #said > 0 then "Stroma refused it: " .. said[1] else "Stroma refused it."
            ask()
            if code == 0 and after then after() end
        end,
    }
end

function M.rekey(bind: any, key: string) change({ "rebind", bind.file, bind.key, key }) end
function M.remove(bind: any) change({ "unbind", bind.file, bind.key }) end

-- The action as Stroma spells it: `spawn` and a command line, or the
-- action's words.
local function action_text(action: any): string
    if action.raw then return action.raw end
    if action.name == "spawn" then return "spawn " .. spawn.command_line(action.args) end
    -- A command as typed: `spawn` hands its line to the shell already.
    if action.name == "spawn-sh" then return "spawn " .. action.args[1] end
    if #action.args == 0 then return action.name end
    return action.name .. " " .. table.concat(action.args, " ")
end

function M.raw_of(action: any, _title: string): string? return action_text(action) end
function M.does_of(raw: string): string return M.named(raw) end

local function bind_words(key: string, action: { name: string, args: { string } }, title: string): { string }
    local words = { "bind", OWN_FILE, key, action_text(action) }
    local t = string.match(string.gsub(title, "\n", " "), "^%s*(.-)%s*$") or ""
    if t ~= "" then table.insert(words, t) end
    return words
end
function M.add(key: string, action: { name: string, args: { string } }, title: string) change(bind_words(key, action, title)) end

-- Stroma takes the combination from the file it writes in by itself (`bind`
-- from config.toml too), and a key of its own (no file) gives way to a
-- file's: taken away it would be written down as "none", for nothing.
function M.replace(key: string, bind: any?, new: any?)
    local others = {}
    for _, b in M.takers(key, if bind then bind.id else nil) do
        local dropped = if bind then b.file == (if bind.file ~= "" then bind.file else config_path)
            else b.file == M.main or b.file == config_path
        if b.file ~= "" and not dropped then table.insert(others, b) end
    end
    local function next_one()
        local b = table.remove(others, 1)
        if b then change({ "unbind", b.file, b.key }, next_one) end
    end
    change(if bind then { "rebind", bind.file, bind.key, key } else bind_words(key, new.action, new.title), next_one)
end

-- ---- What a new bind can do -------------------------------------------------
--
-- Stroma's actions a key can take whole (`stroma config actions`); `spawn`
-- is offered as the applications instead.
local actions = g.signal({} :: { string })
local asked = false
function M.actions(): { string } return actions.value end
function M.ask_actions()
    spawn.ask()
    if asked then return end
    asked = true
    local out = {}
    g.process {
        command = { "stroma", "config", "actions" },
        on_line = function(line: string) if line ~= "" then table.insert(out, line) end end,
        on_exit = function() actions.value = out end,
    }
end

M.spawn_of = spawn.of

return M
