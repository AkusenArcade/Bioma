--!strict
-- niri's keybinds (services/Keybinds.qml at 11bb81e; services/keybinds.luau
-- picks this one on niri): every bind niri
-- reads, in the order it reads them, across the configuration's files.
--
-- One file per bind, but one niri: the same key in two files is allowed,
-- and the one read later wins. A bind overridden that way is still listed,
-- marked `shadowed`, because it is still written down somewhere.
--
-- Writing rewrites the file each bind came from and has niri validate it.
-- Bioma on Genoma alone writes (M6 step 7a); beside Quickshell, Quickshell
-- does (`keybinds …` through scripts/ipc; genoma/PORT.md, "Who acts on the
-- desktop").
local g = require("@genoma")
local spawn = require("services/keybinds_spawn")
local niri_config = require("services/niri_config")
local kdl = require("services/niri_kdl")

local M = {}

M.main = niri_config.main
M.group = "NIRI"
M.where = "reads and rewrites niri's binds, where they are written"

-- What a bind does, as one name whatever its quotes and spaces: how a
-- function is known without its keys (services/keybinds_rows.luau).
function M.named(action: string): string
    return (string.gsub(string.gsub(string.gsub(action, "[\"']", ""), "%s+", " "), "^%s*(.-)%s*$", "%1"))
end
local function titled(t: any): string?
    return if type(t) == "string" and t ~= "" and t ~= "null" and t ~= "#null" then t else nil
end
local function does(action: any): string
    if not action then return "" end
    local words = { action.name }
    for _, a in action.args do table.insert(words, tostring(a)) end
    return M.named(table.concat(words, " "))
end
-- What follows the keys in a bind: its properties and its action.
function M.raw_of(action: any, title: string): string?
    return action.raw or string.sub(kdl.line("F1", action, title), 3)
end
function M.does_of(raw: string): string
    local read = kdl.scan("binds { F1" .. raw .. " }").items[1]
    return if read then does(read.action) else M.named(raw)
end

local binds = g.computed(function(): { any }
    local found = {}
    for _, item in niri_config.items() do
        if item.kind == "bind" then
            local text = niri_config.text_of(item.file) or ""
            table.insert(found, {
                -- Quickshell's id for it: where it is (counted from 0, as
                -- JavaScript counts) and what it is bound to.
                id = item.file .. "#" .. (item.start - 1) .. "#" .. item.key,
                file = item.file,
                key = item.key,
                key_raw = string.sub(text, item.key_start, item.key_end - 1),
                start = item.start,
                ["end"] = item["end"],
                key_start = item.key_start,
                key_end = item.key_end,
                props = item.props,
                action = item.action,
                does = does(item.action),
                raw = " " .. string.gsub(string.sub(text, item.key_end, item["end"] - 1), "^%s+", ""),
                titled = titled(item.props["hotkey-overlay-title"]),
                label = kdl.describe(item),
                caps = kdl.keycaps(item.key),
                norm = kdl.normalize(item.key),
                shadowed = false,
            })
        end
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
-- The bind that answers a combination, leaving out the one being edited,
-- which may keep its own key.
function M.owner(key: string, except: string?): any
    local list = M.takers(key, except)
    return list[#list]
end

function M.keycaps(key: string): { string } return kdl.keycaps(key) end
function M.humanize(name: string): string return kdl.humanize(name) end

-- ---- Writing ---------------------------------------------------------------------

function M.busy(): boolean return niri_config.busy() end
function M.error(): string return niri_config.error() end

-- The text a bind was read from must still be there: an edit made against a
-- file somebody else has changed since would land in the wrong place.
local function current(bind: any): string?
    local text = niri_config.text_of(bind.file)
    if not text or string.sub(text, bind.key_start, bind.key_end - 1) ~= bind.key_raw then
        niri_config.set_error("The file changed under this bind. Try again.")
        return nil
    end
    return text
end
local function commit(file: string, text: string) niri_config.write(file, text, kdl.block_of(text)) end

function M.rekey(bind: any, key: string)
    local text = current(bind)
    if text then commit(bind.file, kdl.with_key(text, bind, key)) end
end
function M.remove(bind: any)
    local text = current(bind)
    if text then commit(bind.file, kdl.without(text, bind)) end
end
-- A new bind goes into niri's own file, at the end of its block: the one
-- file here nothing else rewrites.
local function added(text: string, key: string, action: any, title: string): string
    local scanned = kdl.scan(text)
    local last = nil
    for _, item in scanned.items do if item.kind == "bind" then last = item end end
    return kdl.with_added(text, scanned.block, key .. (M.raw_of(action, title) :: string), last)
end
function M.add(key: string, action: { name: string, args: { string } }, title: string)
    local text = niri_config.text_of(M.main)
    if not text then
        niri_config.set_error("niri's configuration could not be read.")
        return
    end
    commit(M.main, added(text, key, action, title))
end

-- One write a file, since niri refuses a key bound twice in one: the edits
-- of a file from its end back, so that each finds its place. The file the
-- combination goes to is written first, and one niri refuses drops the rest.
function M.replace(key: string, bind: any?, new: any?)
    local target = if bind then bind.file else M.main
    local order, edits = { target }, { [target] = if bind then { bind } else {} } :: { [string]: { any } }
    for _, b in M.takers(key, if bind then bind.id else nil) do
        if not edits[b.file] then
            edits[b.file] = {}
            table.insert(order, b.file)
        end
        table.insert(edits[b.file], b)
    end
    local texts = {}
    for _, file in order do
        local text = niri_config.text_of(file)
        if not text then
            niri_config.set_error("niri's configuration could not be read.")
            return
        end
        table.sort(edits[file], function(a: any, b: any) return a.start > b.start end)
        for _, b in edits[file] do if not current(b) then return end end
        for _, b in edits[file] do
            text = if b == bind then kdl.with_key(text, b, key) else kdl.without(text, b)
        end
        if file == target and new then text = added(text, key, new.action, new.title) end
        texts[file] = text
    end
    for _, file in order do commit(file, texts[file]) end
end

-- ---- What a new bind can do -------------------------------------------------
--
-- niri's own actions, asked of niri, so the list is the one this build
-- knows, minus those that need an argument, which a picker cannot supply.
-- `spawn` is the exception, offered as the applications and as a typed
-- command. Read once, the first time somebody asks.
local actions = g.signal({} :: { string })
local asked = false
function M.actions(): { string } return actions.value end
function M.ask_actions()
    spawn.ask()
    if asked then return end
    asked = true
    local out = {}
    g.process {
        command = { "bash", "-c",
            "niri msg action --help | awk '/^Actions:/{f=1;next} /^[A-Z]/{f=0} f && /^  [a-z]/{print $1}' "
            .. "| while read -r name; do "
            .. "  usage=$(niri msg action \"$name\" --help 2>/dev/null | grep -m1 '^Usage:'); "
            .. "  case \"$usage\" in *'<'*) ;; *) echo \"$name\";; esac; "
            .. "done" },
        on_line = function(line: string)
            local name = string.match(line, "^%s*(.-)%s*$") or ""
            if name ~= "" then table.insert(out, name) end
        end,
        on_exit = function() actions.value = out end,
    }
end

-- An application as niri spawns it (services/keybinds_spawn.luau).
M.spawn_of = spawn.of

return M
