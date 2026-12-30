--!strict
-- Capture: screenshots, text recognition, colour, video
-- (services/Capture.qml at 11bb81e).
--
-- The selection rectangle is not here: a service owns no surfaces.
-- `select_region()` raises a flag; `structure/selection.luau` draws the
-- rectangle and answers with `region_chosen` or `cancel_selection`, the
-- region in slurp's format (`x,y WxH`, the compositor's logical
-- coordinates), which @genoma/capture and wl-screenrec both take.
local g = require("@genoma")
local config = require("core/config")
local timing = require("core/timing")
local monitors = require("services/monitors")
-- Genoma's screencopy: the pictures are taken in the shell, no grim.
local capture = require("@genoma/capture")

local M = {}

local home = g.env("HOME") or ""
local runtime = g.env("XDG_RUNTIME_DIR") or "/tmp"

local function expand(candidate: string): string
    if string.sub(candidate, 1, 2) == "~/" then return home .. string.sub(candidate, 2) end
    if string.sub(candidate, 1, 5) == "$HOME" then return home .. string.sub(candidate, 6) end
    return candidate
end

function M.folder(): string return expand(config.get("capture.folder", "$HOME/Pictures/Screenshots")) end
function M.video_folder(): string return expand(config.get("capture.video_folder", "$HOME/Videos/Recordings")) end
local function copies(): boolean return config.get("capture.clipboard", true) == true end

-- ---- State ------------------------------------------------------------------

local busy = g.signal(false)
local last_path = g.signal("")
local last_text = g.signal("")
local last_error = g.signal("")
local selecting = g.signal(false)
-- What is being chosen while selecting: "region", a rectangle drawn;
-- "screen", a whole monitor picked by a click; or "point", one spot whose
-- colour is read (the colour picker, where niri's is not there).
local choosing = g.signal("region")
local recording = g.signal(false)
local pending_video = g.signal("")
local elapsed = g.signal(0)

function M.busy(): boolean return busy.value end
function M.last_path(): string return last_path.value end
function M.last_text(): string return last_text.value end
function M.last_error(): string return last_error.value end
function M.selecting(): boolean return selecting.value end
function M.choosing(): string return choosing.value end
function M.recording(): boolean return recording.value end
function M.pending_video(): string return pending_video.value end
function M.elapsed(): number return elapsed.value end

-- "still" | "text" | "record": what a region chosen is for.
M.pending_action = "still"

-- What happened, for who listens: the cell pulses on a capture, beats on
-- each counted second.
local listeners: { [string]: { (any) -> () } } = {
    captured = {}, recognised = {}, cancelled = {}, failed = {}, picked = {},
    second = {}, recording_saved = {},
}
local function emit(name: string, value: any)
    for _, f in listeners[name] do f(value) end
end
function M.on(name: string, f: (any) -> ())
    table.insert(listeners[name], f)
end

local function fail(reason: string)
    last_error.value = reason
    busy.value = false
    -- Every failure ends up on this line: a capture that fails silently is
    -- indistinguishable from one never asked for.
    print("Capture: " .. reason)
    emit("failed", reason)
end

-- ---- Saying where it went ---------------------------------------------------
--
-- A saved screenshot or recording is announced, with a way to its folder
-- (Akusen, 2026-09-23): an ordinary notification, its action waited for in
-- a process of its own, so three captures in a row each still answer. A
-- screenshot also offers Edit, in Stigma, where that is installed (Akusen,
-- 2026-12-23).

local ANNOUNCE = [[
folder="$1"; still="$2"; shift 2
if [ -n "$still" ] && command -v stigma >/dev/null; then set -- "$@" "--action=edit=Edit"; fi
case "$("$@")" in
    open) exec xdg-open "$folder" ;;
    edit) exec stigma "$still" ;;
esac
]]

