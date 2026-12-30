# Bioma — the thirteen cells

One section per cell, in PRD order. Each gives the contracted state, the limit cases, the
expanded state where there is one, behaviour, measurements, and what was decided or left open.
Cross-cutting rules are in `STYLE_GUIDE.md` and are assumed here, not repeated.

Three decisions close open questions from the PRD **against** what the PRD suggested. They are
marked, so a later reading does not mistake them for oversights: workspaces list their own
monitor (§9.3), the theme cell animates only on theme change (§9.7), do-not-disturb lives in
the notification history (§9.10).

---

## 01 · Window title

*Conditional · elastic width · no expanded state.*

The cell that says which window has focus. One of the two exceptions to the silence rule: the
text is always there, because without a name a window cannot be recognised. Lives in the
floating centre tissue, next to the clock.

**At rest** — resolved application icon in a dark circle with a thin outline, then the title in
IBM Plex Serif 14.5.

**Limit cases** — long title: ellipsis at the limit, never wrapping, never shrunk. Unresolved
icon: neutral fallback glyph, never another application's logo. No focused window: the cell
disappears and the tissue closes symmetrically.

**Behaviour**
- Conditional visibility: it exists only while a window has focus.
- Elastic width with a declared minimum and a cap as a percentage of screen width. The minimum
  stops a title change from making the tissue dance.
- Click centres the window on screen through the niri action.
- Title changes: browsers rewrite on every tab. The text must be delayed and cross-faded, not
  swapped abruptly.

**Why** — the title is **human language**, so IBM Plex Serif: it is the choice that gives the shell
its identity, because at rest this is one of the few visible strings. The icon sits in a dark
circle with a thin outline: application icons are third-party and stylistically unrelated, and
the circle makes them a family. The icon is the only element that does not follow the palette,
because it belongs to the application; the fallback does follow it. No expanded state, because
expanding this cell would add nothing the window does not already say.

| Measure | Value | Note |
|---|---|---|
| cell height | 40 px | normal scale, like every contracted cell |
| icon | 30 px | circle, rim outline |
| min width | 186 px | stabiliser |
| max width | 28% of screen | then ellipsis |
| title change | 180 ms debounce | then cross-fade |

**Decided** — the fallback glyph is `app-fallback.svg`, drawn with the icon series from the
mark's parameters; the neutral placeholder in the design is gone.

---

## 02 · Vitals

*Always or conditional · animated indicators · click sorts.*

The machine's vital signs. At rest they are only shapes that move: no digits, ever. Expanded it
becomes a small process manager, where the indicators double as the sort control. The
composition changes with the hardware: three indicators on a desktop, four on a laptop.

**At rest** — CPU ring with a beating dot, RAM ring filling with liquid, GPU ring with an
orbiting satellite, battery where one exists: the **nucleus** (ORGANISMS §14) in small. 26 px
each, 10 px apart.

**The battery** — since 2026-11-05, at Akusen's request, the nucleus organism at the size of a
vital, in place of the charge that filled sideways. Inside the ring, which keeps the family, the
mass is the nucleus's tissue (`genoma/components/nucleus.wgsl`, the cytoplasm's field): its
**area** is the charge's share of the inside of the ring, over the envelope's faint fill.
Charging, **drops** are born against the inside of the ring and fall onto the mass and melt into
it, as often as watts go in. Discharging it is **still** and only shrinks with the charge — a
swell, tried first, beat like the processor's heart (Akusen, 2026-11-05). Full on the
mains it is still, and a **bolt** is cut out of it — a hole, showing whatever the indicator sits
on. Colour is `stateFor(1 − level)`, ring and mass alike. Performance mode stops the
drops; the bolt stays.

| Battery | Value | Note |
|---|---|---|
| mass | radius 0.86 × inside of the ring × √level, at least 3 grid units | 0.86, not the organism's 0.92, so a drop near full still has a wall to come from |
| drops | radius 0.13 × the ring's; 0.3 to 2.5 a second, 1 per 20 W in | three in flight; falling at 260 / 70 envelopes a second², taken in where they touch (0.25 s) |
| bolt | the 64-grid bolt of the Quickshell vital | full on the mains: not discharging, plug in, level ≥ 99.5 % |

**Expanded, desktop (three domains)** — three horizontal pods 236 × 108 in a column, each hung
on its own thread, and a 372 px list panel to the right. Pod bottoms align with the panel.

**Expanded, laptop (four domains)** — the pods become **vertical capsules** 120 × 178 in a 2 × 2
matrix, and the list gets one more row. With four domains, stretching the column would turn the
cell into a tall strip.

**Behaviour**
- Click an indicator: sorts the list by that domain. The dot beside the label says which sort is
  active, repeated in words in the search field.
- **Sorting stays a user choice**: it does not change by itself, not even when a domain goes
  critical.
- Closing a process: the row turns into the confirmation, with Cancel and Close. No dialog
  arriving from outside.
- Visibility: always, or conditional on a vital going critical; either way invokable by
  shortcut.
- The search field is the launcher's: lens in the primary, IBM Plex Serif, no well.
- Where Soma, the suite's system monitor, is installed, its glyph (18, primary) stands at the
  end of the search row, after the sort's words: it opens Soma on the same order and closes
  the cell. Elsewhere it is absent and the row is as it was.

**Why** — at 100% the RAM ring becomes a full disc pulsing in the alert colour — never a dot
inside a ring, or it would look like a critical CPU exactly when the two need telling apart. The
battery's nucleus is a mass inside a ring too, and is told from the processor's heart by its
tissue (soft-edged and lit, the heart a flat lit disc), its size (the charge, where the heart's
is fixed) and its motion (still in discharge, drops falling in while charging; the heart a sharp
beat and a wait). Near empty the two
come closest in size; that is the case to watch on the laptop.

| Measure | Value | Note |
|---|---|---|
| contracted indicators | 26 px | 10 px pitch, in a 40 px cell |
| horizontal pod | 236 × 108 px | three domains, 24 px pitch |
| vertical pod | 120 × 178 px | four domains, 2 × 2 matrix; a full pill (vertical capsule), BATTERY shortened to BAT |
| indicator in pod | 62 / 56 px | horizontal / vertical, 1.5 px ring |
| list panel | 372 × 372 / 380 px | height matches the pod column: 3 × 108 + 2 × 24, or 2 × 178 + 24 |
| search field | 40 px | lens 16 in primary, IBM Plex Serif 14.5 |
| process row | 30 px | icon 20, name IBM Plex Serif 13, value Orbitron 13 |
| threads | 24 px | pod → pod and pod → panel, nodes at both ends |
| cascade | 250 ms | header → thread → panel → pods at 16 ms |

---

## 03 · Workspaces

*Always visible · opens downward · one per monitor.*

The active workspace, and on demand the list of the ones on its screen. Lives in the left
tissue and opens downward, aligned left.

**At rest** — the two-stacked-bars icon and the workspace name in IBM Plex Serif; if the workspace has
no name, its number in Orbitron. Width changes only on workspace change.

**Limit cases** — unnamed workspace: the number, and the cell fits it — the minimum is for names,
which come in every length; a number does not. Long name: ellipsis at the limit. Shortcut change: the bars **shift one step** in the direction of the jump, 180 ms.

**Expanded** — a rectangular panel: round buttons with the numbers on the left, names in
IBM Plex Serif on the right. Five rows visible, then it scrolls with the active workspace always
inside. The well clips the scroll, never the panel.

**Behaviour**
- Click the cell opens and closes the list; click a row jumps and closes immediately — the
  action is done, staying open would be noise.
- Wheel on the cell: previous and next workspace without opening anything.
- Shortcut change: even without touching the cell, the icon shifts one step. It is the
  confirmation that the command arrived, for someone changing workspace from the keyboard.
- One cell per monitor, each listing its own screen. No grouping and no monitor labels.

**Why** — buttons left, names right: the button column reads at a glance — how many and where
you are — and the names stay outside, where they can be long without deforming anything. The
number is machine and sits in the button in Orbitron; the name is human and sits beside it in
IBM Plex Serif: two languages, kept apart in space too. A workspace with no name shows its focused
window in plain text — repeating "Workspace 4" next to the button with a 4 adds nothing. The
trailing empty workspace, which niri always keeps, has a dashed button: it is a place, not a
content. The icon does **not** count workspaces: how many there are is what the list is for, and
an indicator repeating in miniature something already legible elsewhere adds noise.

| Measure | Value | Note |
|---|---|---|
| contracted cell | 40 px | min 96 for a name (a number fits its content), max 220 px with ellipsis |
| icon | 16 px | two bars, 1.4 stroke, primary gradient |
| icon shift | 180 ms | one step of 9.5 units, opening curve |
| panel | 236 px | padding 10, radius 20 |
| well | radius 10 | concentric; it clips the scroll |
| row | 44 px | button 36, name IBM Plex Serif 14 at 12 px from the button |
| visible rows | 5 | panel 240 px tall, then scrolls |
| button states | 3 | active (filled), occupied (line ring), empty (dashed ring) |
| scrollbar | 3 px | inside the well, 4 px from the edge |
| thread | 24 px | cell centre to panel top edge |

**Decided, against PRD §9.3** — one cell per monitor with its own workspaces. Grouping every
screen into one cell would force labelling the groups, and a label says worse what position
already says.

---

## 04 · Media

*Conditional on audio signal · two independent inputs · identity.*

*Called Sinestesia until 2026-10-07 (type `sinestesia` still reads as `media`). Sinestesia is the
standalone audio visualiser the band comes from, and keeps the name.*

The sound leaving the machine, made visible, and when there is a track, the track too. The one
cell no other shell has, and the only one where motion does not measure a load: it measures the
sound itself. The bars are small **vertical capsules** — the mark's shape, put in a row. Lives
in the floating centre tissue; when silence makes it disappear, the tissue redistributes
symmetrically.

**At rest** — the band on the left, the track in IBM Plex Serif. The band is symmetrical **from the
centre**, because filling from the bottom already means memory.

**Limit cases** — no track (browser video, a game): the band alone, cell narrowed. Long title:
ellipsis, scrolling only on hover. Silence past the dwell: the cell disappears — never between
two tracks.

**Expanded** — the visualiser capsule on top, the track panel hung underneath: cover, title,
progress, transport. The player selector appears only with more than one source.

**Expanded without metadata** — no MPRIS: the panel does not exist, it is not empty. It opens
and closes by itself as a track appears or goes, without the cell closing.

**Behaviour**
- Visibility on the **audio signal**, not on playback. Hysteresis and a few seconds of dwell are
  required, or the silence between two tracks makes it flicker.
- Click opens the track panel. Wheel does nothing — volume is another cell, and confusing them
  here would be easy.
- Track change: the title cross-fades and the tissue settles with the window title's delay. On
  hover a long title scrolls; at rest it never scrolls.
- More sources: the selector appears only when there is more than one, and changes **only** the
  panel.
- Reduced motion: the band stops oscillating and becomes a single bar following overall
  loudness. It does not stop completely: that would be indistinguishable from silence.

