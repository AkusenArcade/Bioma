--!strict
-- The devices nearby, and what moves between them and this machine, in
-- LocalSend's protocol (services/nearby.luau). See docs/design/CELLS.md §25.
--
-- At rest a glyph for each device (a phone, a computer), so the width is
-- the count, and while bytes move the download's thread beside them, as
-- fast as they come. Files dropped on it go to the one device there, or,
-- with several, wait in the opened panel for a device to be chosen. A
-- transfer coming in opens the cell by itself as a question, on the
-- focused monitor's cell when it has one: ACCEPT or DECLINE, and closing
-- it is no. A device that wants its PIN before it takes anything is asked
-- about in the same place, and closing that cancels what was being sent.
-- Opened, each device on its row (a drop on the row sends to it)
-- and each transfer with its progress, CANCEL while it runs and OPEN once
-- received.
local g = require("@genoma")
local colour = require("core/colour")
local metrics_mod = require("core/metrics")
local theme = require("core/theme")
local typography = require("core/typography")
local nearby = require("services/nearby")
local compositor = require("services/compositor")
local files = require("services/files")
local proxy = require("services/proxy")
local choice = require("components/choice")
local field = require("components/field")
local switch = require("components/switch")
local rate_thread = require("components/rate_thread")

-- The monitors a nearby cell is placed on: a question opens on the focused
-- monitor's, else on the first's.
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