local function announce(path: string, video: boolean)
    if config.get("capture.notify", true) ~= true or path == "" then return end
    local folder = string.match(path, "^(.*)/[^/]*$") or "."
    local name = string.match(path, "[^/]*$") or path
    local args = {
        "sh", "-c", ANNOUNCE, "announce", folder, if video then "" else path,
        "notify-send", "--app-name=Bioma", "--action=open=Open folder",
        if video then "--icon=video-x-generic" else "--hint=string:image-path:" .. path,
        if video then "Recording saved" else "Screenshot saved",
        if not video and copies() then name .. " — also on the clipboard" else name,
    }
    g.process { command = args }
end

-- Text read off the screen goes to the clipboard and is said: copied in
-- silence, a reading looked like a press that did nothing (Akusen,
-- 2026-11-03). Its first lines, so it can be seen what was read.
local function announce_text(text: string)
    if config.get("capture.notify", true) ~= true then return end
    local title, body
    if text == "" then
        title, body = "No legible text", "Nothing could be read there."
    else
        local flat = string.gsub(text, "%s+", " ")
        -- Cut on a character, not a byte: an accented letter is two.
        local cut = utf8.offset(flat, 141)
        local excerpt = if cut then string.sub(flat, 1, cut - 1) .. "…" else flat
        title = if copies() then "Text copied" else "Text read"
        body = excerpt
    end
    g.process { command = { "notify-send", "--app-name=Bioma", "--icon=edit-copy", title, body } }
end

-- Seconds are not fine enough: two captures inside one second (a held
-- keybind) overwrote each other. The suffix appears only when a second is
-- reused, so ordinary names stay readable.
local last_stamp, sequence = "", 0
local function timestamp(): string
    local stamp = os.date("%Y%m%d-%H%M%S")
    if stamp == last_stamp then
        sequence += 1
        return stamp .. "-" .. sequence
    end
    last_stamp, sequence = stamp, 0
    return stamp
end

local function still_path(): string return M.folder() .. "/screenshot-" .. timestamp() .. ".png" end

-- ---- Regions ----------------------------------------------------------------

local function parse(region: string): (number?, number?, number?, number?)
    local x, y, w, h = string.match(region, "^%s*(-?%d+),(-?%d+)%s+(%d+)x(%d+)%s*$")
    return tonumber(x), tonumber(y), tonumber(w), tonumber(h)
end

-- A region as @genoma/capture takes it, nil when it is not one.
local function area_of(region: string): { x: number, y: number, w: number, h: number }?
    local x, y, w, h = parse(region)
    if not x or not y or not w or not h then return nil end
    return { x = x, y = y, w = w, h = h }
end

-- H.264 refuses odd dimensions, and a hand-drawn rectangle gives them half
-- the time. Rounding the region does not help: it is logical, the encoder
-- physical, and 101 at 1.5× rounds back to 101. The encode resolution is
-- physical, so it is where evenness can be stated; the region stays as
-- drawn.
function M.encode_resolution(region: string, scale: number): string
    local _, _, w, h = parse(region)
    if not w or not h then return "" end
    local factor = if scale > 0 then scale else 1
    local function even(logical: number): number
        local physical = math.floor(logical * factor + 0.5)
        return math.max(2, physical - physical % 2)
    end
    return even(w) .. "x" .. even(h)
end

-- The scale of the output a region starts on: a rectangle over two scales
-- has no single answer, and neither does the encoder.
local function scale_for_region(region: string): number
    local x, y = parse(region)
    if not x or not y then return 1 end
    for _, o in g.untracked(monitors.outputs) do
        if x >= o.x and x < o.x + o.width and y >= o.y and y < o.y + o.height then return o.scale or 1 end
    end
    return 1
end

-- An output's own rectangle, the region a whole screen of text is.
function M.output_region(output: string): string
    local o = g.untracked(function() return monitors.output_of(output) end)
    if not o or not o.on then return "" end
    return string.format("%d,%d %dx%d", o.x, o.y, o.width, o.height)
end

-- ---- Settling ---------------------------------------------------------------
--
-- Everything Bioma draws is on the screen being photographed, and the cell
-- closing and the rectangle going are animations still running when the
-- call returns. So every capture waits here, once, for the shell to be gone.