**Why** — **two independent inputs.** The band shows everything leaving the machine; the panel
shows the chosen MPRIS source. Changing player does not touch the band: if they were one thing,
choosing Spotify would switch off the browser video. The panel is hung **from** the band, not
the other way round: sound is always there, a track only sometimes, and the thread says which of
the two holds the other.

| Measure | Value | Note |
|---|---|---|
| contracted band | 81 × 22 px | 14 bars of 3 px, 6 px pitch |
| expanded band | 268 × 52 px | 34 bars of 4 px, 8 px pitch |
| visualiser capsule | 372 × 88 px | full pill, band centred |
| track panel | 372 × 164 px | padding 10, radius 20 |
| cover | 88 px | radius 10, concentric |
| transport | 44 / 36 px | filled play in the centre, ringed skips, 14 px pitch |
| progress | 3 px | 7 px node at the head, times in Orbitron 11 tabular |
| threads | 24 px | membrane → capsule → panel, in a column |
| exit dwell | 4 s | after the last signal above threshold, with hysteresis on the threshold |

**Effects** (`sinestesia.effect`, chosen from the dropdown on the Cells page's Media row — a
dropdown because the effects grow, and a segmented control ran out of room at the third; the
media organism follows it). Four ways to draw the same values, all keeping the band's two symmetries — left
channel on the left, right on the right, the low frequencies meeting at the middle — and all
built on the bars' measures, so a drop sits where a bar would and silence is the bar's dot.
Added 2026-10-11 at Akusen's request: the bars read as a stock visualiser beside the organisms.

- **Bars** — as above.
- **Plasma** — a drop for every band on the middle line, its radius as loud as the band, up to
  0.38 of the band's height; the row is one body whose outline is the spectrum. Neighbours blend
  by the smaller one's radius, so a quiet drop beside a loud one barely touches it and the dots of
  silence stay apart. The whole body stays inside the band: the drops are drawn in from both ends
  by a full radius, the pitch shared over what is left, and the radius leaves room for the
  quarter of it a blend adds (Akusen, 2026-10-11: loud highs were cut at the sides).
- **Vesicles** — a drop for every band that divides as the band gets louder: one dot at silence,
  stretched, pinched, then two drops mirrored across the middle line, as far from it as the band
  is loud — the extent is the data, as the bars' height is. A drop at full scale is 0.6 of a
  pitch and never more than 0.15 of the band's height; drops of neighbours at one height melt.
  Where the band is at least six pitches tall (the organism) one vesicle stands for two bands,
  the louder, at twice the pitch: forty-eight were beads on a string, too small to divide.

- **Eardrum** — the default (Akusen, 2026-10-29): a membrane stretched along the middle line, held at both ends as the eardrum is
  by its ring, the umbo (where the hammer holds it) a node at the centre. Each band shakes the
  stretch where its bar would stand, as far as it is loud, its window a Gaussian one pitch wide.
  The low bands at the centre move the membrane as a whole in long slow waves (half the band's
  width, 0.9 Hz), as a real eardrum moves at low frequencies; towards the ends the highs break
  it into short quick ripples (three pitches, 6 Hz). The waves run outwards from the umbo,
  mirrored. A faint envelope (primary, 16 %) shows how far it swings. The rate of a stretch is
  its band's place in the spectrum, its extent the band's level: silent, the membrane is a taut
  still line and draws nothing. Added 2026-10-11 at Akusen's request.

The fluids are one shader (`components/fluid.frag`): a smooth minimum of circles, not a sum of
fields, so a crowd of loud drops never swells out of the band. Translucent by depth and lit at the
top edge, as the lava lamp's wax is. They follow the sound with the bars' own easing and draw at
the monitor's rate only while a drop is moving. Tried and set aside: drops budding from a membrane
line through the middle (Akusen preferred the vesicles without it).

**Open** — the band's behaviour is **not decided here**: it is defined against the Sinestesia
code, which has already done that work against real audio. This spec fixes the form, not the
behaviour. The band count is settled there: the tool emits `sinestesia.bands` a frame and the
cell folds them to the fourteen it draws contracted and the thirty-four it draws open. Still to
settle: what to do on a narrow screen — drop bars from the sides or pack them closer.

---

## 05 · Volume

*A control, not a measurement · always or invoked · floating tissue.*

The audio level and who is producing it. The first **control** in the catalogue, not an
indicator: the wheel moves it, so the colour stays primary for the whole travel.

**At rest** — the dial alone: track, primary arc, node at the head. The arc follows the wheel in
real time.

**Limit cases** — muted: the arc disappears and a cut remains across the track — no red, it is
not a fault. Above 100%: the excess restarts as a thinner arc further out, still primary. At
zero: the arc is closed and the node is back at the top; it differs from muted because there is
no cut.

**Expanded** — a capsule with dial, figure and main slider; below, output, input and
per-application volume, one well each. Each application row has its own **mute**: the same cut
ring as the cell, at a smaller size. The slider stays where it was, dimmed, because muting does
not zero it.

**Invoked** — the same cell as a floating tissue centred on screen. Not a second
implementation: what changes is where it is born, not what it does. Without a membrane there is
no thread; the tissue wraps it and the shadow is deeper because it floats.

**Behaviour**
- Wheel on the cell raises and lowers, with the arc responding immediately. The only cell where
  the wheel is the main interaction.
- Click opens devices and applications. Middle click mutes.
- One slider and one mute per application: PipeWire nodes appear and disappear constantly, so
  rows are added and removed without the panel jumping — the well height is fixed, the scroll is
  inside.
- If it stays always visible, give it a tissue of its own: it is intermittent by nature and
  would make its neighbours dance on every turn of the wheel.

**Why** — a dial, not a beating ring: form says the domain, and volume is a travel with a start
and an end, so an arc with a node at the head — and the node is the same sign as the threads,
where something attaches. **Muted is not zero**: zero is a position in the travel, muted is a
state that suspends it, which is why muted has an extra sign.

| Measure | Value | Note |
|---|---|---|
| contracted dial | 26 px | 3 px track, 3.4 px node |
| expanded dial | 56 px | 1.5 px track, 4 px node |
| capsule | 372 × 88 px | dial, 20/500 figure, 168 px slider |
| slider | 3 px | 14 px handle, primary gradient fill |
| device row | 38 px | 16 px dot, name in IBM Plex Serif 13.5 |
| per-app slider | 80 px | deliberately short: a fine adjustment, not the main one |
| per-app mute | 22 px | empty ring when audible, cut ring in primary when muted |
| over 100% arc | r 30 px | 0.7× stroke, same gradient |

**Closed** — with visibility set to invoked, turning the wheel gave no feedback because the cell
is not there. The system-wide on-screen display answers it (`services/Osd.qml`,
`structure/OsdSurface.qml`): a decision of the system, not of this cell, it says the volume, the
brightness, the keyboard layout and performance mode on a monitor where no cell is there to say
it.

---

## 06 · Utility

*Icon only · no state · counts while it records · listens while it dictates.*

Screenshots, regions, OCR, recording, dictation and colour. The first purely functional cell: at rest it has
nothing to represent, so it shows only its icon. While it records, it is the recording: a
recording has a duration, and what has a duration needs a cell to say so.

**At rest** — the icon alone. No number, no state colour.

**Expanded** — what is captured on top (Image, Video, Text, Colour, and the two that capture nothing, Zoom and Present), where it is captured from below
(Screen, Window, Region). Two independent choices, never a list of six. Under **Text** the row
reads **OCR SCREEN · DICTATION · OCR REGION**: text is never recognised from a window, so the
middle place is dictation's, with the same size and position and the `microphone` glyph.
Under **Colour** it reads **PICK · the last colour · the one before**: a colour is taken from a
point, which has no place to choose, so the places are the colours already taken — a 28 px disc of
the colour itself where the icon would be, its hex as the label, `NONE` and an empty ring until
there is one. A press on one copies it again.

Under **Zoom**, where the compositor has one it can drive (Stroma), the three places give way to one
well of their size: `THIS SCREEN` on the left, how many times larger it is shown on the right (`2.5×`,
`OFF` at rest), and a slider under both, logarithmic from 1 to 8. Nothing is captured.

Under **Present**, for who is shown the screen, two places as wide together as the three: **DRAW** and
**POINTER**, the second only where the compositor can light the pointer (Stroma); alone, DRAW takes the
row. DRAW closes the cell, for the cell is on the screen being shown. POINTER is a switch: the cell
stays, and the place carries the primary while the light is on. Nothing is captured.

**The drawing sheet** — a surface over everything, on one monitor, with nothing of its own but the
tools: one capsule low in the middle, where the on-screen display stands, growing from its centre. The
tools are icons in a segmented control (pen, arrow, rectangle, marker, text), then four discs, primary,
secondary, alert and text, the chosen one smaller inside a ring of its own colour, then freeze, undo and close.
Colours are roles, not values: a theme that changes changes what is drawn. Each mark has a dark edge a
hair wide, to read over a white page and over a dark one; the marker, at 42%, has none. What is drawn
stays until it is taken away: nothing fades by itself.

**Frozen**, by choice — a snowflake among the tools, in the primary while it is on, and remembered: the
screen stays under the drawing as it was when the sheet was asked for, a picture of it taken before
anything of the sheet's is there. Turned on with the sheet open, the drawing and the tools go for the
moment the picture takes; turned off, the screen is live again and the drawing stays.

A **text** is written where it is pressed, the pointer at the middle of its first line: the expressive
face, for a person wrote it, 34 px at 600, a soft shadow in the edge's place. While it is written the
keys are its own, and it takes a colour chosen meanwhile. Return keeps it, as a press elsewhere or
another tool does; Escape drops that text alone. Kept, it goes on to a second line at the screen's edge.

**While recording** — the cell itself shows the elapsed time and a stop control, and is present
even when its visibility is conditional. The dot pulses in the alert colour, because here the
machine really is measuring something: it is writing to disk, and that must be visible from
across the room. Only the stop control stops; the rest of the pill still opens the panel, where
video is unavailable until the recording has been answered.

**While dictating** — the same place and the same rule as a recording. Listening: the
`microphone` glyph (18 px, primary gradient) says what, the alert dot says the microphone is
open, the seconds spoken count toward the ceiling, and the stop control ends the take. The dot's
size is the **voice**, not the clock: 9 px in silence, up to 1.6× as the level rises (−50 dB to
0 dB), smoothed over one grow step. Silence is still. Transcribing: the microphone is closed, so
the alert goes. The glyph stays, with the loader beside it, for exactly as long as the engine
runs. Then the cell is at rest again, and the text is in the focused window.

**On stop** — save or discard. The confirmation grows from the cell itself, like closing a
process, and the video sits in a temporary directory until it is saved.

**Behaviour**
- Two independent choices; the last pair used stays selected.
- The selection surface is **Bioma's own**, not `slurp`: it reuses the full-screen input
  surface, so the visual identity holds across the whole desktop. Capture stays with `grim` and
  the recorder.
