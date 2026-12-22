--!strict
-- How times, dates and numbers are written, everywhere the shell, the lock
-- and the greeter write one (Settings → Appearance → FORMATS).
--
-- Each of the three is `auto` unless chosen: what the system's locale says
-- (LC_TIME for the clock and the order of a date, LC_NUMERIC for the
-- decimal separator), read once with `locale -k`. A locale that is C or
-- POSIX, or one the system has not generated, says nothing, and the shell
-- keeps its own: 24 hours, the day before the month, a point.
--
-- The words stay English whatever the locale ("Monday 22 December",
-- "Monday, December 22"): Bioma has no translations, only formats.
--
-- Before FORMATS, the clock cell had its own 24h/12h option; a clock cell
-- still carrying "12h" is read as the time's choice until one is made.
local g = require("@genoma")
local config = require("core/config")

local M = {}

M.DAYS = { "Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday" }
M.MONTHS = { "January", "February", "March", "April", "May", "June", "July", "August", "September",
    "October", "November", "December" }

-- ---- What the system says --------------------------------------------------

local said = g.signal({ twelve = false, month_first = false, comma = false })

-- The locale a category is in, as the C library picks it.
local function locale_of(category: string): string
    local all = g.env("LC_ALL")
    if all and all ~= "" then return all end
    local own = g.env(category)
    if own and own ~= "" then return own end
    return g.env("LANG") or ""
end
local function neutral(name: string): boolean
    return name == "" or name == "C" or name == "POSIX" or string.sub(name, 1, 2) == "C." or string.sub(name, 1, 6) == "POSIX."
end

-- `locale -k` of one category in one locale: { key = value }, or nil when
-- that locale is not generated (the C library then falls back to C, and
-- says so on stderr).
local function ask(category: string, name: string, keys: { string }, done: (any) -> ())
    local values: { [string]: string } = {}
    local missing = false
    local command = { "locale", "-k" }
    for _, k in keys do table.insert(command, k) end
    g.process {
        command = command,
        env = { LC_ALL = name },
        on_line = function(line: string)
            local k, v = string.match(line, '^([%w_%-]+)="?(.-)"?$')
            if k then values[k] = v end
        end,
        on_error_line = function(line: string)
            if string.find(line, "Cannot set", 1, true) then missing = true end
        end,
        on_exit = function(code: number) done(if missing or code ~= 0 then nil else values) end,
    }
end

do
    local time_name, number_name = locale_of("LC_TIME"), locale_of("LC_NUMERIC")
    local found = { twelve = false, month_first = false, comma = false }
    local waiting = 0
    local function one_done()
        waiting -= 1
        if waiting == 0 then said.value = table.clone(found) end
    end
    if not neutral(time_name) then
        waiting += 1
        ask("LC_TIME", time_name, { "t_fmt", "d_fmt" }, function(v: any)
            if v then
                local t = v.t_fmt or ""
                found.twelve = string.find(t, "%%r") ~= nil or string.find(t, "%%I") ~= nil or string.find(t, "%%l") ~= nil
                found.month_first = string.find(v.d_fmt or "", "^%%m") ~= nil
            end
            one_done()
        end)
    end
    if not neutral(number_name) then
        waiting += 1
        ask("LC_NUMERIC", number_name, { "decimal_point" }, function(v: any)
            if v then found.comma = v.decimal_point == "," end
            one_done()
        end)
    end
end

-- ---- What is chosen ---------------------------------------------------------

M.TIME = { "auto", "24h", "12h" }
M.DATE = { "auto", "day_month", "month_day" }
M.NUMBERS = { "auto", "point", "comma" }

-- A clock cell still set to 12h by its old option.
local function clock_cell_twelve(): boolean
    for _, list in { config.get("membranes", {}), config.get("floating", {}) } do
        for _, block in list do
            for _, group in (block.tissues or { block }) do
                for _, cell in (group.cells or {}) do
                    if cell.type == "clock" and type(cell.options) == "table" and cell.options.format then
                        return cell.options.format == "12h"
                    end
                end
            end
        end
    end
    return false
end

function M.time_choice(): string
    local v = config.get("formats.time", nil)
    if table.find(M.TIME, v) then return v end
    return if clock_cell_twelve() then "12h" else "auto"
end
function M.date_choice(): string
    local v = config.get("formats.date", "auto")
    return if table.find(M.DATE, v) then v else "auto"
end
function M.numbers_choice(): string
    local v = config.get("formats.numbers", "auto")
    return if table.find(M.NUMBERS, v) then v else "auto"
end

-- What `auto` stands for here, for the page to show beside it.
function M.system_twelve(): boolean return said.value.twelve end
function M.system_month_first(): boolean return said.value.month_first end
function M.system_comma(): boolean return said.value.comma end

function M.twenty_four(): boolean
    local c = M.time_choice()
    if c == "auto" then return not said.value.twelve end
    return c == "24h"
end
function M.month_first(): boolean
    local c = M.date_choice()
    if c == "auto" then return said.value.month_first end
    return c == "month_day"
end
function M.comma(): boolean
    local c = M.numbers_choice()
    if c == "auto" then return said.value.comma end
    return c == "comma"
end

-- ---- Writing them -----------------------------------------------------------

-- The hour as a clock shows it: "14" or "2", and "PM" (or "" in 24 hours)
-- for whoever draws the half of the day apart.
function M.hour(h: number): (string, string)
    if M.twenty_four() then return string.format("%02d", h), "" end
    return tostring(if h % 12 == 0 then 12 else h % 12), if h < 12 then "AM" else "PM"
end

-- "14:05", or "2:05 PM". `seconds` adds them; `bare` leaves out AM/PM, for
-- a clock that draws it apart.
function M.time(h: number, m: number, seconds: number?, bare: boolean?): string
    local hours, half = M.hour(h)
    local s = hours .. string.format(":%02d", m)
    if seconds then s ..= string.format(":%02d", seconds) end
    if half ~= "" and not bare then s ..= " " .. half end
    return s
end

-- The time of `at` (seconds since the epoch, now when nil).
function M.time_at(at: number?, seconds: boolean?): string
    local d = os.date("*t", at or os.time()) :: any
    return M.time(d.hour, d.min, if seconds then d.sec else nil)
end

-- "22 December" or "December 22"; `short` takes three letters of the month.
function M.day_month(day: number, month: number, short: boolean?): string
    local name = M.MONTHS[month] or ""
    if short then name = string.sub(name, 1, 3) end
    return if M.month_first() then name .. " " .. day else day .. " " .. name
end

-- "Monday 22 December" or "Monday, December 22"; with `year`, the year
-- after it ("22 December 2026", "December 22, 2026").
function M.date(t: any, year: boolean?, short: boolean?): string
    local day = M.DAYS[t.wday] or ""
    if short then day = string.sub(day, 1, 3) end
    local dm = M.day_month(t.day, t.month, short)
    local s = if M.month_first() then day .. ", " .. dm else day .. " " .. dm
    if year then s ..= (if M.month_first() then ", " else " ") .. t.year end
    return s
end

-- The decimal separator.
function M.decimal(): string return if M.comma() then "," else "." end

-- `string.format`, with the decimal separator chosen: for a figure that
-- has a fractional part (`formats.format("%.1f °C", t)`).
function M.format(pattern: string, ...: any): string
    local s = string.format(pattern, ...)
    if not M.comma() then return s end
    return (string.gsub(s, "(%d)%.(%d)", "%1,%2"))
end

return M