-- What stands on the screen for the hand and not for the picture, the tools
-- of a drawing (services/drawing.luau), goes while one is taken (Akusen,
-- 2026-12-27). `M.in_the_way`: whether there is any, said by whose it is.
local clearing = g.signal(false)
M.in_the_way = nil :: (() -> boolean)?
function M.clearing(): boolean return clearing.value end
local function anything_in_the_way(): boolean
    return M.in_the_way ~= nil and g.untracked(M.in_the_way :: () -> boolean)
end
-- Two frames or three, for it to have gone.
local CLEAR_IN = 0.08

local settling: any = nil
-- When the cell a capture is asked from was told to close.
local cell_closed = -math.huge
function M.cell_closing() cell_closed = g.now() end
local function settle_then(action: () -> ())
    if settling then settling:stop() end
    -- What was waited for is not taken any more.
    clearing.value = false
    -- The rectangle goes at once; a cell takes longer.
    local wait = math.max(timing.seconds.close + 0.08, cell_closed + timing.closed() - g.now())
    settling = g.after(wait, function()
        settling = nil
        action()
    end)
end

-- ---- Freezing ---------------------------------------------------------------
--
-- A region is chosen on the desktop as it was when it was asked for, not as
-- it goes on moving: every screen is photographed first, the selection is
-- drawn over that picture, and the region is cut out of it. Chosen over the
-- live desktop, what was being photographed changed under the hand — an
-- auto-hiding membrane went away as the pointer left it (Akusen,
-- 2026-11-03). A recording is of what moves, so it is chosen live.
-- `capture.freeze: false` chooses every region live.

local frozen = g.signal({} :: { [string]: string })
local freezes = 0
-- This load's mark in the pictures' names: the count starts again at each
-- reload while Genoma's image cache lives on, and a name used before
-- showed the screen frozen then (a game closed since, Akusen 2026-12-21).
local load_mark = string.format("%d-%d", os.time(), math.floor(os.clock() * 1e6))

-- The picture a screen was frozen as, while a region is chosen on it.
function M.frozen(output: string): string? return frozen.value[output] end

local function thaw()
    local pictures = g.untracked(function() return frozen.value end)
    frozen.value = {}
    local paths = {}
    for _, path in pictures do table.insert(paths, path) end
    if #paths > 0 then
        local command = { "rm", "-f" }
        for _, path in paths do table.insert(command, path) end
        g.process { command = command }
    end
end

-- A screen as it is, uncompressed in the runtime directory (fast to write and
-- to read back), under a name of its own: the image cache knows a picture by
-- its path. `done` is told the path, or nil; the picture is whose asked.
local stills = 0
function M.still(name: string, done: (path: string?) -> ())
    stills += 1
    local path = string.format("%s/bioma-freeze-%s-%d-%s.png", runtime, load_mark, stills, name)
    capture:screenshot({ output = name, path = path }, function(taken: string?, why: string?)
        if not taken then print("Capture: freezing " .. name .. ": " .. tostring(why)) end
        done(if taken then path else nil)
    end)
end

-- Every screen, each a picture of its own.
local function freeze_then(done: () -> ())
    thaw()
    local screens = g.untracked(monitors.outputs)
    if config.get("capture.freeze", true) ~= true or #screens == 0 then
        done()
        return
    end
    freezes += 1
    local serial = freezes
    local function take()
        if serial ~= freezes then return end
        local left, pictures = #screens, {}
        for _, o in screens do
            local name = o.name
            M.still(name, function(path: string?)
                if path then pictures[name] = path end
                left -= 1
                if left == 0 and serial == freezes then
                    frozen.value = pictures
                    done()
                    clearing.value = false
                end
            end)
        end
    end
    if anything_in_the_way() then
        clearing.value = true
        g.after(CLEAR_IN, take)
    else
        take()
    end
end

