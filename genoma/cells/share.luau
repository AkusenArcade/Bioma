--!strict
-- A program waiting for a source to share (services/share.luau): who asks
-- and what it takes, while the source is chosen in Stroma's overview under
-- it. See docs/design/CELLS.md §23.
--
-- Summoned as the permission cell is, wearing SHARE with the screen glyph:
-- the program's icon in the dark circle, "OBS Studio asks to share a window
-- or a screen.", how to choose it, and CANCEL. It lets presses through
-- (`passes_presses`): the choice is a press in the overview, not in the
-- cell. Choosing ends it; CANCEL, or Escape in the overview, shares nothing.
local g = require("@genoma")
local colour = require("core/colour")
local theme = require("core/theme")
local typography = require("core/typography")
local choice = require("components/choice")
local share = require("services/share")

return {
    new = function(cell: any)
        local function m(): any return cell.metrics() end
        local function f(): number return m().factor end
        local function glyph(): number return 20 * f() end
        local function inner(): number return 380 * f() end
        local function portrait(): number return 36 * f() end
        local function words_width(): number return inner() - portrait() - 14 * f() end
        local function message_size(): number return math.round(15 * f()) end

        local function ask(): any return share.asking() end
        local function question(): string
            local p = ask()
            if not p then return "" end
            return share.name(p) .. " asks to share " .. share.what(p) .. "."
        end
        local function how(): string return share.how(ask()) end
        local function icon(): string return share.icon(ask()) end

        -- Closed by the user is "no"; closed because the choice was made is
        -- nothing to cancel (the service knows: nothing is asked then).
        local was_open = false
        g.watch(function() return cell.open.value end, function(open: boolean)
            if was_open and not open then share.cancel() end
            was_open = open
        end)

        local function lines(text: string, size: number, width: number): number
            if text == "" then return 0 end
            local w = g.text_width { text = text, font = typography.expressive(), size = size }
            return math.max(1, math.ceil(w / math.max(1, width)))
        end
        local function words_height(): number
            local message = math.min(3, lines(question(), message_size(), words_width()))
            local hint = math.min(3, lines(how(), m().font_secondary, words_width()))
            return message * message_size() * 1.4 + 4 * f() + hint * m().font_secondary * 1.4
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
                    g.capsule {
                        width = portrait,
                        height = portrait,
                        align = "center",
                        justify = "center",
                        fill = function() return theme.lift(theme.background(), -0.015) end,
                        rim_top = function() return colour.alpha(theme.text(), 0.5) end,
                        rim_bottom = function() return colour.alpha(theme.text(), 0.5) end,
                        g.icon {
                            present = function() return icon() ~= "" end,
                            width = function() return portrait() * 0.62 end,
                            height = function() return portrait() * 0.62 end,
                            icon = icon,
                        },
                        g.icon {
                            present = function() return icon() == "" end,
                            width = function() return portrait() * 0.5 end,
                            height = function() return portrait() * 0.5 end,
                            icon = "screen",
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
                        g.text {
                            text = how,
                            color = theme.text_muted,
                            font = typography.expressive,
                            size = function() return m().font_secondary end,
                            max_width = words_width,
                            wrap = true,
                        },
                    },
                },
                g.box { width = 1, height = function() return 20 * f() end },
                g.box {
                    width = inner,
                    direction = "row",
                    justify = "end",
                    choice.new { label = "Cancel", metrics = m, on_click = share.cancel },
                },
            }
        end

        local function mark(size: () -> number): any
            return g.icon {
                width = size,
                height = size,
                icon = "screen",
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
            -- The choice is a press in the overview under it.
            passes_presses = true,
            padding_leading = function() return (m().cell_height - glyph()) / 2 end,
            padding_trailing = function() return (m().cell_height - glyph()) / 2 end,
            content_width = glyph,
            header_title = "SHARE",
            header_mark_size = glyph,
            header_mark = mark,
            contracted = function() return mark(glyph) end,
        }
    end,
}
