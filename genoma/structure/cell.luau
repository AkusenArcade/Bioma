--!strict
-- A unit of content with one domain (structure/Cell.qml). It has no position
-- of its own and no max width of its own: it takes what the tissue grants.
--
-- A cell always has its own background — flat glass, the one blurred surface
-- in the shell — a full-pill radius up to the pill ceiling, and the lit rim
-- on the top edge. Nothing clips: clipping eats the rim.
--
-- A cell type (`cells/<domain>.luau`) returns `{ new = function(cell) … end }`
-- and `new` returns what is the domain's:
--   contracted()       the content at rest, a node
--   content_width()    what that content asks for, logical units (unclamped)
--   condition()        the measurement its visibility watches, if any
--   padding_leading, padding_trailing (a number, or a function for a cell
--                      whose shape changes them), least_width, body_height
--   interactive        whether it answers a press (default: it has a panel)
--   on_click()         what a press does, if not opening
--   on_middle()        what the middle button does (the audio's mute), and
--                      a press held still
--   radius()           the cell's own radius, for a cell that is not a pill
--                      of the strip's height (the summoned audio capsule)
--   replaces_content   false (or a function) for a cell that keeps its
--                      content when it opens, rather than turning into the
--                      header of what it opened
--   leaves_on_close    false (or a function saying so) for an invoked cell
--                      that only folds its panel away when closed, the
--                      press outside sending it off (Cell.leavesOnClose)
--   panel              what it opens, if anything: { width(), height(),
--                      content(), satellites(), radius(), beyond() }, the
--                      size the panel's own, padding included; satellites
--                      are shapes that bud out of the panel itself (the
--                      vitals' pods), beyond how far past it they reach
--                      (the media's track, hung under its band); radius
--                      when it is not the panel's; outline() a colour for
--                      its rim, nil for the usual; lead() how far satellites
--                      hang to its left; anchor() the x in the cell's own
--                      frame it hangs from, nil for the cell's middle (the
--                      dock's menu, under the icon it belongs to)
--   on_key(name)       a key while it is open, Escape aside
--   on_wheel(dx, dy)   the wheel over the cell
--   says()             what it shows at rest, in words, for a screen reader:
--                      its form says it to the eye alone
--   on_swipe(direction, speed)
--                      a press carried across the cell and let go: "left",
--                      "right", "up" or "down". A cell that takes it stops
--                      taking as a click a press dragged past a few units
--   header_title, header_mark(size), header_mark_size()
--                      what it shows while open: the domain's glyph and its
--                      name in the technical voice, the title of what hangs
--                      under it
--   surround()         { x, y }: how far it draws past its own pill on each
--                      side, from its centre (the quick actions' ring); a
--                      host summoning it at the pointer keeps all of it on
--                      the screen
--   centred()          true while it opens only in the middle of the
--                      screen: a floating tissue holding it is centred
--                      while it is shown, wherever it is anchored (the
--                      organic launcher, whose clusters need room all round)
--   around()           a node drawn in the cell's own frame, past its pill
--                      (the ring's capsules and threads)
--   claims_focus()     false while what it opened is only shown, not asked
--                      for: the notification's body under the pointer
--                      neither closes other cells nor catches presses
--                      (Cell.claimsFocus); the default is true
--   passes_presses     true for a cell that stays open while the hand works
--                      on what is under it: it catches no press outside
--                      itself, here or on another monitor (the share cell,
--                      over Stroma's overview where the source is chosen)
--   outline()          a colour drawn round the pill, nil for none: a
--                      critical notification's urgency (Cell.outline)
--   alarm()            0 to 1, how far past its threshold what it watches
--                      is: the alert glow's strength, when that effect is
--                      on (components/light.luau). Without it, a cell with
--                      an outline is in alert and one without is not
--   engaging()         false when the pointer on it should no longer keep
--                      it: it has nothing left to say (Cell.engaging)
--   withdrawal         seconds the pill waits, once it is no longer placed,
--                      before it fades: what it drew around itself goes home
--                      into it first (Cell.withdrawal)
--   lands              true for a cell that arrives on a spring and goes a
--                      little past before it settles, when the motion is
--                      organic: a notification coming in
-- and the cell gives back room(), the width its content may draw in, once
-- the tissue has placed it, and placed, whether it is on screen.
-- Everything the engine needs from a cell arrives in its block; adding a
-- cell costs one config block.
local g = require("@genoma")
local theme = require("core/theme")
local config = require("core/config")
local colour = require("core/colour")
local registry = require("cells/registry")
local visibility = require("structure/visibility")
local focus = require("structure/focus")
local arrival_mod = require("structure/arrival")
local performance = require("core/performance")
local timing = require("core/timing")
local focus_mode = require("core/focus_mode")
local typography = require("core/typography")
local thread = require("components/thread")
local light = require("components/light")

local M = {}

-- `ctx`: block() (the cell's configuration block, read reactively),
-- metrics(), output, edge, output_width (the screen's, for what it opens to
-- keep on it).
function M.new(kind: any, ctx: { [string]: any })
    local c: { [string]: any } = {}
    c.domain = registry.canonical(ctx.block().type)
    c.block = ctx.block
    c.metrics = ctx.metrics
    c.output = ctx.output
    c.edge = ctx.edge
    c.output_width = ctx.output_width
    -- In a tissue with no membrane.
    c.floating = ctx.floating == true

    function c.option(key: string, fallback: any): any
        local options = c.block().options
        if options and options[key] ~= nil then return options[key] end
        return fallback
    end

    c.open = g.signal(false)
    c.hovered = g.signal(false)
    -- In the middle of something (a recording to save): it keeps its place.
    c.busy = g.signal(false)
    -- On screen: the tissue placed it. What costs to keep running (the
    -- media cell's bands) runs only while this is true.
    c.placed = g.signal(false)

    -- ---- Events ---------------------------------------------------------
    --
    -- Most conditions are a state; some are an event (the workspace changed,
    -- a device connected). A cell whose condition is an event calls
    -- `pulse()` when it happens: the condition is true for a moment, and the
    -- grammar's dwell is how long the cell stays. What happens while the
    -- shell is still starting is not an event.
    local pulsing = g.signal(false)
    local settled = false
    g.after(timing.seconds.settle, function() settled = true end)
    local pulse_timer: any = nil
    function c.pulse()
        if not settled then return end
        pulsing.value = true
        if pulse_timer then pulse_timer:stop() end
        pulse_timer = g.after(timing.seconds.pulse, function() pulsing.value = false end)
    end
    function c.pulsing(): boolean return pulsing.value end

    -- The pointer anywhere on the cell or on what it opened, the shapes'
    -- children included: a hover stays with the node it is on, so a pointer
    -- over a button in the panel would read as gone, while a move climbs to
    -- the shape that listens. Leaving waits a moment, so the gap between
    -- the cell and its panel can be crossed (Cell.touched). Before the domain's
    -- own part is built, which may read it.
    local inside = { cell = false, panel = false }
    local touched = g.signal(false)
    local leaving: any = nil
    function c.touch(part: string)
        inside[part] = true
        if leaving then
            leaving:stop()
            leaving = nil
        end
        if not g.untracked(function() return touched.value end) then touched.value = true end
    end
    function c.untouch(part: string)
        inside[part] = false
        if inside.cell or inside.panel or leaving then return end
        leaving = g.after(timing.seconds.debounce, function()
            leaving = nil
            if not inside.cell and not inside.panel then touched.value = false end
        end)
    end
    function c.touched(): boolean return touched.value end

    local spec = kind.new(c)
    c.spec = spec

    -- ---- Width ----------------------------------------------------------

    local function width_rule(): { [string]: any }
        local own = registry.width_of(c.domain)
        local declared = c.block().width or {}
        local declares_max = declared.max ~= nil or declared.max_percent ~= nil
        local elastic = declared.elastic
        if elastic == nil then elastic = own.elastic == true end
        return {
            elastic = elastic == true,
            max = if declares_max then declared.max else own.max,
            max_percent = if declares_max then declared.max_percent else own.max_percent,
        }
    end

    function c.elastic(): boolean return width_rule().elastic end

    -- Below its minimum a cell prefers not to appear rather than appear
    -- illegible. At the normal step, so it takes the step.
    function c.min_width(): number
        if spec and spec.min_width then return spec.min_width() end
        local m = c.block().min_width
        return ((m and m.value) or 24) * c.metrics().factor
    end

    -- The narrowest the content can be drawn at all: an elastic cell is
    -- never granted less.
    function c.least_width(): number
        return if spec.least_width then spec.least_width() else 0
    end

    function c.max_width(): number
        local rule = width_rule()
        if rule.max then return rule.max * c.metrics().factor end
        if rule.max_percent then return ctx.output_width() * rule.max_percent / 100 end
        return -1
    end

    local function side(p: any): number
        if type(p) == "function" then return p() end
        return p or 16
    end
    local function leading(): number return side(spec.padding_leading) end
    local function trailing(): number return side(spec.padding_trailing) end

    -- ---- The header ---------------------------------------------------------
    --
    -- While it is expanded (open, or its panel still on its way back) a cell
    -- with an expansion becomes the title of it: the contracted content goes
    -- and the domain's glyph arrives with the cell's name. Every cell wears
    -- the same face, and the rule for too little room is the same: below the
    -- name's width the glyph alone, centred in what was given.
    c.has_panel = spec.panel ~= nil
    local panel_out = g.signal(false)
    if c.has_panel then
        g.watch(function() return c.open.value end, function(open: boolean)
            if open then
                panel_out.value = true
            else
                g.after(timing.retracted(spec.panel.satellites ~= nil), function()
                    if not g.untracked(function() return c.open.value end) then panel_out.value = false end
                end)
            end
        end)
    end
    function c.expanded(): boolean return c.open.value or panel_out.value end

    local function header_title(): string
        local t = spec.header_title
        if type(t) == "function" then return t() end
        return t or ""
    end
    local has_header = spec.header_mark ~= nil or spec.header_title ~= nil
    local function replaces(): boolean
        local r = spec.replaces_content
        if type(r) == "function" then return r() end
        return r ~= false
    end
    function c.shows_header(): boolean return has_header and replaces() and c.expanded() end
    local function mark_size(): number
        return if spec.header_mark_size then spec.header_mark_size() else 20 * c.metrics().factor
    end
    local function header_gap(): number return 12 * c.metrics().factor end
    local function header_font(): { [string]: any }
        local size = c.metrics().font_label
        return {
            font = typography.technical(),
            size = size,
            weight = typography.weight_label,
            tracking = typography.label_tracking,
        }
    end
    local function mark_room(): number return if spec.header_mark then mark_size() + header_gap() else 0 end
    local function header_width(): number
        local f = header_font()
        return mark_room() + g.text_width { text = header_title(), font = f.font, size = f.size, weight = f.weight, tracking = f.tracking }
    end
    -- A header keeps its own margins: the leading one follows the mark, so
    -- the glyph is concentric with the cap, and the name keeps the full one.
    local function leading_inset(): number
        return if c.shows_header() then (c.metrics().cell_height - mark_size()) / 2 else leading()
    end
    local function trailing_inset(): number
        return if c.shows_header() then 16 * c.metrics().factor else trailing()
    end

    -- An open cell does not narrow: it keeps the width it had when it opened
    -- for as long as the header shows, the header in the middle of it. A
    -- cell narrower than its header still grows to it.
    local held = g.signal(0)
    local function rest_width(): number
        local natural = math.max(c.min_width(), spec.content_width() + leading() + trailing())
        local max = c.max_width()
        return if max > 0 then math.min(natural, max) else natural
    end
    g.watch(function() return c.open.value end, function(open: boolean)
        if open and g.untracked(function() return held.value end) == 0 then held.value = g.untracked(rest_width) end
    end)
    g.watch(c.shows_header, function(showing: boolean)
        if not showing then held.value = 0 end
    end)

    function c.contracted_width(): number
        if not c.shows_header() then return rest_width() end
        local natural = math.max(c.min_width(), header_width() + leading_inset() + trailing_inset(), held.value)
        local max = c.max_width()
        return if max > 0 then math.min(natural, max) else natural
    end

    function c.contracted_height(): number
        return if spec.body_height then spec.body_height() else c.metrics().cell_height
    end

    -- ---- Visibility -------------------------------------------------------

    c.visibility = visibility.new(function()
        local rule = c.block().visibility or {}
        local grammar = registry.grammar_of(c.domain)
        return {
            type = spec.fixed_visibility or rule.type or "always",
            enter = rule.enter or grammar.enter,
            exit = rule.exit or grammar.exit,
            confirm = rule.confirm or grammar.confirm,
            dwell = rule.dwell or grammar.dwell,
        }
    end, function()
        return if spec.condition then spec.condition() else 0
    end)

    -- In focus mode (core/focus_mode.luau) a cell speaks only when it is
    -- asked for, or when what it says cannot wait (a critical
    -- notification: the kind's `speaks_in_focus`). One on a
    -- membrane goes quiet once the membrane has folded, so it is seen
    -- folding away with it; one in a floating tissue, which has no fold,
    -- leaves at once, the way it always leaves.
    function c.speaks_in_focus(): boolean
        if c.open.value or c.visibility.invoked() then return true end
        return spec.speaks_in_focus ~= nil and spec.speaks_in_focus() == true
    end
    local function hushed(): boolean
        return if c.floating then focus_mode.active() else focus_mode.settled()
    end
    function c.shown(): boolean
        if not c.visibility.shown() then return false end
        -- A cell with nothing at all to show is absent, even one that is
        -- always there (the kind's `empty`: a tray with no item). Open, it
        -- stays until it is closed.
        if spec.empty ~= nil and spec.empty() == true and not c.open.value then return false end
        return not hushed() or c.speaks_in_focus()
    end

    -- Interaction suspends disappearance; an open cell is interacted with
    -- wherever the pointer is.
    -- A cell with nothing left to say is no longer held by the pointer:
    -- dismissing the last notification with the pointer still on it left an
    -- empty pill there until the hand moved (Cell.engaging).
    g.effect(function()
        local engaging = spec.engaging == nil or spec.engaging() == true
        c.visibility.set_interacting(((c.hovered.value or touched.value) and engaging) or c.open.value)
    end)

    local function claims(): boolean
        return spec.claims_focus == nil or spec.claims_focus() == true
    end
    function c.claims(): boolean return claims() end

    -- One cell open at a time: opening this one closes whatever was open.
    -- What is only shown under the pointer claims nothing, until it is
    -- asked for.
    c.focus_id = focus.offer(c)
    -- Let go with its tissue's list, not only with the load: a cell taken
    -- out of a band while the shell runs is no longer one to open.
    g.cleanup(function() focus.withdraw(c) end)
    g.watch(function() return c.open.value and claims() end, function(claiming: boolean)
        if claiming then
            focus.opened(c)
        elseif g.untracked(function() return c.open.value end) then
            focus.released(c)
        end
    end)
    -- Heard as well as seen, when it was asked for: a body that opened
    -- because the pointer brushed it has not been, and stays silent.
    local was_open = false
    g.watch(function() return c.open.value end, function(open: boolean)
        local changed = open ~= was_open
        was_open = open
        if changed and c.has_panel and g.untracked(claims) then require("services/sounds").cell(open) end
    end)
    g.watch(function() return c.open.value end, function(open: boolean)
        if open then return end
        focus.released(c)
        -- A cell there only while it is asked for goes when it is closed,
        -- however it was closed: the press that shut it, or the capture it
        -- set off, is also the answer to "do you still want this?". Left
        -- asked for, the next call to it closed a cell already shut.
        local leaves = spec.leaves_on_close
        if type(leaves) == "function" then leaves = g.untracked(leaves) end
        -- Stepping aside for a dialog is not leaving.
        if g.untracked(c.visibility.invoked) and leaves ~= false and not c.aside then
            c.visibility.set_invoked(false)
        end
    end)

    -- A cell that goes while it is open closes on the way out, and one that
    -- held the attention gives it back.
    g.watch(function() return c.shown() end, function(shown: boolean)
        if shown then return end
        if c.open.value then c.open.value = false end
        focus.released(c)
    end)

    -- Who keeps their place when the tissue runs short: an open cell, then
    -- one that is here because something is happening, then the rest.
    function c.precedence(): number
        if c.open.value then return 2 end
        if c.busy.value or c.visibility.type() == "conditional" then return 1 end
        return 0
    end

    function c.withdrawal(): number
        local w = spec.withdrawal
        if type(w) == "function" then return w() end
        return w or 0
    end

    -- ---- Surfaces -----------------------------------------------------------

    -- How far what it opened reaches past it on the side it opens, while
    -- it is out: a floating tissue is centred on all of it.
    function c.reach(): number return 0 end
    local interactive = if spec.interactive ~= nil then spec.interactive else c.has_panel

    -- A cell that answers the pointer says so before it is pressed, in the
    -- light: the glass lifts a step and the rim catches more of it.
    local function lit(): boolean
        return interactive and c.hovered.value and not c.open.value
    end

    local function opacity(): number return config.get("cell.opacity", 0.72) end

    -- How far into alert it is, 0 to 1 (the alert glow).
    local function alarm(): number
        if spec.alarm then return spec.alarm() end
        return if spec.outline and spec.outline() then 1 else 0
    end

    -- Where in the cell's own frame its panel hangs from, nil for the middle.
    local function anchor(): number?
        return if spec.panel and spec.panel.anchor then spec.panel.anchor() else nil
    end

    -- ---- Expansion ----------------------------------------------------------
    --
    -- The panel buds out of the cell (Akusen, 2026-10-28; Genoma PRD §8.2):
    -- it leaves from the middle of the cell's edge that faces away from the
    -- screen, joined to it by a neck that narrows and parts, and settles a
    -- gap away, on the line the windows begin on. A corner cell keeps its
    -- edge and the panel opens inward; a centred one opens from both sides.
    -- Closing takes it back the same way, quicker. Its content enters once
    -- the shape is at size and leaves before it.
    local function panel_node(place: { [string]: any }): any
        local p = spec.panel
        local down = c.edge ~= "bottom"
        local function pad(): number return 10 * c.metrics().factor end
        -- A panel others budded out of goes after them.
        local last = p.satellites ~= nil
        local function curve(): string
            if c.open.value then return "bud" end
            return if last then "retract_last" else "retract"
        end

        -- Where it stands from the cell's left.
        local function panel_x(): number
            local origin = place.origin()
            -- Centred on what it hangs from, but never past the edge
            -- the cell stands against.
            local at = anchor()
            if at then
                local x = at - p.width() / 2
                if origin == "start" then return math.max(0, x) end
                if origin == "end" then return math.min(place.width() - p.width(), x) end
                return x
            end
            local lead = if p.lead then p.lead() else 0
            if origin == "end" then return place.width() - p.width() end
            if origin == "centre" then return (place.width() - p.width() + lead) / 2 end
            return lead
        end
        -- Its left edge on the screen: what buds out of it beside it can
        -- tell whether it would leave the screen there (the clock's sides).
        function c.panel_left(): number
            return (if place.screen_x then place.screen_x() else 0) + panel_x()
        end

        -- Still drawn while it is taken back.
        function c.reach(): number
            if not panel_out.value then return 0 end
            return place.gap() + p.height() + (if p.beyond then p.beyond() else 0)
        end

        local panel: { [any]: any } = {
            name = registry.name_of(c.domain),
            role = "group",
            overlay = true,
            attach = if down then "below" else "above",
            present = function() return panel_out.value end,
            width = p.width,
            height = p.height,
            -- What hangs to the panel's left (settings' column of
            -- categories) is kept on the screen with it: from a cell at the
            -- start the panel moves right by all of it, centred by half.
            offset_x = panel_x,
            -- On the cell's edge while shut: it leaves from there, so as it
            -- grows it never crosses the cells beside it in the row.
            offset_y = function()
                if not c.open.value then return 0 end
                return if down then place.gap() else -place.gap()
            end,
            radius = function() return if p.radius then p.radius() else c.metrics().radius_panel end,
            growth = function() return if c.open.value then 1 else 0 end,
            -- The neck: soft and wide as it leaves, gone once it is out.
            bud = function() return if c.open.value then 0 else c.metrics().cell_height end,
            blur = performance.blurred,
            fill = function() return colour.alpha(theme.cell(), opacity()) end,
            -- A panel with an outline of its own: a critical notification's
            -- body is as urgent as its title.
            rim_top = function() return (p.outline and p.outline()) or theme.rim() end,
            rim_bottom = function() return (p.outline and p.outline()) or theme.line() end,
            -- Nothing under the shape hears the pointer: a press on the panel
            -- is not a press on the cell it came from, nor is a click, which
            -- would otherwise reach the cell and close it.
            on_press = function() end,
            on_hover = function(on: boolean) if on then c.touch("panel") else c.untouch("panel") end end,
            on_move = function() c.touch("panel") end,
            on_click = function() end,
            transition = {
                offset_y = curve,
                growth = curve,
                bud = curve,
                offset_x = "reflow",
                width = "reflow",
                height = "reflow",
            },
            g.box {
                overlay = true,
                width = function() return math.max(0, p.width() - pad() * 2) end,
                height = function() return math.max(0, p.height() - pad() * 2) end,
                align = "center",
                justify = "center",
                opacity = function() return if c.open.value then 1 else 0 end,
                transition = {
                    opacity = function() return if c.open.value then "content_enter" else "content_leave" end,
                },
                p.content(),
            },
            light.pointer {
                width = p.width,
                height = p.height,
                radius = function() return if p.radius then p.radius() else c.metrics().radius_panel end,
                factor = function() return c.metrics().factor end,
                lit = function() return c.open.value and touched.value end,
            },
        }
        if p.satellites then
            for _, satellite in p.satellites() do table.insert(panel, satellite) end
        end
        light.inner(panel, function() return c.metrics().factor end)
        light.shadow(panel, function() return c.metrics().factor end, function() return c.open.value end)
        return g.capsule(panel)
    end

    -- The header, staggered after the content leaves rather than crossed
    -- through it: two strings dissolving through each other read as overlap.
    local function header_node(place: { [string]: any }): any
        local function room(): number return place.width() - leading_inset() - trailing_inset() end
        local function named(): boolean return room() >= header_width() - 0.5 end
        local function slack(): number
            return if held.value > 0 and named() then math.max(0, (room() - header_width()) / 2) else 0
        end
        local f = header_font
        local header: { [any]: any } = {
            overlay = true,
            attach = "corner",
            width = place.width,
            height = function() return c.contracted_height() end,
            present = c.shows_header,
            opacity = function() return if c.shows_header() then 1 else 0 end,
            -- In after the content has left; out at once, before the content
            -- comes back, so the two never cross (Akusen, 2026-10-29).
            transition = { opacity = function() return if c.shows_header() then "header" else "content_leave" end },
        }
        if spec.header_mark then table.insert(header, g.box {
                overlay = true,
                attach = "corner",
                width = mark_size,
                height = mark_size,
                -- Against the leading cap when the name is beside it, in the
                -- middle of the cell when it is alone.
                offset_x = function()
                    if named() then return leading_inset() + slack() end
                    return math.max(0, (place.width() - mark_size()) / 2)
                end,
                offset_y = function() return (c.contracted_height() - mark_size()) / 2 end,
                spec.header_mark(mark_size),
            })
        end
        table.insert(header, g.box {
                overlay = true,
                attach = "corner",
                present = named,
                offset_x = function() return leading_inset() + slack() + mark_room() end,
                height = function() return c.contracted_height() end,
                align = "center",
                g.text {
                    color = theme.text,
                    font = function() return f().font end,
                    size = function() return f().size end,
                    weight = function() return f().weight end,
                    tracking = function() return f().tracking end,
                    text = header_title,
                },
        })
        return g.box(header)
    end

    -- A cell born in the middle of the screen grows into place
    -- (Cell.qml, growsOnArrival): there is nowhere for it to grow *from*,
    -- so the growth is the arrival itself, in both measures, from the
    -- middle of where it will be, and its content enters once it is at
    -- size. It leaves the way it came, shrinking about its centre as it
    -- fades, over the closing time. Width and height, never a scale.
    -- "" at rest; "start", "growing", "leaving".
    local arrival = g.signal("")
    local arrived = false
    -- The shell arriving (structure/arrival.luau): a cell built then waits,
    -- unseen and a little smaller, and grows into place in its turn, as one
    -- that arrives does; it leaves as it always did.
    local greeted = g.signal(not arrival_mod.arriving())
    local greeting = g.signal(false)
    function c.greeted(): boolean return greeted.value end
    function c.arrive()
        arrived = true
        arrival.value = "start"
    end

    local function emergence(): number
        local a = arrival.value
        return if a == "start" or a == "leaving" or not greeted.value then 0.82 else 1
    end
    -- How long it takes to go once it starts: its arrival backwards, after
    -- its content, for one that grew into place.
    function c.departure(): number
        if not arrived then return timing.seconds.reflow end
        return timing.seconds.content_fade / 2 + math.max(timing.seconds.open, timing.seconds.reflow)
    end
    -- Built by the tissue, which knows where the cell goes: `place` has
    -- x(), y(), width() (granted), placed(), radius(), origin() (the side
    -- the cell was born from) and gap() (how far its panel hangs).
    function c.node(place: { [string]: any }): any
        -- What the content may occupy: the granted width inside the cell's
        -- own padding. An elastic content ends in an ellipsis there.
        function c.room(): number return math.max(0, place.width() - leading() - trailing()) end
        -- The side it was born from ("start", "centre", "end"): what it opens
        -- leans away from the edge it stands against.
        function c.origin(): string return place.origin() end
        -- The pill's corner, as the tissue rounds it.
        function c.corner(): number return place.radius() end

        -- Where it stood when it began to go: a floating tissue's thickness
        -- is its visible cells', so a cell no longer placed was re-placed
        -- toward the tissue's top and shrank upward. It shrinks where it
        -- stood instead.
        local frozen = g.signal(nil :: { x: number, y: number, width: number, height: number }?)
        local function px(): number local f = frozen.value return if f then f.x else place.x() end
        local function py(): number local f = frozen.value return if f then f.y else place.y() end
        local function pw(): number local f = frozen.value return if f then f.width else place.width() end
        local function ph(): number local f = frozen.value return if f then f.height else c.contracted_height() end
        -- The last place it held while placed: the place changes in the same
        -- turn the cell stops being placed, before anything hears of it.
        local held_place = { x = 0, y = 0, width = 0, height = 0 }
        if c.floating then
            g.effect(function()
                if not place.placed() then return end
                held_place = { x = place.x(), y = place.y(), width = place.width(), height = c.contracted_height() }
            end)
        end
        local function width(): number return pw() * emergence() end
        local function height(): number return ph() * emergence() end
        local function shaping(): string
            local a = arrival.value
            if not greeted.value then return "instant" end
            if greeting.value then return "open_flat" end
            if a == "start" then return "instant" end
            if a == "growing" then return if spec.lands then timing.motion("land", "open_flat") else "open_flat" end
            if a == "leaving" then return "depart" end
            return "reflow"
        end
        -- Where it is, once it has arrived: making room for a neighbour,
        -- a cell settles into its new place on a firm spring rather than
        -- easing (core/timing.luau, motion). Its size still only reflows.
        local function placing(): string
            if arrival.value == "" then return timing.motion("settle", "reflow") end
            return shaping()
        end
        local function growing(): boolean
            local a = arrival.value
            return a == "start" or a == "growing" or not greeted.value or greeting.value
        end
        -- Going, a cell that grew into place lets its content go first, as
        -- it let it come last.
        local function going(): boolean return arrived and not place.placed() end
        local function content_timing(): string
            if going() then return "content_leave" end
            if arrived or c.shows_header() then return "content_fade" end
            return "content_return"
        end

        -- Still drawn while it fades out: present until the fade is over,
        -- and opaque until what it withdraws has gone home.
        local present = g.signal(true)
        local been_placed = false
        -- False until it is first placed, as the opacity was: starting at
        -- true it went 1, 0, 1 in one moment, and the fade, retargeted to
        -- where it began before it had moved, stayed at 0 (every summoned
        -- cell with a panel came up invisible).
        local staying = g.signal(false)
        g.watch(function() return place.placed() end, function(placed: boolean)
            c.placed.value = placed
            if placed then
                frozen.value = nil
                present.value = true
                staying.value = true
                been_placed = true
                if g.untracked(function() return arrival.value end) == "start" then
                    g.after(0, function()
                        arrival.value = "growing"
                        g.after(timing.seconds.open, function()
                            if g.untracked(function() return arrival.value end) == "growing" then arrival.value = "" end
                        end)
                    end)
                end
            else
                if arrived and been_placed then frozen.value = held_place end
                g.after(c.withdrawal(), function()
                    if not g.untracked(place.placed) then
                        staying.value = false
                        -- Leaving is for one that was there: the watch also
                        -- answers at its birth, before it is first placed.
                        if arrived and been_placed then arrival.value = "leaving" end
                    end
                end)
                g.after(c.withdrawal() + c.departure(), function()
                    if not g.untracked(place.placed) then present.value = false end
                end)
            end
        end)

        -- Still on screen, fading or withdrawing included.
        function c.drawn(): boolean return present.value end

        if not g.untracked(function() return greeted.value end) then
            arrival_mod.wait {
                output = c.output or "",
                x = place.screen_x or place.x,
                y = place.screen_y or place.y,
                placed = place.placed,
                greet = function()
                    g.batch(function()
                        greeted.value = true
                        greeting.value = true
                    end)
                    g.after(timing.seconds.open, function() greeting.value = false end)
                end,
            }
        end

        local node: { [any]: any } = {
            name = registry.name_of(c.domain),
            description = spec.says,
            expanded = if c.has_panel then function() return c.open.value end else nil,
            role = if interactive then "button" else "group",
            overlay = true,
            attach = "corner",
            offset_x = function() return px() + (pw() - width()) / 2 end,
            offset_y = function() return py() + (ph() - height()) / 2 end,
            width = width,
            height = height,
            radius = function() return if spec.radius then spec.radius() else place.radius() end,
            present = function() return present.value end,
            opacity = function()
                if not greeted.value then return 0 end
                return if place.placed() or staying.value then 1 else 0
            end,
            blur = performance.blurred,
            fill = function()
                local base = if lit() then theme.lift(theme.cell(), 0.05) else theme.cell()
                return colour.alpha(base, opacity())
            end,
            -- Urgency is an outline, never a fill: the rim, in its colour,
            -- all round.
            rim_top = function()
                local o = spec.outline and spec.outline()
                if o then return o end
                return if lit() then theme.lift(theme.rim(), 0.10) else theme.rim()
            end,
            rim_bottom = function()
                local o = spec.outline and spec.outline()
                if o then return o end
                return if lit() then theme.lift(theme.line(), 0.06) else theme.line()
            end,
            on_hover = function(on: boolean)
                c.hovered.value = on
                require("structure/depth").cell_hovered(c, on)
                if on then c.touch("cell") else c.untouch("cell") end
            end,
            on_move = function() c.touch("cell") end,
            on_wheel = spec.on_wheel,
            on_swipe = spec.on_swipe,
            drag_threshold = if spec.on_swipe then 8 else nil,
            -- A finger has one button: held still, it does what the middle
            -- one does.
            on_long_press = if spec.on_middle then function() spec.on_middle() end else nil,
            -- While it is open it has the attention: a press on anything but
            -- itself and what it opened closes it, and so does Escape.
            catch = function()
                if spec.passes_presses then return false end
                return (c.open.value and claims()) or focus.is(c)
            end,
            on_outside = function() focus.dismiss() end,
            on_key = function(name: string, text: string?, mods: any) focus.key(name, text, mods) end,
            -- The left button presses; the middle one is the cell's to give a
            -- meaning to, and the right one has none yet.
            on_click = function(button: number)
                if button == 274 then
                    if spec.on_middle then spec.on_middle() end
                    return
                end
                if button ~= 272 then return end
                if spec.on_click then
                    spec.on_click()
                elseif c.has_panel then
                    c.open.value = not c.open.value
                end
            end,
            transition = {
                offset_x = placing,
                offset_y = placing,
                width = shaping,
                height = shaping,
                opacity = function() return if arrival.value == "leaving" then "depart_fade" else "fade" end,
                fill = "colour",
                rim_top = "colour",
                rim_bottom = "colour",
            },
            -- The content, inset by the cell's own padding, never clipped.
            g.box {
                overlay = true,
                attach = "corner",
                width = place.width,
                height = function() return c.contracted_height() end,
                padding_left = leading,
                padding_right = trailing,
                direction = "row",
                align = "center",
                justify = "start",
                -- Away for as long as the header is there, closing included:
                -- the header waits for the composition to go, and content
                -- back before it went crossed it.
                -- And, for a cell growing into place, until it is at size.
                opacity = function() return if c.shows_header() or growing() or going() then 0 else 1 end,
                -- One table: a second `transition` key would replace the first.
                transition = {
                    width = "reflow",
                    opacity = content_timing,
                },
                spec.contracted(),
            },
        }
        light.inner(node, function() return c.metrics().factor end)
        light.glow(node, alarm, function() return spec.outline and spec.outline() end, function() return c.metrics().factor end)
        -- Appended rather than listed: a child that is nil in the middle of
        -- the list would end it, and every child after it with it.
        if has_header then table.insert(node, header_node(place)) end
        -- The light at the pointer, over what the pill holds and under what
        -- it opens.
        table.insert(node, light.pointer {
            width = width,
            height = height,
            radius = function() return if spec.radius then spec.radius() else place.radius() end,
            factor = function() return c.metrics().factor end,
            lit = function() return c.hovered.value end,
        })
        if spec.around then table.insert(node, spec.around()) end
        if c.has_panel then
            -- The thread to what it opened, from the middle of the cell's
            -- edge, where the bud left it.
            table.insert(node, thread.new {
                vertical = true,
                overlay = true,
                attach = if c.edge ~= "bottom" then "below-center" else "above-center",
                offset_x = function()
                    local at = anchor()
                    return if at then at - place.width() / 2 else 0
                end,
                present = function() return panel_out.value end,
                length = function() return place.gap() end,
                reversed = c.edge == "bottom",
                shown = function() return c.open.value end,
                timing = function() return "thread" end,
                closing = function() return if spec.panel.satellites then "thread_close_last" else "thread_close" end,
            })
            table.insert(node, panel_node(place))
        end
        return g.capsule(node)
    end

    return c
end

return M