-- The frozen picture a region lies on, and the region in that picture's
-- pixels (`WxH+X+Y`, physical): nil when the screen was not frozen.
local function frozen_crop(region: string): (string?, string?)
    local x, y, w, h = parse(region)
    if not x or not y or not w or not h then return nil, nil end
    for _, o in g.untracked(monitors.outputs) do
        if x >= o.x and x < o.x + o.width and y >= o.y and y < o.y + o.height then
            local path = g.untracked(function() return frozen.value[o.name] end)
            if not path then return nil, nil end
            local scale = o.scale or 1
            local function px(v: number): number return math.floor(v * scale + 0.5) end
            return path, string.format("%dx%d+%d+%d", px(w), px(h), px(x - o.x), px(y - o.y))
        end
    end
    return nil, nil
end

-- ---- Selection --------------------------------------------------------------

-- Asked again while it is there, the selection stays as it is: frozen anew,
-- the picture would have the selection itself on it.
local function already(what: string): boolean
    return g.untracked(function() return selecting.value and choosing.value == what end)
end

-- `after_close`: asked from a cell, which is still on the screen and closing.
function M.select_region(after_close: boolean?)
    if already("region") then return end
    last_error.value = ""
    choosing.value = "region"
    if M.pending_action == "record" then
        thaw()
        selecting.value = true
        return
    end
    local function begin() freeze_then(function() selecting.value = true end) end
    if after_close then settle_then(begin) else begin() end
end

-- A whole monitor, picked by a click on it over its frozen picture: the
-- screen to read, of two or more (Akusen, 2026-11-03).
function M.select_screen(after_close: boolean?)
    if already("screen") then return end
    last_error.value = ""
    choosing.value = "screen"
    local function begin() freeze_then(function() selecting.value = true end) end
    if after_close then settle_then(begin) else begin() end
end

-- One spot on the live screen, for its colour: nothing is frozen or
-- veiled, so what is read is what was under the pointer.
function M.select_point(after_close: boolean?)
    last_error.value = ""
    choosing.value = "point"
    local function begin() selecting.value = true end
    if after_close then settle_then(begin) else begin() end
end

function M.screen_chosen(output: string)
    M.region_chosen(M.output_region(output))
end

function M.region_chosen(region: string)
    selecting.value = false
    if region == "" then
        thaw()
        emit("cancelled", nil)
        return
    end
    if M.pending_action == "text" then
        M.recognise_region(region)
    elseif M.pending_action == "record" then
        M.record_region(region)
    else
        M.capture_region(region)
    end
end

-- Escape is a normal way to finish with a screenshot tool: not a failure.
function M.cancel_selection()
    selecting.value = false
    thaw()
    emit("cancelled", nil)
end

-- ---- The clipboard ----------------------------------------------------------
--
-- wl-copy forks and holds the selection itself, so the process ends at once
-- and the copy outlives it.

local function copy_image(path: string)
    g.process { command = { "sh", "-c", 'wl-copy --type image/png < "$1"', "copy", path } }
end

local function copy_text(text: string)
    g.process { command = { "wl-copy", "--type", "text/plain", "--", text } }
end

-- ---- Stills -----------------------------------------------------------------

-- `what`: an `output`, an `area`, or neither for every screen. An area may
-- be a function, asked once what is in the way has gone; with nothing to
-- give it says why.
local function shoot(what: { output: string?, area: any? }, target: string)
    last_error.value = ""
    busy.value = true
    settle_then(function()
        local area, problem = what.area, nil
        if type(area) == "function" then area, problem = area() end
        if problem then
            clearing.value = false
            fail(problem)
            return
        end
        capture:screenshot({ output = what.output, area = area, path = target }, function(taken: string?, why: string?)
            clearing.value = false
            if not taken then
                fail("capture failed: " .. tostring(why))
                return
            end
            last_path.value = target
            busy.value = false
            if copies() then copy_image(target) end
            emit("captured", target)
            announce(target, false)
        end)
    end)
    -- Gone long before the wait is over.
    if anything_in_the_way() then clearing.value = true end
end

