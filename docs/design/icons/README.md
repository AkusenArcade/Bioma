# Bioma icons

95 glyphs, 24 × 24, `currentColor`, no width/height assumptions beyond the viewBox.

Icons are the one graphic alphabet in Bioma that is not an indicator: they say **what**
something is, never **how hard** it is working.

## Construction

- **Grid 24, live area 20** — two pixels of margin per side, so glyphs of different bulk weigh
  the same in a row.
- **Stroke 1.5**, round caps and joins. Exceptions only where a glyph must read darker at small
  size: `workspaces` 1.4, `bell` / `app-fallback` / chevrons / `plus` / `close` / `trash` 1.6,
  `search` / `edit` / `sound-*` 1.7, `error` 2.0, `pause` 2.6.
- **Corner radius 3** on rectangles: below it disappears at 16 px, above it turns into a pill
  and changes meaning.
- **No fills**, except nodes (r 1.1–1.5) and glyphs that stand for a filled state (`stop`).
- **Must survive 16 px.** If a detail vanishes there, remove it at 24 too: an icon with two
  versions is two icons to maintain.

## Use

- **Primary gradient** when the icon is a header, an active control, or the only content of a
  cell.
- **Muted text** when it is inactive, secondary or a fallback. Never a state colour.
- **Application icons are third-party** and follow none of these rules. They sit in a dark
  circle with a thin outline, which is what makes them a family despite their styles. When a
  desktop file resolves no icon, use `app-fallback.svg` — never another application's logo.
- **`mark.svg` appears in the settings cell only.** It is built from this set, but it is not an
  interface icon and is not reused elsewhere.
- The **wireless glyph is ours** — two nodes joined by a thread. The Bluetooth mark is
  registered and is never reproduced.

## Files

| File | Used in |
|---|---|
| `workspaces.svg` | workspaces cell; shifts one step on workspace change |
| `capture.svg` | utility cell at rest |
| `screen.svg` `window.svg` `region.svg` | capture targets |
| `appearance.svg` `structure.svg` `cells.svg` `monitors.svg` `organisms.svg` `sounds.svg` | settings categories, beside `keyboard.svg` and `lock.svg`. `organisms` is a desktop with its membrane and one panel standing on it; `sounds` is a bubble with two arcs leaving it — Bioma's sounds are bubbles. Not `sound-on`, which is a mute switch's unmuted state and only a circle |
| `microphone.svg` | dictation: the Text tab's middle source, and the utility cell while it listens |
| `picker.svg` | the utility cell's Colour tab: a pipette, the bulb up and the glass tip down, at 45° like the hand holds it |
| `camera.svg` | privacy cell: a camera in use. A video camera — the body and the lens's cone — beside `microphone` and `screen`, the other two things the cell says are being taken |
| `download.svg` | download cell: an arrow coming down onto the line it lands on |
| `drive.svg` | drives cell: a stick, its plug up and a label line on the body — one per removable drive attached |
| `emoji.svg` | emoji cell: a face, two nodes for the eyes and a smile — the one face in the set, because the cell is the one that sends faces |
| `lock.svg` | session command; also the secured-network marker at 12 px |
| `suspend.svg` `restart.svg` `power.svg` `logout.svg` | session commands |
| `firmware.svg` | the greeter's restart into the firmware's setup |
| `bell.svg` | notification cell and history rows |
| `ethernet.svg` `wifi.svg` `wireless-link.svg` | one per active connection |
| `headphones.svg` `mouse.svg` | device type in the connectivity list |
| `search.svg` | launcher field and task filter |
| `mark.svg` | settings cell only |
| `soma.svg` | the vitals cell's way to Soma, the suite's system monitor: the app's own drawing |
| `sinestesia.svg` | sinestesia cell: its header, and the well where a cover is missing |
| `theme.svg` | theme cell header |
| `loader.svg` | the one icon that moves — see `LOADER.md`. Beside whatever is waiting, never in place of it |
| `app-fallback.svg` | unresolved application icon |
| `play.svg` `pause.svg` `skip-previous.svg` `skip-next.svg` | transport controls |
| `sound-on.svg` `sound-off.svg` | per-application mute; `sound-off` is also the muted volume dial |
| `stop.svg` | stops a recording |
| `chevron-down.svg` `chevron-right.svg` | dropdowns, rows that open something else |
| `plus.svg` `close.svg` `edit.svg` | add, close or take out, edit |
| `draw-arrow.svg` `draw-rect.svg` `draw-marker.svg` `draw-text.svg` `draw-freeze.svg` `draw-undo.svg` | the drawing sheet's tools, beside `edit`, its pen; the forms are Stigma's, the suite's screenshot editor |
| `pointer-halo.svg` | the utility cell's Present tab: the pointer lit, a ring round it and a second one going out |
| `trash.svg` | removes a setting's row for good — a workspace, a rule, a startup line, a step: the lid, the handle and the body with two slats. Asks once (`components/RemoveTool.qml`) |
| `error.svg` | beside the reason, in the alert colour, under the field that refused the input |
| `clock.svg` | ring plus minute pie |
| `weather-clear.svg` `weather-clear-night.svg` `weather-partly.svg` `weather-cloudy.svg` `weather-fog.svg` `weather-rain.svg` `weather-snow.svg` `weather-storm.svg` | the weather organism: now, and each of the next hours. The snow's flakes are nodes, the one fill |
| `clipboard.svg` | the clipboard cell: what was copied, kept |
| `keyboard.svg` | the keyboard cell's header: the layout, and switching it |
| `brightness.svg` | the sun in the middle of the brightness display's dial |
| `performance.svg` | performance mode: a dial with its needle all the way over — the cell, its OSD and its Settings category |
| `actions.svg` | quick actions: a pill with six threads to six nodes — the ring itself, and its Settings category |
| `action-work.svg` `action-game.svg` `action-stream.svg` `action-music.svg` `action-relax.svg` `action-focus.svg` `action-night.svg` `action-call.svg` `action-code.svg` `action-design.svg` `action-home.svg` `action-travel.svg` | what a quick action is *for*, chosen on the ACTIONS page: a briefcase, a pad, a broadcast, a note, a cup, a target, the moon with a star, a handset, brackets, a nib, a house, a pin |

## QML

Load them through a role, not a path constant:

```qml
Image { source: Icons.get("wifi"); ... }
```

and tint with the theme's primary. In QML an SVG using `currentColor` needs an explicit fill;
keep the source files as they are and set the colour at render time, so a theme change repaints
the icons with everything else.