- Image: the result goes to the clipboard **and** the screenshots folder. Text: recognises the
  region, text to the clipboard. Colour: niri's own picker (`niri msg pick-color`) — the
  compositor already draws the crosshair, and a second one would only be a second cursor — and
  the hex goes to the clipboard. The cell answers a pick the way it answers a screenshot: it is
  there for a moment. `qs ipc call capture colour` picks from anywhere.
- Video: no audio, H.264 High Profile, 60 fps, MP4 container.
- Dictation: whisper.cpp, run locally. The text is pasted into the focused window through the
  clipboard, which is then restored. One capture at a time: dictation is unavailable during a
  recording and its question, and video is unavailable while dictating.
- Also invokable: same implementation, two placements.

**Why** — recording was a cell of its own until 2026-09-27, so that it could be stopped
without going through whoever started it. But a layout that did not declare that cell had no way
to stop a recording at all, so the two were joined. What the separate cell protected is kept:
the stop is its own control and the panel stays reachable, so a screenshot can still be taken
during a recording. `qs ipc call capture stop` stops one from anywhere.

| Measure | Value | Note |
|---|---|---|
| contracted cell | 40 px | icon 20 px, no text |
| panel | 372 × 154 px | segmented 32 px, buttons 112 × 92 px |
| mode button | 112 × 92 px | radius 20, icon 28, label 11/500 |
| while recording | 40 px | dot 9 px, time in Orbitron 14 tabular |
| confirmation | 40 px | grows in width from the cell; not a window |
| while listening | 40 px | glyph 18 px, dot 9 → 14.4 px on the voice, time in Orbitron 14, stop 26 px |
| while transcribing | 40 px | glyph 18 px, loader 18 px |

See `IMPLEMENTATION.md` → Capture for even dimensions, physical pixels and window geometry.

---

## 07 · Theme

*Invoked · theme switcher · immediate effect.*

The wallpaper and the palette derived from it. At rest it is not an icon that *represents* the
theme: it is the palette itself, in a row inside a pill. And it does **not** animate except when
the theme changes.

**At rest** — the seven roles of the current theme, in view. Change theme and the chips replace
each other in 250 ms, one at a time, 16 ms apart.

**Expanded** — the wallpaper carousel on top: the current one at full light in the centre, the
neighbours dimmed at the sides. Below, two capsules joined by a thread: the palette **source**
(matugen | Bioma) and **what comes out of it** — the seven chips and a dropdown. With matugen
the dropdown picks the calculation method (content, tonal spot, fruit salad…); with Bioma it
picks the preset theme by name.

**Immediate effect** — no preview and no "apply": choosing a theme **retints the shell while you
watch it**, in 250 ms, cell by cell.

**Behaviour**
- The carousel scrolls with the wheel or the arrows; the choice is immediate.
- Or a **grid**: every image at once, three to a row at the middle tile's proportion, three
  rows in view, scrolled, chosen with a press. A two-icon switch in the picker's corner away
  from the thread — the same corner in both — chooses between them and is remembered
  (`wallpaper.picker`). The panel keeps its width and changes height at the transition timing;
  the capsules below follow it. In the grid the current image is at full light with the rim,
  the others at 60% until the pointer is on them.
- A **star** in a grid tile's top corner marks a favourite: always there on one, in the primary
  gradient on a disc of the background, and on the others only under the pointer. Favourites
  come first in the list, the carousel's included, and the grid stays where it was scrolled
  when one moves (`wallpaper.favourites`).
- The wallpaper is "which image and how": fill, fit, **span** across monitors, or one per
  monitor. Span scales to the total bounding box and clips per output.
- Bioma themes are **data files**, one per theme: add one without touching the shell, and it
  appears in the dropdown.
- Visibility: invoked, optionally always present.

**Why** — the contracted cell **is** the data: change the wallpaper and the cell changes, and
that is visible without opening anything. The chips are vertical pills, like the media cell's bars
and like the mark. Wallpapers are looked at **inside pills**, which also solves the carousel
practically: the neighbours are half-seen without fake edge fades. Source and result in two
separate capsules joined by a thread: they are two different questions — *where it comes from*
and *which one* — and the thread says which is first. A dropdown rather than a row of swatches:
themes have a name, and the name is what is remembered. **No preview panel**: a preview is a
promise; here the shell *is* the preview, and it is the only honest way to judge a theme — on
every cell at once.

| Measure | Value | Note |
|---|---|---|
| contracted chip | 10 × 22 px | radius 5, 13 px pitch, seven roles → 88 px |
| carousel | 560 px | radius 20, padding 10, 10 px inner pitch |
| current wallpaper | 320 × 140 px | radius 10, concentric · neighbours 100 px at 40% |
| grid | 560 × 268 px | three columns of 173 × 76, 10 px pitch, three rows in view |
| favourite star | 28 px | disc of the background at 72%, star 18, 6 px from the tile's corner |
| picker switch | 28 px | two icons of 13 in a segmented track, inside the padding |
| capsules below | 268 × 96 px | pill: under the 110 px ceiling the cap does not disturb the content |
| dropdown | 30 px | name in Orbitron 12, chevron 9 |
| threads | 24 px | carousel → source, source → palette |
| theme change | 250 ms | whole shell at once, chips 16 ms apart |

**Decided, against PRD §9.7** — the cell animates only on theme change. Continuous motion with
no data driving it would be the first exception to a rule that costs effort elsewhere.
**Also decided** — matugen's method is a user choice, not a constant: content and tonal spot from
the same wallpaper give different desktops, and hiding it would imply the derived palette is the
only possible one.

---

## 08 · Session

*Avatar · five commands · three ask for confirmation.*

Who is logged in and how to leave. The smallest cell in the catalogue and the most delicate: it
holds the only actions that can lose work.

**At rest** — the avatar only, no name. If no avatar is set, the silhouette remains — never an
initial in a coloured circle.

**Expanded** — large avatar with the mark to change it, name in IBM Plex Serif and login in Orbitron;
below, the five commands in increasing order of gravity, each with its number on the right.

**Confirmation** — the row itself becomes the question. No dialog arriving from outside, and red
appears only here, on the button that performs the action.

**Behaviour**
- Order of gravity: lock, suspend, restart, shut down, log out.
- Only shut down, restart and log out ask — the ones that close programs. Lock and suspend undo
  themselves with a movement of the mouse: asking would be noise.
- Numbers 1 to 5 run the matching command while the cell is open. Whoever opens this cell is
  often already using the keyboard, and the second time round there is nothing left to read.
- Lock is Bioma's own lock screen, a process of its own (`lock.qml`); if it fails, hyprlock takes
  over.
- Changing the avatar opens the system file picker. It is the only action in the cell that is
  not about the session but about identity, which is why it sits on the avatar.
- **Power profile** — saver, balanced, performance, as a segmented control in a panel of its own
  beside the capsule, above the machine's description and tied to it by a thread: the profile is
  the machine's, not the shell's. It is there only when a daemon answers on
  `org.freedesktop.UPower.PowerProfiles` (power-profiles-daemon or tuned-ppd). A machine with no
  performance profile shows the word faint and does not take the press. When the daemon holds
  performance back — on a lap, running hot — a line in IBM Plex Serif says so; the shell does not
  overrule it. On a machine with a battery the profile can also follow the plug (Settings,
  Session): it is set when the power source changes, when the shell starts and when the setting
  changes, so a profile chosen here holds until the plug next does something.

**Why** — the labels are in Orbitron: they are commands, not human language; the person's name
is in IBM Plex Serif. Red only on the confirmation: colouring "shut down" red all the time would make
it invisible exactly when it matters. The confirmation grows from the row that asked for it,
like closing a process in Vitals and like saving a recording — three different cells, one
grammar for "are you sure?".

| Measure | Value | Note |
|---|---|---|
| contracted avatar | 30 px | inside a 40 px cell, like the window title icon |
| expanded avatar | 88 px | 26 px edit mark at the bottom right |
| capsule | 300 × 108 px | full pill, avatar flush with the padding |
| command panel | 300 px | five rows of 44, radius 20 |
| command row | 44 px | icon 20, label Orbitron 13/500 uppercase, key on the right |
| key | 11 px | Orbitron 11 in a rim-width box, radius 6, tabular figures |
| confirmation | 44 px | radius 22, alert outline, two 26 px buttons |
| power panel | 340 × 108 px | the machine panel's width, the capsule's height; segmented 32 px |

**Decided** — confirm only where something is lost. Confirming everything teaches people to
press twice without reading, which is the fastest way to make the confirmation that matters
useless.

---

## 09 · Dock

*No expanded state · elastic width · lives on the membrane.*

Pinned and running applications, separated by a divider. It is **one cell**, not a tissue: the
row of icons is its content, the way digits are the clock's content. It does not open, because
everything it has to say it already says.

**At rest** — pinned on the left, running on the right of the divider. The primary ring on the
icon means running.

**Limit cases** — no running application: the divider disappears; a line that does not separate
two groups is decoration. Hover: the name appears above in IBM Plex Serif, one at a time. Too many
windows: only the running group scrolls, the pinned stay put — icons never shrink.

**Behaviour**
- Click brings to front, or launches. Middle click: pin or unpin. Right click, or a finger held
  on the icon: the application's menu, budding out of the dock as a panel under that icon (kept
  on the screen side the dock stands against) — its own desktop
  actions (new window, private window), another instance, pin or unpin. Drag reorders the pinned.
- Several windows of the same application: one icon, and the click cycles through its windows.
  The ring stays one: it says "running", not how many times.
- **Pinned applications are optional.** With none pinned, only the running group remains and the
  divider never appears: the dock becomes a window list, which is a legitimate way to use it.
- **The launcher, optionally, at its head** (`dock.launcher`, switched on the Cells page's Dock
  row): the shell's own glyph in the primary gradient, in the same well, set apart from the
  applications by the same divider, fixed there — it neither drags nor pins. Pressing it is
  Mod+Space. It counts as content, so a dock with nothing pinned still appears on an empty
  desktop, holding the launcher alone.
- With **conditional visibility**, the cell disappears when there is neither an open window nor
  a pinned application — that is, when it would have nothing to show. With always-on visibility
  it stays at its minimum, empty.
- **Auto-hide is not its own.** It belongs to the membrane: if that hides, the dock hides with
  the whole edge.

**Why** — one cell, not a tissue of cells: if every application were a cell, the dock would have
ten glowing outlines in a row and the membrane would become a keyboard. **The ring instead of a
dot**: a dot under the icon steals height and forces every icon upward, leaving the dock with a
row of icons off-centre compared to every other cell. The ring sits **inside** the footprint and
moves nothing. Flat primary, not the gradient: it is a thin state line, not a surface, and
keeping them distinct stops a running icon from looking like a cell inside a cell.

| Measure | Value | Note |
|---|---|---|
| cell | 40 px | like every contracted cell, padding 12 px |
| icon | 28 px | dark circle with outline, like the window title icon |
| running ring | 1.5 px | icon outline in flat primary, no extra footprint |
| icon pitch | 10 px | divider 1 × 22 px with 6 px each side |
| hover label | 26 px | dark pill above the icon, IBM Plex Serif 13 |