function M.capture_region(region: string)
    local target = still_path()
    local picture, crop = frozen_crop(region)
    if not picture or not crop then
        local area = area_of(region)
        if not area then
            fail("not a region: " .. region)
            return
        end
        shoot({ area = area }, target)
        return
    end
    -- Cut out of the frozen picture: nothing to wait for, the screen
    -- underneath no longer matters.
    last_error.value = ""
    busy.value = true
    g.process {
        command = { "magick", picture, "-crop", crop, "+repage", target },
        on_exit = function(code: number)
            thaw()
            if code ~= 0 then
                fail("capture failed (" .. code .. ")")
                return
            end
            last_path.value = target
            busy.value = false
            if copies() then copy_image(target) end
            emit("captured", target)
            announce(target, false)
        end,
    }
end

function M.capture_output(output: string?)
    local target = still_path()
    shoot(if output and output ~= "" then { output = output } else {}, target)
end

-- A window is the one shape screencopy cannot take: niri reports no window
-- position, so the compositor captures it by id, onto the clipboard
-- (niri's own file goes wherever niri's configuration says), and the
-- clipboard is written out. `niri msg` returns when the action is
-- dispatched, not when the image is there, and a clipboard manager puts
-- the old selection straight back after a clear: so it waits for the
-- contents to change, by checksum, up to two seconds.
--
-- Elsewhere the compositor says where a window is (Hyprland, Umbriel), and
-- its tile on the screen is taken like any area: what is in front of it
-- comes too, as it would in a region drawn round it.
--
-- Which window it is, and where, is read once the cell it was asked from
-- has closed: an open cell holds the keyboard, and on Stroma no window is
-- the focused one meanwhile.
local function window_area(id: string?): { x: number, y: number, w: number, h: number }?
    local windows = require("services/compositor")
    windows.refresh()
    local w = if id and id ~= "" then windows.windows()[id] else windows.window_in_use()
    if not w then return nil end
    local layout = windows.layout_for(w.id)
    local screen = monitors.output_of(w.output)
    if not layout or not layout.position_in_view or not screen or screen.x == nil then return nil end
    return { x = screen.x + layout.position_in_view[1], y = screen.y + layout.position_in_view[2],
        w = layout.tile_size[1], h = layout.tile_size[2] }
end

function M.capture_window(id: string?)
    if require("services/compositor").name() ~= "niri" then
        shoot({ area = function(): (any, string?)
            local area = g.untracked(function() return window_area(id) end)
            return area, if area then nil else "window capture: no window, or the compositor does not say where it is"
        end }, still_path())
        return
    end
    last_error.value = ""
    busy.value = true
    local target = still_path()
    g.process {
        command = { "sh", "-c",
            'before=$(wl-paste --type image/png 2>/dev/null | md5sum); '
            .. 'niri msg action screenshot-window $2 -d false || exit 1; '
            .. 'i=0; while [ $i -lt 40 ]; do '
            .. 'now=$(wl-paste --type image/png 2>/dev/null | md5sum); '
            .. '[ "$now" != "$before" ] && break; '
            .. 'sleep 0.05; i=$((i+1)); done; '
            .. 'wl-paste --type image/png > "$1" 2>/dev/null; [ -s "$1" ]',
            "window", target, if id and id ~= "" then "--id " .. id else "" },
        on_exit = function(code: number)
            if code ~= 0 then
                fail("window capture failed (" .. code .. ")")
                return
            end
            last_path.value = target
            busy.value = false
            emit("captured", target)
            announce(target, false)
        end,
    }
end

-- ---- Text -------------------------------------------------------------------
--
-- Tesseract wants a scanned page and a screen is not one: interface text at
-- 1× comes back as nothing. Upscaled first, where ImageMagick is there.