return {
    new = function(cell: any)
        nearby.start()

        local function m(): any return cell.metrics() end
        local function f(): number return m().factor end
        local function glyph(): number return 18 * f() end
        local function glyph_gap(): number return 6 * f() end
        local function thread_width(): number return 44 * f() end
        local function spacing(): number return 10 * f() end
        local function panel_width(): number return 380 * f() end
        local function inner(): number return panel_width() - 20 * f() - 12 * f() end
        local function row_height(): number return 52 * f() end
        local function error_height(): number return 20 * f() end
        local function question_height(): number return 104 * f() end
        local function pin_height(): number return 146 * f() end
        local function field_height(): number return 34 * f() end
        local function note_height(): number return 30 * f() end
        local function actions_width(): number return 100 * f() end

        -- Files dropped with no one device to take them: they wait for one.
        local pending = g.signal({} :: { string })
        local refused = g.signal("")
        local over_device = g.signal("")
        local over_cell = g.signal(false)

        local function devices(): { any } return nearby.devices() end
        local function count(): number return math.max(1, #devices()) end
        local function moving(): boolean return nearby.moving() end

        local function send(id: string, paths: { string })
            local _, why = nearby.send(id, paths)
            refused.value = why or ""
            pending.value = {}
        end
        local function dropped(paths: { string })
            if #paths == 0 then return end
            local list = g.untracked(devices)
            if #list == 1 then
                send(list[1].id, paths)
            else
                pending.value = paths
                refused.value = ""
                cell.open.value = true
            end
        end

        -- ---- Held while open; a question opens it, closing it says no ----

        local here = cell.output or ""
        local counted = false
        local function count_here(placed: boolean)
            if placed == counted then return end
            counted = placed
            local on = table.clone(g.untracked(function() return placed_on.value end))
            on[here] = math.max(0, (on[here] or 0) + (if placed then 1 else -1))
            placed_on.value = on
        end
        g.watch(function() return cell.placed.value end, count_here)
        g.cleanup(function() count_here(false) end)

        local holding = false
        local opened_for = 0
        local pin_opened_for = 0
        g.watch(function() return cell.open.value end, function(open: boolean)
            if open ~= holding then
                holding = open
                nearby.hold(open)
            end
            if open then return end
            pending.value = {}
            refused.value = ""
            local asked = g.untracked(nearby.asking)
            if asked and asked.id == opened_for then nearby.answer(asked.id, false) end
            opened_for = 0
            local wanted = g.untracked(nearby.wanting)
            if wanted and wanted.id == pin_opened_for then nearby.cancel(wanted.id) end
            pin_opened_for = 0
        end)
        g.cleanup(function()
            if holding then nearby.hold(false) end
        end)
        local shown_question = 0
        g.effect(function()
            local asked = nearby.asking()
            if not asked or asked.id == shown_question or not cell.placed.value then return end
            if home_of(compositor.focused_output()) ~= here then return end
            g.untracked(function()
                shown_question = asked.id
                opened_for = asked.id
                cell.open.value = true
            end)
        end)

        local shown_pin = 0
        g.effect(function()
            local wanted = nearby.wanting()
            -- Asked again after a wrong one, it is a question again.
            if not wanted then shown_pin = 0 return end
            if wanted.id == shown_pin or not cell.placed.value then return end
            if home_of(compositor.focused_output()) ~= here then return end
            g.untracked(function()
                shown_pin = wanted.id
                pin_opened_for = wanted.id
                cell.open.value = true
            end)
        end)

        -- ---- Glyphs ----

        -- Lit in the primary's light, muted once its transfer ended, and in
        -- the text's own light while files are held over it.
        local function device_glyph(kind: () -> string, size: () -> number, lit: () -> boolean, over: (() -> boolean)?): any
            local function top(): string
                if over and over() then return theme.text() end
                return if lit() then theme.gradient_top(theme.primary()) else theme.text_muted()
            end
            local function bottom(): string
                if over and over() then return theme.text() end
                return if lit() then theme.gradient_bottom(theme.primary()) else theme.text_muted()
            end
            return g.icon {
                width = size,
                height = size,
                icon = function() return nearby.glyph_of(kind()) end,
                gradient_top = top,
                gradient_bottom = bottom,
            }
        end
        local function mark(size: () -> number): any
            return device_glyph(function() return "mobile" end, size, function() return true end)
        end

        -- ---- The question ----

        local function asked(): any return nearby.asking() end
        local function question(): string
            local t = asked()
            if not t then return "" end
            local n = #t.files
            return t.peer.alias .. " wants to send " .. (if n == 1 then "a file." else tostring(n) .. " files.")
        end
        local function question_meta(): string
            local t = asked()
            if not t then return "" end
            local first = nearby.what(t)
            return string.upper(first) .. " · " .. nearby.bytes(t.total)
        end
        local function question_block(): any
            return g.box {
                present = function() return asked() ~= nil end,
                width = inner,
                height = question_height,
                direction = "column",
                align = "start",
                padding_x = function() return 10 * f() end,
                padding_y = function() return 10 * f() end,
                gap = function() return 4 * f() end,
                g.text {
                    text = question,
                    color = theme.text,
                    font = typography.expressive,
                    size = function() return math.floor(15 * f() + 0.5) end,
                    max_width = function() return inner() - 20 * f() end,
                    ellipsize = "end",
                },
                g.text {
                    text = question_meta,
                    color = theme.text_muted,
                    font = typography.technical,
                    size = function() return m().font_meta end,
                    weight = typography.weight_secondary,
                    tracking = typography.label_tracking,
                    max_width = function() return inner() - 20 * f() end,
                    ellipsize = "middle",
                },
                g.box { width = 1, height = function() return 14 * f() end },
                g.box {
                    width = function() return inner() - 20 * f() end,
                    direction = "row",
                    justify = "end",
                    gap = function() return 8 * f() end,
                    choice.new { label = "Decline", metrics = m, on_click = function()
                        local t = g.untracked(asked)
                        if t then nearby.answer(t.id, false) end
                    end },
                    choice.new { label = "Accept", kind = "primary", metrics = m, on_click = function()
                        local t = g.untracked(asked)
                        if t then
                            opened_for = 0
                            nearby.answer(t.id, true)
                        end
                    end },
                },
            }
        end

        -- ---- The PIN the other device asks for ----

        local pin_text = g.signal("")
        local remember = g.signal(true)
        local function wanted(): any return nearby.wanting() end
        local function wrong(): string
            local x = wanted()
            return if x then (x.error:gsub("^%l", string.upper)) else ""
        end
        local function give_pin()
            local x = g.untracked(wanted)
            local pin = g.untracked(function() return pin_text.value end)
            if x and pin ~= "" then nearby.pin(x.id, pin, g.untracked(function() return remember.value end)) end
        end
        local pin_node, pin_field = field.new {
            text = pin_text,
            name = "PIN",
            placeholder = "PIN",
            width = function() return inner() - 52 * f() end,
            font = typography.technical,
            size = function() return m().font_secondary end,
            weight = typography.weight_label,
            tabular = true,
            taking = function() return cell.open.value and wanted() ~= nil end,
            on_submit = give_pin,
        }
        -- Another question, or the same after a wrong one: typed anew.
        g.watch(function()
            local x = wanted()
            return if x then tostring(x.id) .. x.error else ""
        end, function() pin_field.set("") end)
        local function pin_block(): any
            local function edge(): string return if wrong() ~= "" then theme.alert() else theme.primary() end
            return g.box {
                present = function() return wanted() ~= nil end,
                width = inner,
                height = pin_height,
                direction = "column",
                align = "start",
                padding_x = function() return 10 * f() end,
                padding_y = function() return 10 * f() end,
                gap = function() return 4 * f() end,
                g.text {
                    text = function()
                        local x = wanted()
                        return if x then x.peer.alias .. " asks for its PIN." else ""
                    end,
                    color = theme.text,
                    font = typography.expressive,
                    size = function() return math.floor(15 * f() + 0.5) end,
                    max_width = function() return inner() - 20 * f() end,
                    ellipsize = "end",
                },
                g.text {
                    text = function()
                        local x = wanted()
                        if not x then return "" end
                        return if x.error ~= "" then string.upper(wrong()) else string.upper(nearby.what(x)) .. " · " .. nearby.bytes(x.total)
                    end,
                    color = function() return if wrong() ~= "" then theme.alert() else theme.text_muted() end,
                    font = typography.technical,
                    size = function() return m().font_meta end,
                    weight = typography.weight_secondary,
                    tracking = typography.label_tracking,
                    max_width = function() return inner() - 20 * f() end,
                    ellipsize = "middle",
                },
                g.box { width = 1, height = function() return 2 * f() end },
                g.capsule {
                    width = function() return inner() - 20 * f() end,
                    height = field_height,
                    radius = function() return metrics_mod.radius_for(field_height(), m()) end,
                    stroke = 1.5,
                    rim_top = edge,
                    rim_bottom = edge,
                    fill = "#00000000",
                    direction = "row",
                    align = "center",
                    justify = "start",
                    padding_x = function() return 16 * f() end,
                    on_click = function() end,
                    pin_node,
                },
                g.box { width = 1, height = function() return 2 * f() end },
                g.box {
                    width = function() return inner() - 20 * f() end,
                    direction = "row",
                    align = "center",
                    gap = function() return 8 * f() end,
                    switch.new {
                        name = "Remember this device's PIN",
                        factor = f,
                        on = function() return remember.value end,
                        on_toggle = function(on: boolean) remember.value = on end,
                    },
                    g.text {
                        text = "REMEMBER",
                        color = theme.text_muted,
                        font = typography.technical,
                        size = function() return m().font_meta end,
                        tracking = typography.label_tracking,
                    },
                    g.box { grow = 1 },
                    choice.new { label = "Cancel", metrics = m, on_click = function()
                        local x = g.untracked(wanted)
                        if x then nearby.cancel(x.id) end
                    end },
                    choice.new { label = "Send", kind = "primary", metrics = m, on_click = give_pin },
                },
            }
        end

        -- ---- A device ----

        local function device_row(item: () -> any): any
            local function d(): any return item() end
            local function meta(): string
                local parts = {}
                if (d().model or "") ~= "" then table.insert(parts, string.upper(d().model)) end
                table.insert(parts, nearby.kind_words(d().type))
                return table.concat(parts, " · ")
            end
            local function over(): boolean return over_device.value == d().id end
            return g.capsule {
                width = inner,
                height = row_height,
                radius = function() return metrics_mod.inner_radius(m().radius_panel, 16 * f()) end,
                fill = function() return if over() then colour.alpha(theme.primary(), 0.12) else "#00000000" end,
                rim_top = function() return if over() then theme.primary() else "#00000000" end,
                rim_bottom = function() return if over() then theme.primary() else "#00000000" end,
                on_drop_hover = function(on: boolean)
                    local id = g.untracked(d).id
                    if on then
                        over_device.value = id
                    elseif g.untracked(function() return over_device.value end) == id then
                        over_device.value = ""
                    end
                end,
                on_drop = function(dropped_here: any)
                    over_device.value = ""
                    send(g.untracked(d).id, dropped_here.files or {})
                end,
                g.box {
                    overlay = true,
                    attach = "corner",
                    offset_x = function() return 10 * f() end,
                    offset_y = function() return (row_height() - 20 * f()) / 2 end,
                    device_glyph(function() return d().type end, function() return 20 * f() end, function() return true end),
                },
                g.text {
                    overlay = true,
                    attach = "corner",
                    offset_x = function() return 42 * f() end,
                    offset_y = function() return 8 * f() end,
                    text = function() return d().alias end,
                    color = theme.text,
                    font = typography.expressive,
                    size = function() return math.floor(14 * f() + 0.5) end,
                    max_width = function() return inner() - 42 * f() - actions_width() end,
                    ellipsize = "end",
                },
                g.text {
                    overlay = true,
                    attach = "corner",
                    offset_x = function() return 42 * f() end,
                    offset_y = function() return row_height() - 8 * f() - 14 * f() end,
                    text = meta,
                    color = theme.text_muted,
                    font = typography.technical,
                    size = function() return m().font_meta end,
                    weight = typography.weight_secondary,
                    max_width = function() return inner() - 42 * f() - actions_width() end,
                    ellipsize = "end",
                },
                -- Files waiting for a device: this one.
                g.box {
                    overlay = true,
                    attach = "corner",
                    present = function() return #pending.value > 0 end,
                    offset_x = function() return inner() - actions_width() - 8 * f() end,
                    offset_y = function() return (row_height() - 26 * f()) / 2 end,
                    width = actions_width,
                    direction = "row",
                    justify = "end",
                    choice.new { metrics = m, label = "Send", kind = "primary", on_click = function()
                        send(g.untracked(d).id, g.untracked(function() return pending.value end))
                    end },
                },
            }
        end

        -- ---- A transfer ----

        local function transfer_row(item: () -> any): any
            local function t(): any return item() end
            local function meta(): string
                local x = t()
                local way = (if x.outgoing then "TO " else "FROM ") .. string.upper(x.peer.alias)
                local s = x.stage
                if s == "moving" then
                    local share = if x.total > 0 then math.floor(x.moved / x.total * 100) else 0
                    local parts = { way, tostring(share) .. "%" }
                    if x.rate > 0 then table.insert(parts, nearby.bytes(x.rate) .. "/S") end
                    return table.concat(parts, " · ")
                end
                local words = ({
                    asking = "ASKING", waiting = "WAITING FOR AN ANSWER", pin = "WAITING FOR ITS PIN", done = "DONE", declined = "DECLINED",
                    busy = "BUSY WITH ANOTHER", cancelled = "CANCELLED", failed = "FAILED",
                } :: { [string]: string })[s] or string.upper(s)
                return way .. " · " .. words
            end
            local function meta_width(): number
                return g.text_width { text = meta(), font = typography.technical(), size = m().font_meta,
                    weight = typography.weight_secondary, tabular = true }
            end
            local function problem(): string
                local x = t()
                local why = if x.stage == "failed" or (x.stage == "cancelled" and x.error ~= "") then x.error else ""
                return (why:gsub("^%l", string.upper))
            end
            local function received(): string
                local x = t()
                if x.outgoing or x.stage ~= "done" then return "" end
                for _, file in x.files do
                    if file.path then return file.path end
                end
                return ""
            end
            return g.box {
                width = inner,
                height = function() return row_height() + (if problem() ~= "" then error_height() else 0) end,
                transition = { height = "transition" },
                g.box {
                    overlay = true,
                    attach = "corner",
                    offset_x = function() return 10 * f() end,
                    offset_y = function() return (row_height() - 20 * f()) / 2 end,
                    device_glyph(function() return t().peer.type end, function() return 20 * f() end,
                        function() return not t().over end),
                },
                g.text {
                    overlay = true,
                    attach = "corner",
                    offset_x = function() return 42 * f() end,
                    offset_y = function() return 8 * f() end,
                    text = function() return nearby.what(t()) end,
                    color = theme.text,
                    font = typography.expressive,
                    size = function() return math.floor(14 * f() + 0.5) end,
                    max_width = function() return inner() - 42 * f() - actions_width() end,
                    ellipsize = "middle",
                },
                g.box {
                    overlay = true,
                    attach = "corner",
                    offset_x = function() return 42 * f() end,
                    offset_y = function() return row_height() - 8 * f() - 14 * f() end,
                    width = function() return inner() - 42 * f() - actions_width() end,
                    height = function() return 14 * f() end,
                    direction = "row",
                    align = "center",
                    gap = function() return 10 * f() end,
                    g.text {
                        text = meta,
                        color = theme.text_muted,
                        font = typography.technical,
                        size = function() return m().font_meta end,
                        weight = typography.weight_secondary,
                        tabular = true,
                        max_width = function() return inner() - 42 * f() - actions_width() end,
                        ellipsize = "end",
                    },
                    g.box {
                        present = function() return t().stage == "moving" end,
                        rate_thread.new {
                            width = function() return math.max(0, inner() - 42 * f() - actions_width() - 10 * f() - meta_width()) end,
                            rate = function() return t().rate end,
                            factor = f,
                        },
                    },
                },
                g.box {
                    overlay = true,
                    attach = "corner",
                    offset_x = function() return inner() - actions_width() - 8 * f() end,
                    offset_y = function() return (row_height() - 26 * f()) / 2 end,
                    width = actions_width,
                    direction = "row",
                    justify = "end",
                    g.box {
                        present = function() return not t().over and t().stage ~= "asking" end,
                        choice.new { metrics = m, label = "Cancel", on_click = function() nearby.cancel(g.untracked(t).id) end },
                    },
                    g.box {
                        present = function() return received() ~= "" end,
                        choice.new { metrics = m, label = "Open", on_click = function()
                            files.reveal(g.untracked(received), g.untracked(proxy.environment))
                            cell.open.value = false
                        end },
                    },
                },
                g.box {
                    overlay = true,
                    attach = "corner",
                    present = function() return problem() ~= "" end,
                    offset_x = function() return 42 * f() end,
                    offset_y = function() return row_height() - 2 * f() end,
                    direction = "row",
                    align = "center",
                    gap = function() return 8 * f() end,
                    g.icon {
                        width = function() return 14 * f() end,
                        height = function() return 14 * f() end,
                        icon = "error",
                        gradient_top = theme.alert,
                        gradient_bottom = theme.alert,
                    },
                    g.text {
                        text = problem,
                        color = theme.alert,
                        font = typography.expressive,
                        size = function() return m().font_secondary end,
                        max_width = function() return inner() - 64 * f() end,
                        ellipsize = "end",
                    },
                },
            }
        end

        -- The transfers shown: all but those asked about above.
        local function shown_transfers(): { any }
            local out = {}
            local pin = wanted()
            for _, x in nearby.transfers() do
                if x.stage ~= "asking" and not (pin and pin.id == x.id) then table.insert(out, x) end
            end
            return out
        end

        local function note(): string
            if nearby.error() ~= "" then return nearby.error() end
            if refused.value ~= "" then return refused.value end
            local waiting = #pending.value
            if waiting > 0 and #devices() == 0 then return "No device nearby. LocalSend has to be open on it." end
            if waiting > 0 then return "Choose where the " .. (if waiting == 1 then "file goes." else tostring(waiting) .. " files go.") end
            if #devices() == 0 then return "No device nearby. LocalSend has to be open on it." end
            return "Drop files on a device to send them."
        end
        local function note_alert(): boolean return nearby.error() ~= "" or refused.value ~= "" end

        local function content_height(): number
            local h = 0
            if asked() then h += question_height() end
            if wanted() then h += pin_height() end
            h += #devices() * row_height()
            for _, x in shown_transfers() do
                h += row_height()
                if x.stage == "failed" or (x.stage == "cancelled" and x.error ~= "") then h += error_height() end
            end
            return h + note_height()
        end

        local function content(): any
            return g.capsule {
                width = function() return panel_width() - 20 * f() end,
                height = function() return content_height() + 12 * f() end,
                radius = function() return metrics_mod.inner_radius(m().radius_panel, 10 * f()) end,
                fill = function() return colour.alpha(theme.lift(theme.background(), -0.01), 0.8) end,
                rim_top = "#00000000",
                rim_bottom = "#00000000",
                transition = { height = "transition" },
                g.box {
                    overlay = true,
                    attach = "corner",
                    offset_x = function() return 6 * f() end,
                    offset_y = function() return 6 * f() end,
                    width = inner,
                    direction = "column",
                    align = "start",
                    question_block(),
                    pin_block(),
                    g.each {
                        direction = "column",
                        items = devices,
                        key = function(d: any) return d.id end,
                        row = device_row,
                    },
                    g.each {
                        direction = "column",
                        items = shown_transfers,
                        key = function(x: any) return x.id end,
                        row = transfer_row,
                    },
                    g.box {
                        width = inner,
                        height = note_height,
                        padding_x = function() return 10 * f() end,
                        align = "center",
                        direction = "row",
                        g.text {
                            text = note,
                            color = function() return if note_alert() then theme.alert() else theme.text_muted() end,
                            font = typography.expressive,
                            size = function() return m().font_secondary end,
                            max_width = function() return inner() - 20 * f() end,
                            ellipsize = "end",
                        },
                    },
                },
            }
        end

        -- Muted with nobody nearby: the cell shown always (its rest) is
        -- the domain's form, and nothing is there to send to.
        local function lit(): boolean return #nearby.devices() > 0 or #nearby.transfers() > 0 end

        return {
            panel = {
                width = panel_width,
                height = function() return content_height() + 12 * f() + 20 * f() end,
                content = content,
            },
            -- One device a round cell; more, or bytes moving, a pill.
            padding_leading = function() return (if count() > 1 or moving() then 12 else 11) * f() end,
            padding_trailing = function() return (if moving() then 16 elseif count() > 1 then 12 else 11) * f() end,
            condition = function() return if #nearby.devices() > 0 or #nearby.transfers() > 0 then 1 else 0 end,
            content_width = function()
                return count() * glyph() + (count() - 1) * glyph_gap() + (if moving() then spacing() + thread_width() else 0)
            end,
            on_key = function(name: string, typed: string?, mods: { [string]: boolean }): boolean
                -- Escape is the cell's: it closes, and closing cancels.
                if name == "Escape" or g.untracked(wanted) == nil then return false end
                return pin_field.key(name, typed, mods)
            end,
            header_title = "NEARBY",
            header_mark_size = glyph,
            header_mark = mark,
            contracted = function()
                return g.box {
                    direction = "row",
                    align = "center",
                    gap = spacing,
                    on_drop_hover = function(on: boolean) over_cell.value = on end,
                    on_drop = function(d: any)
                        over_cell.value = false
                        dropped(d.files or {})
                    end,
                    g.each {
                        direction = "row",
                        align = "center",
                        gap = glyph_gap,
                        items = function()
                            local out = {}
                            local list = devices()
                            if #list == 0 then
                                -- A transfer with nobody listed: its device.
                                local x = nearby.transfers()[1]
                                table.insert(out, { key = "t", type = if x then x.peer.type else "mobile" })
                            end
                            for _, d in list do table.insert(out, { key = d.id, type = d.type }) end
                            return out
                        end,
                        key = function(d: any) return d.key end,
                        row = function(d: () -> any)
                            return device_glyph(function() return d().type end, glyph, lit,
                                function() return over_cell.value end)
                        end,
                    },
                    g.box {
                        present = moving,
                        rate_thread.new {
                            width = thread_width,
                            rate = nearby.rate,
                            factor = f,
                            running = function() return cell.placed.value and moving() end,
                        },
                    },
                }
            end,
        }
    end,
}
