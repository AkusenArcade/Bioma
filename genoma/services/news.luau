--!strict
-- What a new version brings, shown once after an update (Akusen,
-- 2026-12-08). See docs/design/NEWS.md.
--
-- The notes are CHANGELOG.md at the top of the tree, shipped with the
-- shell: one `## <version> — <date>` section per release, newest first, the
-- same text as the release on GitHub. The first section is the version
-- running; `news.seen` in the override is the last one shown.
--
-- Like the setup, the news is the settings cell in another form: the
-- releases where the categories stand, newest first, each one's notes on
-- the page, CLOSE at its foot. It opens by itself once the shell has
-- settled, on the primary monitor, when the version running is not the one
-- last shown; `news.seen` is written as it opens, so Escape, a press
-- outside or a restart halfway never brings it back. A first start has the
-- setup to say what Bioma is, and an account with no override takes the
-- version as seen without showing it.
local g = require("@genoma")
local config = require("core/config")
local markdown = require("core/markdown")
local paths = require("core/paths")
local timing = require("core/timing")
local monitors = require("services/monitors")
local focus = require("structure/focus")

local M = {}

-- At most this many releases in one showing: the column is the settings
-- cell's, and an account that skipped thirty updates reads them on GitHub.
local AT_MOST = 6
local RELEASES = "https://github.com/AkusenArcade/Bioma/releases"

local MONTHS = { "January", "February", "March", "April", "May", "June", "July",
    "August", "September", "October", "November", "December" }

-- ---- The notes ---------------------------------------------------------------------

local file = g.file { path = paths.root .. "/CHANGELOG.md" }

-- Each release: its version, its date, a short name and line for its
-- capsule, and its notes in blocks (core/markdown.luau).
local function read(source: string): { any }
    local out = {}
    local now: any = nil
    local body = {}
    local function close()
        if now then
            now.blocks = markdown.parse(table.concat(body, "\n")).blocks
            table.insert(out, now)
        end
        body = {}
    end
    for _, line in string.split(source, "\n") do
        local version, rest = string.match(line, "^##%s+(%S+)(.*)$")
        if version then
            close()
            local date = string.match(rest, "(%d%d%d%d%-%d%d%-%d%d)") or ""
            local core, pre = string.match(version, "^(%d+%.%d+%.%d+)%-(.+)$")
            local y, mo, d = string.match(date, "^(%d+)%-(%d+)%-(%d+)$")
            local day = if y then tonumber(d) .. " " .. MONTHS[tonumber(mo) :: number] .. " " .. y else ""
            now = {
                version = version,
                date = day,
                -- BETA.86, and 1.0.0 under it: the column is narrow.
                label = string.upper(pre or version),
                hint = if pre then core .. (if day ~= "" then " · " .. day else "") else day,
            }
        elseif now then
            table.insert(body, line)
        end
    end
    close()
    return out
end
local releases = g.computed(function(): { any } return read(file.text or "") end)

function M.releases(): { any } return releases.value end
function M.running(): string
    local list = releases.value
    return if #list > 0 then list[1].version else ""
end
function M.release(version: string): any
    for _, r in releases.value do
        if r.version == version then return r end
    end
    return nil
end

-- ---- Where it is --------------------------------------------------------------------

-- Kept across reloads, as the setup's: a reload builds the settings cell
-- again, and the news it held would close half read.
local active = g.state("news.active", false)
local output = g.state("news.output", "")
local step = g.state("news.step", "")
local shown = g.state("news.shown", "[]")
-- Opened from the About page: CLOSE is BACK, and goes back to it.
local back = g.state("news.back", false)

function M.active(): boolean return active.value end
function M.back(): boolean return back.value end
function M.output(): string return output.value end
function M.step(): string return step.value end

-- The releases in this showing, as capsules: newest first.
local steps = g.computed(function(): { any }
    local ok, versions = pcall(g.json.decode, shown.value)
    local out = {}
    for _, version in (if ok and type(versions) == "table" then versions else {}) do
        local r = M.release(version)
        if r then
            table.insert(out, { key = r.version, label = r.label, glyph = "download", hint = r.hint, width = 600 })
        end
    end
    return out
end)
function M.steps(): { any } return steps.value end

function M.go(version: string) step.value = version end

-- ---- Opening and closing --------------------------------------------------------------

local function primary_output(): string
    local p = monitors.primary()
    if p ~= "" then return p end
    local screens = g.outputs()
    return if #screens > 0 then screens[1].name else ""
end

-- The settings cell of that output, holding these releases (the newest
-- ones, unless said). `returning`: asked from inside the settings cell
-- (the About page), so the end goes back to it rather than closing it.
function M.open(on: string?, versions: { string }?, returning: boolean?)
    local list = versions
    if not list or #list == 0 then
        list = {}
        for i, r in g.untracked(function() return releases.value end) do
            if i > AT_MOST then break end
            table.insert(list, r.version)
        end
    end
    if #list == 0 then return end
    local screen = if on and on ~= "" then on else primary_output()
    g.batch(function()
        shown.value = g.json.encode(g.array(list))
        step.value = list[1]
        output.value = screen
        back.value = returning == true
        active.value = true
    end)
    local c = focus.cell_for("settings", screen)
    if not c or not g.untracked(function() return c.open.value end) then focus.invoke("settings", screen) end
end

-- The settings cell closed under it: the news is over.
function M.closed()
    active.value = false
end

-- CLOSE, or BACK to the page it was asked from.
function M.finish()
    if g.untracked(function() return back.value end) then
        active.value = false
        return
    end
    local c = focus.open_cell()
    if c and c.domain == "settings" then focus.dismiss() end
    active.value = false
end

-- Every release, on GitHub.
function M.all()
    g.process { command = { "xdg-open", RELEASES } }
end

-- ---- After an update -------------------------------------------------------------------
--
-- Decided once a load, when both layers of the configuration and the notes
-- have been read.
local decided = false
g.effect(function()
    if decided then return end
    if next(config.base_values()) == nil or file.text == nil then return end
    local list = releases.value
    if #list == 0 then return end
    decided = true
    g.untracked(function()
        local running = list[1].version
        local seen = config.get("news.seen", "")
        if seen == running then return end
        -- A first start: the setup says what Bioma is.
        if not config.override_exists() or config.get("setup.pending", false) == true then
            config.set("news.seen", running)
            return
        end
        -- Everything newer than the version last shown; only the running
        -- one when that is not in the notes (an account from before them).
        local versions = {}
        for i, r in list do
            if r.version == seen or i > AT_MOST then break end
            table.insert(versions, r.version)
        end
        if seen == "" or M.release(seen) == nil then versions = { running } end
        config.set("news.seen", running)
        print("Bioma: " .. running .. " is new here; what it brings opens")
        g.after(timing.seconds.settle, function()
            local ok, setup = pcall(require, "services/setup")
            if ok and (setup.active() or setup.pending()) then return end
            M.open(primary_output(), versions)
        end)
    end)
end)

return M
