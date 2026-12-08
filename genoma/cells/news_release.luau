--!strict
-- One release's notes, on the settings cell's page while the news is shown
-- (services/news.luau, docs/design/NEWS.md).
--
-- Its section of CHANGELOG.md as it reads: what comes before the first
-- heading in a well under the version, then a well for each `###` heading
-- (NEW, FIXED…), in order. Paragraphs and lists in the human voice; code
-- in the technical one, as the note organism sets it.
local g = require("@genoma")
local colour = require("core/colour")
local markdown = require("core/markdown")
local theme = require("core/theme")
local typography = require("core/typography")
local page = require("components/page")
local news = require("services/news")

local M = {}

-- `t`: metrics(), width(), height(), key ("news:<version>").
function M.new(t: { [string]: any }): any
    local p = page.new(t)
    local f = p.factor
    local function m(): any return t.metrics() end
    local version = string.match(t.key or "", "^news:(.+)$") or ""
    local release = news.release(version)
    if not release then
        return p.column { p.section(string.upper(version), nil, { p.line(function() return "No notes for this version." end, theme.text_muted) }) }
    end

    local function size(): number return m().font_secondary end
    local function text_of(b: any, width: () -> number, muted: boolean?): any
        return g.text {
            text = b.text,
            runs = function() return markdown.runs(b, m().font_meta) end,
            color = if muted then theme.text_muted else theme.text,
            font = typography.expressive,
            size = size,
            weight = if b.kind == "heading" then 700 else nil,
            italic = b.kind == "quote",
            wrap = true,
            max_width = width,
        }
    end

    local function block(b: any): any
        if b.kind == "item" then
            local function indent(): number return (b.depth or 0) * 14 * f() end
            return g.box {
                direction = "row",
                align = "start",
                g.box { width = indent },
                -- The list's mark: a node, on the first line.
                g.box {
                    width = function() return 16 * f() end,
                    height = function() return math.round(size() * 1.35) end,
                    align = "center",
                    justify = "start",
                    g.capsule {
                        width = function() return 4 * f() end,
                        height = function() return 4 * f() end,
                        fill = theme.node,
                        rim_top = "#00000000",
                        rim_bottom = "#00000000",
                    },
                },
                text_of(b, function() return p.inner() - indent() - 16 * f() end),
            }
        end
        if b.kind == "quote" then
            return g.box {
                direction = "row",
                align = "stretch",
                gap = function() return 10 * f() end,
                g.capsule {
                    width = function() return 2 * f() end,
                    radius = 0,
                    fill = theme.line,
                    rim_top = "#00000000",
                    rim_bottom = "#00000000",
                },
                text_of(b, function() return p.inner() - 12 * f() end, true),
            }
        end
        if b.kind == "code" then
            return g.capsule {
                width = p.inner,
                radius = function() return m().radius_well end,
                fill = function() return colour.alpha(theme.text(), 0.04) end,
                rim_top = theme.line,
                rim_bottom = theme.line,
                padding_x = function() return 10 * f() end,
                padding_y = function() return 8 * f() end,
                direction = "column",
                align = "start",
                g.text {
                    text = b.text,
                    color = theme.text_muted,
                    font = typography.technical,
                    size = function() return m().font_meta end,
                    max_width = function() return p.inner() - 20 * f() end,
                },
            }
        end
        if b.kind == "rule" then
            return g.capsule {
                width = p.inner, height = 1, crisp = true,
                fill = theme.line, rim_top = "#00000000", rim_bottom = "#00000000",
            }
        end
        return text_of(b, p.inner)
    end

    -- The wells: the blocks before the first heading under the version,
    -- then one for each heading. Deeper headings stay inside their well.
    local wells = {}
    local now: any = nil
    for _, b in release.blocks do
        if b.kind == "heading" and b.depth <= 3 then
            now = { label = string.upper(b.text), blocks = {} }
            table.insert(wells, now)
        else
            if not now then
                now = { label = string.upper(release.version), blocks = {}, first = true }
                table.insert(wells, now)
            end
            table.insert(now.blocks, b)
        end
    end

    local nodes = {}
    for i, w in wells do
        local body = {}
        for _, b in w.blocks do table.insert(body, block(b)) end
        -- The date goes with the first well, whatever it is.
        local trailing = if i == 1 and release.date ~= "" then g.text {
            text = release.date,
            color = theme.text_faint,
            font = typography.expressive,
            size = function() return m().font_secondary end,
        } else nil
        table.insert(nodes, p.section(w.label, trailing, body))
    end
    return p.column(nodes)
end

return M
