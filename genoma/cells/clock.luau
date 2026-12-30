--!strict
-- The time (cells/clock/Clock.qml at 7e62c5c). One of the two things the
-- shell says at rest, and human language, so in the expressive face. The
-- minute dial beside it is the only movement: the hour filling and starting
-- again empty (what is left of a timer, while one runs), and round its rim
-- the second hand.
--
-- Opened, it keeps the time rather than becoming a header that says CLOCK:
-- the time is its own title. What it opens is cells/clock_expansion.luau.
local g = require("@genoma")
local clock = require("@genoma/clock")
local theme = require("core/theme")
local typography = require("core/typography")
local time = require("services/time")
local dial = require("components/dial")
local expansion = require("cells/clock_expansion")
local formats = require("core/formats")

return {
    new = function(cell: any)
        local function f(): number return cell.metrics().factor end
        local function size(): number return 19 * f() end

        -- As FORMATS writes it: "14:05", or "2:05 PM".
        local function reading(): string return formats.time(clock.hour, clock.minute) end

        local function text_width(): number
            return g.text_width { text = reading(), font = typography.expressive(), size = size(),
                weight = typography.weight_value, tabular = true }
        end

        local opened = expansion.new(cell)
        return {
            panel = opened.panel,
            says = reading,
            on_key = opened.on_key,
            -- The dial is round and sits against the trailing cap.
            padding_leading = 16,
            padding_trailing = 12,
            -- Conditional, it is there when the hour strikes, for that minute.
            condition = function() return if clock.minute == 0 then 1 else 0 end,
            content_width = function() return text_width() + 8 * f() + 26 * f() end,
            contracted = function()
                return g.box {
                    direction = "row",
                    align = "center",
                    gap = function() return 8 * f() end,
                    -- Tabular figures, or the width dances every minute.
                    g.text {
                        font = typography.expressive,
                        size = size,
                        weight = typography.weight_value,
                        tabular = true,
                        color = theme.text,
                        text = reading,
                    },
                    -- The size of the vitals' indicators.
                    dial.new {
                        size = function() return 26 * f() end,
                        fraction = function()
                            if time.running() then return time.fraction_left() end
                            return (clock.minute * 60 + clock.second) / 3600
                        end,
                        orbit = function() return clock.second / 60 end,
                    },
                }
            end,
        }
    end,
}
