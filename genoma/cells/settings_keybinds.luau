--!strict
-- Settings → Keybinds (cells/settings/SettingsKeybinds.qml at 11bb81e):
-- the keys, added, edited and removed.
--
-- Four lists in one well: the essentials, what a person has to know to move
-- about; the favourites, starred by hand on any row; the functions without
-- keys, when there are any; and every bind the compositor reads, in the
-- order it reads them (services/keybinds_rows.luau). A row is what the bind
-- does and the keys that do it, as keycaps (services/keybinds.luau speaks
-- each compositor's files). A bind it reads but Bioma cannot rewrite
-- (Hyprland's own, in its Lua) is listed without the pencil and the trash.
-- A search looks through all of them at once.
--
-- A combination is recorded by pressing it, not by typing it: the pencil
-- turns the keycaps into a field that listens, and the next key pressed with
-- its modifiers is the new combination, written as soon as it is pressed. So
-- is a mouse button or a step of the wheel, anywhere on the page, while a
-- modifier is held: without one the mouse is only the hand on the page.
-- While the field listens the compositor's own shortcuts stand aside, or
-- pressing a combination that is taken would do what it is taken for. A
-- taken combination is refused where it was pressed: the field and the foot
-- say what has it and what it would be left with, its row turns to the
-- alert colour (a press on the foot goes there), and REPLACE gives the
-- combination all the same. Escape leaves the bind as it was.
--
-- A function never goes with its keys (Akusen, 2026-12-30): one that loses
-- its only combination, taken by another or removed here, stays, saying
-- which keys it had and what has them now, until it is given others or
-- removed in its turn. One that has another combination keeps that alone.
--
-- A new shortcut starts from what it does: the dashed chip opens a picker
-- on a thread (the cells first, then the compositor's own actions, then the
-- applications it spawns, and last whatever was typed, as a command). What
-- is chosen is there at once, without keys and listening for them: Escape
-- leaves it so, to be given keys later. The star on a choice puts it among
-- the favourites and leaves the picker open, to make a list of functions
-- first and find them keys after.
local g = require("@genoma")
local colour = require("core/colour")
local metrics_mod = require("core/metrics")
local paths = require("core/paths")
local theme = require("core/theme")
local typography = require("core/typography")
local page = require("components/page")
local hint_mod = require("components/hint")
local field_mod = require("components/field")
local thread_mod = require("components/thread")
local keybinds = require("services/keybinds")
local functions = require("services/keybinds_rows")
local compositor = require("services/compositor")
local apps = require("core/apps")
local registry = require("cells/registry")

local M = {}

local CLEAR = "#00000000"

-- niri names keys by their keysym at the first level, so `Mod+Shift+1`,
-- never `Mod+Shift+exclam`: the digit row and the punctuation are read by
-- where they are (the xkb keycode), letters and named keys by their name.
local BY_POSITION = {
    [10] = "1", [11] = "2", [12] = "3", [13] = "4", [14] = "5", [15] = "6", [16] = "7", [17] = "8", [18] = "9", [19] = "0",
    [20] = "Minus", [21] = "Equal", [34] = "BracketLeft", [35] = "BracketRight", [47] = "Semicolon", [48] = "Apostrophe",
    [49] = "Grave", [51] = "Backslash", [59] = "Comma", [60] = "Period", [61] = "Slash", [94] = "Less",
}
local NAMED = {
    space = "Space", Return = "Return", KP_Enter = "KP_Enter", Escape = "Escape", Tab = "Tab", ISO_Left_Tab = "Tab",
    BackSpace = "BackSpace", Delete = "Delete", Insert = "Insert", Home = "Home", End = "End",
    Prior = "Page_Up", Page_Up = "Page_Up", Next = "Page_Down", Page_Down = "Page_Down",
    Up = "Up", Down = "Down", Left = "Left", Right = "Right", Print = "Print", Pause = "Pause", Menu = "Menu",
}
local MODIFIERS = {
    Super_L = "Mod", Super_R = "Mod", Meta_L = "Mod", Meta_R = "Mod", Control_L = "Ctrl", Control_R = "Ctrl",
    Alt_L = "Alt", Alt_R = "Alt", Shift_L = "Shift", Shift_R = "Shift", ISO_Level3_Shift = "", Hyper_L = "", Hyper_R = "",
}

-- The mouse's buttons and the wheel, by the evdev code and niri's names.
local BUTTONS = {
    [272] = "MouseLeft", [273] = "MouseRight", [274] = "MouseMiddle",
    [275] = "MouseBack", [278] = "MouseBack", [276] = "MouseForward", [277] = "MouseForward",
}

local function key_name(name: string, code: number): string
    local by = BY_POSITION[code]
    if by then return by end
    local named = NAMED[name]
    if named then return named end
    -- A multimedia key by xkb's name, which every compositor reads. Genoma up
    -- to 0.1.55 gives the C header's, XF86XK_Calculator, which none does.
    if string.match(name, "^XF86") then return (string.gsub(name, "^XF86XK_", "XF86")) end
    if string.match(name, "^F%d+$") then return name end
    if string.match(name, "^%a$") then return string.upper(name) end
    return ""
end

-- `t`: metrics(), width(), height(), keyed(handler).
function M.new(t: { [string]: any }): any
    local p = page.new(t)
    local f = p.factor
    local function m(): any return t.metrics() end
    local function width(): number return t.width() end
    local function list_row(): number return 38 * f() end
    local function picker_row(): number return 36 * f() end
    local function picker_width(): number return 220 * f() end
    local function field_width(): number return 230 * f() end
    local function field_height(): number return 30 * f() end
    local function chip_height(): number return 26 * f() end
    local function footer_height(): number return 44 * f() end
    local function slot_width(): number return 28 * f() end
    local function header_row(): number return 26 * f() end
    local function heading_height(): number return 32 * f() end

    -- ---- What is being done ------------------------------------------------

    -- The row whose keys are being recorded, by id; "new" for a function
    -- that has keys already and is being given more, kept in `adding`.
    local recording = g.signal("")
    local adding = g.signal(nil :: any)
    -- What the field has heard so far: the modifiers held now, and the last
    -- combination refused, with what it belongs to.
    local held = g.signal({} :: { string })
    local refused = g.signal("")
    local refused_by = g.signal(nil :: any)
    local picking = g.signal(false)
    local searching = g.signal(false)
    local hovered_file = g.signal("")
    local function listening(): boolean return recording.value ~= "" end

    local search_text = g.signal("")
    local search_node, search = field_mod.new {
        text = search_text,
        width = function() return width() - 140 * f() end,
        font = typography.expressive,
        size = function() return m().font_secondary end,
        placeholder = "Search shortcuts",
        taking = function() return searching.value end,
    }
    local filter_text = g.signal("")
    local filter_node, filter = field_mod.new {
        text = filter_text,
        width = function() return picker_width() - 12 * f() - 28 * f() end,
        font = typography.expressive,
        size = function() return m().font_secondary end,
        placeholder = "What should it do?",
        taking = function() return picking.value end,
    }

    -- What the search asks for. Words that are all names of keys are a
    -- combination, and find the binds that use every one of them; anything
    -- else is looked for in what the bind does.
    local words = g.computed(function(): { string }
        local out = {}
        for w in string.gmatch(string.lower(search_text.value), "[^%s%+]+") do
            if w == "mod" or w == "win" or w == "meta" then w = "super" elseif w == "control" then w = "ctrl" end
            table.insert(out, w)
        end
        return out
    end)
    -- The rows that answer the search, the ones without keys before the rest.
    local found = g.computed(function(): { any }
        local lists, ws = functions.rows(), words.value
        if #ws == 0 then return {} end
        local list, seen = {}, {} :: { [string]: boolean }
        for _, section in { "essentials", "favourites", "unbound" } do
            for _, r in lists[section] do
                if not r.bind and not seen[r.does] then
                    seen[r.does] = true
                    table.insert(list, r)
                end
            end
        end
        for _, r in lists.all do table.insert(list, r) end
        local names: { [string]: boolean } = {}
        for _, r in list do for _, c in r.caps do names[string.lower(c)] = true end end
        local combination = true
        for _, w in ws do if not names[w] then combination = false end end
        local out = {}
        for _, r in list do
            local caps = {}
            for _, c in r.caps do table.insert(caps, string.lower(c)) end
            local label = string.lower(r.label .. " " .. (if r.bind then r.bind.label else ""))
            local ok = true
            for _, w in ws do
                local in_caps = table.find(caps, w) ~= nil
                if combination then ok = ok and in_caps
                else ok = ok and (in_caps or string.find(label, w, 1, true) ~= nil) end
            end
            if ok then table.insert(out, r) end
        end
        return out
    end)
    -- What the well shows: the headings (and the line that says how to have
    -- favourites) between the rows, or a search's rows alone.
    local rows = g.computed(function(): { any }
        local out = {}
        local a = adding.value
        if a then
            table.insert(out, { id = "new", section = "all", does = a.does, label = a.label, caps = {}, shadowed = false, fixed = false, file = "", kept = a })
        end
        if #words.value > 0 then
            for _, r in found.value do table.insert(out, r) end
            return out
        end
        local lists = functions.rows()
        local all = out
        out = {}
        local function section(heading: string, list: { any }, note: string?)
            if #list == 0 and not note then return end
            table.insert(out, { id = "heading " .. heading, heading = heading })
            if #list == 0 then table.insert(out, { id = "note " .. heading, note = note }) end
            for _, r in list do table.insert(out, r) end
        end
        for _, r in lists.all do table.insert(all, r) end
        if #all == 0 then return {} end
        section("ESSENTIALS", lists.essentials)
        section("FAVOURITES", lists.favourites, "The star on a row keeps it here")
        section("WITHOUT KEYS", lists.unbound)
        section("EVERY SHORTCUT", all)
        return out
    end)
    local function height_of(r: any): number return if r.heading then heading_height() else list_row() end
    local scroll_offset = g.signal(0)
    local function content_height(): number
        local h = 0
        for _, r in rows.value do h += height_of(r) end
        return h
    end
    local function well_height(): number return t.height() - footer_height() - m().field_height - 10 * f() end
    local function max_offset(): number return math.max(0, content_height() - (well_height() - 12 * f())) end
    -- The first row that is so, brought into the middle of the well.
    local function reveal(is: (any) -> boolean)
        g.untracked(function()
            local y = 0
            for _, r in rows.value do
                if is(r) then
                    scroll_offset.value = math.clamp(y - (well_height() - list_row()) / 2, 0, max_offset())
                    return
                end
                y += height_of(r)
            end
        end)
    end

    local function row_of(id: string): any
        for _, r in g.untracked(function() return rows.value end) do
            if r.id == id then return r end
        end
        return nil
    end
    local function stop()
        recording.value = ""
        adding.value = nil
        held.value = {}
        refused.value = ""
        refused_by.value = nil
    end
    local function listen(id: string)
        searching.value = false
        recording.value = id
        held.value = {}
        refused.value = ""
        refused_by.value = nil
    end
    local function edit(r: any)
        picking.value = false
        adding.value = nil
        listen(r.id)
    end
    -- A bind loses its keys and leaves its function; a function without
    -- keys goes.
    local function drop(r: any)
        stop()
        if r.bind then
            functions.losing({ r.bind })
            keybinds.remove(r.bind)
        elseif r.id ~= "new" and not r.essential then
            functions.forget(r.does)
        end
    end

    -- The combination refused, given all the same: what had it loses it.
    local function replace()
        local combination = g.untracked(function() return refused.value end)
        local r = row_of(g.untracked(function() return recording.value end))
        if combination == "" or not r or g.untracked(keybinds.busy) then return end
        functions.losing(g.untracked(function() return keybinds.takers(combination, if r.bind then r.bind.id else nil) end))
        if r.bind then
            keybinds.replace(combination, r.bind, nil)
        else
            keybinds.replace(combination, nil, { action = { raw = r.kept.raw }, title = r.kept.title })
        end
        stop()
    end

    -- What the one that has the refused combination would be left with.
    local function left_with(): string
        local loser = refused_by.value
        if not loser then return "" end
        for _, b in keybinds.binds() do
            if b.does == loser.does and b.norm ~= loser.norm and not b.shadowed then return "keeps " .. table.concat(b.caps, " ") end
        end
        return "is left without keys"
    end

    -- A combination heard in full: refused if it is taken by anything but
    -- the bind being edited, and written otherwise.
    local function heard(combination: string)
        local r = row_of(g.untracked(function() return recording.value end))
        if not r then return end
        local taken = g.untracked(function() return keybinds.owner(combination, if r.bind then r.bind.id else nil) end)
        if taken then
            refused_by.value = taken
            refused.value = combination
            held.value = {}
            return
        end
        if r.bind then
            keybinds.rekey(r.bind, combination)
        else
            keybinds.add(combination, { raw = r.kept.raw }, r.kept.title)
        end
        stop()
    end

    -- ---- The mouse, while the field listens -------------------------------------

    local function mods_now(): { string }
        local mods = g.untracked(g.modifiers)
        local out = {}
        if mods.logo then table.insert(out, "Mod") end
        if mods.ctrl then table.insert(out, "Ctrl") end
        if mods.alt then table.insert(out, "Alt") end
        if mods.shift then table.insert(out, "Shift") end
        return out
    end
    -- A press that was a combination is not also a press of what it is over
    -- (the cross under the pointer would remove the bind).
    local swallowed = false
    local function pressed(button: number)
        swallowed = false
        if not g.untracked(listening) then return end
        local name = BUTTONS[button]
        local list = mods_now()
        if not name or #list == 0 then return end
        swallowed = true
        table.insert(list, name)
        heard(table.concat(list, "+"))
    end
    local function wheeled(dx: number, dy: number, steps: boolean): boolean
        if not steps or not g.untracked(listening) then return false end
        local list = mods_now()
        if #list == 0 then return false end
        -- With Shift held, Genoma turns the wheel's steps sideways.
        if dy == 0 and table.find(list, "Shift") then dx, dy = 0, dx end
        local name = if dy < 0 then "WheelScrollUp" elseif dy > 0 then "WheelScrollDown"
            elseif dx < 0 then "WheelScrollLeft" elseif dx > 0 then "WheelScrollRight" else ""
        if name ~= "" then
            table.insert(list, name)
            heard(table.concat(list, "+"))
        end
        return true
    end
    -- What the field shows held is what is held: a modifier let go leaves it.
    g.effect(function()
        if not listening() then return end
        local mods = g.modifiers()
        local list = {}
        if mods.logo then table.insert(list, "Mod") end
        if mods.ctrl then table.insert(list, "Ctrl") end
        if mods.alt then table.insert(list, "Alt") end
        if mods.shift then table.insert(list, "Shift") end
        local caps = {}
        if #list > 0 then
            caps = keybinds.keycaps(table.concat(list, "+") .. "+")
            table.remove(caps)
        end
        g.untracked(function() held.value = caps end)
    end)

    -- ---- The picker's choices --------------------------------------------------

    -- Through `scripts/ipc`, which reaches the shell on either runtime.
    local function shell_call(args: { string }): { name: string, args: { string } }
        local out = { paths.root .. "/scripts/ipc" }
        for _, a in args do table.insert(out, a) end
        return { name = "spawn", args = out }
    end
    local choices = g.computed(function(): { any }
        local wanted = string.lower(string.match(filter_text.value, "^%s*(.-)%s*$") or "")
        local function keep(label: string): boolean return wanted == "" or string.find(string.lower(label), wanted, 1, true) ~= nil end
        local out = {}
        for _, pair in registry.catalogue do
            local label = pair[2]
            if keep(label) then
                table.insert(out, { group = "CELLS", label = label, title = "Bioma: " .. string.lower(label),
                    action = shell_call({ "cell", "toggle", pair[1] }) })
            end
        end
        if keep("Timer: start or pause") then
            table.insert(out, { group = "CELLS", label = "Timer: start or pause", title = "Bioma: timer", action = shell_call({ "timer", "toggle" }) })
        end
        if keep("Performance mode: on or off") then
            table.insert(out, { group = "CELLS", label = "Performance mode: on or off", title = "Bioma: performance mode",
                action = shell_call({ "performance", "toggle" }) })
        end
        if keep("Focus mode: on or off") then
            table.insert(out, { group = "CELLS", label = "Focus mode: on or off", title = "Bioma: focus mode",
                action = shell_call({ "focus", "toggle" }) })
        end
        if keep("Night light: on or off") then
            table.insert(out, { group = "CELLS", label = "Night light: on or off", title = "Bioma: night light",
                action = shell_call({ "nightlight", "toggle" }) })
        end
        if keep("Draw on the screen") then
            table.insert(out, { group = "CELLS", label = "Draw on the screen", title = "Bioma: draw on the screen",
                action = shell_call({ "present", "draw" }) })
        end
        if compositor.can_light_pointer() and keep("Light the pointer") then
            table.insert(out, { group = "CELLS", label = "Light the pointer", title = "Bioma: light the pointer",
                action = shell_call({ "present", "pointer" }) })
        end
        for _, name in keybinds.actions() do
            local label = keybinds.humanize(name)
            if keep(label) then table.insert(out, { group = keybinds.group, label = label, title = "", action = { name = name, args = {} } }) end
        end
        -- The applications, spawned by the compositor itself, by name.
        local seen: { [string]: boolean } = {}
        local listed = {}
        for _, e in apps.entries() do
            local name = if e.name ~= "" then e.name else e.id
            if not seen[e.id] and keep(name) then
                local action = keybinds.spawn_of(e)
                if action then
                    seen[e.id] = true
                    table.insert(listed, { group = "APPS", label = name, title = "Open " .. name, action = action })
                end
            end
        end
        table.sort(listed, function(a: any, b: any) return string.lower(a.label) < string.lower(b.label) end)
        for _, c in listed do table.insert(out, c) end
        -- Anything typed is also a command, run through the shell: last,
        -- so Enter still takes a name that matched.
        local typed = string.match(filter_text.value, "^%s*(.-)%s*$") or ""
        if typed ~= "" then
            table.insert(out, { group = "COMMAND", label = "Run " .. typed, title = "Run " .. typed,
                action = { name = "spawn-sh", args = { typed } } })
        end
        return out
    end)
    -- The function just chosen, until its row is there to listen.
    local wanted = ""
    local function pick(on: boolean)
        stop()
        wanted = ""
        searching.value = false
        picking.value = on
        if not on then return end
        keybinds.ask_actions()
        filter.set("")
    end
    -- Where a function without keys is listed: its own list, or the
    -- essentials or the favourites it is one of.
    local function find_wanted()
        if wanted == "" then return end
        for _, r in g.untracked(function() return rows.value end) do
            if r.does == wanted and not r.bind and not r.heading then
                wanted = ""
                listen(r.id)
                reveal(function(o: any) return o.id == r.id end)
                return
            end
        end
    end
    g.watch(function() return rows.value end, find_wanted)
    local function choose(choice: any)
        local k = functions.new(choice)
        if not k then return end
        picking.value = false
        search.set("")
        local has = false
        for _, b in g.untracked(keybinds.binds) do if b.does == k.does then has = true end end
        if has then
            adding.value = k
            listen("new")
            reveal(function(r: any) return r.id == "new" end)
        else
            wanted = k.does
            functions.keep(k)
            find_wanted()
        end
    end

    -- ---- The keys ----------------------------------------------------------------

    t.keyed(function(name: string, typed: string?, mods: { [string]: any }): boolean
        if g.untracked(listening) then
            local function held_mods(): { string }
                local out = {}
                if mods.logo then table.insert(out, "Mod") end
                if mods.ctrl then table.insert(out, "Ctrl") end
                if mods.alt then table.insert(out, "Alt") end
                if mods.shift then table.insert(out, "Shift") end
                return out
            end
            local own = MODIFIERS[name]
            if own ~= nil then
                -- Its own flag is not yet in the modifiers on the press that
                -- sets it.
                local list = held_mods()
                if own ~= "" and not table.find(list, own) then table.insert(list, own) end
                local caps = keybinds.keycaps(table.concat(list, "+") .. "+")
                table.remove(caps)
                held.value = caps
                return true
            end
            local list = held_mods()
            if name == "Escape" and #list == 0 then
                stop()
                return true
            end
            local key = key_name(name, mods.code or 0)
            if key ~= "" then
                table.insert(list, key)
                heard(table.concat(list, "+"))
            end
            return true
        end
        if g.untracked(function() return picking.value end) then
            if name == "Escape" then
                picking.value = false
                return true
            end
            if name == "Return" or name == "KP_Enter" then
                local first = g.untracked(function() return choices.value end)[1]
                if first then choose(first) end
                return true
            end
            return filter.key(name, typed, mods)
        end
        if g.untracked(function() return searching.value end) then
            -- Escape empties the search first and gives the keyboard back
            -- second.
            if name == "Escape" then
                if g.untracked(function() return search_text.value end) ~= "" then search.set("") else searching.value = false end
                return true
            end
            return search.key(name, typed, mods)
        end
        return false
    end)

    -- ---- Shapes ------------------------------------------------------------------

    local function meta(text: string | () -> string, color: any): any
        return g.text {
            text = text,
            color = color,
            font = typography.technical,
            size = function() return m().font_meta end,
            tracking = typography.label_tracking,
        }
    end

    -- A star: in the primary once it is one, faint until the hand is near.
    local function star(on: () -> boolean, near: () -> boolean, press: () -> (), of: () -> string): any
        local over = g.signal(false)
        return g.box {
            role = "button",
            name = function() return (if on() then "Unstar " else "Favourite ") .. of() end,
            checked = on,
            width = function() return 22 * f() end,
            height = list_row,
            align = "center",
            justify = "center",
            on_hover = function(h: boolean) over.value = h end,
            on_click = press,
            opacity = function() return if on() or over.value or near() then 1 else theme.tool_rest end,
            transition = { opacity = "fade" },
            g.icon {
                width = function() return 13 * f() end,
                height = function() return 13 * f() end,
                icon = function() return if on() then "star-filled" else "star" end,
                color = function() return if on() then theme.primary() elseif over.value then theme.text() else theme.text_faint() end,
            },
            hint_mod.new {
                text = function() return if on() then "Unstar" else "Favourite" end,
                over = function() return over.value end,
                factor = f,
            },
        }
    end

    local function row(r: () -> any): any
        local first = g.untracked(r)
        if first.heading then
            return g.box {
                width = function() return width() - 24 * f() end,
                height = heading_height,
                direction = "row",
                align = "center",
                padding_left = function() return 10 * f() end,
                on_wheel = wheeled,
                meta(first.heading, theme.text_faint),
            }
        end
        if first.note then
            return g.box {
                width = function() return width() - 24 * f() end,
                height = list_row,
                align = "center",
                direction = "row",
                padding_left = function() return 10 * f() end,
                on_wheel = wheeled,
                g.text {
                    text = first.note,
                    color = theme.text_faint,
                    font = typography.expressive,
                    size = function() return m().font_secondary end,
                },
            }
        end
        local hovered = g.signal(false)
        local slot_hovered = g.signal(false)
        local replace_hovered = g.signal(false)
        local function live(): boolean return recording.value == r().id end
        local function empty(): boolean return r().bind == nil end
        local function removable(): boolean 
            if empty() then return not r().essential and r().id ~= "new" end
            return not r().fixed
        end
        -- It would lose the combination being given to another.
        local function losing(): boolean
            local loser = refused_by.value
            return loser ~= nil and not empty() and r().bind.id == loser.id
        end
        local function refusing(): boolean return refused.value ~= "" and refused_by.value ~= nil and #held.value == 0 end
        return g.box {
            width = function() return width() - 24 * f() end,
            height = list_row,
            direction = "row",
            align = "center",
            padding_left = function() return 10 * f() end,
            gap = function() return 6 * f() end,
            -- Here too, inside the list, which would scroll.
            on_wheel = wheeled,
            on_hover = function(on: boolean)
                hovered.value = on
                if on then hovered_file.value = g.untracked(r).file or ""
                elseif g.untracked(function() return hovered_file.value end) == g.untracked(r).file then hovered_file.value = "" end
            end,
            g.text {
                text = function() return r().label end,
                -- Overridden by a bind read later: there, and faint.
                color = function()
                    if losing() then return theme.alert() end
                    return if r().shadowed or empty() then theme.text_faint() else theme.text()
                end,
                transition = { color = "colour" },
                font = typography.expressive,
                size = function() return m().font_secondary end,
                max_width = function() return width() * (if empty() then 0.36 else 0.42) end,
            },
            g.box { grow = 1 },
            -- The keys, as keycaps.
            g.each {
                present = function() return not live() end,
                direction = "row",
                gap = function() return 6 * f() end,
                items = function()
                    local out = {}
                    for i, c in r().caps do table.insert(out, { i = i, c = c }) end
                    return out
                end,
                key = function(c: any) return c.i .. c.c end,
                row = function(c: () -> any) return p.keycap(function() return c().c end, function() return r().shadowed end) end,
            },
            -- Without keys: which it had, and what has them now.
            g.text {
                present = function() return empty() and not live() end,
                text = function()
                    local was = r().was
                    if not was then return "NO KEYS" end
                    local said = "WAS " .. table.concat(keybinds.keycaps(was), " ")
                    local now = keybinds.owner(was)
                    return if now then said .. " · NOW " .. functions.name_of(now) else said
                end,
                color = theme.text_faint,
                font = typography.technical,
                size = function() return m().font_meta end,
                tracking = typography.label_tracking,
                max_width = function() return width() * 0.38 end,
            },
            -- Listening: the keycaps become a field.
            g.capsule {
                present = live,
                width = field_width,
                height = field_height,
                direction = "row",
                align = "center",
                padding_left = function() return 4 * f() end,
                gap = function() return 4 * f() end,
                radius = function() return metrics_mod.radius_for(field_height(), m()) end,
                fill = CLEAR,
                rim_top = function() return if refusing() then theme.alert() else theme.primary() end,
                rim_bottom = function() return if refusing() then theme.alert() else theme.primary() end,
                stroke = 1.5,
                transition = { rim_top = "transition", rim_bottom = "transition" },
                -- niri answers its own shortcuts before any surface hears
                -- them; while the field listens they stand aside for it.
                inhibit_shortcuts = live,
                g.each {
                    present = function() return #held.value > 0 end,
                    direction = "row",
                    gap = function() return 4 * f() end,
                    items = function()
                        local out = {}
                        for i, c in held.value do table.insert(out, { i = i, c = c }) end
                        return out
                    end,
                    key = function(c: any) return c.i .. c.c end,
                    row = function(c: () -> any)
                        return p.keycap(function() return c().c end, nil, function() return field_height() - 8 * f() end)
                    end,
                },
                g.box {
                    present = function() return #held.value == 0 end,
                    direction = "row",
                    align = "center",
                    padding_left = function() return 10 * f() end,
                    gap = function() return 3 * f() end,
                    g.text {
                        text = function()
                            if refusing() then
                                return "Taken by " .. functions.name_of(refused_by.value)
                            end
                            return "Press a combination…"
                        end,
                        color = function() return if refusing() then theme.alert() else theme.text_muted() end,
                        font = typography.expressive,
                        size = function() return m().font_secondary end,
                        max_width = function() return field_width() - 30 * f() end,
                    },
                    -- The caret: the field is listening. It does not blink.
                    g.capsule {
                        present = function() return not refusing() end,
                        width = 1,
                        height = function() return m().font_secondary + 2 * f() end,
                        crisp = true,
                        fill = theme.primary,
                        rim_top = CLEAR,
                        rim_bottom = CLEAR,
                    },
                },
            },
            -- Taken, and wanted here all the same.
            g.capsule {
                present = function() return live() and refusing() end,
                role = "button",
                name = "Replace",
                height = function() return 22 * f() end,
                padding_x = function() return 10 * f() end,
                align = "center",
                justify = "center",
                radius = function() return 11 * f() end,
                fill = function() return colour.alpha(theme.alert(), if replace_hovered.value then 0.24 else 0.12) end,
                rim_top = CLEAR,
                rim_bottom = CLEAR,
                transition = { fill = "colour" },
                on_hover = function(on: boolean) replace_hovered.value = on end,
                on_click = function()
                    if not swallowed then replace() end
                end,
                meta("REPLACE", theme.alert),
            },
            -- The trash, under the hand, as on the other pages' rows: the
            -- cross a listening field shows was the only way to remove a
            -- bind, and nobody looks for a removal behind a pencil
            -- (Akusen, 2026-11-03). It asks before it removes.
            -- On a bind it takes the keys and leaves the row; on a row without
            -- keys it takes the row.
            g.box {
                present = function() return not live() and removable() and not empty() end,
                p.remove(function()
                    if g.untracked(function() return picking.value end) or g.untracked(keybinds.busy) then return end
                    drop(g.untracked(r))
                end, function() return hovered.value end, "REMOVE KEYS?", function() return "the keys of " .. r().label end),
            },
            g.box {
                present = function() return not live() and removable() and empty() end,
                p.remove(function()
                    if g.untracked(function() return picking.value end) then return end
                    drop(g.untracked(r))
                end, function() return hovered.value end, "REMOVE ROW?", function() return r().label end),
            },
            g.box {
                present = function() return not live() and r().id ~= "new" end,
                star(function() return functions.is_favourite(r().does) end, function() return hovered.value end, function()
                    if swallowed or g.untracked(function() return picking.value end) then return end
                    functions.star(g.untracked(r).kept)
                end, function() return r().label end),
            },
            -- The pencil, or (listening) the cross that removes it.
            g.box {
                role = "button",
                name = function()
                    if not live() then return "Edit " .. r().label end
                    return if removable() then "Remove" else "Cancel"
                end,
                description = function() return if empty() then "No keys" else table.concat(r().caps, " ") end,
                disabled = function() return r().fixed == true end,
                width = slot_width,
                height = list_row,
                align = "center",
                justify = "center",
                on_hover = function(on: boolean) slot_hovered.value = on end,
                on_click = function()
                    if swallowed then return end
                    if g.untracked(function() return picking.value end) or g.untracked(keybinds.busy) then return end
                    if g.untracked(r).fixed then return end
                    if not g.untracked(live) then edit(g.untracked(r))
                    elseif not g.untracked(removable) then stop()
                    else drop(g.untracked(r)) end
                end,
                g.icon {
                    present = function() return not r().fixed end,
                    width = function() return (if live() then 10 else 13) * f() end,
                    height = function() return (if live() then 10 else 13) * f() end,
                    icon = function() return if live() then "close" else "edit" end,
                    color = function()
                        if slot_hovered.value or live() then return theme.text() end
                        return theme.text_faint()
                    end,
                },
                hint_mod.new {
                    text = function() return if live() then (if not removable() then "Cancel" else "Remove")
                            else "Edit" end,
                    over = function() return slot_hovered.value and not r().fixed end,
                    factor = f,
                },
            },
        }
    end

    -- ---- The list, in a well, scrolling --------------------------------------------

    local list_well = g.capsule {
        width = width,
        height = well_height,
        radius = function() return metrics_mod.inner_radius(m().radius_panel, 6 * f()) end,
        fill = function() return colour.alpha(theme.lift(theme.background(), -0.01), 0.8) end,
        rim_top = CLEAR,
        rim_bottom = CLEAR,
        -- Picking is about the picker; the list stays where it was, quieter.
        opacity = function() return if picking.value then 0.35 else 1 end,
        transition = { opacity = "transition" },
        g.box {
            overlay = true,
            attach = "corner",
            offset_x = function() return 6 * f() end,
            offset_y = function() return 6 * f() end,
            width = function() return width() - 12 * f() end,
            height = function() return well_height() - 12 * f() end,
            clip = true,
            scroll_y = function() return math.clamp(scroll_offset.value, 0, max_offset()) end,
            transition = { scroll_y = "reflow" },
            -- Genoma moves it: the wheel, a touchpad, a finger.
            scroll = "y",
            on_scroll = function(_: number, y: number) scroll_offset.value = y end,
            g.each {
                overlay = true,
                attach = "corner",
                direction = "column",
                height = content_height,
                items = function() return rows.value end,
                key = function(r: any) return r.id end,
                row = row,
            },
        },
        g.text {
            overlay = true,
            present = function() return #rows.value == 0 end,
            text = function() return if #words.value > 0 then "Nothing bound to that" else "Reading the configuration…" end,
            color = theme.text_faint,
            font = typography.expressive,
            size = function() return m().font_secondary end,
        },
    }

    -- ---- The search ------------------------------------------------------------------
    --
    -- The vitals search, the same object: a lens in the primary, no well of
    -- its own, and the count said in words on the other side.
    local search_row = g.box {
        role = "button",
        name = "Search shortcuts",
        width = width,
        height = function() return m().field_height end,
        direction = "row",
        align = "center",
        gap = function() return 10 * f() end,
        padding_left = function() return 6 * f() end,
        padding_right = function() return 6 * f() end,
        on_click = function()
            stop()
            picking.value = false
            searching.value = true
        end,
        g.icon {
            width = function() return 16 * f() end,
            height = function() return 16 * f() end,
            icon = "search",
            gradient_top = function() return theme.gradient_top(theme.primary()) end,
            gradient_bottom = function() return theme.gradient_bottom(theme.primary()) end,
        },
        g.box { grow = 1, search_node },
        g.text {
            text = function()
                return if #words.value == 0 then keybinds.count() .. " shortcuts" else #found.value .. " of " .. keybinds.count()
            end,
            color = theme.text_muted,
            font = typography.technical,
            size = function() return m().font_meta end,
            tracking = typography.label_tracking,
        },
    }

    -- ---- The foot of the page, and the picker hanging off it -----------------------

    local function short_path(path: string): string
        local home = g.env("HOME") or ""
        return if home ~= "" and string.sub(path, 1, #home) == home then "~" .. string.sub(path, #home + 1) else path
    end
    local function adder_width(): number
        return g.text_width { text = "+ SHORTCUT", font = typography.technical(), size = m().font_meta, tracking = typography.label_tracking } + 28 * f()
    end
    local function groups(): number
        local seen = {}
        for _, c in choices.value do if not table.find(seen, c.group) then table.insert(seen, c.group) end end
        return #seen
    end
    local function picker_height(): number
        return math.min(t.height() - footer_height() / 2 - chip_height() / 2,
            34 * f() + 12 * f() + math.max(1, #choices.value) * picker_row() + groups() * header_row() + 20 * f())
    end

    -- The choices with their group headings between, as one list.
    local picker_rows = g.computed(function(): { any }
        local out, last = {}, ""
        for i, c in choices.value do
            if c.group ~= last then
                table.insert(out, { key = "h" .. c.group, heading = c.group })
                last = c.group
            end
            table.insert(out, { key = c.group .. i .. c.label, choice = c })
        end
        return out
    end)
    local picker_offset = g.signal(0)
    local function picker_content(): number
        local h = 0
        for _, item in picker_rows.value do h += if item.heading then header_row() else picker_row() end
        return h
    end
    local function picker_max(): number
        return math.max(0, picker_content() - (picker_height() - 50 * f()))
    end
    g.watch(function() return filter_text.value end, function() picker_offset.value = 0 end)

    local function picker_item(item: () -> any): any
        local hovered = g.signal(false)
        if g.untracked(item).heading then
            return g.box {
                width = function() return picker_width() - 12 * f() end,
                height = header_row,
                align = "end",
                padding_left = function() return 8 * f() end,
                meta(function() return item().heading end, theme.text_faint),
            }
        end
        local kept = functions.new(g.untracked(item).choice)
        return g.box {
            role = "button",
            width = function() return picker_width() - 12 * f() end,
            height = picker_row,
            direction = "row",
            align = "center",
            padding_left = function() return 8 * f() end,
            on_hover = function(on: boolean) hovered.value = on end,
            on_click = function() choose(g.untracked(item).choice) end,
            padding_right = function() return 4 * f() end,
            g.text {
                text = function() return item().choice.label end,
                color = function() return if hovered.value then theme.primary() else theme.text() end,
                font = typography.expressive,
                size = function() return m().font_secondary end,
                max_width = function() return picker_width() - 52 * f() end,
            },
            g.box { grow = 1 },
            if kept then star(function() return functions.is_favourite(kept.does) end, function() return hovered.value end, function()
                functions.star(kept)
            end, function() return item().choice.label end) else nil,
        }
    end

    local picker = g.capsule {
        name = "picker",
        overlay = true,
        attach = "corner",
        raised = true,
        present = function() return picking.value end,
        offset_x = function() return adder_width() + m().gap end,
        -- It grows up from the chip it hangs from, as far as the page goes.
        offset_y = function() return chip_height() - picker_height() end,
        width = picker_width,
        height = picker_height,
        radius = function() return metrics_mod.inner_radius(m().radius_panel, 6 * f()) end,
        fill = function() return colour.alpha(theme.lift(theme.background(), -0.01), 0.95) end,
        rim_top = theme.line,
        rim_bottom = theme.line,
        on_press = function() end,
        on_click = function() end,
        g.capsule {
            overlay = true,
            attach = "corner",
            offset_x = function() return 6 * f() end,
            offset_y = function() return 6 * f() end,
            width = function() return picker_width() - 12 * f() end,
            height = function() return 34 * f() end,
            padding_x = function() return 14 * f() end,
            direction = "row",
            align = "center",
            radius = function() return metrics_mod.radius_for(34 * f(), m()) end,
            fill = CLEAR,
            rim_top = function() return if picking.value then theme.primary() else theme.control_edge() end,
            rim_bottom = function() return if picking.value then theme.primary() else theme.control_edge() end,
            filter_node,
        },
        g.box {
            overlay = true,
            attach = "corner",
            offset_x = function() return 6 * f() end,
            offset_y = function() return 6 * f() + 34 * f() + 4 * f() end,
            width = function() return picker_width() - 12 * f() end,
            height = function() return picker_height() - 50 * f() end,
            clip = true,
            scroll_y = function() return math.clamp(picker_offset.value, 0, picker_max()) end,
            transition = { scroll_y = "reflow" },
            scroll = "y",
            on_scroll = function(_: number, y: number) picker_offset.value = y end,
            g.each {
                overlay = true,
                attach = "corner",
                direction = "column",
                height = picker_content,
                items = function() return picker_rows.value end,
                key = function(item: any) return item.key end,
                row = picker_item,
            },
        },
    }

    local foot = g.box {
        width = width,
        height = footer_height,
        direction = "row",
        align = "center",
        gap = function() return 12 * f() end,
        g.capsule {
            role = "button",
            name = "Add a shortcut",
            expanded = function() return picking.value end,
            width = adder_width,
            height = chip_height,
            align = "center",
            justify = "center",
            radius = function() return metrics_mod.radius_for(chip_height(), m()) end,
            rim_top = function() return if picking.value then theme.primary() else colour.alpha(theme.line(), 0.7) end,
            rim_bottom = function() return if picking.value then theme.primary() else colour.alpha(theme.line(), 0.7) end,
            dash = 3,
            dash_gap = 3,
            on_click = function()
                if not g.untracked(keybinds.busy) then pick(not g.untracked(function() return picking.value end)) end
            end,
            meta("+ SHORTCUT", function() return if picking.value then theme.primary() else theme.text() end),
            picker,
        },
        thread_mod.new {
            vertical = false,
            overlay = true,
            attach = "corner",
            offset_x = adder_width,
            offset_y = function() return footer_height() / 2 - metrics_mod.node_size end,
            length = function() return m().gap end,
            shown = function() return picking.value end,
            timing = function() return "grow" end,
        },
        -- What is true right now, in one line: what niri refused, how to get
        -- out of the field, which file the row under the pointer lives in,
        -- or where all of this is written.
        g.box {
            grow = 1,
            justify = "end",
            role = "button",
            on_click = function()
                local loser = g.untracked(function() return refused_by.value end)
                if loser and not swallowed then reveal(function(r: any) return r.section == "all" and r.bind ~= nil and r.bind.id == loser.id end) end
            end,
            g.text {
                text = function()
                    if keybinds.error() ~= "" then return keybinds.error() end
                    if listening() and refused.value ~= "" and refused_by.value then return functions.name_of(refused_by.value) .. " " .. left_with() .. " · show it" end
                    if listening() then return "Keys, or the mouse with a modifier · Esc leaves it" end
                    if picking.value then return "Enter takes the first · the star keeps it" end
                    if hovered_file.value ~= "" then return short_path(hovered_file.value) end
                    return keybinds.where
                end,
                color = function() return if keybinds.error() ~= "" or refused_by.value then theme.alert() else theme.text_faint() end,
                font = typography.technical,
                size = function() return m().font_meta end,
                tracking = typography.label_tracking,
                max_width = function() return width() * 0.6 end,
            },
        },
    }

    return g.box {
        width = width,
        height = t.height,
        direction = "column",
        gap = function() return 10 * f() end,
        on_press = function(button: number) pressed(button) end,
        on_wheel = wheeled,
        search_row,
        list_well,
        foot,
    }
end

return M
