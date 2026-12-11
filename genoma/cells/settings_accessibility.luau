--!strict
-- Settings → Accessibility: the helps for eyes and hands. PRD §9.12 has no
-- page for them; they came with Stroma's (its docs/accessibility.md).
--
-- Motion is the desktop's own setting (GNOME's enable-animations), which
-- Bioma follows and the programs read, on every compositor. The keyboard,
-- the colours and the pointer are Stroma's to help with, written as its
-- other settings are (services/compositor_settings.luau), and not shown
-- where another compositor runs.
local g = require("@genoma")
local performance = require("core/performance")
local page = require("components/page")
local switch = require("components/switch")
local amount_mod = require("components/amount")
local theme = require("core/theme")
local on_stroma = require("services/compositor").name() == "stroma"

local M = {}

-- `t`: metrics(), width(), height(), keyed(handler).
function M.new(t: { [string]: any }): any
    local p = page.new(t)
    local f, line, section = p.factor, p.line, p.section
    local settings: any = if on_stroma then require("services/compositor_settings") else nil

    local motion = section("REDUCED MOTION", switch.new {
        on = performance.reduced,
        factor = f,
        on_toggle = function(on: boolean)
            performance.set_reduced(on)
            if settings then settings.set("reduced_motion", on) end
        end,
    }, {
        line(function()
            return if performance.reduced()
                then "Cells, panels and windows take their size in one frame, and the programs that listen do the same. What moves because it measures something still does, and so does what follows a hand."
                else "Cells, panels and windows grow and shrink as they always do. Turned on, the programs that listen hear it too."
        end),
    })
    if not settings then return p.column { motion } end

    local function busy(): boolean return settings.busy() end
    local function on(id: string): boolean return settings.value(id) == true end
    local function figure(id: string): number
        local v = settings.value(id)
        return if type(v) == "number" then v else 0
    end
    local function toggle(id: string): any
        return switch.new {
            on = function() return on(id) end,
            factor = f,
            dimmed = busy,
            on_toggle = function(value: boolean) settings.set(id, value) end,
        }
    end
    local function wait(id: string): any
        return amount_mod.new {
            value = function() return figure(id) end,
            set = function(v: number) settings.set(id, v) end,
            from = 0, to = 1000, step = 50, unit = " ms",
            says = function(v: number): string? return if v == 0 then "OFF" else nil end,
            width = p.inner, metrics = t.metrics, dimmed = busy,
        }
    end

    local sticky = section("STICKY KEYS", toggle("sticky_keys"), {
        line(function()
            return if on("sticky_keys")
                then "Shift, Ctrl, Alt and Super tapped alone are held for the next key or click; tapped twice, until they are tapped again."
                else "A shortcut is pressed all at once. Turned on, its keys can be pressed one after the other."
        end),
    })
    local slow = section("SLOW KEYS", nil, {
        wait("slow_keys"),
        line(function()
            local n = figure("slow_keys")
            return if n > 0 then "A key counts once it has been held for " .. n .. " milliseconds: one brushed on the way does nothing."
                else "A key counts as soon as it is pressed."
        end),
    })
    local bounce = section("BOUNCE KEYS", nil, {
        wait("bounce_keys"),
        line(function()
            local n = figure("bounce_keys")
            return if n > 0 then "The same key pressed again within " .. n .. " milliseconds of being let go is left out: a tremor types one letter."
                else "A key pressed twice in a hurry types twice."
        end),
    })

    local function filter(): string return tostring(settings.value("colour_filter") or "none") end
    local function filter_option(value: string, label: string, text: string): any
        return p.option {
            label = function() return label end,
            line = function() return text end,
            chosen = function() return filter() == value end,
            busy = function() return false end,
            on_click = function() settings.set("colour_filter", value) end,
        }
    end
    local colours = section("COLOURS", nil, {
        filter_option("none", "AS THEY ARE", "Every colour as it was made."),
        filter_option("protanopia", "PROTANOPIA", "Reds and greens told apart, for eyes that see no red."),
        filter_option("deuteranopia", "DEUTERANOPIA", "Reds and greens told apart, for eyes that see no green."),
        filter_option("tritanopia", "TRITANOPIA", "Blues and yellows told apart, for eyes that see no blue."),
        filter_option("grey", "GREY", "No colour: only the light of each."),
        filter_option("inverted", "INVERTED", "White is black and black is white, the colours with them."),
        line(function() return "On the monitors only: a screenshot and a shared screen keep their colours." end, theme.text_muted),
    })

    local pointer = section("FIND THE POINTER", toggle("find_pointer"), {
        line(function()
            return if on("find_pointer")
                then "The pointer grows while it is shaken, and goes back to its size by itself. Not over a fullscreen window."
                else "The pointer keeps its size. A key can still be given to find-pointer, in Stroma's own files."
        end),
    })

    local refused = g.box {
        present = function() return settings.error() ~= "" end,
        line(function() return settings.error() end, theme.alert),
    }
    settings.look()
    return p.column { refused, motion, sticky, slow, bounce, colours, pointer }
end

return M
