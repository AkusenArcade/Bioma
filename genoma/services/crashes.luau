--!strict
-- The shell or the compositor ended by a fault, said once at the next start
-- (Akusen, 2026-12-30): a report is written then, by Genoma and by Stroma, in
-- $XDG_STATE_HOME/genoma/crashes, and nobody would know it is there.
--
-- Nothing is sent: the notice opens the report or its folder, and whoever
-- reads it sends it. Only Bioma's and Stroma's own: another program's crash
-- was seen as it happened. Each program's last report told is kept in
-- $XDG_STATE_HOME/bioma/crashes.json.
local g = require("@genoma")
local timing = require("core/timing")

local M = {}

local NAMES: { [string]: string } = { bioma = "Bioma", ["bioma-lock"] = "Bioma's lock screen", stroma = "Stroma" }

local state = g.env("XDG_STATE_HOME") or ((g.env("HOME") or "") .. "/.local/state")
local folder = state .. "/genoma/crashes"
local kept = state .. "/bioma"
local file = g.file { path = kept .. "/crashes.json", watch = false }

-- "" when read from a folder that is not there: nothing ever crashed.
local LIST = [[cd "$1" 2>/dev/null && ls -1]]
-- An action answered: the report in the text editor, or its folder.
local TELL = [[
report=$1; shift
case "$("$@")" in
    read) exec xdg-open "$report" ;;
    folder) exec xdg-open "${report%/*}" ;;
esac
]]

-- `<program>-<date>-<time>-<pid>.txt`; the newest of each program.
local function newest(names: { string }): { [string]: { file: string, at: string } }
    local out = {}
    for _, name in names do
        local program, day, time = string.match(name, "^(.-)%-(%d%d%d%d%d%d%d%d)%-(%d%d%d%d%d%d)%-%d+%.txt$")
        if program and NAMES[program] then
            local at = day .. time
            local held = out[program]
            if not held or at > held.at then out[program] = { file = name, at = at } end
        end
    end
    return out
end

local function tell(program: string, name: string)
    g.process {
        command = { "sh", "-c", TELL, "crash", folder .. "/" .. name,
            "notify-send", "--app-name=Bioma", "--icon=dialog-warning", "--action=read=Read", "--action=folder=Open folder",
            NAMES[program] .. " crashed",
            "A report of what happened was kept on this computer. It was sent nowhere." },
    }
end

local function look()
    local names = {}
    g.process {
        command = { "sh", "-c", LIST, "list", folder },
        on_line = function(line: string) table.insert(names, line) end,
        on_exit = function()
            local found = newest(names)
            if next(found) == nil then return end
            local ok, told = pcall(function() return g.json.decode(file:read() or "{}") end)
            if not ok or type(told) ~= "table" then told = {} end
            local new = {}
            for program, report in found do
                if told[program] ~= report.file then
                    told[program] = report.file
                    table.insert(new, { program = program, file = report.file })
                end
            end
            if #new == 0 then return end
            g.process {
                command = { "mkdir", "-p", kept },
                on_exit = function()
                    -- Not written, it would be said again at every start.
                    if not pcall(function() file:write(g.json.encode(told)) end) then return end
                    for _, n in new do tell(n.program, n.file) end
                end,
            }
        end,
    }
end

local started = false
-- Once the shell has settled, when its own notifications can be shown.
function M.start()
    if started then return end
    started = true
    g.lasting(function() g.after(timing.seconds.settle, look) end)
end

return M
