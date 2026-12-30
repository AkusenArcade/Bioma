<h1 align="center">
  <img src="docs/media/logo.png" width="240" alt="Bioma — A Living Shell">
</h1>

A Wayland desktop shell built as independent, living surfaces rather than a bar.

The machine is an organism. Bioma shows its vital signs: surfaces appear when
they have something to say, animate in proportion to what they measure, and go
quiet when nothing is happening.

**[See the whole suite](https://akusenarcade.github.io/bioma-suite/)**: the shell,
the compositor, the toolkit and the seven apps, with screenshots.

- **Compositor**: [Stroma](https://github.com/AkusenArcade/Stroma) (the suite's own, beta), niri; Hyprland 0.57+ and Umbriel in preview
- **Toolkit**: [Genoma](https://github.com/AkusenArcade/Genoma) (Rust, Luau); Quickshell until 1.0.0-beta.61
- **Status**: **1.0 beta**. Every cell of the first version is built and in
  daily use, with the settings cell, the launcher, the organisms on the
  desktop, a lock screen and a greeter of its own. See `PROGRESS.md` for
  what is left and what has not been verified on real hardware
- **Community**: questions, help and ideas in the
  [Bioma space on Matrix](https://matrix.to/#/#bioma---a-living-shell-for-the-linux-desktop:matrix.org)

![The desktop at rest](docs/media/at-rest.webp)

## How it works

### At rest, the interface does not speak

There is no bar. Each edge of a monitor is a **membrane**. A membrane carries
**tissues**, positioned containers, and a tissue carries **cells**, one domain
each: the clock, the workspaces, audio, the machine's vitals. At rest a cell is
its glyph and nothing more. No percentages, no counters, no figures. The clock,
the window title, the track playing and a notification are the only things
that are ever written out.

![The three tissues of the top membrane at rest](docs/media/at-rest-detail.png)

A cell exists when it has something to say. A cell can be set to be always
there, or to appear only when something happens: the workspaces when you
change one, audio when the volume moves, vitals when a reading turns critical.

A membrane either reserves its strip of the screen or hides until the pointer
reaches its edge. One that hides comes back over the windows, so each of its
tissues carries a halo: its own shape, grown a little and blurred outward in
the palette's background. The cells are read against it, and the window is
left clean where there is no cell.

<p align="center">
  <img src="docs/media/notification.webp" width="300" alt="A notification at the left edge">
</p>

### Movement means something

Every animation encodes a live value in its rate or its extent. A ring fills
as far as the load it measures; a bar breathes as fast as the audio it hears.
Motion at a fixed rate with no data behind it is decoration, and Bioma has
none: an indicator with nothing to report is still, or absent. Colour says
state (calm, active, alert), and form says domain.

### Expanded forms grow from their origin

Opening a cell grows it out of the place it sits, shape by shape, joined by
threads. Nothing appears from nowhere, and nothing scales: shapes grow by
width and height, so the lit border and the radii stay true while they move.

<p align="center">
  <img src="docs/media/clock.webp" width="600" alt="The clock, opened: other places, the month, a timer and an alarm">
</p>

<p align="center">
  <img src="docs/media/vitals.webp" width="480" alt="Vitals, opened: CPU, memory and GPU beside the tasks using them">
  <img src="docs/media/audio.webp" width="310" alt="Audio, opened: outputs, inputs, the applications playing, and the volume">
</p>

<p align="center">
  <img src="docs/media/connectivity.webp" width="360" alt="Connectivity: Wi-Fi, Bluetooth devices, VPN profiles and proxies">
  <img src="docs/media/system.webp" width="480" alt="System: the account, the machine, and the ways to leave">
</p>

<p align="center">
  <img src="docs/media/utility.webp" width="300" alt="Utility: screenshot and recording of a screen, a window or a region">
  <img src="docs/media/workspaces.webp" width="190" alt="Workspaces, opened">
  <img src="docs/media/launcher.webp" width="380" alt="The launcher">
</p>

Every cell also answers a key. A cell placed on a membrane opens there, and a
cell placed nowhere opens floating: in the middle of the screen, at a corner,
or at the pointer.

Once open, a cell is driven from the keyboard as well as the pointer. The
arrows move, Tab walks in reading order, Enter and Space act, and Escape
closes. Nothing is marked until a key asks for it; the first key marks what is
nearest to where the cell was born, with the launcher's fill rather than an
outline. A touchscreen works too: a long press does what the right button
does.

### The cells

| Cell | At rest | Open |
|---|---|---|
| Clock | the time, and a dial that fills with the hour while a disc runs round its rim once a minute | other places, the month, a timer and an alarm; with a calendar, the day's appointments under the month |
| Window title | the focused window's title | — |
| Workspaces | the active workspace's name, or its number | the workspaces on that screen |
| Vitals | CPU, memory and GPU as rings that beat and fill | the readings beside the tasks using them; on a laptop, the time the battery has left, or the time until it is full |
| Media | while there is sound: a band that moves with it, and the track | the cover, the progress, the controls, the player |
| Audio | a dial, the volume, moved by the wheel | outputs, inputs, the applications playing and their volumes |
| Connectivity | the network, with the Wi-Fi signal drawn in the glyph | Wi-Fi, wired, Bluetooth devices, VPN profiles, proxies, and printers: the queues, the default, network printers found and added driverless |
| System | the avatar | the account, the machine, the power profile (saver, balanced, performance), and the ways to leave |
| Notifications | a notification as it arrives; set to *always*, the bell alone in between | the history |
| Dock | the pinned and running applications, with an optional launcher at its head | — |
| Tray | the applications' own tray icons | their menus, drawn by Bioma |
| Utility | the recording, while one runs: its beat, its time, its stop | screenshots and recordings of a screen, a window or a region; text recognition; a colour picked from the screen, its hex copied; [dictation](#dictation) |
| Theme | — | wallpaper, palette, icons, cursor, application templates |
| Clipboard | — | what was copied, newest first, text and images; never what a password manager marks sensitive |
| Keyboard | the layout's code | the layouts niri has loaded, and a search of every layout there is |
| Privacy | while something is captured: the microphone, a camera or the screen, and who is taking it | one row per use, with its device |
| Timer | while a timer runs: the dial, emptying at the speed of time | the time left, the presets, start, pause, stop |
| Downloads | while a browser is downloading: a thread whose light runs as fast as the bytes arrive | each download, its bytes and rate; a press shows the file |
| Drives | while a stick or a disk is plugged in | each drive, OPEN and EJECT, and whether it is safe to unplug yet |
| Polkit | — | when something asks for permission: who is asking and why, and a password field in the lock screen's style. Bioma is the session's authentication agent |
| Emoji | — | a search by name, the skin tones, recent picks first; the one chosen is pasted into the window that had the focus |
| Quick actions | — | a ring of up to eight macros at the pointer — see [below](#quick-actions) |
| Performance | while performance mode is on: its glyph | the switch, who is holding the mode on, and what it has quietened — see [below](#performance-mode) |
| Launcher | — | applications, from the third letter files in the home found by name, and a calculator: an expression or a conversion answers as the first row, Enter copies it |
| Settings | — | see [below](#settings-in-the-shell) |

A — at rest means the cell's glyph alone, or nothing at all when the cell is
placed nowhere and comes up on its key. When
the volume, the brightness or the keyboard layout changes and no cell on that
monitor is there to say it, a small on-screen display says it instead.

<p align="center">
  <img src="docs/media/emoji.webp" width="360" alt="Emoji, opened: the search, the skin tones, recent picks and the set by group">
  <img src="docs/media/timer.webp" width="250" alt="The timer, opened: the time left, pause and stop">
</p>

<p align="center">
  <img src="docs/media/download.webp" width="480" alt="Downloads, opened beside the media and the clock: the file, its thread, the bytes so far and the rate">
  <img src="docs/media/privacy.webp" width="300" alt="Privacy: the microphone in use, and who is taking it">
</p>

### Quick actions

`Mod+Alt+Space`, or `Mod+Alt` and the middle button, brings a ring to the
pointer, on whichever monitor it is on: up to eight macros around a pill, the
one nearest the pointer's angle lit and named. A press, a digit from 1 to 8,
or the arrows and Enter run it.

A macro is a list of steps run in order: launch an application or open a file,
set the volume or the brightness, put back Appearance or Sounds settings
captured earlier, switch a monitor on or off, apply a saved layout, wear a
favourite wallpaper, do not disturb, the power profile, performance mode, a
timer, a wait, a command. A step that cannot run stops the macro and says why.
Macros are made on the settings cell's Actions page, which an empty ring opens.
`/path/to/Bioma/scripts/ipc actions run Work` runs the one called
*Work* from anywhere.

<p align="center">
  <img src="docs/media/actions.webp" width="360" alt="Quick actions: eight macros on a ring around the pointer, the nearest one lit and named">
</p>

### Performance mode

For a game or a heavy job the shell steps back: the live indicators hold
still, the organisms and the overview's backdrop are put away, there is no
blur and no shadow, shapes jump to size, and the vitals are sampled every ten
seconds. Each of these is a switch on the settings cell's Modes page.

It comes on with `Mod+Alt+G` or from the performance cell, and by itself while
a game is registered with GameMode or a window whose app-id is on the page's
list is open; it goes when they do. An on-screen display says every change.
With a Proton game running, Bioma went from 9.4% of a core to 4.1%.

<p align="center">
  <img src="docs/media/performance.webp" width="320" alt="The performance cell, opened: the switch and what the mode quietens">
</p>

### Focus mode

`Mod+Alt+F` hands the desktop to the windows: the membranes fold away over
their edges and give their space back, the organisms recede into the screen,
and a cell comes only when its key asks for it — in the middle of the screen,
or at its own place if you choose so on the Modes page. Notifications wait
until it ends, unless critical; the on-screen display and the privacy cell
still come.

### Night light

In the evening the screens turn warmer, a little at a time, and come back at
dawn: with the sun of the city the weather uses, or between two hours of
yours. It is off until you ask for it on the Modes page, where its warmth is
too. A key (add *Night light* on the Keybinds page) or a quick action turns it
on and off at once, until the next time it would have changed by itself. It
works on niri, Hyprland, Umbriel and Stroma.

### Sounds

Bioma has a few sounds of its own, synthesised for it: a chord when the
desktop first appears, droplets for a notification (unless the sender brings
its own sound or asks for none), a bubble when a cell opens on request, and a
low note when a reading turns red. The Sounds page sets one volume and a
switch for each.

### One palette, the whole desktop

A palette has four roles (background, text, primary, secondary), and every
surface derives from them. It is either one of Bioma's own palettes or computed
from the wallpaper by matugen. The theme cell switches it live. Colour is an
animated value rather than a constant copied into each cell, so the whole shell
changes colour at once.

Palettes of your own are made on the settings cell's Appearance page: NEW
starts one from the colours on screen, matugen's included, and each role is set
by its hex, by an eyedropper on the screen, or by hue, saturation and value,
the desktop retinting as the hand moves. A palette is one file in
`~/.config/bioma/palettes/`, so a theme is shared by copying it.

<p align="center">
  <img src="docs/media/settings-appearance-palette.webp" width="480" alt="Settings, Appearance: opacity, radius, spacing, blur, scale, timing, and the palettes, Bioma's own and the user's">
</p>

<p align="center">
  <img src="docs/media/theme.webp" width="560" alt="The theme cell: the wallpaper carousel, the palette source, and the palette">
</p>

A new wallpaper and palette, picked in the theme cell, retint the whole shell as
it runs:

https://github.com/user-attachments/assets/c816f39e-bda5-46b9-a476-74eb5cc4e5eb

The same palette goes past the shell into the rest of the desktop. It sets
niri's focus ring and borders, and rounds niri's windows to the shell's radius.
It also themes GTK, Qt, and the terminals and tools that have a template:
Alacritty, btop, cava, Kitty, Foot, Ghostty and more, chosen under APPS in the
theme cell.

![niri, Alacritty and btop in the Bioma palette](docs/media/applications.webp)

The focused window is lifted by the same soft shadow as an invoked cell, so
its ring stands off the wallpaper on every side; the windows behind it lie
flat.

Bioma also draws its own **icon themes** and **cursors** from the palette, and
redraws them whenever the palette changes. *Bioma* and *Bioma Primary* draw
folders, places and file types as cells, with the shell's glyphs on them;
applications keep the icons of the theme beneath. *Bioma* and *Bioma Cell* are
two cursor themes, soft-edged and drawn in the palette's roles. A fresh install
comes up wearing them, once; anything chosen afterwards in the theme cell is
never taken back.

The wallpaper is chosen in a carousel or in a grid of every image at once, from
a folder picked in a file chooser. A star marks a favourite, and favourites come
first. Each wallpaper remembers the theme it was last worn with, a palette or
the way matugen read it, and going back to the picture brings that theme back.
Bioma ships three wallpapers of its own, a misty forest and a leaf tissue
in the dark palette and in Paper, so a first session never opens on a black
screen.

### Organisms

A cell speaks when something happens. An **organism** keeps the opposite
contract: it is there because it was put there to be looked at. Organisms are
read-only panels standing on the desktop itself, under the windows, in the
space the membranes leave free. They are seen on an empty workspace and
between the windows, and are gone under them the moment there is work on
screen.

Because the eye goes to them on purpose, organisms may speak at rest, with
figures: `34%`, `18°`, `3:42`. The other rules hold. Colour is state, and what
moves is a live value. The pointer passes straight through them to the desktop,
and an organism with nothing to show is absent: media with nothing playing, the
nucleus on a machine without a battery.

![Twelve organisms on an empty workspace: clock, calendar, weather, photoperiod, lava lamp, osmosis, vitals, cytoplasm, growth rings, adipose, a note and media](docs/media/organisms.webp)

| Organism | What it shows |
|---|---|
| Clock | the time, large, with the clock cell's face beside it and the date in words |
| Media | while a track is loaded: the cover as the surface, and the sound rising out of it |
| Vitals | the vitals cell's readings, never closed: CPU, memory, GPU and, on a laptop, the battery; in a row or a square |
| Calendar | this month, read-only, today the only lit day |
| Weather | now and the next hours, for the city set in the settings, from Open-Meteo |
| Note | a Markdown file, read and never written: edit it anywhere, in an Obsidian vault or a repository, and the desktop follows |
| Lava lamp | the processor's heat, drawn as wax |
| Cilia | the wind of the machine's fans, in the grass it bends: still at their idle speed, gusts as they rise, leaves carried off near their most. A Lian Li hub is read through `lian-li-linux` |
| Cytoplasm | every running application as a cell pressed against the others, as large as the memory it holds, its lobes circling as fast as it works |
| Growth rings | the machine's age, one ring for every day since the system was installed |
| Osmosis | network traffic as water crossing a membrane: what arrives falls into the pool, what leaves rises out of it, as often as the bytes cross |
| Photoperiod | the sky over the weather's place: the sun's arc and the moon's, the daylight left, how much of the moon is lit |
| Vacuole | the notifications not yet read, a drop each, one body per application |
| Sediment | the files used lately, laid down in strata, the newest on top and the widest |
| Nucleus | the battery's charge as the mass at the heart of a cell; charging, drops come in and melt into it |
| Adipose | the filesystems, one cell each, the droplet of fat as large as the share in use |
| Agenda | what is coming from the clock's calendars: the appointment on now or next, then the days after it |

Organisms are added from the settings cell's Organisms page, one monitor at a
time. A new one grows at the centre of the screen, and the shell enters
**arrange**: every organism is lifted above the windows over a grid of squares,
to be dragged to its place, or onto another monitor. The wheel makes the
squares larger or smaller. Done, or Escape, puts them back under the windows
and writes where they stand. Each kind has a size of its own in grid units (2 × 1,
2 × 2, 1 × 2 and a few more), so organisms of different kinds fall into tidy clusters.
`/path/to/Bioma/scripts/ipc organisms arrange` enters the mode
from a key.

### Settings, in the shell

The layout is edited from the shell itself, with no config file to write by
hand. The settings cell has twelve pages: Structure (which cell goes where, on
each monitor), Cells (always or conditional), Organisms, Appearance, Monitors,
Keybinds, Niri, Session, Sounds, Apps, Performance and Actions.
Adding a cell costs one block of configuration, and the Structure page writes
that block for you: the cells not yet on the monitor appear as a row of chips,
and one that would not fit says NO ROOM before it is added. A tissue can be
moved, or copied to another monitor: every free place lights up and says what
the tissue would be there. The page also keeps whole layouts as presets
(membranes, floating tissues and organisms, on every monitor), to switch
between or to start again from an empty desktop.

Appearance sets the blur's strength as well as whether there is one, for every
surface niri blurs, and makes palettes of your own. Monitors arranges the
screens by dragging them, picks the primary, switches one off, and sets its
variable refresh — off, on demand with a switch for games, or always. Niri sets niri's own gaps, the focus ring's
width, focus following the pointer, the named workspaces, what starts with the
session and the window rules that match an application, written into niri's
files in place, beside what is already there. Session sets the idle lock, the
idle sleep (never, unless chosen) and, on a laptop, the power profile to follow
the plug: one on battery, another on mains. Apps chooses the default
applications — browser, mail, terminal, files, text, images, video, music, PDF,
archives, and any one kind of file alone — written where every program reads
them (`mimeapps.list`, and `xdg-terminals.list` for the terminal), and `Mod+T`
opens the terminal chosen there on all three compositors.

The first start walks through a setup in the same panel: a starting layout,
the look, Bioma's keys and autostart in niri's configuration, the login
screen, and what is still missing on the machine. Nothing outside Bioma's own
files changes until a step is answered, and SETUP on the Structure page runs
it again. After every update the same panel says once what the new version
brings, from `CHANGELOG.md`.

<p align="center">
  <img src="docs/media/settings-structure-tissue.webp" width="400" alt="Settings, Structure: the saved layouts, the tissues on each membrane and the floating ones, and the cells of the tissue picked">
  <img src="docs/media/settings-niri.webp" width="400" alt="Settings, Niri: gaps, the focus ring, focus following the pointer, the named workspaces and what starts with the session">
</p>

Every change applies as it is made, and every cell follows it at once.

## Requirements

Bioma runs on **niri**, **Hyprland**, **Umbriel** and **Stroma**, on
**Genoma**, and it is tested on Arch Linux (CachyOS). Package names below are
Arch's.

The AUR package depends on all of the first table but the compositor, so
installing it installs the whole shell. The compositor is yours to choose:
one of the four is enough, and the package names them as optional. The
second table is left to you as well.

| Required | Package | For |
|---|---|---|
| a compositor | `niri` (26.04 or later, the first with `ext-background-effect` blur), `hyprland` (0.57 or later), `umbriel` or AUR `stroma` | the desktop Bioma runs on, and the greeter's |
| Genoma 0.1.34 | AUR `genoma` | the shell runtime, drawing through Vulkan: it needs a Vulkan driver (`vulkan-radeon`, `vulkan-intel`, `nvidia-utils`) |
| Python 3, dateutil | `python`, `python-dateutil` | the helper scripts in `scripts/`; the calendars' recurring events |
| libsecret | `libsecret` | the calendars' passwords and tokens, kept in the keyring |
| gsettings | `glib2` | the desktop's settings: palette, icons, cursor, proxy |
| wl-clipboard | `wl-clipboard` | the clipboard cell |
| Noto Color Emoji | `noto-fonts-emoji` | the emoji cell's emoji |
| ImageMagick | `imagemagick` | wallpaper thumbnails, and the cursors' pixels |
| librsvg | `librsvg` | Bioma's cursors, drawn in the palette (`scripts/cursors`); with the icons, built and put on the desktop at the first start |
| IBM Plex Serif, Orbitron | `ttf-ibm-plex`, AUR `ttf-orbitron` | the two voices, expressive and technical. Both are SIL OFL |
| matugen, zenity | `matugen`, `zenity` | palettes computed from the wallpaper; the wallpaper folder picker |
| fd, xdg-utils | `fd`, `xdg-utils` | files found by name in the launcher, and opened with their default application |
| libqalculate | `libqalculate` | the launcher's calculator (`qalc`) |
| UDisks | `udisks2` | the drives cell: mounting, opening and ejecting |
| polkit | `polkit` | the polkit cell, Bioma's authentication agent, and the setup's login screen step |
| curl | `curl` | the weather organism's forecast, from Open-Meteo |
| grim, tesseract | `grim`, `tesseract`, `tesseract-data-eng` | screenshots, text recognition |
| PipeWire | `pipewire`, `pipewire-audio` | audio, the alarm and the sound effects, the microphone |
| NetworkManager | `networkmanager` | Wi-Fi, wired, VPN profiles, proxy triggers |
| BlueZ | `bluez`, `bluez-utils` | Bluetooth |
| CUPS, Avahi | `cups`, `avahi` | printers in the connectivity cell: the queues, the default, network printers found and added driverless. Adding and removing one needs CUPS's admin group (`sys` or `wheel` on Arch) |
| brightnessctl, ddcutil | `brightnessctl`, `ddcutil` | the backlight of a laptop; the brightness of external monitors |
| UPower | `upower` | the battery, on a laptop |
| power-profiles-daemon | `power-profiles-daemon` (or `tuned-ppd`, which provides it) | the power profile in the System cell — saver, balanced, performance — and, on a laptop, switching it with the plug |
| pciutils, libnotify | `pciutils`, `libnotify` | the graphics card in the System cell; timer and alarm notifications |
| The gtk portal | `xdg-desktop-portal`, `xdg-desktop-portal-gtk` | notifications from Flatpak applications, and the avatar's file picker |
| hyprlock | `hyprlock` | the fallback lock screen, which takes over if Bioma's own fails |
| greetd | `greetd`, `greetd-agreety` | the Bioma greeter, and the plain one while it has no copy to run — see [The greeter](#the-greeter) |

| Optional | Package | For |
|---|---|---|
| whisper.cpp, its model, python-evdev | `whisper-cpp`, `ggml-vulkan`, AUR `whisper.cpp-model-large-v3-turbo-q5_0`, `python-evdev` | dictation — see [Dictation](#dictation). The model alone is 547 MB. `python-evdev` alone is what lets the emoji cell paste; without it the emoji is left on the clipboard |
| GNOME Online Accounts | `gnome-online-accounts`, `gnome-online-accounts-gtk` | the clock's calendars from Google, Microsoft, Nextcloud and WebDAV accounts; the second adds an account outside GNOME Settings. iCalendar feeds need neither |
| GameMode | `gamemode` | performance mode coming on by itself while a game runs |
| wl-screenrec | AUR `wl-screenrec` | screen recording in the capture cell, on AMD and Intel cards (VAAPI) |
| wf-recorder | `wf-recorder` | the same on NVIDIA cards (NVENC, else the processor), and wherever wl-screenrec fails. Without either the cell still takes screenshots and reads text, and a notification says what RECORD needs |
| Business Network Wizard | AUR `business-network-wizard` | a company network — NTLM proxy, VPN, 802.1X Wi-Fi, shares, printers. When it is installed the connectivity cell's proxy well offers COMPANY NETWORK, which opens it |

## Install

Bioma is on the AUR as `bioma-shell`. It runs on four compositors, and one
is enough: [Stroma](https://github.com/AkusenArcade/Stroma), the suite's own,
comes first below; niri, Hyprland and Umbriel share the block after it. Each
compositor keeps Bioma's files beside its own configuration, so Bioma can be
set up on more than one and the login screen chooses between them.

### With Stroma

Stroma is the Bioma suite's own compositor, in beta, on the AUR as `stroma`.
Bioma draws its cells through it (`stroma-scene-v1`) and gives the windows
its look: rings, corners, glass, motion, and its tissues' padding and opacity
for Stroma's tissues of windows.

Bioma already runs here on niri? Follow
[Already running Bioma on niri](#already-running-bioma-on-niri) instead.

1. Install the shell, the compositor and a terminal for Stroma's `Mod+T`:

   ```sh
   paru -S bioma-shell stroma xdg-terminal-exec foot   # or yay; any terminal for foot
   ```

2. Log out and choose **Stroma** in the login manager, or run
   `stroma-session` from a text console.
3. Bioma does not start by itself the first time: the package's autostart
   entry is niri's. Press `Mod+T` for a terminal and run

   ```sh
   bioma-shell start
   ```

   On a first install this opens the setup, whose STROMA step writes Bioma's
   keys (`bioma-binds.toml`) and its start (`bioma-session.toml`) beside
   Stroma's `config.toml`, and includes them from it. Stroma writes them
   itself, after checking the whole configuration, and writes nothing it
   would refuse.

4. Monitors and keyboard layouts are the compositor's, so set them once for
   Stroma: Settings (`Mod+Alt+S`) → MONITORS, and the keyboard cell
   (`Mod+Alt+K`). Settings has a STROMA page in place of NIRI: gaps, layouts
   by monitor and room, zones, rules, touchpad and mouse.

With Stroma installed, Bioma's login screen runs in it too (see
[The greeter](#the-greeter)). If Stroma shows nothing, `Ctrl+Alt+F2`, log in,
restart the login manager (`sudo systemctl restart greetd` with Bioma's) and
choose another session.
Stroma logs to `journalctl --user -t stroma -b`. Its keys, configuration and
`stroma msg` are in [Stroma's README](https://github.com/AkusenArcade/Stroma#readme).

#### Already running Bioma on niri

Stroma goes beside niri, whose configuration is not touched: the login screen
chooses between the two. The same steps, the second
aside, serve coming from Hyprland or Umbriel.

1. Update, and install the compositor and a terminal for Stroma's `Mod+T`:

   ```sh
   paru -Syu stroma xdg-terminal-exec foot   # or yay; any terminal for foot
   ```

2. Keep niri as the way back. `bioma-shell` no longer depends on it, so a
   clean-up of orphans could remove it unless it is marked as yours:

   ```sh
   sudo pacman -D --asexplicit niri
   ```

3. Log out and choose **Stroma** in the login manager.
4. Press `Mod+T` for a terminal and run, once:

   ```sh
   bioma-install --compositor stroma --autostart
   bioma-shell start
   ```

   The setup does not open again, so the first line does its STROMA step:
   Bioma's keys and its start at the next logins. The second starts it now.
5. Your look, cells and layout are the ones you had. Monitors and keyboard
   layouts are niri's and do not carry over: set them once for Stroma, in
   Settings (`Mod+Alt+S`) → MONITORS and the keyboard cell (`Mod+Alt+K`).

To go back, log out and choose niri.

### With niri, Hyprland or Umbriel

```sh
paru -S bioma-shell niri     # or hyprland (0.57 or later), umbriel; yay works too
```

**niri** (26.04 or later). Log in to niri: the package's autostart entry
(`/etc/xdg/autostart/bioma.desktop`, shown only in niri) starts Bioma, and the
first start opens the setup — layout, look, keys, login screen. Already inside
niri, or starting niri from a TTY instead of a login manager, which runs no
autostart entries? Run `bioma-shell start` from a terminal in niri once: the
same line the autostart entry runs, detached from the terminal. The setup's
NIRI step writes a `spawn-at-startup` line for the next logins. To keep Bioma
from starting, copy the entry to `~/.config/autostart/` and add `Hidden=true`.

**Hyprland and Umbriel** (preview, until they have been tried in daily use).
Inside either, `bioma-shell start` once from a terminal; the setup's third
step (HYPRLAND or UMBRIEL), or `bioma-install --autostart`, writes Bioma's
keys and autostart into that compositor's configuration, starting from its
packaged one when there is none. Hyprland needs 0.57 or later, whose
configuration is Lua. Settings has a HYPRLAND or UMBRIEL page in place of
NIRI (gaps, border, input, layouts by monitor and workspace, window opacity
and rules), and the Keybinds page writes their format. Umbriel has no
`ext-background-effect`, so its blur comes from a layer rule Bioma writes.

On every compositor the niri configuration is never touched unless niri is
the one being set up, and Bioma knows at every start which compositor it is
in.

### The package

The package puts Bioma in `/usr/share/bioma` and builds the spectrum tool for
Sinestesia. `bioma-install` is `scripts/install` below, the setup's
compositor step from a terminal, run once per user;
`bioma-install --compositor niri|hyprland|umbriel|stroma` names the
compositor, else it is the one running. Coming from a clone, it points the
existing includes, the autostart line and the keys at the package, and leaves
the keys themselves as they are.

Updates come with the system's (`paru -Syu`, `pacman -Syu`). When
`bioma-shell` or `genoma` is upgraded, the running Bioma restarts on the new
version by itself, once pacman is done, and on niri keys the new version
brings are added to your `bioma-binds.kdl` then. `bioma-shell restart` does the same by
hand. A Bioma older than 1.0.0-beta.71 does not restart by itself yet: after
the upgrade to it, run `bioma-shell restart` once, or log
in again.

### From a clone

```sh
git clone https://github.com/AkusenArcade/Bioma.git
cd Bioma
scripts/install --autostart
```

A clone needs the spectrum tool built once for Sinestesia:
`cargo build --release` in `tools/sinestesia-bands` (see its README).

`scripts/install` says what is missing first, and stops if anything required is.
It names the system services that are not enabled — NetworkManager, Bluetooth,
CUPS, Avahi — with the one `sudo systemctl enable --now` line that enables
them; it does not run it, because a machine that keeps its network another way
would lose it. Then it writes the keys and tells the compositor where Bioma
is: the one running, else the first installed of niri, Hyprland, Umbriel and
Stroma, or the one `--compositor` names. On Hyprland, Umbriel and Stroma it
writes the files of [With Stroma](#with-stroma) and
[With niri, Hyprland or Umbriel](#with-niri-hyprland-or-umbriel). On niri:

- `bioma-binds.kdl`, next to niri's `config.kdl`, from
  `config/niri/bioma-binds.kdl.in` with the repository's path filled in. The
  keys are under `Mod+Alt`, so they stay clear of niri's own defaults. The copy
  is yours: the settings cell's Keybinds page edits it, and the installer
  never writes it again (`--force` does). A key a later version brings is
  added to it when Bioma restarts, unless its key is taken; one you removed
  stays removed (`scripts/binds`).
- `include` lines at the end of `config.kdl` for that file and for
  `config/niri/bioma.kdl`, the layer rules. With `--autostart`, it also adds a
  `spawn-at-startup` for `scripts/shell start`.

`config.kdl` is copied aside first, and the result goes through `niri validate`.
If niri refuses it, the copy is put back. Running the installer again changes
nothing.

Then start it with `scripts/shell bioma`, or log in again. A clone is not
restarted by a package upgrade: after a `git pull`, `scripts/shell restart`
stops Bioma and starts the new version. The first start uses
`config/default.json`. Everything after that is set from the settings cell
(`Mod+Alt+S`) and kept in `~/.config/bioma/override.json`.

### Keys

| Key | Opens |
|---|---|
| `Mod+Space` | the launcher |
| `Mod+T` | the default terminal (Settings → Apps) |
| `Mod+Alt+Period` | emoji, pasted into the window that has the focus |
| `Mod+Alt+S` | settings |
| `Mod+Alt+T` | theme: wallpaper, palette, icons, cursor, application templates |
| `Mod+Alt+V` | vitals and tasks |
| `Mod+Alt+A` | audio |
| `Mod+Alt+P` | capture and recording |
| `Mod+Alt+K` | keyboard layouts |
| `Mod+Alt+Escape` | system: the account, the machine, the ways to leave |
| `Mod+Shift+Space` | the next keyboard layout |
| `Print` | a screenshot of a region, drawn with Bioma's own rectangle |
| `Mod+Print` | a screenshot of the monitor the keyboard is on |
| `Alt+Print` | a screenshot of the window that has the focus |
| `Shift+Print` | stop a recording, wherever the utility cell is |
| `Mod+Alt+C` | pick a colour from the screen; its hex goes to the clipboard |
| `Mod+Alt+D` | dictation: press to speak, press again to type it into the focused window |
| `Mod+Alt+I` | draw on the screen, or stop: what was drawn goes |
| `Mod+Alt+H` | light the pointer, on Stroma |
| `Mod+Alt+Space`, `Mod+Alt` + middle button | quick actions, at the pointer |
| `Mod+Alt+G` | performance mode, on or off |
| `Mod+Alt+L` | lock the session |
| `Mod+Alt+B` | switch between Bioma and the other shell |

The volume, brightness and media keys go to Bioma too. Every other cell also
answers `/path/to/Bioma/scripts/ipc cell toggle <name>`, so any
key can be given to any cell from the Keybinds page. Escape, or a press
anywhere else, closes what is open.

The timer answers keys of its own: `scripts/ipc timer start 25` starts twenty-five
minutes (`start 0` the length last set), `timer toggle` pauses or resumes it,
`timer stop` ends it. The Keybinds page offers *Timer: start or pause*; the
timer cell is there while one runs.

Layouts saved on the Structure page answer keys too: `scripts/ipc presets apply
Work` puts the one called *Work* back, membranes, floating tissues and
organisms on every monitor at once.

### Showing the screen

For a video, a call or a projector, under **Present** in the utility cell:

- **DRAW**, or `Mod+Alt+I`, lays a clear sheet over the monitor: a pen, an
  arrow, a rectangle, a marker and text, in four of the theme's colours. What
  is drawn stays until you take it away. `1` to `5` pick the tool, `Backspace`
  or `Ctrl+Z` takes the last mark back, `Escape` or the right button clears all
  of it and leaves. For a text, press where it goes and type: `Return`, or a
  press elsewhere, keeps it, and `Escape` drops that text alone. The snowflake,
  or `F`, freezes the screen under the drawing, and is remembered: with it on,
  the screen stays as it was when DRAW was asked for. A screenshot taken
  meanwhile has the drawing in it.
- **POINTER**, or `Mod+Alt+H`, puts a disc of light under the pointer and a
  wave at each click. It needs Stroma 0.1.0-beta.26: on niri, Hyprland and
  Umbriel no shell can follow the pointer over another program's window.

`scripts/ipc present draw`, `present undo` and `present pointer` do the same.

### Dictation

Speech to text, in the utility cell: under **Text** the middle button is
DICTATION, or `Mod+Alt+D` from anywhere. The first press listens, and the cell
shows the open microphone, its level and the seconds spoken. The second press
transcribes, locally, with whisper.cpp, and the text lands in the window that
has the focus. `scripts/ipc capture cancel` drops a take.

The text is **pasted**, not typed. A typed keymap is ignored by Electron
applications, Teams, Obsidian and VS Code among them, and accented letters
arrive as other keys. So the text goes to the clipboard, a real Ctrl+V is
sent from a virtual keyboard (Ctrl+Shift+V in a terminal), and the clipboard
you had is put back.

That keyboard needs `/dev/uinput`. The package installs a udev rule giving it
to the user at the seat, the same rule `steam-devices` ships for game
controllers. Be aware of what that means: **any program you run can then
synthesise keyboard and mouse input.** Without it, dictation still works: the
text is left on the clipboard, and a notification says to paste it.

Dictation is the one feature the package leaves optional, for the size of its
model. To add it:

```sh
paru -S whisper-cpp ggml-vulkan whisper.cpp-model-large-v3-turbo-q5_0 python-evdev
```

Without them, pressing DICTATION says that whisper-cli or its model is missing.

The model is `large-v3-turbo`, quantised (547 MB). It runs on the GPU through
Vulkan when there is one, and on the CPU otherwise.
`capture.dictation` in the configuration picks another model, the language,
and the terminals that paste with Ctrl+Shift+V.

### The lock screen

Bioma's lock screen is `genoma/lock.luau`, a process of its own, so a shell that
falls over does not take the lock with it. It shows the wallpaper blurred, the
time and date, who is logged in and the password field, on the screen the
keyboard is on. It locks when asked — `Mod+Alt+L`, the System cell's LOCK, or
anything that runs `loginctl lock-session` — before a suspend, and after a time
idle, set on the Session page of the settings cell.

The password is checked by PAM with Bioma's own file, `assets/pam/bioma-lock`:
`pam_unix` alone, without the failure counter `login` has, so mistyping at the
lock screen never locks the account.

`scripts/lock` starts it and stands guard. If the lock does not take within
five seconds, or dies while it holds the screens, hyprlock (or swaylock) takes
over with a plain field. The worst case is a plainer lock screen.

#### If the lock screen fails

If both fail, niri keeps the screens locked, red, with
nothing to type into. Nothing is lost; the way back is a text console:

1. Press `Ctrl+Alt+F2` and log in.
2. Start a lock screen on the running session, then return to it with
   `Ctrl+Alt+F1` and type the password:

   ```sh
   WAYLAND_DISPLAY=wayland-1 hyprlock
   ```

   niri's socket is usually `wayland-1`; `ls /run/user/$(id -u)` shows it.

   Or, to end the session instead: `niri msg --socket "$(ls /run/user/$(id -u)/niri.wayland-1.*.sock)" action quit -s`.

### The greeter

Bioma can also greet you before you log in. The greeter is the lock screen's
composition, with greetd checking the password: the same wallpaper and mode
(span included), palette, faces, appearance and clock. The field is on the
primary monitor only, the one `focus-at-startup` marks in niri's outputs.

The greeter runs as the `greeter` user and cannot read your home, so it runs
from a copy in `/var/lib/bioma-greeter`. The shell keeps that copy current by
itself: the configuration, the wallpaper, the palette, the monitors, the
keyboard layout, the cursor and your picture. It runs in a minimal Stroma
(0.1.0-beta.2 or later, which can start with no keys of its own); on a
machine without it, in niri, else Hyprland, else Umbriel.

**The setup asks.** Installing the package does not change the login screen:
the setup's LOGIN step offers it, and on yes `scripts/greeter-setup enable`
runs through pkexec. It makes the copy, keeps greetd's configuration as
`/etc/greetd/config.toml.before-bioma`, points greetd at
`/usr/share/bioma/scripts/greeter-session`, and enables greetd in place of the
login manager that was enabled. With gnome-keyring installed, it also adds
`pam_gnome_keyring` to `/etc/pam.d/greetd`, as SDDM and GDM do, so the login
password unlocks the keyring instead of GNOME's dialog asking for it again. Nothing restarts: it takes effect at the next
boot. `greeter-setup disable`, or removing the package, puts the old login
screen back.

While there is no copy to run, the same command shows greetd's plain greeter,
agreety, so the login screen is never empty.

From a clone it takes three steps with sudo, once:

1. A directory you write and the greeter reads:

   ```sh
   sudo install -d -m 2750 -o "$USER" -g greeter /var/lib/bioma-greeter
   scripts/greeter-sync
   ```

2. Keep the current greeter's configuration as the way back:

   ```sh
   sudo cp /etc/greetd/config.toml /etc/greetd/config.toml.before-bioma
   ```

3. Point greetd at Bioma's greeter, in `/etc/greetd/config.toml`:

   ```toml
   [default_session]
   command = "/var/lib/bioma-greeter/live/shell/scripts/greeter-session"
   user = "greeter"
   ```

It takes effect at the next login screen. If the greeter does not come up, it
writes why to `/tmp/bioma-greeter.log`. To go back, log in on a text console
(`Ctrl+Alt+F2`) and restore the old configuration:

```sh
sudo cp /etc/greetd/config.toml.before-bioma /etc/greetd/config.toml
sudo systemctl restart greetd
```

## Running

```sh
scripts/bioma
```

It starts Bioma on [Genoma](https://github.com/AkusenArcade/Genoma): the
runtime is `$GENOMA_BIN` if set, else `genoma` on the PATH, which the AUR
package depends on. From a checkout, point `GENOMA_BIN` at a build of Genoma
(`…/Genoma/target/release/genoma`). The process is named `bioma`, the lock
screen `bioma-lock` and the greeter `bioma-greeter`, and every save under
`genoma/` reloads the running shell. `GENOMA_LOG=info` logs what Genoma does;
`GENOMA_PROFILE=1` logs, every two seconds, the Luau bindings that took
longer than 20 ms, by file and line.

`scripts/ipc <target> <function> …` reaches the running shell from outside,
as the keybinds do: `scripts/ipc cell toggle vitals`.

### If it crashes

Bioma, its lock screen and Stroma leave a report when a fault ends them, in
`~/.local/state/genoma/crashes`: where in the code it happened, the last log
lines, the graphics card. The next time Bioma starts, a notification says there
is one and opens it. It is sent nowhere: read it, then attach it to an
[issue](https://github.com/AkusenArcade/Bioma/issues). `genoma crash` prints
the last one in a terminal.

## The Quickshell version

Until 1.0.0-beta.61 Bioma ran on Quickshell. That version is no longer in
the tree; the tag `quickshell-final` is the last commit that carries it
(`git checkout quickshell-final -- quickshell`).

## Two shells, one session

One program per session may own `org.freedesktop.Notifications`, so Bioma and
whatever was there before cannot both run. `scripts/shell` is the switch
(installed from the AUR, the same script is `bioma-shell`):

```sh
scripts/shell            # what is running, and what will run at login
scripts/shell bioma      # stop the other, start Bioma, remember it
scripts/shell noctalia   # the other way
scripts/shell toggle     # whichever is not running now
scripts/shell start      # start what was remembered — the line niri spawns
```

The choice lives in `~/.config/bioma/shell`, outside the repository: it is a
fact about a machine's session, not about the project. `Mod+Alt+B` is the same
toggle on a key.

## Notifications from Flatpak applications

A sandboxed application — a Flatpak such as Teams for Linux — does not call
`org.freedesktop.Notifications` itself. It asks the notification portal, and
the portal hands the notification to a backend. The `gnome` backend passes it
to GNOME Shell (`org.gtk.Notifications`). Under niri nothing owns that name,
so the notification is lost: Bioma never sees it, and nothing is logged except
a line from `xdg-desktop-portal-gnome`:

```
Error from gnome-shell: Cannot invoke method; proxy is for the well-known name org.gtk.Notifications without an owner
```

The `gtk` backend forwards to `org.freedesktop.Notifications`, which is Bioma.
niri's own portal configuration already chooses it. A
`~/.config/xdg-desktop-portal/niri-portals.conf` of your own, however, replaces
that file whole, and one written for screen casting usually leaves the line
out. Add the last two lines to its `[preferred]` section, next to whatever it
already sets:

```ini
[preferred]
default=gnome;gtk
org.freedesktop.impl.portal.Notification=gtk
org.freedesktop.impl.portal.Access=gtk
```

The portal reads its configuration once, at start:

```sh
systemctl --user restart xdg-desktop-portal
```

A screen cast or a camera shared through the portal is dropped by the restart.

## Layout

```
genoma/            the shell on Genoma: shell.luau the entry point,
                   lock.luau the lock screen, greeter.luau the greeter,
                   ipc.luau what answers from outside; PORT.md, how it
                   was ported
  core/            config, theme, timing, metrics, typography
  structure/       membrane, tissue, cell — the layout engine
  components/      shared primitives
  services/        one per system domain
  cells/           one file per cell, and its panels
  organisms/       one file per organism
config/            default.json, palettes/, niri/ (the keys and layer rules)
scripts/           the installer, the shell switch, the lock, and helpers
assets/            the 84 glyphs, the sounds, wallpapers, cursor and
                   icon-theme drawings, the emoji set
packaging/aur/     the AUR package
docs/              bioma-prd.md — the specification
docs/design/       the visual specification: style guide, cells, tokens, mockups
docs/media/        the logo, and the screenshots in this file (tools/showcase
                   takes them)
tools/             development tools
```

## Configuration

Two layers. `config/default.json` ships with the shell; a user override file
written by the settings UI is loaded last and wins. The default is functional
and demonstrates the vocabulary — it is not exhaustive.

## Trying it on one monitor

`org.freedesktop.Notifications` has one owner per session, so Bioma and another
shell cannot both show notifications — `scripts/shell` above switches between
them. To try Bioma beside another shell without switching, declare a membrane
on a monitor the other shell does not occupy in `~/.config/bioma/override.json`,
then

```sh
scripts/bioma
```

## Documentation

- `docs/bioma-prd.md` — the product requirements, and the source of truth
- `docs/configuration.md` — every key of the configuration
- `docs/design/` — the visual specification: `STYLE_GUIDE.md`, `CELLS.md`,
  `ORGANISMS.md`, `SETUP.md`, `CURSORS.md`, `ICON_THEME.md`,
  `IMPLEMENTATION.md`, `tokens.css`, the icon set and 68 mockups
- `PROGRESS.md` — where the work stands, and what is not done
- `services/INVENTORY.md` — the Prisma inventory and every decision taken since
- `CLAUDE.md` — architecture rules for anyone (or anything) writing code here

## Community

Questions, help with an install, bugs and ideas: join the
[Bioma space on Matrix](https://matrix.to/#/#bioma---a-living-shell-for-the-linux-desktop:matrix.org). Bugs with steps to reproduce are welcome as
GitHub issues too.

## Licence

GPL-3.0-or-later. See `LICENSE`.

The design material in `docs/design/` — the style guide, the cell
specifications, the icons and the mockups — is part of the same work and
travels under the same terms.