function M.recognise_region(region: string)
    last_error.value = ""
    busy.value = true
    local language = config.get("capture.ocr_language", "eng")
    -- Read off the frozen picture when there is one; otherwise the screen
    -- is photographed first, into a file of its own read the same way.
    local picture, crop = frozen_crop(region)
    local source = if picture and crop
        then { 'magick "$3" -crop "$4" +repage png:-', picture, crop }
        else { 'cat "$3"; rm -f "$3"', string.format("%s/bioma-ocr-%s.png", runtime, timestamp()), "" }
    local function photographed(f: () -> ())
        if picture then
            f()
            return
        end
        local area = area_of(region)
        if not area then
            busy.value = false
            fail("not a region: " .. region)
            return
        end
        settle_then(function()
            capture:screenshot({ area = area, path = source[2] }, function(taken: string?, why: string?)
                clearing.value = false
                if not taken then
                    busy.value = false
                    fail("recognition failed: " .. tostring(why))
                    return
                end
                f()
            end)
        end)
        if anything_in_the_way() then clearing.value = true end
    end
    photographed(function()
        local lines = {}
        g.process {
            command = { "sh", "-c",
                source[1] .. ' | { command -v magick >/dev/null 2>&1 '
                .. '&& magick - -resize 300% -colorspace Gray -sharpen 0x1 - || cat; } | '
                .. 'tesseract - stdout -l "$2" 2>/dev/null',
                "ocr", region, language, source[2], source[3] },
            on_line = function(line: string) table.insert(lines, line) end,
            on_exit = function(code: number)
                busy.value = false
                thaw()
                if code ~= 0 then
                    fail("recognition failed (" .. code .. ")")
                    return
                end
                local text = string.match(table.concat(lines, "\n"), "^%s*(.-)%s*$") or ""
                -- Nothing recognised is a result: a region of empty desktop
                -- has no text.
                last_text.value = text
                if text ~= "" then
                    if copies() then copy_text(text) end
                else
                    print("Capture: nothing legible in that region")
                end
                announce_text(text)
                emit("recognised", text)
            end,
        }
    end)
end

-- ---- Colour -----------------------------------------------------------------
--
-- One pixel, by niri's own picker: the compositor draws the crosshair and
-- reads the frame it composited. The hex goes on the clipboard, and the
-- last few are kept so a colour picked a minute ago is one press away.

function M.colours(): { string } return config.get("capture.colours", {}) end

-- A pick for somebody else (the palette editor) answers on `picked` alone:
-- the clipboard and the list are the utility's.
M.pick_kept = true

local function remember(hex: string)
    local next = { hex }
    for _, c in g.untracked(M.colours) do
        if c ~= hex then table.insert(next, c) end
    end
    local count = config.get("capture.colour_count", 8)
    while #next > count do table.remove(next) end
    config.set("capture.colours", next)
end

function M.copy_colour(hex: string)
    if hex == "" then return end
    copy_text(hex)
    remember(hex)
    emit("picked", hex)
end

local function hex_of(rgb: { number }): string
    local out = "#"
    for i = 1, 3 do
        out ..= string.format("%02X", math.floor(math.clamp(rgb[i], 0, 1) * 255 + 0.5))
    end
    return out
end

local function colour_read(hex: string?)
    if not hex then
        fail("colour picker could not read the screen")
        return
    end
    if M.pick_kept then M.copy_colour(hex) else emit("picked", hex) end
end

-- A spot chosen on `output`, at x, y on its surface: its colour is read
-- once the selection has left the screen.
function M.point_chosen(output: string, x: number, y: number)
    selecting.value = false
    local o = monitors.output_of(output)
    local gx, gy = (if o then o.x else 0) + x, (if o then o.y else 0) + y
    settle_then(function()
        capture:colour(math.floor(gx), math.floor(gy), function(hex: string?, _why: string?) colour_read(hex) end)
    end)
end

