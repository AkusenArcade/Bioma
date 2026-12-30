# Configuration

The PRD asks for a default file "commented in English, explaining the biological
terms". JSON has no comment syntax, and a JSON-with-comments dialect would have
to be parsed by hand — which is exactly the dependency JSON was chosen to avoid.
So the commentary lives here instead, and `config/default.json` carries a single
`$comment` key pointing at this file. If that trade later proves wrong, the
alternative is a `default.jsonc` source stripped into `default.json` by a build
step; it is not worth a build step yet.

## Layers

1. **`config/default.json`** — the base layer. Hand-written, version-controlled,
   ships with the shell.
2. **`$XDG_CONFIG_HOME/bioma/override.json`** — written by the settings UI.
   Loaded last, wins.

Objects merge key by key. Arrays and scalars are replaced wholesale: an override
that declares a tissue list means *that* list, not an append.

A cell that changes a setting — the theme cell is the first — writes it into the
override layer through `Config.set`, one key at a time. The base layer is never
rewritten, and neither is anything in the override the shell did not touch: the
file is rewritten from the override document, not from the merged values, so a
membrane list or a hand-written `$comment` survives a setting being changed.

## What niri has to be told

`scripts/install` does all of this. It is written out here so that it can be
checked, or done by hand.

Two files are included from the user's own niri configuration: the layer rules
from the repository, and the keys, written from a template next to
`config.kdl`:

```kdl
include "/path/to/Bioma/config/niri/bioma.kdl"
include "bioma-binds.kdl"
```

`bioma-binds.kdl` is `config/niri/bioma-binds.kdl.in` with `@BIOMA@` replaced
by the repository's path. Once written it is the user's: the settings cell's
Keybinds page edits it where it is. A bind a later version adds to the template
is added to the copy when the shell starts (`scripts/binds`): once, if nothing
in niri's configuration does the same thing and its key is free. The binds
already offered are listed in `$XDG_STATE_HOME/bioma/binds-offered`, so one
the user removed is not brought back.

Blur itself needs no rule. niri turns it on by itself for any surface that
declares a blur region through `ext-background-effect`, which is exactly how
Bioma asks for it — the shape of each cell and nothing else, never the whole
membrane.

What the file does say is `xray false`, for the membranes, the floating tissues,
the organisms and the OSD alike, so every Bioma surface blurs what is really underneath it.
niri defaults xray to true whenever a background effect is visible, and on
niri 26.04 xray paints the backdrop over the whole layer surface rather than
the declared blur region. A membrane's surface is as tall as the screen, to
hold the panels that hang from it, so xray there covered every window with the
wallpaper. That is why it is not a setting.

Besides that one, Bioma writes files of its own next to `config.kdl`, and adds
their `include` line to the end of it the first time:

| File | Written by | What it sets |
|---|---|---|
| `bioma-theme.kdl` | the palette's niri template | focus ring and borders — a gradient from the rim's light at the top left to the outline colour, like a cell's lit edge — the focused window's shadow — an invoked cell's, centred — every floating window's shadow — the floating one, 24 below and 52 soft — and the windows' corner radius |
| `bioma-keyboard.kdl` | the keyboard cell | `input.keyboard.xkb` layout and variant |
| `bioma-cursor.kdl` | the theme cell's DESKTOP capsule | `cursor` theme and size |

Each is included last on purpose. niri merges most sections property by
property and the later file wins, so a file like this overrides only what it
names and leaves the rest of the section where the user set it.

## What Hyprland and Umbriel are told

`scripts/install` does this for the compositor it runs under (or the one
installed, or the one `--compositor` names), and the setup's third step runs
it; for Umbriel, a missing `config.toml` is first copied from Umbriel's own
starting one.

The same files, in each one's language, beside its own configuration:
`bioma-NAME.lua` in `~/.config/hypr`, required from the end of
`hyprland.lua` (`scripts/hypr-include`, which has `Hyprland --verify-config`
check the file first), or `bioma-NAME.toml` in `~/.config/umbriel`, added to
`config.toml`'s `[include.optional] files` (`scripts/umbriel-include`, after
`umbriel config validate`). Hyprland lets the file read later win, as niri
does. Umbriel lets `config.toml` win over every file it includes, so what a
Bioma file sets is taken out of `config.toml` there, the line kept as a
comment that says why — a key Bioma binds is Bioma's on every compositor.

