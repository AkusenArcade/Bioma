--!strict
-- The wallpaper: which image, and how (services/Wallpaper.qml).
--
-- This owns the choice and the library; it draws nothing. The choice is
-- kept out of the configuration layers on purpose: the theme cell rewrites
-- it every time an image is tried, and that churn does not belong in a
-- file a human edits. It lives in `wallpaper.json`, which Bioma on
-- Quickshell watches too: beside it, a choice made here is written there and
-- Quickshell draws it and runs matugen on it; after the switch Genoma does
-- both (structure/wallpaper.luau, services/matugen.luau).
--
-- Thumbnails are made by `magick` into the cache, by the same name Bioma on
-- Quickshell gives them; without one the image itself is shown.
local g = require("@genoma")
local config = require("core/config")
local paths = require("core/paths")

local M = {}

local home = g.env("HOME") or ""
local config_home = g.env("XDG_CONFIG_HOME") or (home .. "/.config")
local cache_home = g.env("XDG_CACHE_HOME") or (home .. "/.cache")

-- fill (cover each monitor), fit (contain), span (one image over the box of
-- every monitor, each showing its part), per_monitor (an image each).
M.modes = { "fill", "fit", "span", "per_monitor" }

-- Written by a human, so it may carry a `~` or a `$HOME`.
function M.expand(candidate: string): string
    if candidate == "~" then return home end
    if string.sub(candidate, 1, 2) == "~/" then return home .. string.sub(candidate, 2) end
    if string.sub(candidate, 1, 5) == "$HOME" then return home .. string.sub(candidate, 6) end
    return candidate
end

-- ---- The choice -----------------------------------------------------------

M.state_path = config_home .. "/bioma/wallpaper.json"
local state_file = g.file { path = M.state_path }

local state = g.computed(function(): { [string]: any }
    local text = state_file.text
    local out = { path = "", mode = "fill", per_monitor = {}, loaded = true }
    if not text or string.match(text, "^%s*$") then return out end
    local ok, saved = pcall(g.json.decode, text)
    if not ok or type(saved) ~= "table" then
        print("Wallpaper: state file is not valid JSON")
        return out
    end
    if type(saved.path) == "string" then out.path = M.expand(saved.path) end
    if type(saved.mode) == "string" and table.find(M.modes, saved.mode) then out.mode = saved.mode end
    if type(saved.perMonitorPaths) == "table" then out.per_monitor = saved.perMonitorPaths end
    return out
end)

M.shipped_folder = paths.root .. "/assets/wallpapers"
-- Shown until an image is chosen, so a first session opens on a picture;
-- never written into the state.
M.fallback = M.shipped_folder .. "/bioma-forest.jpg"

function M.path(): string return state.value.path end
function M.mode(): string return state.value.mode end
function M.current(): string
    local p = state.value.path
    return if p ~= "" then p else M.fallback
end
function M.path_for(output: string): string
    local s = state.value
    if s.mode == "per_monitor" and type(s.per_monitor[output]) == "string" then return s.per_monitor[output] end
    return M.current()
end

local function save(path: string, mode: string, per_monitor: { [string]: string })
    local text = g.json.set("{}", {
        { "path", path },
        { "mode", mode },
        { "perMonitorPaths", per_monitor },
    })
    state_file:write(text)
end

-- The writes Quickshell reads: the image, the mode.
function M.set_path(path: string)
    local s = g.untracked(function() return state.value end)
    if s.path == path then return end
    save(path, s.mode, s.per_monitor)
end
function M.set_mode(mode: string)
    local s = g.untracked(function() return state.value end)
    if s.mode == mode or not table.find(M.modes, mode) then return end
    save(s.path, mode, s.per_monitor)
end

-- ---- The library ------------------------------------------------------------
--
-- Bioma's own images first, then the folder's, in name order, the favourites
-- before both: the ones somebody comes back to are at the top of the grid and
-- beside each other in the carousel.

function M.folder(): string return M.expand(config.get("wallpaper.folder", "$HOME/Pictures/Wallpapers")) end

local function images(list: { any }, extensions: { [string]: boolean }): { string }
    local out = {}
    for _, e in list do
        local ext = string.lower(string.match(e.name, "%.(%w+)$") or "")
        if not e.dir and extensions[ext] then table.insert(out, e.path) end
    end
    return out
end

local shipped_kinds = { jpg = true, jpeg = true, png = true, webp = true }
local folder_kinds = { jpg = true, jpeg = true, png = true, webp = true, bmp = true, avif = true }
local shipped = g.folder { path = M.shipped_folder }
-- The folder watched follows the configuration: what an effect makes, its
-- next run disposes, so the old watch goes with the old folder.
local library = g.signal({})
g.effect(function()
    local folder = g.folder { path = M.folder() }
    g.effect(function()
        local list = images(folder.entries, folder_kinds)
        g.untracked(function() library.value = list end)
    end)
end)