-- niri's own picker: `{"rgb":[r,g,b]}` with each channel 0–1, or `null`
-- for a pick cancelled. Elsewhere, a spot chosen on Bioma's selection.
function M.pick_colour(kept: boolean?)
    last_error.value = ""
    M.pick_kept = kept ~= false
    if require("services/compositor").name() ~= "niri" then
        M.select_point(true)
        return
    end
    settle_then(function()
        local said = {}
        g.process {
            command = { "niri", "msg", "--json", "pick-color" },
            on_line = function(line: string) table.insert(said, line) end,
            on_exit = function(code: number)
                if code ~= 0 then
                    fail("colour picker failed (" .. code .. ")")
                    return
                end
                local text = table.concat(said, "")
                local ok, answer = pcall(g.json.decode, text)
                if not ok then
                    fail("colour picker said something unreadable: " .. text)
                    return
                end
                if type(answer) ~= "table" or type(answer.rgb) ~= "table" or #answer.rgb < 3 then
                    emit("cancelled", nil)
                    return
                end
                local hex = hex_of(answer.rgb)
                if M.pick_kept then M.copy_colour(hex) else emit("picked", hex) end
            end,
        }
    end)
end

-- ---- Video ------------------------------------------------------------------
--
-- No audio (PRD §9.6), H.264, written to a temporary directory and moved
-- into place only when the user saves: a discarded recording leaves nothing
-- among their files. The recorders take an output or a region, never a
-- window.
--
-- wl-screenrec first: it encodes on the card through VAAPI, and leaves the
-- pointer out. NVIDIA's driver has no VAAPI encoder, and there it ends as
-- soon as it starts, so wf-recorder follows, on NVENC and then on the
-- processor (it draws the pointer: it has no switch for it). The one that
-- worked is the first tried from then on.

local temporary = runtime .. "/bioma-capture"
local recorder: any = nil
local counting: any = nil

local stopping = false
local working = 1 -- the first of RECORDERS worth trying

-- capture.codec, as wf-recorder's encoders are called.
local NVENC = { avc = "h264_nvenc", hevc = "hevc_nvenc", av1 = "av1_nvenc" }
local SOFTWARE = { avc = "libx264", hevc = "libx265", av1 = "libsvtav1" }

-- capture.bitrate is wl-screenrec's, in bytes ("5 MB"); ffmpeg's is in bits.
local function bits_per_second(): number
    local amount, unit = string.match(tostring(config.get("capture.bitrate", "5 MB")), "^%s*([%d%.]+)%s*(%a?)")
    local scale = ({ k = 1e3, m = 1e6, g = 1e9 } :: { [string]: number })[string.lower(unit or "")] or 1
    local bits = (tonumber(amount) or 0) * scale * 8
    return if bits > 0 then math.floor(bits) else 40000000
end

type Target = { output: string?, region: string?, resolution: string? }

local function wl_screenrec(file: string, target: Target): { string }
    local command = { "wl-screenrec", "--filename", file,
        "--codec", config.get("capture.codec", "avc"),
        "--max-fps", tostring(config.get("capture.fps", 60)),
        "--bitrate", config.get("capture.bitrate", "5 MB"),
        "--no-cursor" }
    local function add(flag: string, value: string?)
        if value and value ~= "" then
            table.insert(command, flag)
            table.insert(command, value)
        end
    end
    add("-o", target.output)
    add("-g", target.region)
    add("--encode-resolution", target.resolution)
    return command
end

local function wf_recorder(encoders: { [string]: string }): (string, Target) -> { string }
    return function(file, target)
        local command = { "wf-recorder", "-y", "-f", file,
            "-c", encoders[config.get("capture.codec", "avc")] or encoders.avc,
            "-x", "yuv420p",
            "-r", tostring(config.get("capture.fps", 60)),
            "-p", string.format("b=%d", bits_per_second()),
            -- Even sides, as `encode_resolution` gives the other one.
            "-F", "crop=trunc(iw/2)*2:trunc(ih/2)*2" }
        if target.output and target.output ~= "" then
            table.insert(command, "-o")
            table.insert(command, target.output)
        end
        if target.region then
            table.insert(command, "-g")
            table.insert(command, target.region)
        end
        return command
    end
end

local RECORDERS = { wl_screenrec, wf_recorder(NVENC), wf_recorder(SOFTWARE) }

local function stop_counting()
    if counting then counting:stop() end
    counting = nil
end

