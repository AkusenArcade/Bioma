--!strict
-- A program's question to the compositor (services/permissions.luau): it
-- waits to copy what the screen shows, or to type and move the pointer,
-- until it is answered. See docs/design/CELLS.md §22.
--
-- Never placed and never asked for by a key, as the authentication cell:
-- summoned into the middle of the screen the keyboard is on, wearing
-- PERMISSION with the power's glyph, the question hanging from it. What
-- asks in the expressive voice, what it runs in the technical one under it,
-- then DENY, ALWAYS and ALLOW ONCE. Enter allows once; Escape, a press
-- outside or DENY is "no", and the program is told at once.
local g = require("@genoma")
local colour = require("core/colour")
local theme = require("core/theme")
local typography = require("core/typography")
local choice = require("components/choice")
local permissions = require("services/permissions")

return {
    new = function(cell: any)
        local function m(): any return cell.metrics() end
        local function f(): number return m().factor end
        local function glyph(): number return 20 * f() end
        local function inner(): number return 380 * f() end
        local function portrait(): number return 36 * f() end
        local function words_width(): number return inner() - portrait() - 14 * f() end
        local function message_size(): number return math.round(15 * f()) end

        local function ask(): any return permissions.asking() or {} end
        local function power_glyph(): string return if ask().power == "input" then "keyboard" else "capture" end
        local function question(): string
            local a = ask()
            if not a.id then return "" end
            return (a.program or "A program") .. " asks to " .. permissions.what(a.power or "") .. "."
        end
        local function more(): string
            local n = permissions.waiting()
            if n == 0 then return "" end
            return if n == 1 then "One more question waits." else n .. " more questions wait."
        end

        -- Closed by the user is "no"; closed because the question went
        -- (answered elsewhere, the program ended) is nothing to answer.
        local was_open = false
        g.watch(function() return cell.open.value end, function(open: boolean)
            if was_open and not open then permissions.answer("deny") end
            was_open = open
        end)

        local function lines(text: string, size: number, width: number): number
            if text == "" then return 0 end
            local w = g.text_width { text = text, font = typography.expressive(), size = size }
            return math.max(1, math.ceil(w / math.max(1, width)))
        end
        local function words_height(): number
            local message = math.min(4, lines(question(), message_size(), words_width()))
            local waiting = if more() ~= "" then m().font_secondary * 1.4 + 4 * f() else 0
            return message * message_size() * 1.4 + 4 * f() + m().font_meta * 1.4 + waiting
        end
        local function content_height(): number
            return math.max(portrait(), words_height()) + 20 * f() + 26 * f()
        end

        local function content(): any
            return g.box {
                width = inner,
                direction = "column",
                align = "start",
                g.box {
                    width = inner,
                    direction = "row",
                    align = "start",
                    gap = function() return 14 * f() end,
                    -- What it would do, in the dark circle a third party's
                    -- icon sits in: no program here has its own.
                    g.capsule {
                        width = portrait,
                        height = portrait,
                        align = "center",
                        justify = "center",
                        fill = function() return theme.lift(theme.background(), -0.015) end,
                        rim_top = function() return colour.alpha(theme.text(), 0.5) end,
                        rim_bottom = function() return colour.alpha(theme.text(), 0.5) end,
                        g.icon {
                            width = function() return portrait() * 0.5 end,
                            height = function() return portrait() * 0.5 end,
                            icon = power_glyph,
                            gradient_top = theme.text_muted,
                            gradient_bottom = theme.text_muted,
                        },
                    },
                    g.box {
                        width = words_width,
                        direction = "column",
                        align = "start",
                        gap = function() return 4 * f() end,
                        g.text {
                            text = question,
                            color = theme.text,
                            font = typography.expressive,
                            size = message_size,
                            max_width = words_width,
                            wrap = true,
                        },
                        -- What it runs: the machine's name for it.
                        g.text {
                            text = function() return ask().path or "" end,
                            color = theme.text_faint,
                            font = typography.technical,
                            size = function() return m().font_meta end,
                            tracking = typography.label_tracking,
                            max_width = words_width,
                            ellipsize = "middle",
                        },
                        g.text {
                            present = function() return more() ~= "" end,
                            text = more,
                            color = theme.text_muted,
                            font = typography.expressive,
                            size = function() return m().font_secondary end,
                        },
                    },
                },
                g.box { width = 1, height = function() return 20 * f() end },
                g.box {
                    width = inner,
                    direction = "row",
                    justify = "end",
                    gap = function() return 8 * f() end,
                    choice.new { label = "Deny", metrics = m, on_click = function() permissions.answer("deny") end },
                    choice.new { label = "Always", metrics = m, on_click = function() permissions.answer("always") end },
                    choice.new { label = "Allow once", kind = "primary", metrics = m, on_click = function() permissions.answer("once") end },
                },
            }
        end

        local function mark(size: () -> number): any
            return g.icon {
                width = size,
                height = size,
                icon = power_glyph,
                gradient_top = function() return theme.gradient_top(theme.primary()) end,
                gradient_bottom = function() return theme.gradient_bottom(theme.primary()) end,
            }
        end

        return {
            panel = {
                width = function() return inner() + 20 * f() end,
                height = function() return content_height() + 20 * f() end,
                content = content,
            },
            wants_keyboard = true,
            padding_leading = function() return (m().cell_height - glyph()) / 2 end,
            padding_trailing = function() return (m().cell_height - glyph()) / 2 end,
            content_width = glyph,
            header_title = "PERMISSION",
            header_mark_size = glyph,
            header_mark = mark,
            contracted = function() return mark(glyph) end,
            -- Enter allows once; Escape is the cell's: it closes, and
            -- closing is "no".
            on_key = function(name: string): boolean
                if name == "Return" or name == "KP_Enter" then
                    permissions.answer("once")
                    return true
                end
                return false
            end,
        }
    end,
}