**Decided** — the running group scrolls, not the whole dock. The pinned are the fixed point: if
they scrolled too, the one thing that always sits in the same place would stop doing so exactly
when there are many windows.

---

## 10 · Notifications

*Conditional on event · capped queue · hover suspends.*

It appears when something happens and leaves by itself. The only cell where **hover is a state**
and not a courtesy: the actions live there, so "interaction suspends disappearance" is not
optional here — it is what stops a notification with two buttons from vanishing while you decide
which to press.

**At rest** — icon and title only, in IBM Plex Serif. Body and actions do not appear until the pointer
comes near.

**Always there** (Akusen, 2026-10-07) — the cell may also be `always`. With nothing being said it
is the bell alone, centred in its pill with the light gradient, like every contracted glyph;
pressed, it wears its name — the bell and NOTIFICATIONS — and opens the history, like every other
cell. A notification arriving takes the pill over exactly as in the conditional cell, and gives it
back to the bell when it goes.

**Limit cases** — critical urgency: outline in the alert colour, and it does not expire on its
own. Past the queue cap: the cell becomes a count and defers to the history. Dwell expired: the
cell disappears and the tissue closes — the timer resumes where it stopped, not from the start.

**On hover** — application in Orbitron, title and body in IBM Plex Serif, and the actions the
notification carries, in Orbitron like every button. While the pointer is there, time does not run.

**Expanded** — history, grouped by application, most recent first. **Do not disturb** lives
here.

**Do not disturb by itself** (2026-12-28) — two choices in Settings, Modes, both off until made:
while a game has the focus, and while the screen is shared or recorded. It holds rather than
silences: what arrives waits and comes when that ends, oldest first, as in focus mode, and past the
queue cap as a count. Critical ones still come. The QUIET switch is the hand's and stays apart:
what arrives under it is only in the history.

**Opened again** (Akusen, 2026-12-27) — pressing an entry of the history brings its notification
back in the panel's place: who and how long ago, the text whole (twelve lines at most), its
picture and its actions, the reply included. The chevron beside HISTORY, or Escape, goes back to
the list; an action closes the cell, since what it opens comes to the front. For this a
notification that carries actions is not closed with its sender when its time on screen runs out:
it stays open until it is answered, dismissed, cleared, or falls off the end of the history. One
already closed, by its sender or with the cross, opens with its text and nothing to press.

**Behaviour**
- Dwell by urgency: low 4 s, normal 8 s, critical never — as the freedesktop convention
  requires.
- Hover suspends disappearance, and on exit the time **resumes where it stopped**. If it
  restarted, a distracted hover would keep the notification alive indefinitely.
- Capped queue: close notifications queue, but past the cap — twenty in ten seconds, that is, a
  system update — they collapse into a count. Without a cap the cell would be occupied for
  minutes.
- Critical notifications do not block the queue: one that never expires sits on top, but the
  others keep scrolling past it.
- Click opens the history. Actions are pressed on hover, without opening anything.

**Why** — only the title at rest: the same exception as the window title, since without a line
of text a notification is nothing. The body stays outside, or the membrane becomes a reading
panel. **The outline for urgency, not the fill**: a red fill would make the text unreadable and
the shell look broken; the outline is already where Bioma puts light. The count is in Orbitron
and the title in IBM Plex Serif: "14 notifications" is a machine measurement, not someone's sentence.
The history groups by application because people come back looking for "that browser thing", not
"that 14:32 thing".

| Measure | Value | Note |
|---|---|---|
| contracted cell | 40 px | min 220, max 300 px with ellipsis |
| hover panel | 340 px | padding 14 × 16, radius 20 |
| body | 3 lines | IBM Plex Serif 13.5/19, then ellipsis: the rest is in the history |
| actions | 26 px | at most three; beyond that, the first two and the rest in the history |
| dwell | 4 / 8 / ∞ s | low, normal, critical |
| queue cap | 20 in 10 s | past it: count and deferral to the history |
| history row | 38 px | title in IBM Plex Serif, relative time in Orbitron 11 |

**Decided, against PRD §9.10** — do not disturb lives in the history, not in settings. People
look for it when notifications are bothering them, which is when they are looking at this cell;
putting it in settings means sending them elsewhere at the worst moment. Settings may carry the
same switch, but home is here.

---

## 11 · Connectivity

*Composes itself · disappears entirely · asks for focus.*

Ethernet, Wi-Fi and wireless devices. The only cell that **composes itself**: one glyph per
active connection, so its width says how many there are without writing a number. With no
connection it does not shrink — it disappears.

**At rest** — one glyph per active connection. No wireless device, no wireless glyph; the same
for the others. The cell never shows what is switched off.

**Limit cases** — Wi-Fi only: the cell shrinks to its minimum and stays there. Two connections:
one more glyph, width growing in 250 ms like an opening. No connection: the cell is gone and the
tissue closes on its neighbours — a struck-through icon would say something is broken.

**A device low on battery** — at 20 % or less and not charging, it adds its own glyph (headphones,
pad, mouse, keyboard, phone) after the wireless one, in the alert colour: lit from the left as far
as the charge goes, faint beyond, no figure. It stays, and keeps a conditional cell there, until
the device is charged or disconnected. Above that a battery is not news (2026-12-28).

**Expanded** — one well per family, each with its own switch. Names in IBM Plex Serif, state in
Orbitron, strength in bars that are never state-coloured.

**Always visible, nothing connected** — the cell's own mark, the wireless glyph, alone and dim
in the line colour, as an idle device is drawn in the panel. Never an empty pill, never struck
through (Akusen, 2026-10-23).

**Password** — the network row opens into a field: primary outline and caret say the keyboard
has been borrowed here, and that it will be given back.

**Wrong password** — the outline turns to the alert colour and the reason appears under the
field. The text stays, the focus stays, no dialog arrives.

**Behaviour**
- One glyph per active connection; the cell disappears with none. That is a condition, not an
  error state: if you need to know you are offline, the application trying will say so.
- Elastic width with a minimum. It changes less often than the window title, but when it changes
  it is a hard jump: the minimum stabilises it.
- The password field takes focus and gives it back on close. It is the only point in the system
  where a cell anchored to an edge, and a conditional one at that, needs the keyboard.
- **Devices have no selection.** More than one can stay connected at a time, so each row stands
  alone: clicking connects or disconnects that one. The lit glyph means connected, the dim one
  paired but idle.
- A connected device that tells its battery has the percentage where the others say *Connected*, in
  the alert colour when low. From BlueZ, or UPower for the pads only the kernel reads.
- **Business Network Wizard**, when it is installed, is offered by a `COMPANY NETWORK` pill in the
  proxy well's bottom row, opposite `+ PROXY`; pressed, it opens the application and the panel
  closes. Not installed, the pill is not there — no placeholder, no hint.
- Switches turn off the family, not the cell: with Wi-Fi off its glyph leaves the contracted
  cell and the well stays, empty and available.

**Why** — **width is the data**: three glyphs mean three connections, a count read without
reading, and the reason this cell does not have a single icon. Strength bars stay primary: a
weak signal is not "past threshold". The **wireless glyph is ours** — two nodes joined by a
thread: it says the same thing as the registered mark, using the vocabulary the shell already
owns, without reproducing someone else's trademark. **The radio dot only where the choice is
exclusive**: you join one Wi-Fi network at a time and there it tells the truth; among devices it
would lie.

| Measure | Value | Note |
|---|---|---|
| glyph | 18 px | 10 px pitch, 1.5 stroke |
| contracted cell | 40 px | min 64 px with a single glyph, padding 14 |
| panel | 340 px | one well per family, radius 20 / 10 |
| network row | 38 px | dot 16, name in IBM Plex Serif, lock 12, 4 bars |
| device row | 38 px | glyph 18 lit or dim, no dot: the choice is not exclusive |
| strength bars | 3 px | heights 5 / 8 / 11 / 14, always primary |
| password field | 34 px | radius 17, primary outline, 1 px caret |
| error | outline + line | alert outline, reason in IBM Plex Serif 12.5 under the field |

---

## 12 · Settings

*Two levels · separate capsules · as wide as it needs.*

Bioma's own settings: appearance, structure, cell conditions, monitors, keybinds. Not a system
control panel — anything that has its own cell does not come back here as a category. At rest it
is the mark, and this is the only place it appears.

**Expanded** — six category capsules on the left; the thread leaves the chosen one and feeds
the panel. Each capsule carries a glyph, its name and one line saying what is inside, in the
session menu's arrangement: the glyph gives the column an order the eye holds before it reads.
The chosen one carries more light, not an outline: its glyph takes the primary gradient and its
name the primary. **The panel is one width for every category** — the widest one's, Monitors' 720
px — as it is one height: a panel that changed width from one category to the next moved the
column under a pointer running down it (Akusen, 2026-10-15). It opens on the page left open last,
on whichever screen, and on the first category, Structure, until one is chosen.

**Appearance** — opacity, blur, radius, scale, and three distinct margins: screen **edge**,
**tissue** to cell, and the **gap** between the shapes of an open cell. Plus the timing set.
Under them two wells, and the page scrolls. **PALETTE**: every palette as a chip — its four
colours as overlapping dots, then its name — Bioma's first, the user's after, the one on screen
lit; a press chooses it (and sets the source to manual), and a dashed **NEW** makes a palette of
the user's from the colours on screen now, matugen's included, and chooses it. **YOUR PALETTE**,
only while one of the user's is on screen: its name (unique, never empty), DELETE (asks once,
then Bioma's own palette comes back), and one row per interface role — swatch, role, the hex in
a field, niri's eyedropper — the chosen row lit, with HUE, SATURATION and VALUE under the rows
for it and a line on what the role colours. Every change is the desktop changing, without the
theme's crossing; the file is written when the hand rests. The state roles are not offered: no
palette changes them (Akusen, 2026-10-18).