| File | Written by | What it sets |
|---|---|---|
| `bioma-binds` | the keys' template, then the Keybinds page | the keys. On Hyprland the page rewrites this file and lists `hyprland.lua`'s own binds without editing them (a Lua program, its keys often built from variables); on Umbriel it rewrites `config.toml`'s binds too, where they are |
| `bioma-rules.lua` | the repository | Hyprland: no map and unmap animation on Bioma's layers |
| `bioma-autostart.lua` | `scripts/install --autostart` | Hyprland: Bioma started with the session. On Umbriel the same is Bioma's entry in `config.toml`'s own `general.autostart`, a list Umbriel takes whole from the last file that sets it |
| `bioma-glass.toml` | the shell | Umbriel: the blur under the cells — Umbriel has no `ext-background-effect`, so a layer rule blurs where a surface is more opaque than just under the cells' opacity — and its strength |
| `bioma-blur.lua` | the APPEARANCE blur slider | Hyprland's `decoration.blur` passes and size, for its translucent windows as for the cells: written from the first start, not only when the slider moves |
| `bioma-keyboard` | the keyboard cell | the layouts and variants |
| `bioma-cursor` | the theme cell's DESKTOP capsule | the cursor theme and size (Hyprland: its cursor variables, and `hyprctl setcursor` for the session running) |
| `bioma-settings` | the HYPRLAND or UMBRIEL page of the settings cell | the gaps, the border, the focus following the pointer, Umbriel's hot corners, the mouse and the touchpad, Hyprland's window opacity — each only once it is changed there |
| `bioma-monitors` | the MONITORS page | each monitor's position, scale, variable refresh and HDR, and the primary (Umbriel's `focus_at_startup`); switching one on or off is asked of the compositor for the session only. HDR is offered on a monitor whose EDID lists the PQ transfer function (`scripts/hdr`): Hyprland's `cm = "hdr"` at ten bits, with the desktop's white where the slider beside the switch puts it (203 nits until moved), its black at 0.005 and every monitor read at gamma 2.2 (Hyprland's own curve lifts the shadows), Umbriel's `hdr = "on"` and `sdr_white`. niri has no HDR, and no switch. COLOUR PROFILE takes an ICC file (`scripts/icc` checks it and copies it to `~/.local/share/icc`): Stroma's and Hyprland's `icc`, Umbriel's `color_profile` with `sdr_gamut = "srgb"`; switched off, the choice of it is kept. niri has none, and a Stroma older than its profiles is not given one |

## Structural terms

- **membrane** — one edge of one monitor. Tissues anchored to it share its
  length.
- **tissue** — a positioned container on a membrane, or floating.
- **cell** — a unit of content with one domain. Biological, never a grid cell.

## Keys

### `appearance`

| Key | Meaning |
|---|---|
| `radius` | One value as a percentage of the drawn shapes: 100 is the design as it stands, 0 a rectangle. It reaches every surface — cells, tissues, panels, wells, capsules, rows, controls — not only the cells on the membrane, because a shell with square cells and round capsules inside them is two shells. What it does not reach is what is round because of what it is: an avatar, a dial, a radio mark, a thread's node. A cell's radius is its tissue's minus the padding, so concentric corners are automatic at every value. |
| `edge` | Margin between the screen edge and a tissue, in logical units. |
| `gap` | Distance between the shapes of one open cell — a capsule and the panel beside it, the pods and the list. |
| `pointer_light` | A soft light under the pointer, on the cell or panel it is over and only there, cut to its shape. Off by default. |
| `pointer_light_style` | `soft`, a plain glow, or `bioluminescent`: where the light falls, a living pattern in two tones of the background's own hue (noise warped by noise), brightest where it folds. The hand stirs it, not a clock: it flows as the pointer moves and is still when it stops, and runs on from one shape into the next. |
| `pointer_light_strength` | How strong that light is, as a percentage of the drawn one: 25 to 300, 100 by default. |
| `inner_light` | The glass of cells and panels catching light along its top edge, inside the rim; static. Off by default. |
| `depth` | The desktop gains depth under the pointer: the organisms and the wallpaper move against it, the organisms faster (at most 16 units each way at the normal step) than the wallpaper (at most 6, and it runs as far past every edge, so it is that much larger). One desktop, not one per screen: the pointer is placed in the box of every monitor and every screen moves together. On a window, both settle back. While it is on, the organisms' surface takes the pointer where no window is. Off by default. |
| `depth_windows` | Depth over windows too. No program hears the pointer over another's window and niri does not say where it is, so there the focused window stands in for it: where it lies, a tiled one at its column's share of the screen. With niri's `focus-follows-mouse` it follows the hand closely; without it, the desktop moves when the focus does. Off by default; nothing without `depth`. |
| `mycelium` | Streaks of light in the primary colour, a bright head and a fading tail, run out along hyphae and divide at every fork. Each hypha is grown once per picture: one of the wallpaper's own outlines (found once per picture) is the trunk, and branches leave it and each other, three deep, wandering and bending towards the nearest other outline. The datum is idle time: three faint, slow hyphae light while you work; from 20 seconds without input, more of them, brighter and faster over five minutes, up to ten at four times the speed, a screensaver; the first input brings them back to three. It pauses while windows cover the screen, in performance mode (its motion lever) and in focus mode. A heavy effect, recommended only on a powerful computer. Off by default; never with `colour_cycling` (with both set, the mycelium is drawn). |
| `colour_cycling` | The wallpaper's own colours turn in place, as Mark Ferrari's colour-cycling pictures do. Once per picture its colours are found (Genoma's `g.palette`: 48 colours by k-means in Oklab) and laid in short ranges of one hue and near lightness (at most 8 colours, 0.12 of Oklab lightness apart); each range turns at its own rate and way, blended between whole steps. One pass over the wallpaper gives each pixel the difference between what its two nearest colours have turned to and what they are, so the photograph keeps its detail and is never banded. The datum is idle time, as the mycelium's: at 60% while you work, a range turning a place every two seconds; from 20 seconds without input, wider and faster over five minutes, wholly cycled at a place and a half a second; the first input brings it back. 60 frames a second at most. It pauses while windows cover the screen, in performance mode and in focus mode. Off by default; never with `mycelium`. |
| `leaves` | Leaves in the theme's colours on the wallpaper, blown by the machine's fans, as the cilia organism's grass is (the processor's temperature where no fan is told). At the fans' idle speed they lie still along the foot of the screen and nothing is drawn again; as the fans rise, gusts lift more of them and carry them from left to right, faster; as the fans slow they come down, rocking, and lie where they land. One for every 64 units of the screen's width, 16 to 56. 60 frames a second at most. They pause while windows cover the screen and are away in performance mode and in focus mode. Off by default; goes with `mycelium` or `colour_cycling`. |
| `shadows` | An open cell casts a shadow outside its glass (tokens.css `--shadow`: 14 px down, 28 px blur, `theme.shadow`) — its panel and what buds out of it. It arrives once the shape is at size and leaves before it. None in performance mode with its blur lever on; never on the lock screen or the greeter. Off by default. |
| `alert_glow` | A cell in alert glows outside its pill in the alert colour, stronger the further past its threshold (a cell's `alarm()`; one with an outline is fully in alert). Off by default. |

The switches are the **Effects** of the Appearance page. The design draws none of
them (`docs/design/STYLE_GUIDE.md` §4); each is the person's choice, and each
follows a live value: where the pointer is, how far into alert a cell is. The
lights reach the lock screen and the greeter too.

The third margin of the family, the one between a tissue and the cells inside
it, is `tissue.padding` below, where it has always been. All three are read in
one place — `core/Metrics.qml` — and everything drawn takes its spacing from
there; they are what the settings cell's **Appearance** page moves. Scale is
not among them: it belongs to a membrane, and each membrane block declares its
own.

### `cell`, `tissue`

`cell.opacity`, `cell.blur` — cells always have their own background, and blur
applies to cells only. `tissue.opacity`, `tissue.padding` (2–12) — the tissue
background is a surface, not a border: at a wide padding the band reads as a
tray, and it is never blurred.

`tissue.opacity` ships at **0.5**, the value in `docs/design/tokens.css`. The
band is one continuous fill with the cell shapes punched out of it — never an
outline around each cell and never a rule drawn between two of them: it follows
the tissue's own radius, and the only places it shows are the margin around the
cells and the gap between them.

### `scrim`

On a membrane that reserves no space — every auto-hiding one, and a fixed one
that does not reserve — each tissue carries a halo of the palette's background
while the membrane is out: its own shape, blurred outward, so its cells are
read against it rather than against the window underneath, and the window is
left clean where there are no cells. `scrim.opacity` (0.85) is its strength,
0 switches it off; `scrim.reach` (32) is how far past the tissue it runs, in
logical units. It takes no pointer and is never blurred.

### `fonts`

Declared as roles, not names, so a machine without the intended faces degrades
rather than breaks. `expressive` carries human language (clock, window title,
track metadata, notification body); `technical` carries machine measurement
(percentages, frequencies, memory, labels, controls).
Settings → Appearance chooses both among the families installed; `technical` is
Orbitron by default, always at the head of its list. The lock screen, the greeter
and the apps on Genoma follow them.

`mono` (JetBrains Mono) is not a voice of the shell: it is what a grid of letters
is set in — a terminal on Genoma (Floema) — and it reaches those apps through
Genoma's theme file, with the sixteen terminal colours the templates derive.
Settings → Appearance chooses it among the monospaced families installed.

### `theme`

`source` is `matugen` or `manual`; `palette` names a file in
`~/.config/bioma/palettes/` or, when there is none of that name there, in
`config/palettes/`. Bioma ships `manual` with the `default` palette: its own
wallpaper and its own colours, until the theme cell is asked for others. A palette declares only the four interface roles —
`background`, `text`, `primary`, `secondary` — and a `name`. Light or dark is inferred from the
background's luminance, never configured.

The user's own palettes are made, edited and deleted in Settings → Appearance
(`custom-1.json`, `custom-2.json`, …) and can be written by hand or copied in
from somebody else: a file dropped into `~/.config/bioma/palettes/` appears in
the list at once. The greeter is given a copy of them.

`theme.pairs` is written by the shell, never asked for: each wallpaper
remembers the theme it was last worn with, `{ "source": "matugen", "scheme":
"scheme-content" }` or `{ "source": "manual", "palette": "custom-1" }`, keyed by
the image's path. Going back to a picture brings its theme back: its palette,
or matugen reading it with the scheme it was last read with. A picture becomes a
pair once it and the palette have stayed together for `timing.pair`
milliseconds (2000), so the ones a carousel runs past are not paired. A
picture never paired keeps the palette on screen; a deleted palette is
forgotten by every picture that wore it.

`theme.state` holds the three state roles in a `light` and a `dark` variant.
**These never come from matugen**: they are a semantic code, and a blue
wallpaper would turn them into three blues. The same hex values lose contrast on
a light background — amber especially — which is why there are two variants.
Six values, written once.

Everything else — elevated surface, muted text, borders, shadows — is derived in
code, and stays coherent by construction.

`theme.matugen.scheme` is a user choice, not a constant: content and tonal spot
from the same wallpaper give two different desktops. The theme cell offers it,
and writes `source`, `palette` and `matugen.scheme` back into the override layer
as they are chosen.

`theme.templates` lists the applications the palette is carried to, by
template id (`config/templates/builtin.toml`): by default `niri` alone, so a
first start leaves every other application's configuration as it was. The
theme cell's APPS capsule switches the others on and writes the list. Taking an id out undoes that template: the rendered file is removed
and the application's config unhooked. niri's template also sets the windows'
corner radius from `appearance.radius` — 20 px at 100 %.

### `timing`

The single named timing set. No duration is written anywhere else. `speed`
multiplies all of them, which is what makes a user-facing "animation speed"
setting possible.

Opening (250 ms) is slower than closing (150 ms) on purpose. Reach the opening
figure by tightening the cascade, not by shortening `grow`.

### `membranes[]`

| Key | Meaning |
|---|---|
| `monitor` | `primary`, or an output name. `primary` is the output marked `focus-at-startup` in niri's configuration (Settings → Monitors, ROLE), else the first screen |
| `edge` | `top` \| `bottom` \| `left` \| `right` |
| `reserve_space` | Cede a strip to the window layout. **Only horizontal edges may reserve** — geometric rule, no exceptions. The strip stays reserved even while a conditional cell inside is invisible, so windows never reflow. |
| `auto_hide` | Slide out of view, reveal on pointer-at-edge. Implies `reserve_space: false`. Governs every tissue on the membrane, the dock included. |
| `scale` | `compact` \| `normal` \| `comfortable` |
| `tissues` | Ordered list. Percentages are ceilings, not reservations, and must not exceed 100 in total; above that the system warns. Unused space stays empty. |

### tissues

`percentage` (anchored) or `anchor` + `margins` (floating), `orientation`,
`growth` (`inward` for a corner, `symmetric` for the centre), `padding`,
`opacity`, and the ordered `cells`.

`anchor` — `start`, `centre` or `end` — overrides the position a tissue would
take from its place in the list. The settings cell always writes it, because
six slots drawn on screen are positional: an empty middle one must not move the
two beside it.

A floating tissue's `anchor` is a corner or edge (`top-left`, `top`, `right`,
…), `centre`, or **`pointer`**: the tissue appears centred on wherever the
pointer is when its cell appears, kept on the screen, and opens towards the
larger half of it. It is for invoked cells — `{ "anchor": "pointer", "monitor":
"all", "cells": [ { "type": "audio", "visibility": { "type": "invoked" } } ] }`
brings the audio capsule up under the hand. With the pointer on another output
it takes the middle of this one after `timing.locate` milliseconds.
**Experimental, and not offered by the settings** (2026-10-15): a cell there
that is always shown stays wherever the pointer was when it appeared, and its
blur does not follow it. Only invoked cells belong there, and the Structure
page shows a pointer tissue only so that one already written can be removed.

Without `margins`, a tissue anchored to the top or the bottom never takes a
membrane's place: it sits just past the membrane's strip, on the line the
windows begin on. It holds that strip whether the membrane is there, hidden,
or not declared at all — then it is the strip one would take at the
membranes' `scale`, this monitor's or else any, so it follows the density.
On a side edge it does the same past a membrane, and keeps the screen-edge
margin when there is none.
`margins` written in the block are measured from the screen's edge and win.

The launcher, floating, is the panel itself, so it is invoked whatever its
block says: a panel always open would hold the keyboard for good.

Collision between tissues on one membrane is impossible by construction.
Floating tissues may overlap; that is not prevented.

**The tissues of a membrane share it whole**: the Structure page keeps their
percentages adding up to 100. Widening one narrows its neighbour — a corner's is
the centre, then the other corner; the centre's are both corners, half each —
switching one off leaves its share to its neighbours, and switching one on
divides the membrane in equal parts (33, 34, 33). None goes below what its cells
need, or below 5%. A membrane written by hand to some other total is read as it
is, and put right by the first change the page makes to it.

A percentage is a **ceiling, not a reservation**, and the tissue holds to it: it
hands out room in anchor order — the cells against the screen edge first, since
that is the end a tissue grows inward from — and a cell it cannot fit is not
drawn at all until there is room for it again. The shell says so once, naming
the membrane and the cell. A cell drawn outside its tissue, or off the screen, is
the one outcome a ceiling exists to prevent.

**The ceiling has a floor.** A tissue has to be granted at least what its cells
need at their narrowest: every `min_width` in it, one gap between each pair and
the tissue's own margin on both sides. Below that the membrane is drawn with
cells missing from it, which looks like a defect rather than a setting, so the
shell warns at startup and names the percentage to raise it to:

```
Bioma: the top membrane on HDMI-A-1 is granted less than it was asked to hold
     — tissue 2 holds 4 cells and needs 12% rather than 5%
```

Conditional cells count: a tissue that only fits while the notification is
away is a tissue that breaks when one arrives. The arithmetic is `Metrics.roomFor`,
and `Registry.roomFor` answers it for a list of cell blocks — which is how the
settings cell can refuse to add a cell to a tissue that cannot hold it, before
the cell exists.

### organisms

Read-only surfaces on the desktop, under the windows: the desktop's own
furniture, seen on an empty workspace. `docs/design/ORGANISMS.md` is the
specification. The base layer ships none.

```json
"organisms": [
  { "type": "clock", "monitor": "DP-1", "col": 0, "row": 0 }
]
```

| Key | Meaning |
|---|---|
| `type` | Which organism: `clock`, `media`, `vitals`, `calendar`, `weather`, `note`, `lava`, `cytoplasm`, `rings`, `osmosis`, `photoperiod`, `vacuole`, `sediment`, `nucleus`, `adipose`, `agenda`, `plankton`, `cilia` |
| `monitor` | As for a membrane: an output name, `primary` (the default) or `all` |
| `col`, `row` | The grid point of the organism's **top-left corner**, in modules (one template unit and one gap, 224 at the normal step) from the corner of the grid laid over the free area: the screen minus what the membranes hold, measured to the line the windows begin on. Fractions of a module are fine (`1.5`). An organism is always held wholly inside the grid |
| `x`, `y` | Read only when `col` and `row` are missing: the organism's **centre**, as fractions (0–1) of the free area. It stands on the nearest grid point, and the shell writes `col` and `row` the next time it is dropped |
| `size` | `compact` \| `normal` \| `comfortable`. Without it, the membranes' `scale` |
| `id` | Written by the shell, so an organism keeps its place on screen while the list changes around it. A block written by hand needs none |

The clock organism shows 12 or 24 hours as the clock cell's `format` says. The
media organism takes `"band": false` to show the cover without the
visualiser; the vitals organism takes `"layout": "square"` for a 2 × 2 block
instead of a row. The note organism takes `"file"` — a Markdown file, `~` for
the home — and `"height"`: `short`, `medium` (the default) or `tall`. The cilia organism
takes `"colour": "state"` for the state colours instead of the theme's, and `"wind": "heat"`
to be driven by the processor's temperature, from `"cold"` (48) to `"hot"` (90), instead of
the fans.

Every kind has a size of its own in grid units — its template, `docs/design/ORGANISMS.md` —
and the options above choose among templates where a kind has more than one: the note's height
is 2 × 1, 2 × 2 or 2 × 3, the vitals' square 2 × 2 rather than a row.

### arrange

| Key | Meaning |
|---|---|
| `grid` | How many squares the arrange grid divides one module into: `1`, `2` (the default), `4` or `8`. The wheel changes it while arranging, and it is written on leaving |

### presets

Saved layouts, written by the Structure page and never by hand. Each one is the
whole composition — `membranes`, `floating` and `organisms`, on every monitor —
under a name, and putting one back writes those three lists in a single write.
These are the user's own; the list starts empty.

Beside them stand the three Bioma ships as starting points (PRD §3.7, amended
2026-10-13): **Complete**, **Minimal** and **Empty**, one file each in
`config/presets/`, offered by the setup and listed after the user's on the
Structure page. A shipped file has a `name`, an `order`, a `line` saying who it
is for, and the three lists — or `from_base`, naming lists it takes from the
base layer instead: Complete borrows the default's `membranes` and `floating`
and adds organisms of its own. Applying one copies its lists into the override,
where they are the user's; their names are reserved, and they cannot be
forgotten.

| Key | Meaning |
|---|---|
| `saved` | `[{ "name", "membranes", "floating", "organisms" }]`, in the order they were made |
| `active` | The name of the one last put back or saved; empty after *New*, or before the first one |

A preset names monitors the way the layout does, so one made with a screen that
is not connected keeps that screen's blocks, and they appear when it returns.
The same three things answer a key: `scripts/ipc presets apply <name>`,
`presets save <name>`, `presets create` (an empty layout), `presets list` and
`presets current`.

### actions

Quick actions (CELLS.md §20), written by the Settings cell's ACTIONS page. The
page makes at most eight, as many as the ring at the pointer holds, clockwise
from the top; a longer list written by hand is kept, and the ring shows its
first eight. Every one also runs from a key of its own: `scripts/ipc actions run <name>`. `actions list`
names them, `actions ring` brings the ring, as `cell toggle actions` does.

| Key | Meaning |
|---|---|
| `macros` | `[{ "name", "icon", "steps" }]`, in the ring's order. `name` is unique; `icon` is one of the `action-*` glyphs |

A step is a `type` and what that type holds. They run in order, each once the
one before has finished; one that cannot run stops the macro and a
notification says which step and why.

| `type` | Holds | Does |
|---|---|---|
| `launch` | `app`, a desktop entry id | starts it as the launcher does; niri's window rules place it |
| `open` | `path` (`~` allowed) | opens it in the application for its kind |
| `volume` | `percent` 0–100 | the output's volume |
| `brightness` | `percent` 1–100 | the display's brightness |
| `settings` | `groups` (`appearance`, `sounds`), `values` `{ path: value }` | writes the captured values back in one write |
| `monitor` | `output`, `on` | switches that monitor; never the last one on |
| `preset` | `name` | puts the layout preset back |
| `wallpaper` | `path`, one of the favourites | sets the wallpaper |
| `quiet` | `on` | do not disturb |
| `profile` | `profile`: `saver`, `balanced`, `performance` | the power profile |
| `performance` | `on` | Bioma's performance mode, as its key does; off, it stays off while a game holds it |
| `night_light` | `on` | the night light, as its key does: until the next time it changes by itself |
| `timer` | `minutes` | starts the timer |
| `wait` | `seconds` | waits |
| `command` | `command` | `sh -c`, as a user service of its own, not waited for |

A `settings` step keeps the values as the shell read them when captured — the
default and the override together — so putting it back undoes a change made
since, even to a value equal to the default. `appearance` is the Appearance
page plus the palette (`appearance.*`, `tissue.*`, `cell.*`, `scrim.opacity`,
`timing.speed`, `theme.source`, `theme.palette`, `theme.matugen`); `sounds` is
the Sounds page.

### setup

The first-run walk-through (docs/design/SETUP.md), written by the shell.

| Key | Meaning |
|---|---|
| `pending` | `true` from the first start until the walk-through is done or skipped: it opens again at every start meanwhile |
| `done` | `true` once DONE or SKIP SETUP was pressed. After that it opens only by `scripts/ipc setup open` |

It opens by itself only when the shell starts with no override file at all, so
an existing configuration never sees it.

### news

What a new version brings, shown once after an update (docs/design/NEWS.md),
written by the shell.

| Key | Meaning |
|---|---|
| `seen` | the last version whose notes were shown (`1.0.0-beta.86`). When the shell starts on another, the settings cell opens on the releases since this one, from `CHANGELOG.md`. Afterwards: READ on Settings → About, or `scripts/ipc news open` |

### updates

Newer versions of the suite's installed packages, on the AUR.

| Key | Meaning |
|---|---|
| `check` | Whether the AUR is asked, a few minutes after the shell starts and then every six hours (true). A version found is announced once, in a notification whose Update opens a terminal on `yay -Syu` (or paru's, pikaur's); nothing is installed by the shell. The request names the whole suite, never what is installed, and none is made where nothing of the suite is a package. CHECK NOW on Settings → About, or `scripts/ipc updates check`, asks whatever this says |

### weather

Where the weather organism reads the weather for, and the place whose sky the
photoperiod organism draws. The settings write the
city; the shell finds it with Open-Meteo's geocoder the first time and writes
the rest beside it, so later starts go straight to the forecast.

| Key | Meaning |
|---|---|
| `city` | The place, as typed |
| `place` | The place's name as the geocoder spells it — what the organism shows |
| `latitude`, `longitude`, `located_for` | Written by the shell. Coordinates are trusted only while `located_for` is the `city`; change the city and it is looked up again |
| `minutes` | How often the forecast is asked for while an organism shows it. Default 30 |

The forecast comes from Open-Meteo (no key, metric units), through the proxy
when one is on. A reading older than two hours is not shown. The photoperiod
needs only the coordinates: it works the sun and the moon out itself and asks
nothing more of the network.

### calendar

The calendars the clock cell's agenda and the agenda organism read. The clock
writes them: open it, **+ Calendar**, then switch on a calendar of an account
in GNOME Online Accounts, or paste an iCal address.

| Key | Meaning |
|---|---|
| `sources` | The calendars. `{ "goa", "href", "name" }` is a calendar of an Online Accounts account: GOA keeps the sign-in, Bioma asks it at each reading and keeps nothing. `{ "id", "name" }` is a pasted address, kept in the keyring under that id. `{ "url", "name" }` is an address written by hand, or pasted on a machine with no keyring: `https://`, `webcal://` or a file |
| `days` | How far ahead events are read. Default 62: this month and the next |
| `minutes` | How often they are read. Default 15 |

Online Accounts covers Google, Microsoft 365 / Outlook.com (read through
Microsoft Graph, since Microsoft has no CalDAV), Nextcloud and any WebDAV/CalDAV
server (mailbox.org, Posteo, Fastmail). Outside GNOME its accounts are added
with `gnome-online-accounts-gtk`. A calendar that cannot be read shows its last
copy, and says why under the clock's agenda.

### cells

| Key | Meaning |
|---|---|
| `type` | Which cell |
| `enabled` | |
| `visibility.type` | `always` \| `conditional` — whether the cell is on screen without being asked for. **Every cell answers a keybind** regardless: on a membrane it opens where it is, in a floating tissue it appears there, and placed nowhere on the monitor it is summoned into the middle. `invoked` still reads, for a block that should exist only while asked for. A cell may be in **one place per monitor** — one tissue, on a membrane or floating — and the settings cell will not give it a second. |
| `visibility.enter` / `exit` | Dual threshold. Distinct values on every boundary, so the state cannot flicker around one. Omitted, the cell's domain answers — `cells/Registry.qml` holds the grammar each condition means, and zero would have been met by a condition of zero. |
| `visibility.confirm` | How long the condition must hold before appearing. |
| `visibility.dwell` | How long the cell remains after the condition lapses. Omitted, the domain's own figure applies: a window title goes in 200 ms because with no window it has nothing to name, a sound level takes four seconds to be forgotten. |
| `visibility.shortcut` | For `invoked`. |
| `min_width` | Below it the cell prefers not to appear rather than appear illegible. A generous minimum also stops small content changes producing motion. Omitted, the cell's own floor from `cells/Registry.qml` applies; this raises it, and the tissue's percentage has to cover the sum. |
| `width` | An **object**, not a bare number — `{ "elastic": true, "max_percent": 25 }` — so a per-cell weight stays possible later. |
| `type` names | Renamed types keep working under their old name: `session` is `system` since 2026-09-23, `sinestesia` is `media` since 2026-10-07. The settings cell writes the new one. |
| `options` | Per-cell domain settings. The clock takes `format` (`24h` \| `12h`), vitals `gpu`, and notifications `show`: `all` (the default — urgent first), `urgent` or `ordinary`. Two notification cells in a column, `urgent` above `ordinary`, are how the ordinary ones keep going past a critical one that does not leave by itself. |

Confirm and dwell are asymmetric on purpose: appear promptly, leave slowly.

What `conditional` means is the cell's own, from `cells/Registry.qml`:

| Cell | Conditional means |
|---|---|
| `clock` | the minute the hour strikes |
| `workspaces` | five seconds after the active workspace changes |
| `vitals` | while an indicator is critical — its load at the alert threshold, the battery's being how empty it is — believed after a second |
| `audio` | five seconds after the volume or the mute changes |
| `connectivity` | five seconds after something connects that was not connected: the wire, a wireless network, a Bluetooth device |
| `tray` | from an item changing state until the pointer has been over the cell, then five seconds |
| `theme` | five seconds after the palette changes |
| `utility` | five seconds after a screenshot, Bioma's own or niri's, and for as long as a recording runs or waits for its answer |
| `session` | while a restart is due: the running kernel's modules are gone from disk |
| `dock` | while the desktop is showing — the active workspace on its monitor has no windows |
| `window_title`, `media`, `notifications` | a window has the focus, sound is playing, something was said |
| `privacy` | while the microphone, a camera or the screen is being taken, then two seconds |
| `timer` | while a timer runs, or waits, paused, to be resumed |
| `download` | while a browser's partial file in the downloads folder is growing, until a minute after it stalls |
| `drives` | while a removable drive is attached |
| `performance` | while performance mode is on — by its key, or by a game or an application on its list |

The five seconds are the dwell, so a block may set its own (`visibility.dwell`),
and the pointer on the cell holds it. Nothing that happens in the first
`timing.settle` milliseconds after start counts as an event.

Launcher, session menu and settings are not a separate category — they are cells
whose visibility is `invoked`. The system needs no second model for them.

### Service sections

One block per service singleton, holding what the *domain* needs rather than
what a cell displays. A cell's own settings live in its `options`.

| Key | Meaning |
|---|---|
| `audio.limit` | Whether Bioma stops at 100% of the volume: the wheel on the volume cell, the volume keys, `ipc audio`. On by default; off, they go on to 150%, PipeWire's amplification. A volume another program takes past 100% is left alone and shown as it is. Set from the settings cell's Sounds page. |
| `audio.monitor_signal` | Whether the peak monitor on the default sink runs. It is the media cell's visibility condition, and it is the only continuous audio work in the shell. On a sink whose channels are AUX (a pro-audio interface), Quickshell's monitor reads nothing, so `sinestesia-bands --peak` runs in its place: one capture either way. |
| `audio.step` | How far one notch of the wheel moves the volume cell, as a fraction of the travel. The wheel is that cell's main interaction, and a mouse with a coarse wheel and a touchpad want different answers. |
| `niri.focus_ring` | The width of the focused window's ring, in logical pixels (2, a cell's rim). Rendered into niri's template, `bioma-theme.kdl`, which is included last and so wins over a width set in niri's own files; with the niri template switched off, the settings page writes the width into niri's files instead. Set from the settings cell's Niri page, whose other settings — gaps, focus following the pointer, workspaces, startup, window rules — are niri's own and are written into niri's files in place, never kept here. |
| `sinestesia.bands` | How many bands `tools/sinestesia-bands` emits per frame (the section keeps the name of the visualiser the band comes from; the cell is `media`). The cell folds them down to the fourteen it draws contracted and the thirty-four it draws open, so this is the resolution the folding starts from, not the number of bars. |
| `sinestesia.fps` | Frames per second out of the tool. Sixty is what Sinestesia itself runs at. |
| `sinestesia.gain` | Multiplier applied after the dB mapping, 0.1 to 10. The mapping puts −70 dB at nothing and 0 dB at full; quiet material needs more than 1. |
| `sinestesia.source` | `output` — the default sink's monitor, everything the machine plays — or `input`, the default source. |
| `sinestesia.effect` | How the band draws the sound, in the media cell, its open capsule and the media organism alike: `bars`, `plasma`, `vesicles` or `eardrum` (the default, Akusen 2026-10-29) — CELLS §04. Chosen from the dropdown on the Media row of the Cells page. |
| `brightness.backend` | `auto` \| `backlight` \| `ddc` \| `none`. `auto` prefers a real backlight and falls back to DDC. |
| `brightness.display` | Which DDC display to drive, by connector (`DP-1`) or I²C bus. Empty means the first found. |
| `capture.what` / `capture.from` | The last pair the utility cell used — `image` \| `video` \| `text` \| `colour`, and `screen` \| `window` \| `region`. Written by the cell itself, so the common case stays one press. Colour remembers the tab and no place. |
| `capture.colours` / `capture.colour_count` | The colours picked last, newest first, as hex, and how many are kept (8). Written by the utility cell; the Colour tab shows the first two. |
| `drawing.tool` / `drawing.colour` / `drawing.freeze` | The drawing sheet's tool (`pen`, `arrow`, `rect`, `marker`, `text`) and colour (`primary`, `secondary`, `alert`, `text`), as used last, and whether the screen is frozen under the drawing as it was when the sheet was asked for (`false`). Written by the sheet itself. |
| `capture.folder` / `capture.video_folder` | Where stills and recordings are kept. A recording is written to a temporary directory first and moved here only when saved, so a discarded one never appears. |
| `capture.notify` | Whether a saved screenshot or recording is announced with a notification whose action, "Open folder", opens where it went (true). |
| `capture.clipboard` | Whether a capture also takes the clipboard. §9.6 wants it; a window capture always does, because the compositor is what produces the image. |
| `capture.ocr_language` | tesseract language code. |
| `capture.fps` / `capture.codec` / `capture.bitrate` | H.264 at 60 fps by default, no audio. `fps` is a ceiling: the recorder copies a frame only when the screen changes, so a still screen records at far less. |
| `capture.dictation.model` | The whisper.cpp model dictation uses. The default is the one the package installs, `large-v3-turbo` quantised to q5_0. Without the file, DICTATION is drawn unavailable. |
| `capture.dictation.language` | Whisper's language code (`it`, `en`, …), or `auto` to detect it on every take. |
| `capture.dictation.max_seconds` | The longest take (120). Past it, listening stops and what was said is transcribed, so a forgotten toggle does not leave the microphone open. |
| `capture.dictation.terminals` | Window `app_id`s that paste with Ctrl+Shift+V rather than Ctrl+V — for dictation and for the emoji cell alike. |
| `wallpaper.folder` | Where the theme cell's carousel looks for images, after Bioma's own in `assets/wallpapers/` — the forest, and the tissue in a dark and a paper version — which it always offers. A human writes this one, so `~` and `$HOME` are expanded. Until an image is chosen, Bioma shows `assets/wallpapers/bioma-forest.jpg` on the desktop, the lock screen and the greeter. |
| `wallpaper.thumbnails` | Whether a small copy of each image is cached under `~/.cache/bioma/thumbnails` and shown instead of the image. Off, the carousel reads the photographs themselves — slower on the first look at a large folder, and the same cell. Needs ImageMagick; without it the service falls back to the images by itself. |
| `wallpaper.favourites` | The images marked with the star in the theme cell's grid, as paths. They come first in the grid and in the carousel, in the library's own order among themselves. The star writes it. |
| `wallpaper.picker` | How the theme cell offers the images: `carousel`, the current one in the middle and its neighbours half-seen, stepped with the wheel; or `grid`, three to a row, scrolled, chosen with a press. The switch in the corner of the picker writes it. |
| `timing.welcome` | How long the greeter's welcome — the name, "Welcome to" and the logotype — stays before the screen fades to black and the session starts. A dwell, so `speed` does not touch it. |
| `timing.welcome_open` / `welcome_stagger` / `welcome_fade` | The welcome's own pace: how long each of its lines takes to open, how far apart they start, and how long the screen takes to go dark. Slower than the rest of the shell on purpose; `speed` scales them. |
| `timing.hush` | How long after dictation has pasted the clipboard cell stays silent (1000). The restore of what was copied before reaches the history a moment later, and it is not a copy to announce. A dwell, so `speed` does not touch it. |
| `timing.fling` | How far back a touchpad stroke is read for the speed a list keeps when the fingers lift (80). Qt on Wayland gets no momentum after a touchpad scroll, so the list carries the fingers' own speed on at its own deceleration; fingers that stopped for longer than this before lifting leave the list where it is. A measurement of the hand, so `speed` does not touch it. |
| `timing.overview_settle` | How long after niri's overview opens or closes the membranes declare their blur again (800). niri keeps the old blur when a region shrinks during the overview's own animation — the window title leaving as the overview takes the focus — and only a region sent again clears it, so this has to outlast that animation. Not an animation of Bioma's, so `speed` does not touch it. |
| `timing.loader` | The loader's round trip, out and back. It is the only motion in the shell that runs while nothing is being measured, because the movement is the measurement: it means "no value yet" and stops on the frame the value arrives. `docs/design/icons/LOADER.md` is its whole contract. |
| `notifications.quiet` | Do not disturb. Everything still arrives and everything is kept; what stops is the appearing. The cell writes this itself, from the history panel where it is looked for. |
| `notifications.dwell_low` / `dwell_normal` | How long a notification stays, by urgency. A critical one never leaves by itself, as the freedesktop convention requires, and a sender that asks for a particular time gets it — it knows something about its own message. |
| `notifications.queue_cap` / `burst_window` | Past this many in this long, a burst stops queueing and becomes a count: twenty in ten seconds is a system update, and without a cap the cell would be occupied for minutes. A critical one never counts towards it. |
| `notifications.history` | How many are kept for the history panel. In memory: the freedesktop server owns no store, and a shell that wrote every notification to disk would be keeping a diary nobody asked it to keep. |
| `clock.zones` | The other places the opened clock shows, as IANA zones (`Asia/Tokyo`). The clock cell adds and removes them itself. |
| `clock.timer` / `clock.alarm` | The timer's last length in seconds, and the alarm as `{ "hour", "minute", "on" }`. Both are written by the clock cell; they end in a critical notification and the freedesktop alarm sound. |
| `proxy.profiles` / `proxy.mode` | Proxy profiles — `{ "id", "name", "type": "http" \| "socks5", "host", "port", "noProxy", "triggers": [{ "kind": "vpn", "uuid" } \| { "kind": "wifi", "ssid" } \| { "kind": "wired" }] }` — and which is on: `auto` (the first whose trigger matches), `off`, or a profile's id. Written by the connectivity cell. The one on is set as the desktop's proxy (`org.gnome.system.proxy`) and handed to the programs the shell starts as `http_proxy` and the rest. With no profiles the shell leaves the desktop's proxy alone. |
| `keyboard.layouts` | The layouts the keyboard cell has set, as `[{ "layout": "it", "variant": "" }]`, in order — the first is the one the compositor starts with. Absent until the list is first changed from the cell; until then the layouts are whatever the system and the compositor's configuration already say. Written as the compositor's `bioma-keyboard` file, and again for another compositor when its setup step runs. |
| `compositor.<name>.<setting>` | What the HYPRLAND or UMBRIEL settings page has set (`compositor.umbriel.gaps`, `compositor.hyprland.follows`, …), written whole into that compositor's `bioma-settings` file. A setting absent here is left to the compositor's own files. There are also `layouts` (`{ "monitors": { "DP-1": "master" }, "workspaces": { "3": "scrolling" } }`, on Umbriel `"DP-1:2"`, a workspace's own over its monitor's over `layout`) and `rules`, one per application: `{ "app", "opacity", "floating", "width", "workspace" }`, and on Stroma `"rack"` (its dialogs in a rack) and `"group"` (its new windows as tabs of the one it has); `workspaces`, the named ones: `{ "name", "output" }`; and on Stroma `tissues`, the applications whose windows bind into a tissue by themselves, side by side in this order, when two of them or more are in one scrolling workspace: `{ "name", "apps" }`, an application in one of them at most. |
| `monitors.hyprland` / `monitors.umbriel` | What the MONITORS page has asked for off niri, as `{ "outputs": { "DP-1": { "x", "y", "vrr", "hdr", "white", "scale" } }, "primary": "DP-1" }`, written whole into that compositor's `bioma-monitors` file. On niri the page writes niri's own `output` sections instead. |
| `clipboard.history` | How many copies the clipboard cell keeps (50). Kept in `~/.cache/bioma/clipboard`, private to the user, while the shell runs; what a password manager marks sensitive is never kept. |
| `polkit.agent` | Whether Bioma is the session's polkit agent (true): the one that asks for the password when something needs permission, through the polkit cell. polkit takes one agent per session, so with another one started too — polkit-gnome from niri's `spawn-at-startup` — whichever registers first answers; take the other out of the autostart. Off, Bioma leaves it to another. |
| `drives.include_loop` | Count loop devices the user set up (`udisksctl loop-setup -f image`) as removable drives (false). It is there so the drives cell can be tried without a stick in the machine. |
| `emoji.tone` | The skin tone the emoji cell sends, for every emoji that has one: `0` none (the standard's yellow), `1`–`5` light to dark. The tones beside the cell's field write it, and so do Tab and Shift+Tab. |
| `emoji.recent` / `emoji.recent_count` | The emoji sent last, newest first, as base characters so a new tone reaches them, and how many are kept (20). Written by the cell; with an empty field they come first, and they lead the search among equals. |
| `dock.pinned` | The applications the dock keeps, by desktop entry id, in the order they are shown. Empty is a legitimate setting: with nothing kept the dock is a window list. |
| `dock.launcher` | The launcher's glyph at the head of the dock, set apart by a line; pressing it is Mod+Space. Off by default; the switch is on the Dock's row of the Cells page. |
| `session.lock` / `session.suspend` / `session.restart` / `session.shutdown` / `session.logout` | Each is a list — the program and its arguments. None of the five is universal: a lock screen is a choice, systemd is not the only init, and leaving the session is a different sentence on every compositor. The defaults are `loginctl lock-session` — which Bioma's own lock screen answers — and `systemctl suspend|reboot|poweroff`; `session.logout` is `"compositor"` by default, which asks whichever compositor runs (niri, Hyprland, Umbriel) to quit without asking again. An empty list shows the action as unavailable. |
| `lock.idle_minutes` | Lock after this many minutes without input (10). `0` never. An application that inhibits idle — a video playing — holds it off. Set from the settings cell's Session page. |
| `greeter.directory` | Where the greeter's copy of the desktop is kept (`/var/lib/bioma-greeter`). The shell refreshes it whenever the configuration, the wallpaper, the palette, the monitors, the keyboard layout, the cursor or the avatar change. Without the directory nothing is copied. |
| `lock.before_sleep` | Lock before a suspend, holding the suspend back until the screens are covered (true). |
| `blank.idle_minutes` | Power every monitor off after this many minutes without input (0, never), through the compositor — niri, Hyprland and Umbriel can; elsewhere nothing happens. Any input brings them back, the mouse too. It is apart from the lock: it may come before it or after. An application that inhibits idle holds it off, as it holds off the lock. Set from the settings cell's Session page. |
| `sleep.idle_minutes` | Suspend after this many minutes without input (0, never). It runs `session.suspend`, so with `lock.before_sleep` the session locks first; an application that inhibits idle holds it off, as it holds off the lock. Set from the settings cell's Session page. |
| `sounds.login` / `sounds.notifications` / `sounds.cells` / `sounds.alerts` | Bioma's sound effects, one switch per kind of event (all true): a chord when the desktop first appears in a session (a mark in `$XDG_RUNTIME_DIR` keeps a shell restart from playing it again); two droplets when a notification appears — one whose sender asks for its own sound (`sound-file`, `sound-name`) plays that instead, and `suppress-sound` plays nothing; a bubble when a cell's panel opens and closes on request; a low note when a CPU, memory or GPU load, or a battery running on itself, crosses into the alert colour. Set from the settings cell's Sounds page. The sounds are synthesised by `tools/sounds` into `assets/sounds` and played with `pw-play`; `scripts/ipc sounds play <name>` plays one. |
| `sounds.volume` | The effects' volume, 0 to 1 under the system's (0.6). `0` silences all of them. |
| `night_light.auto` | The night light comes and goes by itself (false). By hand it is `scripts/ipc nightlight on`, `off`, `toggle`, `status`, until the next time it would have changed by itself. |
| `night_light.follows` | What it goes by: `sun`, from sunset to sunrise at `weather.city`, or `hours`. |
| `night_light.from` / `night_light.to` | The two hours, `HH:MM` (21:00, 07:00): half an hour to warm from the first, half an hour to go before the second. |
| `night_light.temperature` | How warm, in kelvin (4000): 2000 the warmest, 6000 the least; 6500 is daylight. |
| `performance.manual` | Performance mode switched on by hand (false): the key (`scripts/ipc performance toggle`, Mod+Alt+G as shipped), the performance cell or the Settings page write it, and it stays across a restart. CELLS §21. |
| `performance.gamemode` | Performance mode comes on by itself while a game is registered with GameMode (true), and goes when it leaves. |
| `performance.apps` | App-ids that bring performance mode on while one of their windows is open (empty). `*` stands for anything; case does not count. Steam's games are `steam_app_*` under XWayland and `steam_proton` under Proton's Wayland driver. Written by the Settings page, which offers the windows open now. |
| `performance.suspend.motion` / `organisms` / `wallpaper` / `blur` / `transitions` / `polling` | What performance mode quietens, each true by default: the live indicators held still, the organisms put away, the overview's backdrop put away and one picture kept, no blur and no shadows, every movement in one frame, the vitals sampled every `vitals_interval`. |
| `performance.vitals_interval` | How often the vitals are sampled in performance mode with `polling` on, in milliseconds (10000, never under 2000). |
| `sounds.alert_gap` | Seconds a value must stay out of the red before turning red again sounds again (300), so a load that hovers at the threshold is one alert, not forty. |
| `vitals.interval` | Sampling cadence, milliseconds. One cadence for load, memory, clock and GPU — they are read at the same instant so they can be compared. |
| `vitals.clock_average` | How many samples the CPU clock is averaged over. **Not optional** (PRD §9.2): the raw clock swings hundreds of megahertz between samples and an unsmoothed beat is arrhythmic. At the default cadence, 5 samples is ten seconds. |
| `vitals.gpu_card` | Which card to sample, matched against its sysfs path (`card1`). Empty picks the one with the most VRAM, which on a machine with an integrated and a discrete GPU is the discrete one. |
| `vitals.process_interval` | Cadence of the process list, which is sampled **only while the expanded cell is open**. |
| `vitals.process_count` | How many processes `ps` returns. Full process management is an application, not a cell. |