function M.favourites(): { string } return config.get("wallpaper.favourites", {}) end
function M.is_favourite(path: string): boolean return table.find(M.favourites(), path) ~= nil end

local entries = g.computed(function(): { string }
    local out = images(shipped.entries, shipped_kinds)
    -- A folder pointed at assets/wallpapers would offer each image twice.
    for _, p in library.value do
        if not table.find(out, p) then table.insert(out, p) end
    end
    local liked, rest = {}, {}
    for _, p in out do
        table.insert(if M.is_favourite(p) then liked else rest, p)
    end
    for _, p in rest do table.insert(liked, p) end
    return liked
end)

function M.entries(): { string } return entries.value end
-- Of what is on screen, the fallback included: it is in the list.
-- What an image is called: its file's name, without the folder and the kind.
function M.name_of(path: string): string
    local name = string.match(path, "([^/]+)$") or path
    return (string.gsub(string.gsub(name, "%.%w+$", ""), "[_%-]+", " "))
end
function M.index(): number return table.find(entries.value, M.current()) or 0 end

-- The carousel's whole interaction, and it wraps: a folder of wallpapers has
-- no first and no last.
function M.step(delta: number)
    local list = g.untracked(M.entries)
    if #list == 0 then return end
    local from = g.untracked(M.index)
    if from == 0 then from = 1 end
    M.set_path(list[(from - 1 + delta) % #list + 1])
end

-- The image `offset` places along from the current one.
function M.neighbour(offset: number): string
    local list = entries.value
    if #list == 0 then return "" end
    if #list == 1 then return if offset == 0 then list[1] else "" end
    local from = M.index()
    if from == 0 then from = 1 end
    return list[(from - 1 + offset) % #list + 1]
end

function M.favour(path: string, on: boolean)
    if path == "" or on == g.untracked(function() return M.is_favourite(path) end) then return end
    local now = g.untracked(M.favourites)
    local next_list = {}
    for _, p in now do
        if p ~= path then table.insert(next_list, p) end
    end
    if on then table.insert(next_list, path) end
    config.set("wallpaper.favourites", next_list)
end

-- ---- The folder ---------------------------------------------------------------
--
-- Chosen in the desktop's own chooser (services/picker.luau) rather than
-- typed: a path is found by looking, and a picker cannot return a folder
-- that is not there. Written the short way, `~/…`. `folder_error` names
-- what went wrong.

local folder_error = g.signal("")
local picking = g.signal(false)
function M.folder_error(): string return folder_error.value end
function M.picking(): boolean return picking.value end

function M.set_folder(path: string)
    local wanted = string.gsub(path, "^%s+", "")
    wanted = string.gsub(wanted, "%s+$", "")
    while #wanted > 1 and string.sub(wanted, -1) == "/" do wanted = string.sub(wanted, 1, -2) end
    if string.sub(wanted, 1, 1) ~= "/" then return end
    if home ~= "" and (wanted == home or string.sub(wanted, 1, #home + 1) == home .. "/") then
        wanted = "~" .. string.sub(wanted, #home + 1)
    end
    config.set("wallpaper.folder", wanted)
end

-- `done()` once the chooser has answered, for a cell that stepped aside.
function M.pick_folder(done: (() -> ())?)
    local picker = require("services/picker")
    if g.untracked(function() return picking.value end) or picker.busy() then
        if done then done() end
        return
    end
    folder_error.value = ""
    picking.value = true
    picker.choose {
        title = "Wallpaper folder",
        directory = true,
        folder = g.untracked(M.folder),
        on_chosen = function(chosen: string?)
            picking.value = false
            if chosen and chosen ~= "" then M.set_folder(chosen) end
            if done then done() end
        end,
    }
end

-- ---- Thumbnails ---------------------------------------------------------------
--
-- Quickshell's names: FNV-1a over the path's UTF-16 code units, in base 36,
-- so the cache it made serves both.

local function fingerprint(text: string): string
    local hash = 0x811c9dc5
    local function mix(unit: number)
        hash = bit32.bxor(hash, unit)
        -- × 0x01000193 is × 2^24 + × 0x193, each exact in a double.
        hash = (hash * 0x193 + bit32.lshift(hash, 24)) % 4294967296
    end
    for _, code in utf8.codes(text) do
        if code >= 0x10000 then
            local v = code - 0x10000
            mix(0xD800 + bit32.rshift(v, 10))
            mix(0xDC00 + bit32.band(v, 0x3FF))
        else
            mix(code)
        end
    end
    local digits = "0123456789abcdefghijklmnopqrstuvwxyz"
    if hash == 0 then return "0" end
    local out = ""
    while hash > 0 do
        local d = hash % 36
        out = string.sub(digits, d + 1, d + 1) .. out
        hash = hash // 36
    end
    return out
end
M.fingerprint = fingerprint

M.cache_folder = cache_home .. "/bioma/thumbnails"
local cache = g.folder { path = M.cache_folder }
local cached = g.computed(function(): { [string]: boolean }
    local out = {}
    for _, e in cache.entries do out[e.name] = true end
    return out
end)

-- Made one at a time (fifty converters at once would take the machine away
-- from whatever it was doing), by Bioma on Genoma alone (M6 step 7a);
-- beside Quickshell, Quickshell makes them. Without ImageMagick there are
-- none, and the carousel reads the images themselves.
--
-- A thumbnail is written beside its name and moved onto it when it is
-- whole: a converter stopped half way (the shell reloading, a picture still
-- being downloaded) left an empty file under the real name, which counted as
-- a thumbnail from then on and drew as a hole (Akusen, 2026-11-16). Whatever
-- an earlier session left that way is removed when the folder is made
-- ready, once a session.
--
-- Each converter is the module's, not the caller's (`g.lasting`): asked
-- for from the theme cell's carousel, it was the drawing's, stopped when
-- the carousel drew again, its end never heard, and no thumbnail more was
-- made that session (found 2026-12-09, measuring B3).
local queue: { string } = {}
local converting = ""
local failures = 0
local ready = false
local preparing = false
local pump: () -> ()
local function prepare()
    if ready or preparing then return end
    preparing = true
    g.lasting(function() return g.process {
        command = { "sh", "-c",
            'mkdir -p "$1" && find "$1" -maxdepth 1 -type f \\( -size 0 -o -name "*.part" \\) -delete',
            "prepare", M.cache_folder },
        on_exit = function(code: number)
            preparing = false
            ready = true
            if code ~= 0 then failures = 3 end
            pump()
        end,
    } end)
end
function pump()
    if converting ~= "" or #queue == 0 or failures > 2 then return end
    if not ready then
        prepare()
        return
    end
    local image = table.remove(queue, 1)
    converting = image
    local target = M.cache_folder .. "/" .. fingerprint(image) .. ".jpg"
    -- A JPEG read at no less than twice the thumbnail, as its decoder can,
    -- not whole: a 12096 × 8048 photograph took ImageMagick past 1.2 GB,
    -- 124 MB so, the thumbnail the same (Akusen, 2026-12-09: B3).
    g.lasting(function() return g.process {
        command = { "sh", "-c",
            'magick -define jpeg:size=1280x1280 "$1" -auto-orient -strip -thumbnail "640x640>" -quality 82 "jpg:$2.part" && mv -f "$2.part" "$2"'
                .. ' || { rm -f "$2.part"; exit 1; }',
            "thumbnail", image, target },
        on_exit = function(code: number)
            if code == 0 then
                failures = 0
            else
                failures += 1
                if failures > 2 then print("Wallpaper: no thumbnails — `magick` failed on " .. image) end
            end
            converting = ""
            pump()
        end,
    } end)
end
local function request(path: string)
    if failures > 2 or converting == path or table.find(queue, path) then return end
    table.insert(queue, path)
    pump()
end

-- Where the thumbnail of `path` is, or will be once made.
function M.thumbnail_path(path: string): string
    return M.cache_folder .. "/" .. fingerprint(path) .. ".jpg"
end

-- The thumbnail of `path` when it has been made, else nothing; asks for
-- nothing and reads nothing that would track.
function M.made_thumbnail(path: string): string?
    if path == "" or not config.get("wallpaper.thumbnails", true) then return nil end
    local name = fingerprint(path) .. ".jpg"
    if g.untracked(function() return cached.value[name] end) then return M.cache_folder .. "/" .. name end
    return nil
end

-- The thumbnail where there is one, the image itself where not: the
-- carousel never shows a hole. One missing is asked for, a turn later, so
-- the lookup does not change what it is reading.
function M.thumbnail(path: string): string
    if path == "" or not config.get("wallpaper.thumbnails", true) then return path end
    local name = fingerprint(path) .. ".jpg"
    if cached.value[name] then return M.cache_folder .. "/" .. name end
    g.after(0, function() request(path) end)
    return path
end

-- The empty ones go at the start, asked for or not: nothing asks for a
-- thumbnail that seems to be there.
g.after(0, prepare)

return M