-- Said where it can be seen: a failure only on the log looked like RECORD
-- doing nothing.
local function recording_failed(reason: string, title: string, body: string)
    fail(reason)
    pending_video.value = ""
    g.process { command = { "notify-send", "--app-name=Bioma", "--icon=video-x-generic", title, body } }
end

-- The recorder at `index`, and on its failure the next. `installed`: whether
-- one before it was there to be run.
local function try_recorder(index: number, file: string, target: Target, installed: boolean)
    local command = { "sh", "-c", 'mkdir -p "$1" && shift && exec "$@"', "record", temporary }
    for _, a in RECORDERS[index](file, target) do table.insert(command, a) end
    elapsed.value = 0
    counting = g.timer {
        every = 1,
        on_tick = function()
            elapsed.value += 1
            emit("second", elapsed.value)
        end,
    }
    -- Its last words, which are why it failed.
    local said: { string } = {}
    recorder = g.process {
        command = command,
        on_error_line = function(line: string)
            table.insert(said, line)
            if #said > 8 then table.remove(said, 1) end
        end,
        on_exit = function(code: number)
            recorder = nil
            stop_counting()
            -- SIGINT is how a recording ends: 130 (or 2), not a failure.
            if code == 0 or code == 130 or code == 2 then
                working = index
                recording.value = false
                return
            end
            -- 127 is sh finding no such program: both are optional.
            local present = installed or code ~= 127
            if code ~= 127 then
                print(string.format("Capture: %s failed (%d): %s", command[6], code, table.concat(said, " | ")))
            end
            -- One that failed after running a while was working: starting
            -- another over its file would lose what it had.
            if not stopping and elapsed.value < 3 and index < #RECORDERS then
                try_recorder(index + 1, file, target, present)
                return
            end
            recording.value = false
            if present then
                recording_failed("recording failed (" .. code .. ")", "Screen recording failed",
                    "On an NVIDIA card it needs wf-recorder. The reason is in the log: journalctl --user -t bioma")
            else
                recording_failed("screen recording needs wl-screenrec or wf-recorder", "Screen recording needs a recorder",
                    "Install wf-recorder, or wl-screenrec from the AUR (AMD and Intel cards), then record again.")
            end
        end,
    }
end

local function start_recorder(target: Target)
    if recording.value or pending_video.value ~= "" then return end
    last_error.value = ""
    elapsed.value = 0
    stopping = false
    local file = temporary .. "/recording-" .. timestamp() .. ".mp4"
    pending_video.value = file
    settle_then(function()
        recording.value = true
        try_recorder(working, file, target, false)
    end)
end

function M.record_region(region: string)
    start_recorder { region = region, resolution = M.encode_resolution(region, scale_for_region(region)) }
end

function M.record_output(output: string?)
    start_recorder { output = output }
end

-- The recorders finalise the container on SIGINT; killed outright the file
-- has no moov atom and does not play.
function M.stop_recording()
    stopping = true
    if recorder then recorder:signal(2) end
end

function M.save_recording()
    local file = pending_video.value
    if file == "" or recording.value then return end
    local target = M.video_folder() .. "/" .. (string.match(file, "[^/]*$") or "recording.mp4")
    g.process {
        command = { "sh", "-c", 'mkdir -p "$1" && mv "$2" "$3"', "save", M.video_folder(), file, target },
        on_exit = function(code: number)
            if code ~= 0 then
                fail("could not move the recording into place")
                return
            end
            last_path.value = target
            pending_video.value = ""
            emit("recording_saved", target)
            announce(target, true)
        end,
    }
end

function M.discard_recording()
    local file = pending_video.value
    if file == "" or recording.value then return end
    g.process {
        command = { "rm", "-f", file },
        on_exit = function() pending_video.value = "" end,
    }
end

-- ---- Destination ------------------------------------------------------------
--
-- Made once, though @genoma/capture makes it too: a screenshot lost to a
-- missing folder is lost at the moment it was wanted.
g.process { command = { "mkdir", "-p", g.untracked(M.folder) } }

return M