**Structure** — above everything, the **presets**, because a preset is every monitor at once:
a **dropdown** with the preset in use (or `UNSAVED`, or `EMPTY`) and `CHANGED` beside the name
once the page differs from it, a dashed **NEW** chip that empties the desktop to compose from
scratch, and **SAVE AS**, filled primary while there is something kept nowhere. A dropdown, not
a chip per preset: a row of chips runs out of room at the fourth name (Akusen, 2026-10-09). Its
list is the theme cell's: born from the dropdown's bottom edge, over the page, glass with the
page blurred under it and cut out of it; one row per preset, a dot on the one in use, a cross to
forget one, as wide as the longest name. SAVE AS turns the row into a name field offering the
current name — the button reads `REPLACE` for a name already in the list — so keeping a change is
SAVE AS and Enter (Akusen, 2026-10-09: a change is not saved by itself). A press that would lose
a layout kept under no name asks first, in its own place: the row or the NEW chip turns alert and
says `DISCARD CHANGES?`, a row's cross says `FORGET …?`, the second press anywhere on it answers,
and leaving it withdraws the question. The three presets Bioma ships — Complete, Minimal, Empty —
are listed below the user's, under a dashed rule, in the same rows but with no cross; their names
are reserved, so SAVE AS over one reads `TAKEN`, dimmed (`SETUP.md`, Akusen, 2026-10-13). A press elsewhere on the page, or a scroll, puts the list
away.
A hairline separates the presets, which are every monitor at once, from the rest of the page.
Below it, pick the monitor — under a `MONITOR` title, as the edges have theirs — then switch on up to **six tissues**: three on the top
membrane, three on the bottom. An unlit slot is dashed with a plus: click it to light it, empty
it to switch it off. Each membrane is **fixed or auto-hide**, and that applies to the whole
edge. **The tissues of an edge share it whole**: their widths always add up to 100%. Widening
one narrows its neighbour (a corner's is the centre, the centre's are both corners, half each),
switching one off leaves its share to its neighbours, switching one on divides the edge in equal
parts, and none goes below what its cells need; a tissue alone on its edge has all of it, and its
slider says `the whole edge` (Akusen, 2026-10-09). The chosen tissue opens at the bottom with its max width and its cells: each cell is a
chip with a cross to remove it, and a dashed chip adds one. **The dashed chip opens a row of
kind chips under the tissue's own**, below a dashed rule (`DashedRule`) between what is placed and
what could be, the way an organism is added (Akusen, 2026-10-07: one gesture
for both pages), offering only the cells not yet on that monitor; one that would not fit stays,
dimmed, saying `NO ROOM`. Chip names are upper case, as the organisms' are. **MOVE** and
**COPY**, under the removal, take the chosen tissue in hand: every free place on the page — the
dashed slots on either edge and the free floating anchors — lights in the primary and says what
the tissue would be there, and the monitor tabs lead to the same on another screen. A press on
a free place puts it there; the same button again, or a lit slot, puts it back. It carries its
cells, their order and their rules, less whatever the target monitor already holds — one place
per cell per monitor — so a slot says `1 OF 2` when one cell stays behind, `ALREADY HERE` when
none would go, and `NO ROOM` when the edge cannot grant what its cells need.

**Cells** — one row per cell with visibility as a segmented control: Always, Conditional,
**Invoked only**. Options a cell cannot have stay visible but dimmed.

**Monitors** — dragged and snapped, including one below the other. Name and mode on two lines
inside the rectangle, so they stay centred at any size. The chosen monitor is **switched on and
off** from a switch in the footer, through niri's IPC and never its configuration: off lasts
until niri restarts, so the machine always starts with every monitor on. One that is off stays
where it was as an outline with faint text, and is not dragged; the last one on cannot be
switched off, so its switch is dimmed (Akusen, 2026-10-13). A second footer line holds its
**variable refresh** — `Off · On demand · Always`, written as `variable-refresh-rate` into every
section that names it — offered only where niri reports the monitor supports it, and saying so
in faint text where it does not. On demand turns on only for a window a rule asks it for; while
no `window-rule` in the configuration does, the line says so in the alert colour. Beside the
selector, while it is on demand, **Games** switches Bioma's own rule — Steam's `steam_app_*`
windows and gamescope — in and out of `bioma-vrr.kdl`, emptied rather than deleted when it goes
(Akusen, 2026-10-15).

**Keybinds** — added, edited and removed. The combination is recorded by pressing it, not by
typing it.

**Niri** — a few of niri's own settings, without opening its files (Akusen, 2026-10-23), one well
each: **gaps** and **focus ring** as sliders with their figure, **focus follows the pointer** as a
switch on the label's line, the named **workspaces** (rows that open on a name field and the
monitor, ANY MONITOR included; arrows move one within its file; NEW), **at startup** (one row per
line with a switch — switched off is commented out, so lines already commented out by hand read
as off; APPLICATION and COMMAND add), and **window rules**, one row per rule that matches an
app-id, named after the application, opening on **opacity**, **width when it opens** and **opens
on**. Everything else a rule says is counted in a line and left alone; a rule that says nothing
else can be removed. Rules that match by something other than the application are counted at the
end. Written into niri's files in place, beside what is already there, the way Monitors and
Keybinds write — never into a file of Bioma's, because niri cannot undo a flag from an include —
except the focus ring's width, which Bioma's niri template already draws. Each well's line says
which file it is written in.

