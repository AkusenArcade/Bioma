--!strict
-- A game while it runs, and its report once it ends
-- (services/game_session.luau). See docs/design/CELLS.md §24.
--
-- At rest the game glyph and the ring of frames (components/frame_ring):
-- no figure, ever. Off Stroma there is no ring, and the glyph alone takes
-- the heat's colour. Opened, the figures, the last minute's frames as a
-- thread, the heat and load, the length. When the game ends after a minute
-- or more, the cell opens by itself once on the monitor the game was on,
-- with the report; closing it ends the cell.
local g = require("@genoma")
local colour = require("core/colour")
local metrics_mod = require("core/metrics")
local theme = require("core/theme")
local typography = require("core/typography")
local session = require("services/game_session")
local system = require("services/system_monitor")
local frame_ring = require("components/frame_ring")

-- Figures as they are read: whole numbers, a dash for none.
local function whole(v: number?): string
    if not v or v <= 0 then return "—" end
    return tostring(math.floor(v + 0.5))
end

-- The monitors a game cell is placed on now, and how many there: the
-- report opens on the game's monitor when one is there, else on the first
-- that has one (a cell kept on a second monitor while the game takes the
-- first, Akusen's own layout, 2026-12-21).
local placed_on = g.signal({} :: { [string]: number })
local function home_of(output: string): string
    local on = placed_on.value
    if (on[output] or 0) > 0 then return output end
    local names = {}
    for name, n in on do
        if n > 0 then table.insert(names, name) end
    end
    table.sort(names)
    return names[1] or ""
end

-- A share, as read: 0 is a figure too.
local function percent(v: number): string return tostring(math.floor(math.max(0, v) + 0.5)) end

-- How a figure compares with the game's earlier sessions, in words.
local function against(now: number?, usual: number?, more: string, less: string, unit: string): string
    if not now or not usual or now <= 0 or usual <= 0 then return "" end
    local d = math.floor(now - usual + 0.5)
    if d == 0 then return "as usual" end
    return math.abs(d) .. unit .. " " .. (if d > 0 then more else less) .. " than usual"
end

return {
    new = function(cell: any)
        local function m(): any return cell.metrics() end
        local function f(): number return m().factor end
        local function glyph(): number return 20 * f() end
        local function indicator(): number return 26 * f() end
        local function pitch(): number return 10 * f() end
        local function inset(): number return 14 * f() end
        local function width(): number return 340 * f() end
        local function inner(): number return width() - 20 * f() - inset() * 2 end
        local function line(size: number): number return size * 1.4 end

        local function ending(): boolean return not session.running() and session.report() ~= nil end
        local function measured(): boolean
            if ending() then
                local r = session.report()
                return r ~= nil and r.measured == true
            end
            return session.measured()
        end

        -- No game and no report: the cell shown always (its rest) has
        -- nothing to say, and its glyph is muted.
        local function idle(): boolean return not session.running() and session.report() == nil end
        local function mark(size: () -> number): any
            return g.icon {
                width = size,
                height = size,
                icon = "action-game",
                gradient_top = function() return if idle() then theme.text_muted() else theme.gradient_top(theme.state_for(session.load())) end,
                gradient_bottom = function() return if idle() then theme.text_muted() else theme.gradient_bottom(theme.state_for(session.load())) end,
                transition = { gradient_top = "theme", gradient_bottom = "theme" },
            }
        end
        local function technical(text: any, size: () -> number, colour_of: any, present: any?): any
            return g.text {
                present = present,
                text = text,
                color = colour_of,
                font = typography.technical,
                size = size,
                tracking = typography.label_tracking,
            }
        end
        local function prose(text: any, size: () -> number, colour_of: any): any
            return g.text {
                text = text,
                color = colour_of,
                font = typography.expressive,
                size = size,
                max_width = inner,
                wrap = true,
            }
        end
        local function meta(): number return m().font_meta end
        local function secondary(): number return m().font_secondary end
        local function big(): number return 22 * f() end

        -- ---- The figures: live, or the report's with how they compare ----

        local function figures(): { any }
            local r = session.report()
            if ending() and r then
                local u = r.usual or {}
                return {
                    { key = "fps", label = "AVERAGE FPS", value = whole(r.fps), note = against(r.fps, u.fps, "more", "fewer", "") },
                    { key = "low", label = "1% LOW", value = whole(r.low), note = against(r.low, u.low, "more", "fewer", "") },
                    { key = "input", label = "INPUT TO SCREEN", value = if r.input then whole(r.input) .. " MS" else "—",
                        note = against(r.input, u.input, "ms slower", "ms quicker", "") },
                }
            end
            return {
                { key = "fps", label = "FPS", value = whole(session.fps()), note = "" },
                { key = "low", label = "1% LOW", value = whole(session.low()), note = "" },
                { key = "input", label = "INPUT TO SCREEN",
                    value = if session.input_ms() > 0 then whole(session.input_ms()) .. " MS" else "—", note = "" },
            }
        end
        local function notes(): boolean
            for _, fig in figures() do
                if fig.note ~= "" then return true end
            end
            return false
        end
        -- Each column as wide as its figure and label need ("INPUT TO
        -- SCREEN" in the technical face is wider than a third), the room
        -- left shared out evenly; if even the needs do not fit, they are
        -- shrunk alike and the labels wrap.
        local function column_widths(): { [string]: number }
            local figs = figures()
            local room = inner() - (#figs - 1) * 8 * f()
            local needs, total = {}, 0
            for _, fig in figs do
                local need = 0
                -- A figure's widest, not today's: the columns stay put.
                local widest = if fig.key == "input" then "000 MS" else "000"
                for _, t in { { widest, big() }, { fig.label, meta() } } do
                    need = math.max(need, g.text_width {
                        text = t[1], font = typography.technical(), size = t[2], tracking = typography.label_tracking,
                    })
                end
                needs[fig.key] = math.ceil(need)
                total += needs[fig.key]
            end
            local widths = {}
            for key, need in needs do
                widths[key] = if total <= room then need + (room - total) / #figs else need * room / total
            end
            return widths
        end
        local function column_width(fig: () -> any): number
            return column_widths()[fig().key] or (inner() - 2 * 8 * f()) / 3
        end

        -- The labels' lines: one, unless the columns had to shrink.
        local function label_lines(): number
            local most = 1
            for _, fig in figures() do
                local w = g.text_width {
                    text = fig.label, font = typography.technical(), size = meta(), tracking = typography.label_tracking,
                }
                most = math.max(most, math.ceil(w / math.max(1, column_widths()[fig.key] or w)))
            end
            return most
        end
        -- How many of the pictures made reached the screen, and the
        -- monitor's rate: with no vsync a game makes more than it shows.
        local function on_screen(): string
            local r = session.report()
            local n, hz
            if ending() and r then
                n, hz = r.shown, r.hz
            else
                n, hz = session.shown(), session.hz()
            end
            if not n or n <= 0 then return "" end
            return "ON SCREEN " .. whole(n) .. (if hz and hz > 0 then " · " .. whole(hz) .. " HZ" else "")
        end

        local function figures_height(): number
            return big() * 1.3 + 4 * f() + label_lines() * line(meta()) + (if notes() then line(meta()) * 2 else 0)
        end

        -- ---- The last minute, a thread --------------------------------------

        local function trace_height(): number return 48 * f() end
        local function scale(): number
            local top = 2 * session.refresh_ms()
            for _, v in session.trace() do top = math.max(top, v) end
            return math.max(top, 1)
        end
        local function trace_path(): string
            local values = session.trace()
            local w, h = inner(), trace_height()
            local s = scale()
            if #values == 0 then return string.format("M0 %.2f L%.2f %.2f", h, w, h) end
            local parts = {}
            local step = w / 59
            local start = w - (#values - 1) * step
            for i, v in values do
                local x = start + (i - 1) * step
                local y = h - math.clamp(v / s, 0, 1) * h
                table.insert(parts, string.format("%s%.2f %.2f", if i == 1 then "M" else "L", x, y))
            end
            return table.concat(parts, " ")
        end
        local function refresh_path(): string
            local h = trace_height()
            local y = h - math.clamp(session.refresh_ms() / scale(), 0, 1) * h
            return string.format("M0 %.2f L%.2f %.2f", y, inner(), y)
        end

        -- ---- Heat and load ----------------------------------------------------

        local function heat_rows(): { any }
            local r = session.report()
            if ending() and r then
                local u = r.usual or {}
                local rows = {}
                if r.cpu then
                    table.insert(rows, { key = "cpu", words = "HOTTEST CPU " .. whole(r.cpu) .. " °C",
                        note = against(r.cpu, u.cpu, "hotter", "cooler", " °C") })
                end
                if r.gpu then
                    table.insert(rows, { key = "gpu", words = "HOTTEST GPU " .. whole(r.gpu) .. " °C",
                        note = against(r.gpu, u.gpu, "hotter", "cooler", " °C") })
                end
                return rows
            end
            local rows = {}
            if system.cpu_temperature_known() then
                table.insert(rows, { key = "cpu", words = "CPU " .. whole(system.cpu_temperature()) .. " °C  "
                    .. percent(system.cpu_percent()) .. " %", note = "" })
            end
            if system.gpu_present() then
                local t = if system.gpu_temperature_known() then whole(system.gpu_temperature()) .. " °C  " else ""
                table.insert(rows, { key = "gpu", words = "GPU " .. t .. percent(system.gpu_percent()) .. " %", note = "" })
            end
            return rows
        end
        local function length(): string
            local r = session.report()
            local minutes = if ending() and r then math.floor(r.seconds / 60) else session.minutes()
            local said = if minutes < 60 then minutes .. " MIN"
                else math.floor(minutes / 60) .. " H " .. (minutes % 60) .. " MIN"
            return (if ending() then "PLAYED " else "PLAYING FOR ") .. said
        end
        local function unmeasured_note(): string
            return "Frames and input to screen are measured on Stroma."
        end
        local function note_lines(): number
            local w = g.text_width { text = unmeasured_note(), font = typography.expressive(), size = meta() }
            return math.max(1, math.ceil(w / inner()))
        end
        local function heat_height(): number
            local rows = heat_rows()
            local h = 0
            for _, row in rows do
                h += line(meta()) + (if row.note ~= "" then line(meta()) else 0)
            end
            return h + math.max(0, #rows - 1) * 4 * f()
        end

        local function content_height(): number
            local gap = 10 * f()
            local h = line(secondary())
            if measured() then
                h += gap + figures_height()
                if on_screen() ~= "" then h += gap + line(meta()) end
                if not ending() then h += gap + trace_height() end
            end
            if #heat_rows() > 0 then h += gap + heat_height() end
            if idle() then return h end
            h += gap + line(meta())
            if not measured() then h += gap + note_lines() * line(meta()) end
            return h
        end

        local function figure(fig: () -> any): any
            return g.box {
                direction = "column",
                align = "start",
                gap = function() return 4 * f() end,
                width = function() return column_width(fig) end,
                technical(function() return fig().value end, big, theme.text),
                g.text {
                    text = function() return fig().label end,
                    color = theme.text_muted,
                    font = typography.technical,
                    size = meta,
                    tracking = typography.label_tracking,
                    max_width = function() return column_width(fig) end,
                    wrap = true,
                },
                g.text {
                    present = function() return fig().note ~= "" end,
                    text = function() return fig().note end,
                    color = theme.text_muted,
                    font = typography.expressive,
                    size = meta,
                    max_width = function() return column_width(fig) end,
                    wrap = true,
                },
            }
        end

        local function content(): any
            return g.capsule {
                width = function() return width() - 20 * f() end,
                padding = inset,
                direction = "column",
                align = "start",
                gap = function() return 10 * f() end,
                radius = function() return metrics_mod.inner_radius(m().radius_panel, 10 * f()) end,
                fill = function() return colour.alpha(theme.lift(theme.background(), -0.01), 0.8) end,
                rim_top = "#00000000",
                rim_bottom = "#00000000",
                prose(function() return if idle() then "No game is running." else session.name() end, secondary,
                    function() return if idle() then theme.text_muted() else theme.text() end),
                g.each {
                    present = measured,
                    direction = "row",
                    align = "start",
                    gap = function() return 8 * f() end,
                    items = figures,
                    key = function(fig: any) return fig.key end,
                    row = figure,
                },
                technical(on_screen, meta, theme.text_muted, function() return measured() and on_screen() ~= "" end),
                g.box {
                    present = function() return measured() and not ending() end,
                    width = inner,
                    height = trace_height,
                    g.path {
                        overlay = true,
                        width = inner,
                        height = trace_height,
                        d = refresh_path,
                        stroke = function() return math.max(1, 1 * f()) end,
                        color = theme.text_faint,
                    },
                    g.path {
                        overlay = true,
                        width = inner,
                        height = trace_height,
                        d = trace_path,
                        stroke = function() return 1.3 * f() end,
                        color = function() return theme.gradient_top(theme.state_for(session.load())) end,
                        cap = "round",
                        join = "round",
                    },
                },
                g.each {
                    present = function() return #heat_rows() > 0 end,
                    direction = "column",
                    align = "start",
                    gap = function() return 4 * f() end,
                    items = heat_rows,
                    key = function(row: any) return row.key end,
                    row = function(row: () -> any)
                        return g.box {
                            direction = "column",
                            align = "start",
                            technical(function() return row().words end, meta, theme.text),
                            g.text {
                                present = function() return row().note ~= "" end,
                                text = function() return row().note end,
                                color = theme.text_muted,
                                font = typography.expressive,
                                size = meta,
                            },
                        }
                    end,
                },
                technical(length, meta, theme.text_muted, function() return not idle() end),
                g.box {
                    present = function() return not measured() and not idle() end,
                    prose(unmeasured_note, meta, theme.text_muted),
                },
            }
        end

        -- ---- The report: opened once where the game was, gone once closed --

        local here = cell.output or ""
        local counted = false
        local function count(placed: boolean)
            if placed == counted then return end
            counted = placed
            local on = table.clone(g.untracked(function() return placed_on.value end))
            on[here] = math.max(0, (on[here] or 0) + (if placed then 1 else -1))
            placed_on.value = on
        end
        g.watch(function() return cell.placed.value end, count)
        g.cleanup(function() count(false) end)

        local shown_report = 0
        local opened_for = 0
        g.effect(function()
            local r = session.report()
            local placed = cell.placed.value
            if not r or not placed or r.n == shown_report then return end
            if home_of(r.output) ~= here then return end
            g.untracked(function()
                shown_report = r.n
                opened_for = r.n
                cell.open.value = true
            end)
        end)
        g.watch(function() return cell.open.value end, function(open: boolean)
            if open or opened_for == 0 then return end
            local r = g.untracked(session.report)
            if r and r.n == opened_for then session.dismiss() end
            opened_for = 0
        end)
        -- Opened by hand with the report there: closing it dismisses too.
        g.watch(function() return cell.open.value end, function(open: boolean)
            if open and g.untracked(ending) then
                local r = g.untracked(session.report)
                if r then opened_for = r.n end
            end
        end)

        local function shows_ring(): boolean return session.measured() and session.running() end
        return {
            panel = {
                width = width,
                height = function() return content_height() + inset() * 2 + 20 * f() end,
                content = content,
            },
            padding_leading = function() return (m().cell_height - glyph()) / 2 end,
            padding_trailing = function()
                return (m().cell_height - (if shows_ring() then indicator() else glyph())) / 2
            end,
            condition = function() return if session.running() or session.report() ~= nil then 1 else 0 end,
            content_width = function()
                return glyph() + (if shows_ring() then pitch() + indicator() else 0)
            end,
            header_title = "GAME SESSION",
            header_mark_size = glyph,
            header_mark = mark,
            contracted = function()
                return g.box {
                    direction = "row",
                    align = "center",
                    gap = pitch,
                    mark(glyph),
                    frame_ring.new {
                        size = indicator,
                        arc = session.arc,
                        jolts = session.jolts,
                        load = session.load,
                        present = shows_ring,
                    },
                }
            end,
        }
    end,
}
