--!strict
-- Settings → About (Akusen, 2026-12-08): what this Bioma is, and what its
-- version brought.
--
-- The logotype, then the facts a bug report asks for: the version and its
-- date (the first section of CHANGELOG.md, services/news.luau), where it
-- runs from (the package, or a checkout and its commit), the runtime and
-- the compositor, with COPY for all of it in one line. WHAT'S NEW turns the
-- same panel into the news (docs/design/NEWS.md), whose BACK comes back
-- here. UPDATES says which of the suite's packages are behind the AUR
-- (services/updates.luau). Then where the project lives.
local g = require("@genoma")
local theme = require("core/theme")
local typography = require("core/typography")
local paths = require("core/paths")
local page = require("components/page")
local choice = require("components/choice")
local switch = require("components/switch")
local news = require("services/news")
local updates = require("services/updates")

local M = {}

local REPOSITORY = "https://github.com/AkusenArcade/Bioma"
local NAMES = { niri = "niri", hyprland = "Hyprland", umbriel = "Umbriel", stroma = "Stroma" }

-- What pacman had installed of what runs, from scripts/genoma: the
-- version of `name`, or nil when it does not run from the package.
local function packaged(name: string): string?
    for _, entry in string.split(g.env("BIOMA_PACKAGES") or "", " ") do
        local version = string.match(entry, "^" .. string.gsub(name, "%-", "%%-") .. "%-([^%-]+)%-[^%-]+$")
        if version then return version end
    end
    return nil
end

function M.new(t: { [string]: any }): any
    local p = page.new(t)
    local f = p.factor
    local function m(): any return t.metrics() end

    local home = g.env("HOME") or ""
    local from_package = paths.root == "/usr/share/bioma"
    local checkout = if string.sub(paths.root, 1, #home) == home and home ~= "" then "~" .. string.sub(paths.root, #home + 1) else paths.root
    local commit = g.signal("")
    if not from_package then
        g.process {
            command = { "git", "-C", paths.root, "rev-parse", "--short", "HEAD" },
            on_line = function(line: string) commit.value = line end,
        }
    end
    local genoma = packaged("genoma")
    local compositor = require("services/compositor").name()

    local function version(): string
        local v = news.running()
        return if v ~= "" then v else "unknown"
    end
    local function dated(): string
        local r = news.release(news.running())
        return if r and r.date ~= "" then version() .. " · " .. r.date else version()
    end
    local function runs_from(): string
        if from_package then return "The package, in /usr/share/bioma." end
        return "A checkout, " .. checkout .. (if commit.value ~= "" then " at " .. commit.value else "") .. "."
    end
    local function runtime(): string
        return if genoma then "Genoma " .. genoma .. "." else "Genoma, a build of its own."
    end
    local function on(): string return (NAMES[compositor] or (if compositor ~= "" then compositor else "an unknown compositor")) .. "." end

    -- All of it in one line, for a bug report.
    local function line(): string
        local where = if from_package then "package" else "checkout" .. (if commit.value ~= "" then " " .. commit.value else "")
        return "Bioma " .. version() .. " (" .. where .. ") · " .. (if genoma then "Genoma " .. genoma else "Genoma (own build)")
            .. " · " .. (NAMES[compositor] or compositor)
    end
    local copied = g.signal(false)

    local function fact(label: string, detail: () -> string, trailing: any?): any
        return p.fact { label = label, detail = detail, state = function() return "calm" end, trailing = trailing }
    end
    local function open(url: string) g.process { command = { "xdg-open", url } } end
    local function button(label: string | () -> string, on_click: () -> (), kind: string?, id: string?): any
        return choice.new { metrics = m, label = label, kind = kind or "plain", on_click = on_click, id = id }
    end

    -- The logotype, as the welcome sets it, smaller: the mark, the name
    -- in Orbitron and the line under it in IBM Plex Serif.
    local function unit(): number return math.round(56 * f()) end
    local logotype = g.box {
        width = p.inner,
        direction = "row",
        align = "center",
        gap = function() return 16 * f() end,
        padding_y = function() return 6 * f() end,
        g.icon {
            width = unit,
            height = unit,
            icon = "mark",
            gradient_top = function() return theme.gradient_top(theme.primary()) end,
            gradient_bottom = function() return theme.gradient_bottom(theme.primary()) end,
        },
        g.box {
            direction = "column",
            align = "start",
            gap = function() return 2 * f() end,
            g.text {
                text = "BIOMA",
                color = theme.text,
                font = typography.technical,
                size = function() return math.round(22 * f()) end,
                tracking = 0.02,
            },
            g.text {
                text = "A Living Shell",
                color = theme.text_muted,
                font = typography.expressive,
                size = function() return math.round(15 * f()) end,
            },
        },
    }

    return p.column {
        p.section("INSTALLED", button(function() return if copied.value then "COPIED" else "COPY" end, function()
            g.process { command = { "wl-copy", "--", g.untracked(line) } }
            copied.value = true
        end), {
            logotype,
            fact("VERSION", dated),
            fact("RUNS FROM", runs_from),
            fact("RUNTIME", runtime),
            fact("COMPOSITOR", on),
        }),
        p.section("UPDATES", switch.new {
            on = updates.enabled,
            factor = f,
            on_toggle = updates.set_enabled,
        }, {
            p.line(function()
                return if updates.enabled()
                    then "Every six hours the AUR is asked for newer versions of the suite's packages, and one found is announced once. The request is the same for everyone: it does not say what is installed here."
                    else "The AUR is asked only by CHECK NOW."
            end, theme.text_muted),
            g.each {
                present = function() return #updates.pending() > 0 end,
                direction = "column",
                gap = function() return m().gap_row end,
                items = updates.pending,
                key = function(u: any) return u.package .. u.version end,
                row = function(u: () -> any)
                    return p.fact {
                        label = function() return string.upper(u().name) end,
                        detail = function()
                            return u().from .. " → " .. u().to .. (if u().package == "stroma" then ", from the next login" else "")
                        end,
                        state = function() return "active" end,
                    }
                end,
            },
            p.line(function()
                if updates.checking() then return "Asking the AUR…" end
                local o = updates.outcome()
                if o == "unreachable" then return "The AUR could not be reached." end
                if o == "none" then return "Nothing of the suite is installed as a package here." end
                if #updates.pending() > 0 then return "UPDATE opens a terminal on the whole system's update, yay's or paru's." end
                return if o == "ok" then "Everything of the suite is up to date." else "Not asked yet since Bioma started."
            end),
            g.box {
                direction = "row",
                gap = function() return 8 * f() end,
                g.box {
                    present = function() return #updates.pending() > 0 end,
                    button("UPDATE", updates.update, "primary", "about-update"),
                },
                button("CHECK NOW", updates.check, nil, "about-check"),
            },
        }),
        p.section("WHAT'S NEW", button("READ", function() news.open(t.output, nil, true) end, "primary", "about-news"), {
            p.line(function()
                return "What " .. version() .. " brought, and the releases before it, in this panel. "
                    .. "It opens by itself once after each update."
            end, theme.text_muted),
        }),
        p.section("PROJECT", nil, {
            fact("SOURCE", function() return "github.com/AkusenArcade/Bioma" end, button("OPEN", function() open(REPOSITORY) end)),
            fact("RELEASES", function() return "Every version and its notes." end, button("OPEN", function() open(REPOSITORY .. "/releases") end)),
            fact("ISSUES", function() return "Bugs and ideas, on GitHub." end, button("OPEN", function() open(REPOSITORY .. "/issues") end)),
            fact("LICENCE", function() return "GNU General Public License, version 3." end),
        }),
    }
end

return M