**Removing a row** — on every Settings page whose rows are things written by hand (a workspace, a
window rule, a startup line, a quick action's step, an app on the performance list) the last
control is a **trash** in the text colour, 14 px in a 22 px stop, never a cross: a cross at that
size, in a row, read as switched off (Akusen, 2026-10-24). It asks once, in its own place: the
first press grows it toward the row, alert, saying `REMOVE?`; the second press answers; leaving
it withdraws the question (`components/RemoveTool.qml`). Chips — a cell in a tissue, a preset in
the list — keep their cross: taking a chip out is the layout, not something lost.

**Session** — when the screen locks and the machine sleeps by itself, in four wells: **lock
after** idle (Never, 5, 10, 15, 30 min), **sleep after** idle (Never — the default —, 15, 30
min, 1, 2 h; Akusen, 2026-10-15, asked for by the people watching the demo), **before sleep**
(a switch on the label's line), and **if the lock fails**,
which is not a setting but says what takes over (hyprlock, swaylock, or in the alert colour
nothing but a TTY). On a machine with a battery and a power-profile daemon a fifth well,
**power profile**, sets what the machine switches to **on battery** and **plugged in** (Keep,
Saver, Balanced, Performance); elsewhere there is no plug to follow and the well is not there.
Each well ends with a line in IBM Plex Serif saying what the current choice does.

**Behaviour**
- Fixed height, scrolling inside: a settings window that changes height on every category is
  unbearable to navigate.
- The thread follows the selection. There is no "selected" outline to invent: the chosen capsule
  is the one the thread starts from, and the others stay identical.
- **"Invoked only" is named that way because *every* cell is invokable**, even when it is always
  visible or conditional: a shortcut opens it anyway. The option does not decide whether it can
  be invoked, it decides whether it exists without being invoked.
- Sliders are controls, so primary for the whole travel: there are no thresholds here.
- Visibility: invoked, optionally also an always-present icon.

**Why** — separate capsules, not a list in a panel: a sidebar inside a box would be the one part
of the shell not speaking its language. **Structure is composed, not listed**: six slots drawn
where they will actually be say at a glance what a list of tissues with numbers beside them
never would — and it is the only form in which "add a tissue" has an obvious place: the empty
slot. **Dimmed options stay visible**: seeing that the window title can only be conditional
teaches how the shell is built. **Monitors need real space**: a column layout is as common as a
side-by-side one. **The mark appears only here**: a shell putting its logo in several places is
advertising itself on someone else's desktop.

| Measure | Value | Note |
|---|---|---|
| category capsule | 240 × 64 px | full pill, 76 px pitch |
| category glyph | 26 px box, 21 px in | `structure` `cells` `organisms` `appearance` `monitors` `keyboard` `lock` `sounds` `actions`, in that order (Akusen, 2026-10-09: what is placed first, how it looks after); muted, primary gradient when chosen |
| category name / line | 15 / 13 | Orbitron 500 (700 chosen, primary) over IBM Plex Serif muted, 3 px apart, 16 px after the glyph |
| panel | 720 × 620 px | the widest category's width, for all of them; one height, tall enough for Structure with a tissue of up to seven cells open, and never shorter than the column of categories (672 px with nine); scrolls past that |
| setting row | 44 px | label 92 px in Orbitron 12, slider to a 56 px right-aligned figure column |
| list row | 38 px | cells, monitors, shortcuts |
| tissue slot | ⅓ of the page × 26 px | three per edge across the page width, 14 px apart, radius 11, dashed when empty |
| cell chip | 26 px | 9 px cross to remove, dashed to add |
| kind chips | 26 px | outline only, Orbitron 11, 6 px apart, primary on hover; in a row under the tissue's chips |
| preset dropdown | 240 × 26 px | name in Orbitron 12, chevron 9, `CHANGED` in Orbitron 11; list rows 30 px, eight before it scrolls; name field 220 px |
| small segmented | 22 px | inside list rows, radius 14 |
| monitor area | 640 × 320 px | holds a column layout, not only side by side |
| thread | 24 px | horizontal, from the centre of the chosen capsule |

**Decided** — the selection **is** the thread. Instead of inventing a "selected" state for the
capsules, use the one thing that already means "this feeds that" in the shell. It applies to any
future two-level case. **Also decided** — six tissues per monitor, three per edge. A design
limit, not a technical one: beyond three per side the tissues get too narrow for percentages to
mean anything, and the membrane stops reading as a single line.

---

## 13 · Launcher

*Invoked only · no thread · the largest.*

Search and launch. The only cell with **no contracted state**: it sits on no membrane, is hung
from nothing, and when it appears it is already open at the centre of the screen. That is also
why it is the only one without a thread: it is not born from a cell, it is born from a shortcut.

**Expanded** — field in IBM Plex Serif, results in IBM Plex Serif, category in Orbitron. The letters the
search matched are in the primary: you can see *why* a result is there.

**Limit cases** — no results: one line, and the field stays where it is; the panel does not
collapse under your fingers. Just invoked, empty field: the most used applications, not the
first ones alphabetically.

**Behaviour**
- Takes focus on open and gives it back on close. The simplest case of an invoked cell, and the
  reason to build it last: by the time it arrives, the mechanism must already work.
- Arrows to move, Enter to launch, Esc to close. The first result is already selected: typing
  two letters and pressing Enter must be enough.
- Six visible rows, then it scrolls. A launcher filling the screen with results is saying the
  search did not work.
- It floats: its own tissue, deeper shadow, no edge anchor. It also closes on a click outside.

**Why** — **matched letters are coloured.** It is the one place in the shell where colour enters
a word, and it earns it: it shows the fuzzy search's reasoning, so when it is wrong you can see
why instead of thinking it is broken. Row height 52, more than list rows elsewhere, because here
you aim with the mouse after reading, and the application icon deserves 36 px instead of 20. **No
thread, no membrane**: the form says how it was born — everything else in the shell hangs from
something, this arrives from the keyboard and leaves. **Selection is a fill, not an outline**:
the glowing outline means "surface" in Bioma, and using it on a row would make it look like a
cell inside a cell.

| Measure | Value | Note |
|---|---|---|
| panel | 480 px | radius 20, shadow 0 24 52 / 60% |
| field | 44 px | IBM Plex Serif 16, lens 17, 1 px caret |
| result row | 52 px | icon 36, name IBM Plex Serif 15, category Orbitron 11 |
| visible rows | 6 | then scrolls, with the selection always inside |
| files label | 26 px | FILES, Orbitron 11, faint; the folder under each name, Orbitron 11, elided in the middle |
| selection | radius 14 | primary fill at 12%, icon outline in primary |
| opening | 250 ms | grows from the centre in width and height, no thread |

**Files** — from the third letter, files and folders in the home whose names hold the words
typed, in order, arrive under the applications, set apart by the FILES label. They land a moment
after the applications and never move the first result: two letters and Enter still launch. Six
applications at most while files are shown. Enter opens a file with its default application;
Ctrl+Enter, or Ctrl+click, shows it selected in the file manager. Hidden and git-ignored paths are
not searched — that is where the noise lives. "Nothing answers" waits until the walk is back.

**Sums** — a query that is unmistakably a calculation is answered on the first row: figures
joined by an operator, a conversion from a quantity (`30 eur to usd`, `3.5 km in mi`), a function
called (`sqrt(2)`), or anything after a leading `=`. The answer is the row's name, CALCULATOR its
category, and Enter copies it. Strict on purpose: the first row is the one Enter takes, and an
application with a figure in its name — `7zip`, `gnome-2048` — must still launch. `qalc` does
the work in the C locale, and refreshes its exchange rates in the background once a day.

**Decided** — with an empty field, the most used. The PRD puts the launcher last because it
carries identity, and a launcher's identity is entirely in what it shows *before* you type. An
alphabetical list is an archive; the most used are an answer.

---

## 14 · Privacy

*Conditional on capture · three sources · says who.*

*Built 2026-10-07, from "Nuove idee".* The microphone, a camera, the screen: the cell is there
only while one of them is being taken, and it says by whom. At rest it is a glyph for each thing
being taken — `microphone`, `camera`, `screen`, in that order — and the names of the applications
taking them, in IBM Plex Serif, joined by ` · `: an application's name is what the cell exists to say,
as the window title's is, so it is allowed at rest. Pressed, it wears PRIVACY and hangs the list.

**Colour** — the glyphs are in the **active** colour: something is happening. Never alert: a call
that lasts an afternoon is not an afternoon of alarm.

**Expanded** — one row per use: the glyph, the application in IBM Plex Serif 14, and under it what and
from where in Orbitron 11 muted — `MICROPHONE · REVELATOR IO 24 PRO`, `CAMERA · HD PRO WEBCAM
C920`, `SCREEN · HDMI-A-1` (or the captured window's title). Nothing to press: the shell cannot
take a microphone back from an application, and pretending to would be worse than saying so.

**Sources** (`services/Privacy.qml`)
- **Microphone** — PipeWire: a link from an audio source (a device, not a sink's monitor) into a
  capture stream; the stream's `application.name`. A sink's monitor feeding a stream is somebody
  listening to what the machine plays — the media cell's own band among them — and is left out.
- **Camera** — most applications open `/dev/video*` directly, so `scripts/cameras` watches the
  device nodes with inotify (no polling, no new dependency) and names the holders from `/proc`,
  PipeWire's daemons left out; one that goes through PipeWire is a link from a video source. An
  open held less than `privacy.camera_confirm` (1500 ms) is an application asking a device what
  it can do, and is not believed.
- **Screen** — niri's screencasts (`CastsChanged`, `CastStartedOrChanged`, `CastStopped`), the
  consumer named by the pid niri gives for a wlr-screencopy cast, or through the PipeWire node a
  portal cast streams to. Paused casts (`is_active` false) are not shown.

| Measure | Value | Note |
|---|---|---|
| glyphs | 18 px, 6 apart | active colour |
| names | IBM Plex Serif `fontTitle` | elided at the right |
| panel | 360 px | a well, rows of 40 |
| dwell | 2 s | a call that drops and rejoins is one call |

**Limit cases** — the last use gone: the cell keeps what it said while it fades. Bioma's own
dictation and recording appear too, as `pw-record` and the recorder: they are taking the
microphone and the screen, and the cell says so.

---

## 15 · Timer

*Conditional on a running timer · a ring at the speed of time.*

*Built 2026-10-07, from "Nuove idee".* The cell exists while a timer runs, or waits, paused, to be
resumed. Contracted it is the dial and nothing else: the notification's clock run backwards (§10)
— the disc on the rim with the lit trail behind it, full when the timer starts and back at twelve
when it ends. No figure at rest. Paused, the ring dims to 45 % and stops where it is.

**Motion** — the ring drains continuously, measured from the moment the timer ends rather than
from the last counted second, and redrawn only when it has half a pixel to move: a 25-minute
timer costs a frame every ten seconds or so, a one-minute timer moves smoothly.

**Expanded** — TIMER in the header with the dial as its mark; in the panel the time left (Orbitron
34, lit; dimmed while not running), the presets 5 M · 10 M · 25 M · 1 H while it is still (the wheel
on the figure turns a minute a notch, as on the clock), and START / PAUSE / RESUME with STOP.

**The timer** is the clock's own (`services/Time.qml`): one timer wherever it is started — the
clock cell, this cell, a key — ending in a critical notification and the alarm sound. Keys: `cell
toggle timer` opens the cell to start one; `timer start <minutes>`, `timer toggle` and `timer stop`
act without opening anything, and the Keybinds page offers *Timer: start or pause*.

| Measure | Value | Note |
|---|---|---|
| dial | 22 px | centred in a glyph-sized pill |
| panel | 280 px | a well; figure Orbitron 34 / 500 |
| presets | 24 px pills | the clock's |
| dwell | 0 | when it ends the notification and the sound say so |

---

## 16 · Downloads

*Conditional on a growing download · a thread the bytes run along.*

*Built 2026-10-07, from "Nuove idee".* There while a browser is writing into the downloads folder.
Contracted it is the `download` glyph and a thread: a hairline in the line colour with dashes of
light running along it as fast as the bytes come, logarithmically — still below 1 KB/s, 14 px/s at
64 KB/s, about 100 at 10 MB/s, 140 at 100 MB/s. A stalled download is a still thread. No figure at
rest.

**No progress** — there is none to know: neither Firefox (`.part`) nor Chromium (`.crdownload`)
writes the total anywhere outside itself. How much has come and how fast are what the files say,
so that is what the cell says; a fraction would be a guess.

**Expanded** — DOWNLOADS, and one row per download: the name (IBM Plex Serif 14, the browser's suffix
taken off, elided in the middle), its own thread at its own speed, and `13 MB · 2.4 MB/S` — or
`STALLED` — in Orbitron 11 muted. A press shows the file where it is being written
(`Files.reveal`).

**Growing, not lying there** — a partial file left by an abandoned download never grows again and
is not a download: one counts while it has grown in the last minute (by its mtime at start, by its
size after). A stalled download stays, still, for that minute and goes.

**Source** — `scripts/downloads`: inotify on the XDG downloads folder, sizes read again once a
second only while a download is growing, the rate smoothed over two readings. `services/Downloads.qml`
runs it while a download cell holds it. `components/RateThread.qml` is the thread.

| Measure | Value | Note |
|---|---|---|
| glyph | 18 px | light gradient |
| thread | 44 × 6 px | hairline in line, dashes 4 px every 12, 2 px, primary |
| panel | 340 px | a well, rows of 52 |
| dwell | 3 s | after the last one finishes |

---

## 17 · Emoji

*Invoked only · a grid under a field · it pastes.*

*Built 2026-10-11, from "Nuove idee".* Emoji, found by name and put where the keyboard is pointed.
Never there by itself: an emoji is wanted in the middle of a sentence, and the key that brings
the cell is the whole of the way to it. Placed nowhere — the default — the key summons it into the
middle of the screen with EMOJI in its pill; on a membrane it is the `emoji` glyph, and the same
panel hangs off it.

**Expanded** — the field (IBM Plex Serif, "Search emoji") with the six skin tones beside it, worn by the
raised hand: none, the standard's yellow, then light to dark. Under it a well of emoji, ten to a
row at 24 px; under the well the one chosen, at 20 px, and its name in IBM Plex Serif muted — an emoji is
read as a picture, and the name is how two hearts that look alike are told apart. With nothing
typed: RECENT, then the whole set in Unicode's order under its groups' names (Orbitron 11 faint,
the launcher's FILES label). Typed into: what answers, best first, no groups.

**Keys** — the keyboard stays in the field. Arrows move the choice through the grid (up and down
keep the column and step over the groups' names), Page Up / Page Down a well at a time, Enter
sends, Tab and Shift+Tab change the tone, Escape empties the field and then closes the cell. A
press sends too.

**Sending** — the cell closes and the emoji is pasted into the window that had the focus, by
`scripts/paste` as dictation does: onto the clipboard, a Ctrl+V (Ctrl+Shift+V in a terminal) from
a uinput keyboard, the clipboard put back. The keyboard is made when the cell opens, so niri has
adopted it by the time something is chosen; the paste waits for the panel to give the keys back
(`timing.close`). The clipboard cell stays quiet through it. With no window, or no uinput, the
emoji is left on the clipboard instead, and the clipboard cell's "copied" says so.

**Search** — every word typed must begin a word the emoji is known by: its Unicode name, or one
of CLDR's English search words ("lol" finds 😂). A whole word beats its beginning, a search word
said whole beats a word of the name merely begun, a shorter name beats a longer one, and the
recently sent come first among equals — the set does not know which heart people mean, the recent
list does.

**Tone** — one, for everything that has five (`emoji.tone`). Shown in the grid as it will be
sent; the recent list keeps base emoji, so a new tone reaches them too. Mixed tones (two people,
two tones) are not offered.

**The set** — `assets/emoji/emoji.json`, generated by `tools/emoji-data` from Unicode's
`emoji-test.txt` and CLDR's annotations (Emoji 17.0: 1914 emoji, 306 with tones). Read the first
time the cell opens; drawn in Noto Color Emoji.

| Measure | Value | Note |
|---|---|---|
| glyph | 20 px | light gradient |
| panel | 440 px | field, a well of 7 rows of 42, a 36 px name line |
| emoji | 24 px | ten to a row; the chosen one on a primary fill at 14%, radius 10 |
| tones | 26 px | the raised hand at 15 px; the one in use on a primary fill at 16% |
| group label | 26 px | Orbitron 11, faint |

---

## 18 · Drives

*Conditional on a removable drive · a stick for each · the thread while it is written to.*

*Built 2026-10-15, from "Nuove idee".* There while a removable drive is attached — a stick, a
card, a disk on a cable: udisks' `Removable`, `MediaRemovable`, or a USB, SDIO or FireWire bus.
Contracted it is the `drive` glyph once per drive, so the width is the count, as in connectivity.
No figure at rest.

**Safe to remove** — the reason the cell exists. A copy finishes for the program that made it long
before it finishes for the stick: the rest waits in the page cache and goes on being written. So
while the kernel is writing to the drive (its own count, `/sys/block/<disk>/stat`, above 4 KB/s)
the contracted cell carries the download's thread beside the glyphs, its light running as fast
as the bytes land. While it runs, the stick is not to be pulled; still and gone, it is.

**Expanded** — DRIVES, and one row per drive: the glyph (gradient when mounted, muted when not),
the volume's label or the drive's name in IBM Plex Serif 14, and under it in Orbitron 11 muted
`67 MB · VFAT · MOUNTED` — or `WRITING · 791 KB/S` with the thread beside it. OPEN mounts if it
has to and opens the folder; EJECT unmounts every filesystem on the drive — which is the wait for
the last write — and powers it off, so the drive leaves the list when it is really safe to pull.
While it waits, the loader stands where the buttons were. When it cannot — a file still open on
the stick — the reason is under the row with `error`, in the alert colour, and the drive stays.
The last drive gone closes the cell.

**Source** — `scripts/drives`: `udisksctl monitor` read only as the signal to look again (line
buffered through `stdbuf`, or a small event waits in its buffer), the looking one
`GetManagedObjects` through `busctl`, and the write count read once a second only while a
removable filesystem is mounted. `services/Drives.qml` runs it while a drives cell holds it; open
and eject go through `udisksctl`, so the polkit rules are udisks' own. `drives.include_loop` counts
the user's loop devices as drives, to try the cell without a stick.

| Measure | Value | Note |
|---|---|---|
| glyph | 18 px, 6 apart | light gradient; one is a round cell |
| thread | 44 × 6 px | the download's (`components/RateThread.qml`) |
| panel | 380 px | a well, rows of 56, 22 more for a reason |
| dwell | 0 | gone with the drive |

---

## 19 · Authentication

*Summoned by polkit · never placed · the lock's field.*

*Built 2026-10-15, from "Nuove idee".* Bioma is the session's polkit agent (`services/Polkit.qml`,
on Quickshell's own `PolkitAgent`), and this is what it asks with. Nobody places it and no key
calls it: when something the user started needs permission — mounting a disk, a system service,
`pkexec` — the cell is summoned into the middle of the screen the keyboard is on, wearing
AUTHENTICATION with the `lock` glyph, and the request hangs from it. When the request ends, however
it ends, it goes. It is offered nowhere: not on the Structure page, not to a keybind.

**Expanded** — what asks first: the action's icon in the dark circle every third-party icon sits
in (the `lock` glyph, muted, when it has none), the message polkit was given in IBM Plex Serif 15 — up
to four lines — and the action's id under it in Orbitron 11 faint. Then the field, drawn as the
lock screen draws it: the capsule, the outline in the primary while it has the keys, in the alert
once the password was refused, the typed text left selected so the next key replaces it. What
polkit says back stands under the field; a refusal it does not explain reads "That password was
not accepted". CANCEL and AUTHENTICATE close the panel.

**Behaviour**
- Enter answers. Between the answer and polkit's reply the field steps back to 60 %, as the lock's
  does while PAM checks, and AUTHENTICATE dims: nothing moves without a value.
- Closing it is "no": Escape, a press outside or CANCEL cancels the request at once, so the
  program that asked is told rather than left to wait.
- One agent per session is polkit's rule. With another one running, whichever registered first
  answers; the setup's System page shows the agent missing only when neither did.

| Measure | Value | Note |
|---|---|---|
| panel | 380 px | icon 36 px; message IBM Plex Serif 15; id Orbitron 11 faint |
| field | 44 px | the lock's capsule, IBM Plex Serif 16, centred bullets |
| buttons | Choice | CANCEL plain, AUTHENTICATE primary |

---

## 20 · Quick actions

*Invoked only · never placed · a ring around the pointer.*

*Built 2026-10-18, from "Nuove idee".* Macros somebody writes, run from a ring that comes to the
hand. Its key (Mod+Alt+Space, or Mod+Alt and the middle button) brings it to the point the pointer
is at, **on the monitor the pointer is on** — which is not always the one the keyboard is pointed
at, and Wayland tells a client neither, so for a moment every host surface takes input over its
whole screen and the first sighting names the screen and the point (`Focus.seek`). Over a membrane,
or with no sighting within `timing.locate`, it comes up in the middle of the screen the keyboard is
on. It is offered to a keybind and never to the Structure page: a ring has no place on an edge.

**Form** — the pill in the middle wears the `actions` glyph and QUICK ACTIONS; up to eight round
capsules sit on a circle round it, clockwise from the top in the order the Settings page lists
them, each tied to the pill by a thread from the pill's edge to its own, each the icon of one
macro. The ring is laid out for the widest pill it allows (216 px, enough for QUICK ACTIONS), so a
name never reaches the capsules at its sides: it elides. A circle, not an ellipse (Akusen,
2026-10-18). A pointer too near an edge for the whole ring moves the ring
inward until it fits, 12 px from the edge.

**Opening** — the pill grows into place as every summoned cell does, and the ring spreads out of
it at the same time: every capsule leaves the pill's edge as a point and travels out to its place
on the circle, growing as it goes, its thread drawn out behind it — all together, over the opening
time, on the small capsule's overshoot curve. The icons come in once the capsules are at size.
**Closing** — the icons go first; the ring retracts into the pill over the closing time, and the
pill begins its own shrink halfway through, so the ring is seen going home rather than fading with
it (Akusen, 2026-10-18: "expand from the centre, and retract when it closes").

**Choosing** — by direction. Anywhere in the ring's field the capsule nearest the pointer's angle
is lit — the glass a step lighter, the icon in the primary gradient — and
the pill says its name in IBM Plex Serif 700; inside the pill nothing is chosen, which is where the hand
starts. A press runs the lit one, on the capsule or on the way to it. One to eight run the matching
capsule; the arrows walk them and Enter runs the one reached; Escape and a press outside the field
close. The ring goes first and the macro runs once it has gone, so a step that switches this
monitor off, or puts back a preset, does not take the ring's surface from under it.

**Empty** — with no macro written there is one capsule, `edit`, "Write quick actions", which opens
Settings on the ACTIONS page.

**The ACTIONS page** — four wells: the macros as the capsules the ring shows and a dashed NEW; the
one chosen — its place in the ring with arrows to move it, RUN and DELETE (asks once), its name
(unique, never empty; the error under the field) and its icon from the twelve; its steps, one row
each read as a sentence, a press opening the row on what the step holds, the arrows and the trash
beside it under the pointer; and one dashed chip per kind of step. NEW goes once there are eight:
the page makes no more than the ring holds, and a ring is one gesture, not pages of them (Akusen,
2026-10-24). Kinds and what they hold are in
`docs/configuration.md` (`actions`); among them a **settings** step keeps the Appearance or the
Sounds page as they are at CAPTURE NOW, to be put back later. No step places a window on a
workspace (niri's window rules do), and no step switches every monitor off: one monitor at a time,
never the last one on.

| Measure | Value | Note |
|---|---|---|
| pill | 40 px, up to 216 px | glyph 20 px; QUICK ACTIONS Orbitron 15 / a name IBM Plex Serif 14.5 700 |
| capsules | 80 px | icon 40 px, `text` at rest, primary gradient when lit — twice a cell, to be read at a glance |
| circle | 172 px radius | from the pill's centre to the capsules' |
| threads | 1.3 px, nodes 2.5 px | from the pill's outline to the capsule's |
| page | 600 px | wells of the Sounds page; step rows 34 px |

---

## 21 · Performance

*Conditional on performance mode · a dial with its needle over · says what it quietened.*

*Built 2026-10-24, from "Nuove idee" ("Forse: modalità leggera").* Performance mode is the shell
stepping back so the machine is the program's — a game, a render, a build. The mode is one state
(`core/Performance.qml`) and every lever reads it; the cell is only where it is said. Contracted
it is the `performance` glyph and nothing else, in the primary gradient. Kept on a membrane by an
`always` visibility while the mode is off, the glyph is dim in the line colour, as the
connectivity cell's mark is with nothing connected. No figure at rest.

**Turned on** — by a hand: `qs ipc call performance on|off|toggle` (Mod+Alt+G as shipped, and
*Performance mode: on or off* on the Keybinds page), the cell's switch, the Settings page. That
choice is kept in the override (`performance.manual`), so a machine that wants to be lean all
the time stays lean across a restart. And by a trigger (`services/Workload.qml`, nothing polled):
a game registered with GameMode — `gdbus monitor` on its object, `ClientCount` read again on
each signal with auto-start off — or a window whose app-id matches the list (`*` for anything;
Steam's games are `steam_app_*` under XWayland, `steam_proton` under Proton's Wayland driver).
A trigger's mode goes when the last trigger does. Turned off by hand while a trigger holds it, it
stays off until every trigger has gone.

**The levers** (`performance.suspend`, all on, each a switch on the PERFORMANCE page):

| Lever | What it quietens |
|---|---|
| `motion` | The vitals take their resting pose — the dot at rest, the memory a flat level, the satellite parked at twelve — and keep colour and level (frozen where the last frame left them, they read as hung); the clock's second hand ticks once a second on the second; the media band's process stops and the band is still; the download threads stop. The alarms — the wave past the threshold, full memory's pulse — still sound. |
| `organisms` | The organism surface is put away, and built again when the mode goes. Arranging brings it back for as long as it lasts. |
| `wallpaper` | The overview's blurred backdrop is put away; the wallpaper lets its previous picture go once the crossfade is over. |
| `blur` | No `ext-background-effect` region on any surface, no shadow under any shape. |
| `transitions` | Every movement in the timing set is one frame (`Timing.moved`), `stagger` none. Dwells, waits and the loader keep their length. |
| `polling` | The vitals are sampled every `performance.vitals_interval` (10 s). |

Measured on 2026-10-24 with a Proton game registered (two monitors, the shell at rest): 9.4 % of
one core and 618 MB PSS with the mode off, 4.1 % and 582 MB with it on. The memory comes back
only in part — Quickshell's jemalloc keeps much of what is freed.

**Expanded** — PERFORMANCE in the header, and in a well: PERFORMANCE MODE with its switch, a
line in IBM Plex Serif saying who holds it ("On while a game runs. It goes off by itself when that
ends."), one row a lever that is on in Orbitron 11 muted (`LIVE INDICATORS STILL`,
`ORGANISMS PUT AWAY`, `ONE PICTURE KEPT`, `NO BLUR, NO SHADOWS`, `INSTANT TRANSITIONS`,
`VITALS EVERY 10 S`), and where to choose them.

**On-screen display** — every change, on and off, is said by the OSD wherever a performance cell
is: the glyph, `ON` or `OFF`, and "Performance mode" with who holds it. The cell goes with the
mode and could not say the going itself.

| Measure | Value | Note |
|---|---|---|
| glyph | 20 px | primary gradient on, line colour off |
| panel | 340 px | a well, inset 14 |
| dwell | 0 | gone with the mode; the OSD says so |

---

## 22 · Permission

*Summoned by the compositor · never placed · the authentication cell's shape.*

*Built 2026-12-08, at Akusen's request, for Stroma.* A program asks Stroma before it copies what the
screen shows (`capture`: grim, a recorder through wlr-screencopy) or types and moves the pointer as
a device would (`input`: wtype, wayvnc, lan-mouse), and this is what Bioma asks with
(`services/permissions.luau`, Stroma's question read through Genoma's `compositor.permissions`).
Bioma and everything it starts never ask: its screenshots and recordings are its own. The
clipboard does not ask either (his choice): managers read it all the time.

As the authentication cell (§19), nobody places it and no key calls it: the oldest open question
summons it into the middle of the screen the keyboard is on, wearing PERMISSION with the glyph of
what is asked (`capture`, or `keyboard` for input), and Stroma is told it is shown, so it does not
draw its own. When the question ends — answered, or its program gone — it goes; the next one, if
any, takes its place.

**Expanded** — what it would do, in the dark circle a third party's icon sits in (no such program
has an icon of its own), then the question in IBM Plex Serif 15 — "grim asks to copy what the
screen shows." — and under it what the program runs, in Orbitron 11 faint, cut in its middle. With
more questions waiting, a muted line says how many. Then DENY and ALWAYS (plain) and ALLOW ONCE
(primary).

**Behaviour**
- Enter allows once: until the program ends. ALWAYS allows it for good, by its path, in Stroma's
  `allowed.toml`. Settings → Stroma → PERMISSIONS lists what was allowed for good, each with its
  own FORGET; a program forgotten asks again the next time it runs.
- Closing it is "no": Escape, a press outside or DENY, and the program is told at once (a capture
  fails; its input is dropped). It is not asked again while it runs.
- While it waits the program waits too: its capture is held, and what it typed or moved is kept
  and goes in once allowed.
- Without Bioma (or with a Genoma from before `compositor.permissions`), Stroma asks with a dialog
  of its own after a second. Another shell can take Bioma's place: named in Stroma's
  `[permissions] shell`, it reads the same questions on Stroma's event stream and answers them.
- **Stroma only.** niri, Hyprland and Umbriel cannot have it: niri and Umbriel ask nothing (any
  program captures and types), and Hyprland's own `permission` rules ask with Hyprland's own dialog,
  which no other program can answer. There the cell never comes.

| Measure | Value | Note |
|---|---|---|
| panel | 380 px | glyph circle 36 px; question IBM Plex Serif 15; path Orbitron 11 faint |
| buttons | Choice | DENY and ALWAYS plain, ALLOW ONCE primary |

---

## 23 · Share

*Summoned by the compositor · never placed · over Stroma's overview.*

*Built 2026-12-08, at Akusen's request, for Stroma.* A program asks to share a screen or a window
(OBS, a browser's call, a remote desktop that shares too), and the source is chosen in Stroma's
overview: a press on a window shares it, on a room's plate the room, anywhere else on a screen
that screen — what is seen is what is shared, live. This cell says who asks and what it takes
while that happens (`services/share.luau`, Stroma's `picking` through Genoma's
`compositor.picking`); Stroma is told it is shown, and the overview's own field goes.

**Expanded** — the program's icon from its desktop entry in the dark circle (the `screen` glyph,
muted, when it has none), "OBS Studio asks to share a window or a screen." in IBM Plex Serif 15,
how to choose it in the secondary size, muted, and CANCEL.

**Behaviour**
- It lets presses through (`passes_presses`, `structure/cell.luau`): it catches nothing outside
  itself, here or on another monitor, because the choice is a press in the overview under it.
- Choosing ends it. CANCEL, or Escape in the overview, shares nothing; the program is told so.
- Without Bioma, Stroma's overview says it itself in its field.
- **Stroma only.** On niri the portal's picker is GNOME's, on Hyprland its own Qt picker, on
  Umbriel its portal's: none tells another program what is being chosen.

| Measure | Value | Note |
|---|---|---|
| panel | 380 px | icon circle 36 px; question IBM Plex Serif 15; how muted, secondary size |
| buttons | Choice | CANCEL plain |

---

## 24 · Game session

*Conditional on a game · a ring of frames beside the game glyph · opens by itself once, at the end.*

*Designed 2026-12-21, at Akusen's request, approved by him the same day.* While a game runs, how
it runs: frames, latency, heat; when it ends, a short report, compared with the game's earlier
sessions. A game is what `services/workload.luau` calls one (`is_game`: `steam_app_*`,
`steam_proton`, gamescope, or an application in `performance.apps`), and the session lasts from
its first window to its last. The cell exists from the first window, and after the last only
while its report is there to be read.

**What is measured, and by whom.** Frames and latency are Stroma's: it alone sees when each of the
game's pictures reached the monitor (the vertical blank of wp-presentation, `presentation.rs`)
and when each key and pointer event came in. A shell asks Stroma to follow a window and is sent,
once a second, what it saw — each picture the game made, each one shown, and the time from an
input to the first new picture of that window on screen. **FPS is the pictures made**, as
MangoHud counts them (Akusen, 2026-12-21): a game with no vsync makes more than the monitor
shows — two in one refresh, and the first is never seen (132 made, 99 shown at 165 Hz) — and
those shown are told apart, never as FPS. The 1% low is the slowest 1% of the last ten seconds'
frames, as an overlay reads it; the report's is the whole session's. The input figure is a
**floor**: the real latency cannot be shorter, and it leaves out the device and the panel; the
cell calls it *input to screen*, never latency alone. Heat and load are `system_monitor`'s (CPU
package sensor; the GPU's own hwmon sensor, which the service adds). Bioma's cost is one IPC
message a second; nothing is polled for the cell.

**At rest** — the `action-game` glyph, and beside it a 26 px ring of the vitals' family: its arc
is the frames shown over the monitor's refresh (a game held at the refresh closes it), and it
jolts, a short kink in the arc, for each frame that took more than twice the median — the
stutters are seen as they happen, and a steady game is a still ring. Colour is the state:
`stateFor` of the worse of frame pacing (1% low under half the median) and heat (the hotter of
CPU and GPU against its critical point). No figure, ever.

**Expanded** — GAME SESSION in the header with the game's name (its desktop entry; for Steam,
the app's name from its manifest). Then in a well:
- three figures in Orbitron: FPS, 1% LOW, INPUT TO SCREEN (ms), each with its label muted; each
  column as wide as its label and a three-digit figure need, the room left shared out evenly; a
  label wraps only when the three do not fit (the report's AVERAGE FPS);
- a muted line ON SCREEN 99 · 165 HZ: the pictures that reached the monitor a second, and its rate;
- a frame-time trace, the last 60 s as a 1.3 px thread, the monitor's refresh interval a faint
  hairline across it, stutters standing out of it;
- CPU and GPU: temperature and load, as two small rows;
- the session's length, ticking by the minute.

**The report** — when the last window goes, after at least a minute of play, the cell opens by
itself, once, on the monitor the game was on, or, with no game session cell there, on the
first monitor that has one (Akusen keeps it on his second monitor, to watch it while he plays
on the first): AVERAGE FPS, 1% LOW, INPUT TO SCREEN on average, ON SCREEN,
the hottest CPU and GPU reached, the length; beside each, muted, the difference from this game's
earlier sessions ("+6 over usual", "same as usual"), once there are earlier ones. Closing it ends
the cell. Sessions under a minute (a crash at launch, a launcher) leave no report and no record.

**History** — each session is kept, per game (by app-id), in `~/.local/state/bioma/games.json`:
the date, the length and the report's figures, the last 50 per game. Nothing else reads it.

**Behaviour**
- Performance mode does not quieten the measurement (Stroma makes it); the jolts and the
  expanded trace follow the `motion` lever, the ring's arc stays.
- **Stroma only** for frames and input to screen. On niri, Hyprland and Umbriel no compositor says
  when a window's picture reached the screen: there the ring is not drawn, the glyph alone takes
  the heat's colour, the expanded form has heat, load and length, with a muted line saying frames
  are measured on Stroma, and the report has the same three.
- It is a placed cell like the others, conditional by default: one config block.

| Measure | Value | Note |
|---|---|---|
| contracted | glyph 20 px + ring 26 px | 10 px apart, in a 40 px cell |
| ring | 1.5 px | arc = frames / refresh; jolt 120 ms (`Timing`) |
| figures | Orbitron 22 | labels Orbitron 11 muted |
| trace | 1.3 px thread, 60 s | refresh hairline faint |
| report | same well, deltas IBM Plex Serif 13 muted | at least 60 s of play |

---

## 25 · Nearby

*Conditional on a device nearby or a transfer · a glyph per device · the download's thread while
bytes move.*

*Built 2026-12-21, from the list ("cellula LocalSend", high priority); awaits Akusen's look.* Files
to and from phones and computers on the same network in LocalSend's protocol, spoken by Genoma
itself (`@genoma/localsend`): no LocalSend program on this machine, the LocalSend app on the other
device. A device is nearby while its app is open: it says so when it opens, this machine says so
every half minute, and one silent for a minute and a quarter is gone.

Contracted it is a glyph per device — `phone` for a phone, `screen` for anything else — so the width
is the count, as in drives; while bytes move, the download's thread beside them at their rate.
No figure at rest. Files dropped on it go to the one device there; with several, the cell opens
with the files waiting and a SEND on each device's row. Held over it, the glyphs take the text's
light.

**A transfer coming in is a question.** The cell opens by itself on the focused monitor's nearby
cell (else the first monitor with one): "Pixel 8 wants to send 3 files." in IBM Plex Serif 15, what
and how much in Orbitron 11 muted, DECLINE and ACCEPT (primary). Closing it is no, as with the
permission cell. One comes in at a time; a second sender is told the machine is busy.

**A device that wants its PIN is a question too** (asked for on Matrix, 2026-12-30). In the same place, and
opened by itself the same way: "Pixel 8 asks for its PIN.", what is being sent, the field, a REMEMBER
switch (on), CANCEL and SEND. A wrong one is said in the alert colour in place of what is being sent,
and the field starts again. Closing it cancels. One remembered is tried first the next time, and asked
for again only once the device refuses it.

**Expanded** — NEARBY; the question when there is one; then each device (glyph, its name in IBM
Plex Serif 14, `PIXEL 8 · PHONE` in Orbitron 11 muted; a drop on the row sends to it); then each
transfer: what (the file's name, the folder's, or "3 files"), `TO STUDIO · 35% · 23 MB/S` with the
thread while it moves, else DONE, DECLINED, BUSY WITH ANOTHER, CANCELLED or FAILED with why in the
alert colour under it. CANCEL while it runs; OPEN on a received one shows it in its folder. A
muted line at the bottom says what to do: "Drop files on a device to send them." An ended transfer
stays `nearby_dwell` (8 s) closed, and while the panel is open until it closes.

**Behaviour**
- Received files go to the downloads folder (`nearby.folder`), each renamed into place only whole
  and, when the sender gave its SHA-256, only matching; a taken name is numbered, a folder keeps
  its path inside the folder, and nothing is written outside it.
- `nearby.alias` is the name the others see (the host's name when empty); `nearby.receive` false
  refuses every transfer at once.
- The port (53317, TCP and UDP) opens only once a nearby cell is built, and stays open until the
  shell ends. A firewall has to let it through (`sudo ufw allow 53317`); the catalogue says so.
- `nearby.port` is the port served on (53317 when 0 or absent); the devices are looked for on 53317
  whatever it is. It and the name are typed in Settings → Cells, under OPTIONS on the cell's row,
  where the PINs kept are listed too, each with its trash. The PINs are not in the configuration, a file
  people copy about: Genoma keeps them in its state folder, readable by their owner alone.
- Not in the default layout: a server on the network is the person's choice.
- Every compositor alike: nothing here touches the compositor.

| Measure | Value | Note |
|---|---|---|
| glyph | 18 px, 6 apart | primary's light gradient; one is a round cell |
| thread | 44 × 6 px | the download's (`components/rate_thread.luau`) |
| panel | 380 px | a well; question 104, PIN 146, rows of 52, 20 more for a reason, note 30 |
| dwell | 8 s | an ended transfer, closed |

