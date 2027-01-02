# Changelog

What each release of Bioma brings, newest first. The shell shows the sections newer than the
last one it showed, after an update (genoma/services/news.luau); each release's notes on GitHub
are its section here. A section is `## <version> — <date>`, and inside it `###` headings,
paragraphs and `-` lists, with **bold**, `code` and [links](url).

## 1.0.0-beta.130 — 2027-01-02

**Update:** `yay -Syu`.

### New
- **A left-handed touchpad.** LEFT-HANDED in the touchpad's settings, on Stroma, niri and Umbriel, swaps its two buttons; a tap stays as it is. On Hyprland the switch of the mouse already does it for every pointer.

### Fixed
- **Joining a Wi-Fi network.** The password field no longer goes away while you type: the list of networks stays still until you are done, whatever a scan finds.
- **Changing a monitor's scale.** The settings panel follows the new scale at once, and no longer runs past the bottom of the screen until a restart.

## 1.0.0-beta.129 — 2026-12-31

**Update:** `yay -Syu`.

### New, on Stroma
- **Tearing.** In Settings, Stroma, a switch for each monitor: a fullscreen game with its vertical sync off shows each frame the moment it is ready, a little sooner, with a line across the picture where two frames meet. Off until you turn it on.
- **Swallowing.** A switch for each terminal installed: a window opened by a program started from the terminal takes the terminal's place, and gives it back when it closes. Off until you turn it on.
- **Beside the terminal.** A window rule keeps one application out of it, so that it opens beside the terminal all the same.

These need Stroma 0.1.0-beta.35, and show once it is the one running.

### Alongside
- **Stroma 0.1.0-beta.35**: tearing and swallowing, and a browser's picture-in-picture that stays over every window and in every workspace (Mod+Shift+O pins any other window). A tab pulled off a Chromium browser's strip is a window under the pointer as it goes. It takes effect from your next login.
- **Filloma 1.0.5**: with no document open, the mark of the open tab no longer lies over the "+".

## 1.0.0-beta.128 — 2026-12-31

**Update:** `yay -Syu`.

### New
- **Night light.** Warmer screens in the evening, in Settings, Modes. By itself it follows the sun of your city, or two hours you choose; by hand it stays as you put it until the next change. The colours move slowly, and the warmth has its own slider. It is off until you turn it on.
- **A key for it.** NIGHT LIGHT is among the functions of the Keybinds page, with no key of its own, and `scripts/ipc nightlight on`, `off`, `toggle` and `status` do the same from a script.

### Alongside
- **Stroma 0.1.0-beta.34**: a night light on each monitor by itself, and none of it in screenshots, recordings and shared screens. It takes effect from your next login.

## 1.0.0-beta.127 — 2026-12-30

**Update:** `yay -Syu`.

Nothing changes on the screen: Bioma now accepts Genoma 1.0, and every 1.x after it.

### Alongside
- **Genoma 1.0.0**: the toolkit Bioma runs on reaches 1.0. What is written for it today keeps working on every later 1.x.

## 1.0.0-beta.126 — 2026-12-30

**Update:** `yay -Syu`.

### New
- **Nearby: a device that asks for a PIN.** The cell opens and asks you for it, instead of failing. A wrong one is asked for again, and REMEMBER keeps the right one for the next time. PINs stay in a file only you can read, outside Bioma's settings.
- **Nearby's options.** In Settings, Cells, OPTIONS on the Nearby devices row: the name the others see, the port, and the PINs kept, to forget them. Another port has to be opened in the firewall too.

### Fixed
- **Taking away an organism.** REMOVE? stays while the pointer moves over it; it went back to the name unless the pointer kept still on the cross. A calendar's FORGET? no longer narrows away from the pointer.

### Alongside
- **Genoma 0.1.66**: LocalSend's PINs. This version of Bioma needs it.

## 1.0.0-beta.125 — 2026-12-30

**Update:** `yay -Syu`.

Nothing changes on the screen: Bioma moves to the names Genoma keeps for its 1.0.

### Alongside
- **Genoma 0.1.65**: the new names, beside the old ones. This version of Bioma needs it.

## 1.0.0-beta.124 — 2026-12-30

**Update:** `yay -Syu`.

### New
- **What each organism shows, before adding it.** In Settings, Organisms, the pointer on one in the list says it in a line.

### Fixed
- **Taking away the last organism of a full row.** Its question no longer pushes it to the line below, away from the pointer.

### Alongside
- **Stroma beta.33**: on a light theme (Paper) the title bars' words and buttons are dark, and so are the tabs', the window switcher's, the overview's and the permission question's. They were light on light. Open tabs follow the theme when it changes.
- **Genoma 0.1.64**: LocalSend 1.19 can add this computer to its favourites. Hebrew and Arabic start at the right, with the caret and the selection where the letters are.
- **Sinestesia 1.2.1**: its interface is in English.

## 1.0.0-beta.123 — 2026-12-30

**Update:** `yay -Syu`.

### New
- **Bioma speaks to a screen reader.** With Orca every button says what it does and to what, switches and sliders say what they set and how they stand, and the closed cells say what they show: the time, the window's title, the track, the volume, the network. In the launcher the arrows are followed row by row, and a notification is read as it comes.
- On Stroma, Orca's own key commands and the echo of what you type do not work yet: the compositor has to pass it the keys, which comes later.

### Alongside
- **Genoma 0.1.63**: the accessibility this is built on. This version of Bioma needs it.

## 1.0.0-beta.122 — 2026-12-30

**Update:** `yay -Syu`.

### New
- **The Keybinds page starts from what you need.** On top the essentials of your compositor, as a cheat sheet: moving between columns and workspaces, the overview, closing a window, the launcher. Under them your favourites: the star on any row puts it there.
- **A function never goes with its keys.** When a new shortcut takes a combination, the page says first what would lose it. A function left with none stays in a list of its own, with the keys it had and what has them now, ready for others. A new one can be added without keys too.
- **Do not disturb by itself**, in Settings, Modes: while a game has the focus, and while the screen is shared or recorded. Notifications wait and come afterwards; critical ones still come. Both are off until you turn them on.
- **On Stroma, a switch for the pointer going with the focus:** whether it moves to the middle of a window reached from the keyboard, the dock or the switcher. On, as it was.
- **After a crash of Bioma or Stroma**, the next start says there is a report and opens it. It stays on your computer: nothing is sent. It needs Genoma 0.1.62 and Stroma 0.1.0-beta.32.

### Fixed
- In performance mode the memory's wave in the vitals cell stands still like the rest.
- The welcome no longer says the keys are niri's on the other compositors.

### Alongside
- **Genoma 0.1.62**: a video played in Fitocromo or Rizoma takes less of the graphics card, and one moved while paused shows the right frame.
- **Stroma 0.1.0-beta.32**: the first letter typed by a program keeps its Shift.

## 1.0.0-beta.121 — 2026-12-30

**Update:** `yay -Syu`.

### New
- **The batteries of Bluetooth devices.** In the connectivity panel, a connected device that tells its battery has the percentage in place of "Connected". At 20% or less, and not charging, its glyph (headphones, pad, mouse, keyboard, phone) joins the closed cell in the alert colour, lit as far as the charge goes, and stays until the device is charged or disconnected.

### Fixed
- **The Window button of the utility cell takes the window.** On Stroma it took nothing: neither a file nor the clipboard.
- **Less drawn at rest:** in the closed vitals cell the memory's wave and the graphics card's orbit keep to 30 frames a second. Open, nothing changes.

### Alongside
- **Genoma 0.1.61 and Stroma 0.1.0-beta.31** no longer let memory grow for as long as the session lasts, in X11 games above all.

## 1.0.0-beta.120 — 2026-12-28

**Update:** `yay -Syu`. This release needs Genoma 0.1.60.

### New
- **The wallpaper's leaves have motion blur**, in proportion to how fast each one flies: sharp while still, drawn out along their way in a gust.

### Fixed
- **The leaves move evenly at any wind.** They are drawn at a steady 60 frames a second, in the same frames as the shell's other motion.
- **Less drawn on a fast monitor while a vital is past its threshold:** the alarm's ring keeps to 60 frames a second, and looks the same.
- **A stopped mycelium asks for no frames.**

## 1.0.0-beta.119 — 2026-12-27

**Update:** `yay -Syu`.

### Fixed
- **Soma, the suite's system monitor, is on the AUR as `soma-monitor`** (`yay -S soma-monitor`): the name `soma` was taken. The updates cell looks for it there.

## 1.0.0-beta.118 — 2026-12-27

**Update:** `yay -Syu`.

### New
- **A notification can be opened again from the history.** Press its row: the text comes back whole, with its picture and its actions, the reply included. A notification that has actions now stays answerable after it leaves the screen, until you answer it, press CLEAR or it falls off the end of the history. The cross still dismisses it for good.

### Fixed
- **The shell could crash when a sound ended**, most often a notification's (Genoma 0.1.58).

## 1.0.0-beta.117 — 2026-12-27

**Update:** `yay -Syu`.

### New
- **Soma, the suite's system monitor**, is on the AUR (`yay -S soma-monitor`): applications with what each one uses, games, system processes, systemd's services, sensors and the room on the disks. Where it is installed, the vitals cell has a button beside "sorted by" that opens it on the same order.
- **Bioma says when the suite has updates.** A few minutes after it starts and then every six hours it asks the AUR for the suite's newer versions, and announces each one once, in a notification whose Update opens a terminal on the system's update. Nothing is installed by itself, and what you have installed is not told: the request always names the whole suite. Settings → About lists what is waiting, with CHECK NOW and the switch to turn it off.

## 1.0.0-beta.116 — 2026-12-27

**Update:** `yay -Syu`.

### New
- **Steam Remote Play at a resolution of your own**, on Stroma 0.1.0-beta.28: Settings → Stroma → STEAM REMOTE PLAY (it was STEAM STREAMING) has a RESOLUTION field. Write `1920x1080` and the monitor Steam sends takes that size, whatever the device says of itself, such as a Steam Deck on an external monitor. Left empty, it is the device's own.
- **Times, dates and numbers in the apps follow FORMATS** (Settings → Appearance): Rizoma from 1.4.3 and Fitocromo from 1.0.3.

### Fixed
- **Multimedia keys recorded in Settings → Keybinds** (calculator, volume, play and the others) did nothing: they were written by a name no compositor reads. Record again the ones that did not work.
- **A screenshot of a region while drawing on the screen:** the rectangle could not be drawn. It is now, the drawing stays after it, and the drawing tools are left out of the picture.
- **The region key pressed twice** no longer photographs the selection itself.

## 1.0.0-beta.115 — 2026-12-27

**Update:** `yay -Syu`. On Stroma, take 0.1.0-beta.28 with it and log in again.

### New
- **Steam streams at the other device's resolution**, on Stroma 0.1.0-beta.28: while Steam streams to a phone or a Steam Deck, the monitor it sends takes that device's resolution, so an ultrawide no longer arrives as a strip between black bands. The monitor has its own back when the stream ends. On by default; the switch is in Settings → Stroma → STEAM STREAMING.

## 1.0.0-beta.114 — 2026-12-26

**Update:** `yay -Syu`.

### New
- **Leaves on the wallpaper, blown by the machine's fans:** Settings → Appearance → LEAVES, off by default. At the fans' idle speed they lie still along the foot of the screen; as the fans rise, gusts lift more and more of them and carry them across, and they come down rocking as the fans slow. They wear the theme's colours and go with the mycelium or the colour cycling. With no fan to read, the processor's temperature is the wind. They cost nothing while still, stop while windows cover the screen, and are away in performance mode and in focus mode.
- **The technical font can be chosen:** Settings → Appearance → TECHNICAL, the face of labels and figures everywhere in the shell, beside SERIF and MONO. Orbitron stays the default and is always first in the list.

## 1.0.0-beta.113 — 2026-12-26

**Update:** `yay -Syu`. On Stroma, take 0.1.0-beta.26 with it and log in again.

### New
- **Draw on the screen**, for a video, a call or a projector: utility cell → Present → DRAW, or `Mod+Alt+I`. A pen, an arrow, a rectangle, a highlighter and text, in four of the theme's colours. `1` to `5` pick the tool, `Backspace` takes the last mark back, `Escape` clears all of it and leaves. The snowflake, or `F`, freezes the screen under the drawing, and is remembered.
- **The pointer lit**, on Stroma 0.1.0-beta.26: Present → POINTER, or `Mod+Alt+H`. A disc of light under the pointer and a wave at each click, in recordings and screen shares too.
- **Cilia, a new organism:** grass bent by the wind of the machine's fans. Still at their idle speed, it leans in gusts as they rise, and near their most a leaf lets go now and then, and grows again. The fans are the ones the kernel shows, and those on a Lian Li hub through `lian-li-linux`; with none, or by choice, the processor's temperature is the wind. Add it from Settings → Organisms.

If Bioma was installed before, its keys file is yours and is not rewritten: give the two new ones a key in Settings → Keybinds, "Draw on the screen" and "Light the pointer".

### Fixed
- **A processor core kept busy where there is no `~/Downloads`:** the first file made in the home set the downloads watcher off without end.
- **Screenshots asked from the utility cell** showed it still closing, wide and empty, with its neighbours out of place.

## 1.0.0-beta.112 — 2026-12-26

**Update:** `yay -Syu`. On Stroma, take 0.1.0-beta.24 with it and log in again.

### New
- **A key already taken can be replaced.** Settings → Keybinds only refused it: now REPLACE stands beside the refusal, and the line at the foot says what loses the key. If the compositor refuses the change, nothing is taken away.

### Changed
- **Space takes the region offered again** in a capture, where Enter did. A click inside it still does.

## 1.0.0-beta.111 — 2026-12-25

**Update:** `yay -Syu`. To record the screen on an NVIDIA card, install `wf-recorder` too: `sudo pacman -S wf-recorder`.

### Fixed
- **NVIDIA cards in the vitals cell:** load, clock, temperature and video memory, read through the driver's own library. Only AMD and Intel cards were seen. On a laptop with two cards the integrated one stays the one shown, so that the NVIDIA card can sleep; `vitals.gpu_card` chooses another.
- **Screen recording on NVIDIA cards.** It closed as soon as it started: wl-screenrec encodes through VAAPI, which NVIDIA's driver does not offer. When it fails, `wf-recorder` now takes its place, on the card (NVENC) or else on the processor. The pointer is in the picture with it.
- **A recording that fails says so** in a notification, and why in the log (`journalctl --user -t bioma`).

These were written without an NVIDIA card to try them on: reports are welcome.

## 1.0.0-beta.110 — 2026-12-24

**Update:** `yay -Syu`.

### Fixed
- **The launcher's sums read a decimal comma** where numbers are written with one: `(3+5)*12,5` was two numbers, now it is 100. A point is read too, and `1.234,5` keeps its thousands. A mark alone is always the decimal one, so `1.000` is 1. In a function, divide the terms with `;` or with a comma and a space: `max(1,5; 2)`. The answer keeps its point, to be pasted anywhere.
- **In Meristema 1.0.2** the same: with a decimal comma, `12.5` was read as 125. The solutions of an equation (`x^2 = 81`) come on one line, without stray codes.
- **In Rizoma 1.4.2 and Fitocromo 1.0.2** the settings button carries the app's own icon.

## 1.0.0-beta.109 — 2026-12-24

**Update:** `yay -Syu`.

### New
- **Filloma, the suite's PDF viewer** (AUR: `filloma`): documents in tabs, reopened where they were left, with search, text to copy, links, the outline and passwords. Its second view lays the pages side by side to put them in another order, turn, take out or extract them, and joins the PDFs dropped on it. It always saves a new document; the original is never touched. Choose it for PDFs in Settings → Apps.

### Fixed
- **Settings → Apps lists an application installed while the shell runs**, for every kind of file: it waited for the next start.
- **In Stigma 1.0.1** two fingers on a touchscreen zoom and move the picture.

## 1.0.0-beta.108 — 2026-12-23

**Update:** `yay -Syu`. On Stroma, 0.1.0-beta.22 comes with it: a new login after its update.

### New
- **A monitor can mirror another**, for a projector or a television: Settings → Monitors → MIRROR, off or the monitor whose picture it shows. On Hyprland and on Stroma 0.1.0-beta.22; niri and Umbriel cannot mirror, and the row says so. Hyprland's side has not been tried on a real session yet: tell us how it goes.
- **On Stroma 0.1.0-beta.22**, Mod+Shift+M (or a laptop's display key) makes every other monitor show the one in use, and gives each its own picture back.

### Fixed
- **On Stroma 0.1.0-beta.22** windows return to their monitor when it is plugged in or switched on again, and the first monitor gone and back no longer shows the other's windows.

## 1.0.0-beta.107 — 2026-12-23

**Update:** `yay -Syu`. On Stroma, 0.1.0-beta.21 comes with it: a new login after its update.

### New
- **Edit, in a screenshot's notification**: the picture opens in **Stigma, the suite's screenshot editor** (AUR: `stigma`). Arrows, rectangles, a pen, a highlighter, text, numbered steps, crop, blur, and a solid cover for passwords. Every mark can be moved, resized or removed until you save; the original is never touched. The action is there where Stigma is installed.
- **Sinestesia 1.2.0 plays music** (AUR: `sinestesia`): files and folders, one song after the other without silence between, and the effects in the cover's colours if you like. The media cell and the media keys command it.

### Fixed
- **In Fitocromo 1.0.1 and Rizoma 1.4.1** a video's timeline follows the hand while it is dragged, and so does an enlarged picture in Fitocromo.
- **On Stroma 0.1.0-beta.21** the monitors power off again after a program that kept them on is killed.

## 1.0.0-beta.106 — 2026-12-22

**Update:** `yay -Syu`. This release needs Genoma 0.1.46. On Stroma, 0.1.0-beta.20 comes with it: a new login after its update.

### New
- **Formats: the time, the date and the numbers as you write them.** Settings → Appearance → FORMATS: 24 hours or 12 with AM/PM, "22 December" or "December 22", a decimal point or comma. Each is Auto by default and follows your system's locale, so a US system reads 12 hours by itself. They reach every cell and organism, the alarm, the lock screen and the greeter.
- **Meristema, the suite's calculator** (AUR: `meristema`): a tape of what you worked out, a line with the answer as you type it, units, currencies, variables and a keypad for touch. In the launcher, Shift+Enter on a sum goes on in it; Enter still copies the answer.

### Fixed
- **On Stroma 0.1.0-beta.20**: a floating window dragged onto another monitor goes there, and in the overview it lands where it is let go; a window's popups stay with it in the overview.

## 1.0.0-beta.105 — 2026-12-22

**Update:** `yay -Syu`. This release needs Genoma 0.1.45. On Stroma, 0.1.0-beta.19 comes with it: a new login after its update.

### New
- **Colour cycling, the wallpaper's other living effect.** Settings → Appearance → COLOUR CYCLING: your own wallpaper's colours are read once and laid in short ranges of one hue, and those ranges turn, as in the colour-cycled pictures of old games, while the picture itself stays sharp. It follows the idle time as the mycelium does: gentle while you work, wider and faster after 20 seconds without input, back at the first touch. It is the mycelium's alternative, never both: switching one on switches the other off. Still with a fullscreen window, in performance mode and in focus mode.
- **The game session cell.** While a game runs, a ring of its frames: the frames shown against the monitor's refresh, a kink at each second that held a stutter, its colour the worse of pacing and heat. Opened: FPS and 1% low as MangoHud counts them (the pictures the game makes), what reaches the screen, input to screen, the last minute as a thread, CPU and GPU heat and load. After a game of a minute or more it opens once with a report, compared with that game's earlier sessions. Frames and input to screen on Stroma; heat, load and length everywhere. Add it from Settings → Cells.
- **Nearby: files to and from phones and computers, in LocalSend's protocol.** A cell there while a device with LocalSend open is near, or files move: drop files on it to send them, and a file coming in asks first (ACCEPT, DECLINE). Other programs can send through it too (`genoma ipc nearby send`): Rizoma's "Send to" does. Not in the default layout: add it from Settings → Cells.
- **Every floating window casts a shadow**, the floating cells' one, focused or not, so it reads as above the tiles: on Stroma (0.1.0-beta.19) and niri as the style guide has it; on Umbriel and Hyprland's Lua configuration as near as one shadow for every window allows.
- **A region capture offers the last region again**, on that monitor, as if just drawn: Enter or a click inside takes it, a drag moves it, a press outside draws a new one.
- **The launchers find applications by what they are**: "files" finds Rizoma, "terminal" Floema, from the start of an application's generic name or its keywords; the result says what was found.
- `wallpaper set <path>` over IPC, for Fitocromo's "Set as wallpaper".

### Fixed
- **Region capture**: the region offered again takes a click and Enter on any monitor, and a region chosen after the shell reloaded no longer shows the screen as it was frozen before.
- **The game and nearby cells may be shown always**, muted with nothing to say, as Settings → Cells now offers.

## 1.0.0-beta.104 — 2026-12-21

**Update:** `yay -Syu`. This release needs Genoma 0.1.42. On Stroma, 0.1.0-beta.18 comes with it: a new login after its update.

### Fixed
- **An edge with no cell left takes no space and no clicks.** A membrane or floating tissue whose last cell was taken away kept its surface; an auto-hidden one kept its strip on the edge and, once revealed, covered the windows below with nothing drawn on it. Now a membrane or tissue exists only while it holds a cell, and taking the last cell out of a tissue in Settings → Structure takes the tissue with it, and the membrane with its last tissue.
- **A game in focus keeps the screens lit.** Only programs that asked the session to stay awake held it: a game played with a controller, or watched in a cutscene, without Steam's overlay or GameMode (many Proton games) saw the monitors go off under it. Now a focused game window (a Steam or Proton game, gamescope, or one listed under Performance mode's applications) holds blanking, the lock and sleep; `idle status` names it.
- **On Stroma 0.1.0-beta.18**: a Wine or Proton game keeps its keys when you come back to it; a window dropped into a full zone changes places with the one there; in the overview a divided room unfolds, each zone's windows in a row, none hidden or cut, and windows moved there no longer vanish; a window sent to another room keeps its width.

## 1.0.0-beta.103 — 2026-12-18

**Update:** `yay -Syu`. This release needs Genoma 0.1.42; title bars need Stroma 0.1.0-beta.17, and a new login after its update.

### New
- **Title bars on Stroma, for those who reach for the mouse first**: a TITLE BARS switch on the STROMA page of Settings, off by default. A window that draws no bar of its own gets one drawn as Bioma's title cell, its program's icon and title, with buttons to send it to the scratchpad, make it fullscreen and close it; a drag on the bar moves the window, a double click maximizes it. The switch appears once Stroma knows it.
- **Alt+Tab on Stroma, as niri's** (Stroma 0.1.0-beta.17): the windows in the order last used, shown live on the shell's glass, which grows from its middle as a cell's and softens the windows behind it.

## 1.0.0-beta.102 — 2026-12-17

**Update:** `yay -Syu`. This release needs Genoma 0.1.42.

### Changed
- **The organic launcher always opens in the middle of the screen**, wherever its floating tissue is anchored: its clusters need room on every side, and near an edge they came out off the screen. Settings → Cells says so under the launcher's row when Organic is chosen, and Structure no longer offers the launcher among the cells to place while it is organic.

### Fixed
- **"Show in folder" opens Rizoma when Rizoma is the files application.** Programs (Telegram, a browser's downloads, Bioma's own) ask a separate service for it, and Nautilus answered even with Rizoma chosen in Settings → Apps → FILES. Choosing Rizoma there now gives it that service too; choosing another application gives it back.

## 1.0.0-beta.101 — 2026-12-17

**Update:** `yay -Syu`. This release needs Genoma 0.1.42; the scrolling speed on Stroma needs Stroma 0.1.0-beta.15, and a new login after its update.

### New
- **Scrolling speed for the mouse and the touchpad** on the Hyprland, Umbriel and Stroma pages of Settings, as the niri page already had: from 0.1 to 3 times as far a notch.

### Fixed
- **A high-resolution wheel no longer scrolls eight times too fast** in Bioma and in the suite's programs (Floema's terminal, Rizoma). Such a wheel sends each notch in parts, and every part was taken for a whole notch. Fixed in Genoma 0.1.42.

## 1.0.0-beta.100 — 2026-12-17

**Update:** `yay -Syu`. This release needs Genoma 0.1.41; what it says about Stroma needs Stroma 0.1.0-beta.14, and a new login after its update.

### New
- **Stroma's configuration says whether it was read.** When Stroma cannot read its configuration, the on-screen display says so, with the file, the place in it and the reason, and keeps saying it until a reading works. A reading after a change by hand, or the first after a failure, is said for a moment. What Bioma's Settings write says nothing.
- **The keys pressed, shown for a video.** Settings → STROMA → SHOW THE KEYS PRESSED (off by default): each combination pressed with Super, Ctrl or Alt, a click or the wheel with them, is shown with what its bind does, and counted when repeated. Plain typing never is, nor anything while the screen is locked. Stroma's alone: on Wayland only the compositor sees the keys.

### Fixed
- **The login screen shows colours through the monitors' ICC profiles.** A profile lives in the home, which the login screen cannot read: each profile the compositor's configuration names is now copied beside it for the login screen.

## 1.0.0-beta.99 — 2026-12-16

**Update:** `yay -Syu`. This release needs Genoma 0.1.40, as the one before.

### Fixed
- **The login screen has its pointer again.** On a machine with more than one compositor, only the first one's cursor theme was copied for the login screen, and in another, such as Stroma, no pointer was drawn. Every compositor's is copied now. Stroma 0.1.0-beta.12 also draws a pointer of its own when a theme is missing.

## 1.0.0-beta.98 — 2026-12-16

**Update:** `yay -Syu`. This release needs Genoma 0.1.40; one monitor switched off on Stroma needs Stroma 0.1.0-beta.11, and a new login after its update.

### New
- **One monitor switched off, on Stroma too.** Settings → MONITORS: its windows go to the monitor left, and it stays listed as off until you switch it on again. The last one on stays on.

### Changed
- **What moves by itself keeps to 60 frames a second**, whatever the monitor's rate, and the small movements on a screen are drawn together. What your hand moves keeps the monitor's full rate.
- The mycelium's setting says that it is a heavy effect.

### Fixed
- **The login screen keeps your wallpaper and your monitors' layout.** A second Bioma, run apart for a trial with a home of its own, wrote its own over them.
- **Umbriel's configuration is no longer refused** over a workspace you declared in your own file as well; the page says where its layout is set.
- A setting that the running Stroma is too old to read is no longer written into its configuration.

## 1.0.0-beta.97 — 2026-12-16

**Update:** `yay -Syu`. This release needs Genoma 0.1.38; tissues and automatic tabs need Stroma 0.1.0-beta.9, and a new login after its update.

### New
- **Tissues by themselves, on Stroma.** Settings → STROMA → TISSUES: choose the applications whose windows bind into a tissue as they open, in the order they stand side by side.
- **New windows as tabs, on Stroma.** A window rule can open an application's new windows as tabs of the one it already has.

### Changed
- **The mycelium costs the graphics card far less.** It is drawn only where its light is, and keeps to 60 frames a second while it quickens over an idle desktop: it drew the whole wallpaper again at the monitor's full rate for minutes. With Stroma 0.1.0-beta.9, which draws only what changed, a desktop at rest went from 34% of the graphics card to 6% on our test bench.

### Fixed
- **Bioma starts again on Umbriel 1.0 with named workspaces.** Umbriel 1.0 refuses its whole configuration over the line Bioma wrote for them, so a login came up without a shell. The line is the new one, and what an older Bioma wrote is mended at the next start, from any compositor. If Umbriel comes up without a shell, run `bioma-shell start` once from a terminal.
- **Window rules, tissues and performance triggers find the application** when it calls itself by another name under Wayland than under X11, as OBS does. The pickers list each application once.
- The rack's switch is offered on Stroma alone, the one compositor that has it.

## 1.0.0-beta.96 — 2026-12-15

**Update:** `yay -Syu`. This release needs Genoma 0.1.34.

### Fixed
- **Windows can be clicked where an auto-hiding membrane lies.** A pointer that touched the edge and left at once brought the membrane out and nothing sent it away again: its whole strip, as long as the screen, took the clicks meant for the windows under it. With only cells that had nothing to say on it, there was nothing to see either.
- **A cell with no panel, asked for by its key or by IPC** (the window title, say), brings an auto-hiding membrane out with it, and `ipc cell close` lets go of the screen. Before, the hidden membrane caught every click until the first press.

## 1.0.0-beta.95 — 2026-12-15

**Update:** `yay -Syu`. This release needs Genoma 0.1.34; a colour profile on Stroma needs Stroma 0.1.0-beta.8, and a new login after its update.

### New
- **A monitor's colour profile.** Settings → MONITORS → COLOUR PROFILE takes an ICC file, the one a calibration probe writes or the one your monitor's maker gives. Bioma checks it, keeps a copy in `~/.local/share/icc` and hands it to the compositor. For Stroma, Hyprland and Umbriel; niri has no colour profiles. Switched off, your choice is kept.

## 1.0.0-beta.94 — 2026-12-15

**Update:** `yay -Syu`. This release needs Genoma 0.1.32; the layout's name on screen needs Genoma 0.1.34, and recording on Stroma needs Stroma 0.1.0-beta.3.

### New
- **A room's layout or zone preset, said on screen.** On Stroma, changing a room's zone preset or its layout (by a key or from Settings) shows its name for a moment, with the room's, on the monitor that room is on.
- **The right click with two fingers.** Settings → the compositor's page → Touchpad: the right button pressed with two fingers anywhere on the pad, or in its bottom right corner. For niri, Hyprland, Umbriel and Stroma.

### Fixed
- Recording the screen (Utility → RECORD) works on Stroma 0.1.0-beta.3: the recorder takes only a GPU buffer, which Stroma now offers.

## 1.0.0-beta.93 — 2026-12-14

**Update:** `yay -Syu`. This release needs Genoma 0.1.32; Rizoma's dialogs at login need Rizoma 1.2.0.

### Changed
- **Rizoma is every program's Open and Save dialog from the first login.** When Rizoma (1.2.0 or later) is installed, Bioma makes it the portal's file chooser at each login, so there is no switch to find first. Switched off in Rizoma (View → Dialogs) or with `rizoma --portal-off`, it stays off: Rizoma remembers.

## 1.0.0-beta.92 — 2026-12-14

**Update:** `yay -Syu`. This release needs Genoma 0.1.32; Bioma's login screen on Stroma needs Stroma 0.1.0-beta.2.

### Changed
- **The login screen prefers Stroma.** When Stroma is installed, Bioma's greeter runs in it, whatever other compositor is there; without it, in niri, else Hyprland, else Umbriel. A Stroma older than 0.1.0-beta.2 is passed over for the next one. The change reaches the login screen after one login with this version, once the shell has refreshed the greeter's copy.

### Fixed
- The greeter no longer logs an error at every start on Hyprland, Umbriel and Stroma: its copy now carries the script that says which monitors can show HDR.

## 1.0.0-beta.91 — 2026-12-14

**Update:** `yay -Syu`. This release needs Genoma 0.1.32; Bioma's login screen on Stroma needs Stroma 0.1.0-beta.2.

### Changed
- **niri is no longer a dependency.** Bioma runs on niri, Hyprland, Umbriel and Stroma as peers, and the package now names all four as optional: install the one you use (`yay -S bioma-shell stroma`, for one). If niri is your compositor and came in with Bioma, keep it from being removed as an orphan: `sudo pacman -D --asexplicit niri`.

### New
- **The login screen on Stroma.** On a machine without niri, Hyprland or Umbriel, Bioma's greeter runs in Stroma, which starts it with none of its own keys (no terminal at the login screen). A Stroma older than 0.1.0-beta.2 cannot, and greetd's plain greeter asks for the password instead.
- **Other programs' Open and Save dialogs drawn by Rizoma.** While Rizoma (1.1.0 or later) is the desktop's file chooser (Rizoma → View → Dialogs), the applications Bioma starts ask the portal for their dialogs: GTK programs, and Qt ones without a platform theme of your own.

### Fixed
- The greeter's copy follows the monitors, keyboard layout and cursor Bioma writes for Hyprland, Umbriel and Stroma, not only niri's.

## 1.0.0-beta.90 — 2026-12-14

**Update:** `yay -Syu`, or `yay -S genoma bioma-shell`. This release needs Genoma 0.1.32.

### New
- **Stroma, the suite's own compositor, is public.** Its first beta is on the AUR (`yay -S stroma`): scrolling, dwindle and monocle layouts, zones, rooms on a zoomable map, tabs, tissues of windows, undo, HDR and its own screen-share portal. Bioma runs on it as on niri, Hyprland and Umbriel: start a Stroma session, then `bioma-install --compositor stroma --autostart`; Settings gets a STROMA page. Stroma's tissues of windows take the padding and opacity of Bioma's own (Appearance → TISSUE). See [Stroma](https://github.com/AkusenArcade/Stroma).
- **The alarm's time typed by hand.** A press on the alarm's figures opens them as a field: Return sets the time and arms the alarm, Escape leaves it. The figure under the pointer is lit, and a hint says the wheel turns it.

## 1.0.0-beta.89 — 2026-12-12

**Update:** `yay -Syu`, or `yay -S genoma bioma-shell`. This release needs Genoma 0.1.31.

### New
- **The shell arrives one cell after another.** At start, once the wallpaper is there, each cell and organism grows into place from the middle of where it stands, a moment after the one before: on each monitor from the top down, left to right. A reload is not an arrival, and a cell that comes later comes as always.
- **Settings → Accessibility:** reduced motion on every compositor (GNOME's `enable-animations`, which programs read too).
- **What starts with the session.** AT STARTUP on the Hyprland and Umbriel pages lists the XDG autostart entries (`~/.config/autostart` over `/etc/xdg/autostart`), each on or off; APPLICATION adds an installed application, COMMAND a shell line of your own. A system entry is turned off for you alone. SERVICES, on every compositor page, starts your own systemd services with the session from the next login, or stops starting them.
- **A search on the compositor's page:** typing keeps the wells whose labels or words hold what is typed.
- **Settings → Monitors → HDR** is a choice now: off, on, auto (HDR while a fullscreen window shows HDR content) or fullscreen. Umbriel takes all four; Hyprland off, on and auto, its auto reaching every HDR monitor. SDR white is offered whenever HDR may come.
- **The volume stops at 100%.** The wheel and the volume keys go no further, where they went on to 150%; switched off in Settings → Sounds. A volume another program takes past 100% is shown as it is.
- **Bioma's cursor themes carry their drawings as SVGs**, so a compositor that reads them draws the pointer sharp at any size.

### Fixed
- **Memory after many wallpaper changes.** The carousel's thumbnails and matugen decoded each picture whole (over 1 GB for a very large photograph); they now read it small, and the palette comes from the thumbnail, its colours within a step of the original's. A thumbnail interrupted by the carousel no longer stopped every later one for the session.

### Groundwork
- More for a compositor still in development (not yet public): its permission and screen-share questions asked in cells of their own, session restore, zoom from the utility cell, mouse and touchpad settings, sticky, slow and bounce keys, colour filters, workspaces divided into zones, the windows softened behind an open cell. Nothing changes on niri, Hyprland or Umbriel.

## 1.0.0-beta.88 — 2026-12-08

**Update:** `yay -Syu`, or `yay -S bioma-shell`. This release needs Genoma 0.1.29, as beta.87 did.

### Fixed
- **Bioma's cursors drawn in a black square.** With ImageMagick 7.1.2-37 where OpenCL is available (CachyOS's build, on Intel and NVIDIA graphics), `-alpha associate` made every pixel of the cursor themes opaque, and the pointer showed the whole of its picture on black. ImageMagick now only reads the drawings out; the alpha is multiplied in by Bioma itself. A drawing that comes back with no transparent pixel stops the build, so a broken theme is never installed. The themes already on disk are rebuilt at the first start after the update.

## 1.0.0-beta.87 — 2026-12-08

**Update:** `yay -Syu`, or `yay -S genoma bioma-shell`. This release needs Genoma 0.1.29, as beta.86 did.

### New
- **What's new, after every update.** Once the shell restarts on a new version, the settings cell opens by itself on the releases since the one you last saw, each one's notes on its page; Escape or CLOSE, and it does not come back for that version. A first start shows the setup instead. The notes ship with the package as `CHANGELOG.md`.
- **Settings → About:** the version and its date, where Bioma runs from (the package, or a checkout and its commit), Genoma's version and the compositor, with **COPY** for all of it in one line for a bug report. **READ** shows the release notes in the same panel, and BACK returns to the page. Links to the repository, the releases and the issues.
- **Settings → Monitors → Rotation:** 0, 90, 180 or 270 degrees, written for niri (`transform`), Hyprland (its monitor rule) and Umbriel. The monitors to the right and below move by as much as a quarter turn changes the size, and the drawing shows a turned monitor standing.
- **Cursor theme Bioma Cell Primary:** Bioma Cell with its contour, thread and detail in the primary and a node in the rim colour, so the pointer stands out on the wallpaper.

### Fixed
- **Monitors page:** the chosen monitor's settings are one aligned well, as on every other settings page (labels on the left, controls ending on one edge). The refresh unit is in its label (REFRESH (HZ)), and where there is no HDR switch the row says whether the compositor or the monitor lacks it.
- **The cursor reaches every compositor.** The compositor's cursor include was written only when the cursor changed, so a compositor started for the first time after a change kept the toolkits' cursor or an older one. Once the shell settles it now checks the running compositor's include and writes it when it is out of date.
- The note organism continues a list item on the indented line under it, as GitHub does.

### Groundwork
- More for a compositor still in development (not yet public): monitor scale, the windows' glass tinted by the theme. Nothing changes on niri, Hyprland or Umbriel.

## 1.0.0-beta.86 — 2026-12-07

**Update:** `yay -Syu`, or `yay -S genoma bioma-shell`. This release needs Genoma 0.1.29, as beta.85 did.

### New
- **Settings → Monitors → Refresh:** a REFRESH line under each monitor's name offers the rates it can run at its present size, highest first. niri gets the output's `mode`, Hyprland its monitor rule, Umbriel `[output.NAME] mode`. Over IPC: `ipc monitors rates NAME`, `ipc monitors rate NAME HZ`.

### Fixed
- **Vitals: graphics card load.** The GPU was coloured by its busy time, and a card lowers its clock until little work fills it, so a light load read as 80–100% and turned the indicator red. The load is now the busy time weighed by the clock it ran at: 39% busy at 1565 of 2520 MHz reads 24%. The cell, its pods, the vitals organism and the alert sound all follow it.

### Groundwork
- More for a compositor still in development (not yet public): monitor placement, refresh rate and hot corners by monitor. Nothing changes on niri, Hyprland or Umbriel.

## 1.0.0-beta.85 — 2026-12-07

**Update both packages:** `yay -Syu`, or `yay -S genoma bioma-shell`. This release needs Genoma 0.1.29 (BlueZ pairing agent, saved Wi-Fi networks).

### New
- **Connectivity: forget and pair.** Saved Wi-Fi networks and paired Bluetooth devices are forgotten from their row (the × under the pointer, or after a long press on touch). Saved networks out of range are listed after those in range, marked SAVED.
- **Bluetooth pairing with a code.** Bioma answers BlueZ's pairing questions itself: a code to confirm, a code to type on a keyboard (shown in the panel, end with Enter), a PIN or passkey typed here, a device asking to pair or use a service. Devices without keys get the usual 0000/1234 PIN, and a pairing started from the panel answers its own confirmations, so the panel asks only what is left. Devices that need a code could not pair before.
  If another Bluetooth agent runs (for example `blueman-applet`), whichever started last receives the questions: turn its autostart off to let the panel answer them.
- **Settings → Appearance → Serif**: the expressive face, chosen among the installed proportional fonts, each shown in its own face. The lock screen and the greeter follow it.
- **Fonts:** the expressive voice is now IBM Plex Serif (`ttf-ibm-plex`, from extra, replaces AUR `ttf-spectral`), and terminals on Genoma use JetBrains Mono by default.
- **Window rings:** every window has a ring, lit as niri lights it — Umbriel's border no longer comes out lighter, and unfocused windows get one in the theme's background colour on niri, Hyprland and Umbriel.
- **`idle status`** over IPC lists what each idle timer asks the compositor and the inhibits held, and every change goes to the journal — for monitors that stop going dark after a hibernation.
- **Bioma logs to the journal:** `journalctl --user -t bioma`.
- Groundwork for a compositor still in development (not yet public): it changes nothing on niri, Hyprland or Umbriel.

## 1.0.0-beta.84 — 2026-11-27

**Update both packages:** `yay -Syu`, or `yay -S genoma bioma-shell`. This release works with Genoma 0.1.25 and later; Genoma 0.1.27 brings archives to Rizoma.

### New
- **Settings → Apps**: the default applications in one page — browser, mail, terminal, files, text, images, video, music, PDF, archives — each chosen among the applications that open its kind of file, with their icons, and written where every program reads them (`mimeapps.list`; the terminal in `xdg-terminals.list`). **Other** sets one kind of file alone, by a file's name, its extension or its type.
- **Mod+T opens the default terminal** on niri, Hyprland and Umbriel (`scripts/terminal`: xdg-terminal-exec, else the terminal chosen in Apps, else `$TERMINAL`). It is added where Mod+T is free; a Mod+T of your own stays yours. Applications that run in a terminal open in the same one.
- **Settings → Appearance → Mono**: the font of terminals on Genoma (Floema), among the monospaced fonts installed, each shown in its own face. Floema follows it, and the palette's sixteen terminal colours, live.

## 1.0.0-beta.83 — 2026-11-26

**Update both packages:** `yay -Syu`, or `yay -S genoma bioma-shell`. This release needs Genoma 0.1.25.

### Fixed
- **A video in a browser keeps the screens lit.** Bioma now serves `org.freedesktop.ScreenSaver`, which Firefox, Zen and Chromium ask while a video plays (directly or through the portal). While something holds it, blanking, sleep and the lock wait; once it lets go, the idle time counts afresh. Same on niri, Hyprland and Umbriel.
- **Plankton** runs at thirty frames a second at least.
- **Genoma 0.1.25**: a surface resized while it animates no longer piles up frames (motion in slow motion, old pictures stretched over the new size).

### New
- **Umbriel**: the focused window's border is lit like a cell's rim.

## 1.0.0-beta.82 — 2026-11-24

**Update both packages:** `yay -Syu`, or `yay -S genoma bioma-shell`. This release needs Genoma 0.1.24.

### Hyprland and Umbriel, tried in real sessions
Both have now been lived in for a day, and the list below is what that found. They stay in preview.

- **HYPRLAND and UMBRIEL pages**: layouts (everywhere, by monitor, by workspace), named workspaces, window opacity (new on Umbriel), a rule per application (opacity in focus, floating, width, workspace), num lock at start.
- **The setup** carries your keyboard layouts to the compositor you set up, and switches its theme template on.
- **The windows look like Bioma's**: Hyprland's template was never rendered; it now carries the corner radius, the lit border and the shadow. Umbriel's has the radius, the rim and the insert hint in the palette.
- **Blur**: Hyprland's windows and cells follow the BLUR slider from the first start; Ghostty asks for its blur; Umbriel's glass works from the first run.
- **Monitors on Hyprland**: the page follows changes of scale and place, and writing one monitor no longer moves the others.

### HDR
- Hyprland's HDR no longer washes the desktop out (gamma 2.2, white at 203 nits, black at none), and the monitor beside an HDR one keeps its look.
- A slider beside the HDR switch sets how bright the desktop's white is, per monitor (Hyprland, Umbriel).
- While HDR is on on Hyprland, screenshots come out darker in the shadows.

### New
- **Keybinds**: record the mouse's buttons and the wheel, with a modifier held. On Umbriel a mouse or wheel bind that is already taken still acts while the field listens.
- **niri's window rules** can open an application floating.

### Fixed
- Vitals: choosing GPU or BAT says the list is by RAM, since a process has no GPU share of its own here.
- Applications launched from Bioma no longer inherit the workspace the shell was started on (Hyprland, Umbriel).
- Bioma finds a Genoma installed in `~/.local/bin` in a Hyprland session.
- The setup's compositor step no longer fails as it completes.

## 1.0.0-beta.81 — 2026-11-24

Needs Genoma 0.1.22, unchanged since beta.80: `yay -Syu`, or `yay -S bioma-shell`.

### New
- **Monitor scale** in Settings → Monitors: 1, 1.25, 1.5, 1.75 or 2 per monitor, on niri, Hyprland and Umbriel. Monitors to its right and below move with it, so the layout stays joined. Also `bioma ipc monitors scale NAME VALUE` (0.25 to 4).

### Fixed
- **Plankton draws only the frames its motion needs**: about 9 a second at rest, up to 64 with every core busy (was 30–165). The swarm moves at the same speed; the compositor recomposes the screen far less often, which on integrated GPUs was most of the idle GPU load.
- Umbriel's VRR setting is written with the values Umbriel accepts (`disabled` / `always` / `fullscreen`).

## 1.0.0-beta.80 — 2026-11-24

**Update both packages:** `yay -Syu`, or `yay -S genoma bioma-shell`. This release needs Genoma 0.1.22.

### Hyprland and Umbriel (preview)
Bioma now runs on Hyprland 0.57+ and on Umbriel as well as niri. Start it once inside either (`bioma-shell start`), then the setup's third step (HYPRLAND or UMBRIEL) writes the keys and the autostart into that compositor's own configuration. The niri configuration is never touched, and Bioma knows at every start which compositor it is in. Settings has a HYPRLAND or UMBRIEL page, and Keybinds, keyboard layouts, cursor, blur strength and monitors write in that compositor's format. On Umbriel the cells' blur comes from a layer rule Bioma writes. Both are in preview until tried in daily use; niri stays the reference.

### New
- **Monitors off after a time idle** (Settings → Session), back on at the first input, on all three compositors.
- **HDR switch** on monitors whose EDID supports it, on Hyprland and Umbriel (niri has no HDR).
- The greeter runs in a minimal Hyprland or Umbriel on a machine without niri.

### Fixed
- Opening a cell while the launcher is open no longer leaves the launcher open and dead.
- No black flashes entering and leaving the organisms' arrange mode.
- Organisms never overlap when a loaded layout does not fit a monitor.
- A screen share is no longer counted as a camera in the privacy cell.

### Removed
- The Quickshell version is no longer in the tree (tag `quickshell-final`).

## 1.0.0-beta.79 — 2026-11-23

A fix for new installs.

**`wl-screenrec` is now optional.** The AUR `wl-screenrec` 0.3.2 no longer builds against ffmpeg 9.1, and as a hard dependency it stopped `bioma-shell` from installing on a fresh machine. It is now an optional dependency: Bioma installs without it, and the capture cell still takes screenshots and reads text. RECORD without it sends a notification naming what is missing. `bioma-install --check` lists it under Optional.

Already have `wl-screenrec` installed? Nothing changes, and recording keeps working. pacman now counts it as an orphan (`pacman -Qdt`), so mark it explicit if you clean orphans: `sudo pacman -D --asexplicit wl-screenrec`.

Update: `yay -Syu` (or `paru -Syu`).

## 1.0.0-beta.78 — 2026-11-19

Needs **genoma 0.1.21** (update genoma first).

- **Matugen variants work again.** The config handed to matugen had one name for every Bioma on the machine and was written once a session; a second Bioma (a test with another configuration) could take it over, and from then on a change of variant never reached the palette. Each shell now has its own, written before every run.
- **Hot corners on the NIRI page.** Four chips, one per corner of the screen: the corners where pushing the pointer opens the overview. Written to `gestures { hot-corners { … } }` in niri's own file, `off` when none is left.
- **Shadows under an open cell.** A new effect in Appearance → EFFECTS (off by default): an open cell's panel and what buds out of it cast a soft shadow outside their glass. It arrives once the shape is at size and leaves before it; none while performance mode takes the blur away.
- **The theme cell's dropdowns on a bottom membrane** open over their control instead of somewhere else.
- **Apps on Genoma follow the desktop.** Bioma writes its look (palette at rest, radius, fonts) to `~/.config/genoma/theme.json`, which the Genoma kit follows: Sinestesia 1.0 and the next apps look like the desktop and retint with it.
- **Plankton** no longer snaps back to its first scatter when the number of creatures changes (with genoma 0.1.20 and later, new creatures divide from those there).

## 1.0.0-beta.77 — 2026-11-18

- **Mycelium uses far less GPU.** Each pixel used to read every point of a hypha on every frame, and with Mycelium on the shell could hold a desktop GPU at about two thirds of its graphics engine. A pixel now skips the parts of a hypha it is far from, and the layer draws at 60 frames a second; the streaks run as before. Measured on an RX 9070: 128 W → 63 W (52 W with Mycelium off).
- **The greeter lets you choose the session.** A menu in the corner, beside the power glyph, lists the sessions in `/usr/share/wayland-sessions`. The choice holds until the machine restarts; otherwise the greeter offers the session you were last in.
- **Lists' scroll mark** follows the scroll at once, without going out and back.

Still on Genoma 0.1.19. Update with `yay -Syu`, or `yay -S genoma bioma-shell`.

## 1.0.0-beta.76 — 2026-11-18

Effects, all off by default, under Settings → Appearance → Effects. The design is drawn without them; each is your choice, and each follows something live. Needs Genoma 0.1.19 — update both together: `yay -Syu`, or `yay -S genoma bioma-shell`.

- **Light at the pointer**: a light under the pointer on the cell or panel it is over, cut to its shape. Two styles: Soft, a plain glow, or Bioluminescent, a living pattern in the glass's own hue that the hand stirs — it flows as the pointer moves and is still when it stops. A strength slider (25–300 %).
- **Inner light**: the glass catching light along its top edge.
- **Depth**: the organisms and the wallpaper move against the pointer, the organisms faster, every screen together. They hold where the pointer left while it is on the shell or at the screen's edge. *On windows* lets the focused window stand in for the pointer, which no program can follow over another's window.
- **Mycelium**: streaks of light run out along hyphae grown from the wallpaper's own outlines and divide at every fork. A few faint ones while you work; the longer nothing is touched, the more of them, brighter and faster, until they are a screensaver. They stop while windows cover the screen, in performance mode and in focus mode.
- **Alert glow**: a cell in alert glows outside its pill, stronger the further past its threshold.

Also, through Genoma 0.1.19: a spanned wallpaper no longer flashes black when it moves.

## 1.0.0-beta.75 — 2026-11-17

A new welcome, at the greeter and at the lock. Needs Genoma 0.1.18, as beta.74.

- Greeter: once the password is taken, the field, the time and the date go and the person rises; in the middle of the screen Bioma's mark draws itself — the capsule, then the thread out to its two nodes — under "Welcome to", and BIOMA and its line open beneath it before the screen goes dark.
- Lock screen: the same welcome on unlocking; once it has been read, the picture clears back to the desktop as before. Unlocking now takes about two and a half seconds.

## 1.0.0-beta.74 — 2026-11-17

Three fixes from the list and a much lighter start. Needs Genoma 0.1.18.

- Dock: an icon's menu (right button, or a finger held on it) now buds out under that icon instead of the middle of the dock, its thread leaving from the icon.
- Clock: opened from a corner, nothing leaves the screen any more. The month still opens under the clock; the side panel that would not fit goes to the other side, past its sibling, budding out of it.
- Theme: the wallpaper carousel follows a swipe, by finger or a held press — left brings the next picture, right the one before.
- Memory: Genoma 0.1.18 resizes images in eight bits a channel and only the part each screen shows. A 4K wallpaper spanning two screens took the shell to 700–770 MB for a moment at start; it now peaks under 300 MB, and settles lower too, with the same pixels.

## 1.0.0-beta.73 — 2026-11-17

Bioma's colours on Genoma's own theme, and the palette editor following the hand again. Needs Genoma 0.1.17, as beta.72.

- Theme: Bioma's colour system is now a theme of `@genoma/theme`, the module Genoma built from it — the four palette roles, every derived colour, the state colours, the crossing a palette change makes across the whole desktop, and the palette file followed. Nothing looks different: the same picture before and after.
- Palette editor: moving a colour (sliders, hex field, eyedropper) changes the desktop at once again, instead of a quarter of a second behind the hand; the palette file is written behind it and followed again once the hand rests.

## 1.0.0-beta.72 — 2026-11-17

Touch, Genoma's own lists, and a long list of services moved onto Genoma. Needs Genoma 0.1.17.

**Touch**
- Every list scrolls under a finger on a touchscreen, and is flung when it lifts; a tap on a row still chooses it, a tap on a list still moving stops it. A touchpad's stroke now carries on after the fingers lift too. A wheel's notch is Genoma's step, about a row.
- Across the workspaces cell a swipe steps to the next or the previous workspace; a finger held still does what the middle button does on a cell.
- Dock: the right button, or a finger held on an icon, opens the application's menu — its own actions (a new window, a private one), another instance, keep in the dock or let go. The middle button keeps or lets go; starting another moved into the menu.

**On Genoma's services** (fewer outside tools)
- Screenshots through Genoma's screencopy; brightness (backlight through logind, external monitors over DDC), removable drives, keyboard layouts, the session's user and picture, all from Genoma.
- Notifications: the message's picture beside its text (also when the sender gives pixels), inline replies, an action brings the application's window forward, arrivals burst from the badge.

**Drawn by Genoma**
- Icons drawn by parts carry their reading: Wi-Fi arcs by strength, the drive filled by use, the bell's ring by unread count, the brightness rays by level.
- Clock: + PLACE and + CALENDAR open into their fields. Media: play and pause as one shape.
- Connectivity traffic and downloads as particles along their threads, at their real rate.
- New organism: plankton, the machine as a swarm, faster with the load.

**Also**
- Keybinds: shortcuts that start applications and commands.
- Theme: each wallpaper remembers the theme it was last worn with; the outline always takes the background's hue (grey on a grey background).
- Settings: chips wrap as they are drawn; the colour sliders keep what the hand set.
- Fixes: the shutdown question fits its row; wallpaper thumbnails never come out empty; a dimmed control fades as one picture.

## 1.0.0-beta.71 — 2026-11-12

Bioma restarts itself after an upgrade. Needs Genoma 0.1.9.

- After `pacman -Syu` (or an AUR helper) upgrades `bioma-shell` or `genoma`, a running Bioma restarts on the new version by itself, once pacman is done. Upgrading **to** this version still needs one restart by hand, since the shell already running is the old one: `bioma-shell restart`.
- New command `bioma-shell`: `bioma-shell restart` restarts Bioma, `bioma-shell` alone says which shell is running. It replaces `/usr/share/bioma/scripts/shell`, which still works. `bioma shell restart` was never a command: `bioma` starts the shell and takes no subcommands.
- Utility: the save question measures its answers in upper case.

## 1.0.0-beta.70 — 2026-11-11

Fixes. Needs Genoma 0.1.9.

- Area screenshots: the selection takes the pointer over an open cell too; there it fell back to an arrow and the press reached the cell (fixed in Genoma 0.1.9).
- Launcher: a result's icon is clipped to the circle of its ring, so a square icon no longer shows its corners past it, in both the simple and the organic launcher.
- Vitals: the first and last indicator sit concentric with the capsule's rounded ends.

## 1.0.0-beta.69 — 2026-11-10

Fixes found on a fresh install. Needs Genoma 0.1.8.

- Matugen themes apply on the first start: the palette folder did not exist yet, so the shell never saw the palette matugen wrote (fixed in Genoma 0.1.8), and matugen now writes exactly where the theme watches, also with XDG_CONFIG_HOME set.
- Orbitron is used everywhere with the AUR `ttf-orbitron` package (static 300/500/700/900): labels at the default weight fell back to another font (fixed in Genoma 0.1.8).
- Windows that blur show the organisms behind them (niri window rule `xray false`).

## 1.0.0-beta.68 — 2026-11-10

Needs **Genoma 0.1.6** or later (installed with it from the AUR).

- **Files dropped on the dock.** A file dragged over an application's icon that can open it makes the icon grow and light up; dropped, the application opens it. A link dropped on the browser's icon opens there.
- **Applications take the focus.** Starting one from the dock, the launcher or an action asks the compositor for an activation token: its window comes forward, and one already running is raised.
- **Clipboard entries drag out:** a picture as its file, text as the whole text.
- **Lighter at rest.** With Genoma 0.1.6, what a closed cell holds no longer keeps its membrane redrawing: a closed vitals cell kept the bottom membrane at 141 frames a second; now 3.
- Bioma's logo in `assets/`.

## 1.0.0-beta.67 — 2026-11-10

Settings → Niri gains three wells, written in place in niri's own files:

- **Centre a lone window** — `layout { always-center-single-column }`.
- **Mouse** — speed, acceleration profile, scrolling speed, natural scrolling, left-handed.
- **Touchpad**, shown only when a touchpad is plugged in — tap to click (two fingers: right or middle click), speed, acceleration, scrolling speed, natural scrolling, off while typing, off with a mouse plugged in.

A setting switched off is its line commented out, and switching it on brings the line back as it was.

Fixed: two sliders on the page resting within a second of each other (gaps and focus ring) could have the second write undo the first.

## 1.0.0-beta.66 — 2026-11-09

Requires **genoma 0.1.3** or later.

### New
- **Window opacity** (Settings → Niri → WINDOW OPACITY): every window's opacity in focus and out of focus, written in `bioma-windows.kdl`, read after niri's own files. An application's window rule now overrides the in-focus value only.
- **Organisms step back behind an open cell**: on the monitor where a cell, the launcher or the quick actions are open, the organisms recede a little, dim and go slightly out of focus, on a soft spring.

### Fixed
- Applications installed while the shell runs appear in the launcher without a restart.
- The vitals show the GPU of a laptop with only an Intel card (i915, xe): its load is added up from its clients, as nvtop does.
- The tray is absent when it has nothing to show, even when set to always visible.
- The privacy cell no longer shows in focus mode.
- The post-install message names the right start command: `/usr/share/bioma/scripts/shell start`.

## 1.0.0-beta.65 — 2026-11-09

Theme cell: the GTK 3 and GTK 4 templates can be chosen on a fresh install. GTK was recognised by its configuration folder, which a new system does not have until something writes a setting; it is now recognised by its library.

## 1.0.0-beta.64 — 2026-11-06

**Focus mode.** `Mod+Alt+F` hands the desktop to the windows: the membranes fold away over their edges and give their space back, the organisms recede into the screen, and a cell comes only when its key asks for it — in the middle of the screen, or at its own place if you choose so on the settings cell's Modes page. Ordinary notifications wait, silent, until the mode ends; critical ones, the privacy cell and the on-screen display still come, and the on-screen display says the mode going on and off. It lasts for the session.

Settings → Performance is now **Settings → Modes**, with focus mode above performance mode.

Your niri binds: the new key ships in Bioma's binds template. If you keep your own copy of `bioma-binds.kdl`, add:

```kdl
Mod+Alt+F repeat=false hotkey-overlay-title="Bioma: focus mode" {
    spawn "/usr/share/bioma/scripts/ipc" "focus" "toggle"
}
```

The package now needs `genoma>=0.1.2`, which makes what a tilted surface holds — text, icons, shader-drawn organisms — turn with it.

## 1.0.0-beta.63 — 2026-11-05

The battery vital no longer swells while discharging: at the size of a vital it read as the processor's beating heart. Discharging, the nucleus is still and only shrinks with the charge; the drops while charging and the bolt when full on the mains stay.

The package now depends on `genoma>=0.1.1` and `<0.2.0` instead of an exact version (since 1.0.0beta62-2), so a Genoma update no longer blocks the upgrade in AUR helpers.

## 1.0.0-beta.62 — 2026-11-05

> Since 1.0.0-beta.71 a running Bioma restarts by itself after an upgrade, and `bioma-shell restart` restarts it by hand.

The battery in the vitals is now the nucleus in small: a mass whose area is the charge, drops that fall from the ring and melt into it while charging (as often as watts go in), a slow swell while discharging (as fast as watts go out), and a bolt cut out of it when full on the mains. The Genoma version had lost the drops and the bolt the Quickshell version had; both are back in the new form.

Depends on `genoma` 0.1.1, unchanged. After updating, restart the shell (`/usr/share/bioma/scripts/shell restart`) or log out and back in.

## 1.0.0-beta.61 — 2026-11-04

> Since 1.0.0-beta.71 a running Bioma restarts by itself after an upgrade, and `bioma-shell restart` restarts it by hand.

Bioma now runs on [Genoma](https://github.com/AkusenArcade/Genoma), its own Rust + Luau toolkit, instead of Quickshell: the shell, the lock screen and the greeter. On the same desktop at rest it uses less than half the CPU (the shell and niri together, 8.8 % of a core against 20.5 %) and about 30 % less memory. The settings, the layout and the look carry over unchanged.

**Updating from an earlier beta:** update, then restart the shell (`/usr/share/bioma/scripts/shell restart`) or log out and back in. The shell running until then is still the Quickshell one.

- The package depends on `genoma` (AUR, 0.1.1; package release 1.0.0beta61-2) and a Vulkan driver, and no longer on `quickshell` or `qt6-5compat`. Remove `quickshell` if nothing else of yours uses it.
- Your own scripts calling `qs ipc call …` for Bioma: use `/usr/share/bioma/scripts/ipc <target> <function> …`. The keys in `bioma-binds.kdl` are moved over by themselves at the restart.
- If the lock screen fails, hyprlock (or swaylock) takes over; if the greeter fails, greetd's agreety does.
- The Quickshell version stays in the repository's `quickshell/` folder as a backup, unpackaged and no longer developed.

Also since beta.60: the organic launcher, motion that lands on springs, settings that scroll and keep their place, keyboard navigation through every open cell, and the fixes from a round of testing on Genoma.

## 1.0.0-beta.60 — 2026-10-30

Fixes dictation on PipeWire 1.6.10: `pw-record` now wraps its output in a Sun AU stream unless asked for raw audio, so every take reached whisper as noise and came back as an invented phrase ("Grazie a tutti", or text in another language). The recorder now asks for raw audio.

Also in this release: the media band's default effect is eardrum; closing a cell, its header leaves before the contracted content returns.

## 1.0.0-beta.59 — 2026-10-28

Fixes a freeze when a monitor is unplugged or turned off while Bioma draws through Vulkan (the default since beta.58). The shell now presents frames without waiting for vsync through Vulkan (`QSG_NO_VSYNC=1`), in the shell and the lock screen; applications launched by Bioma keep the session's own setting. Cost at rest and animation timing are unchanged.

## 1.0.0-beta.58 — 2026-10-28

The shell draws through Vulkan when the machine has a Vulkan driver, and through OpenGL when it has none. On a desktop at rest it costs about a third less CPU and 70 MB less memory than before (10.1% of a core and 579 MB, now 6.5% and 511 MB). Most of what OpenGL spent went into the driver, once for each window.

Qt does not fall back by itself when Vulkan fails, so `scripts/vulkan` first asks the Vulkan loader for a hardware device, and a machine without one keeps OpenGL. The lock screen chooses the same way. Applications started from the shell keep the session's own setting. Set `BIOMA_RHI_BACKEND=opengl` to go back to OpenGL. The package now depends on `vulkan-icd-loader` and suggests a `vulkan-driver` (`vulkan-radeon`, `vulkan-intel` or `nvidia-utils`).

## 1.0.0-beta.57 — 2026-10-27

Lists keep the touchpad's momentum: a two-finger scroll that lifts while moving carries on at the fingers' own speed and slows to a stop, instead of halting on the frame the fingers leave the pad. Fingers that stop before lifting leave the list where it is. Every list in the shell has it — settings pages, launcher, clipboard, notification history and the rest. The mouse wheel scrolls as before. `timing.fling` sets how far back the stroke is read (80 ms).

## 1.0.0-beta.56 — 2026-10-24

Performance mode: the shell steps back while a game runs. The live indicators hold still, the organisms and the overview's backdrop are put away, blur and shadows go, shapes jump to size and the vitals are sampled less often — each lever switchable on Settings → Performance. On by hand (Mod+Alt+G, the performance cell, `qs ipc call performance toggle`) or by itself while a game is registered with GameMode or a window from your list is open.

Quick actions: a PERFORMANCE MODE step; the ACTIONS page makes at most eight, as many as the ring holds.

Settings: rows written by hand (workspaces, startup lines, window rules, action steps, performance apps) are removed with a trash that asks once instead of a small cross. Renaming a workspace no longer says another workspace already has its name.

## 1.0.0-beta.55 — 2026-10-23

Connectivity: set to always visible, the cell shows its mark, dim, when nothing is connected, instead of an empty pill.

## 1.0.0-beta.54 — 2026-10-23

Settings → Niri: gaps, focus ring width, focus following the pointer, named workspaces, startup entries and per-application window rules (opacity, opening width, workspace), written into niri's own files in place.

## 1.0.0-beta.53 — 2026-10-19

- Launcher: the pointer only lights the row it is over; the choice stays with the keyboard, so Enter right after opening takes the first result wherever the pointer was left.
- Fixed: the blur behind a membrane was not declared again after a closing cell's glass left it.

## 1.0.0-beta.52 — 2026-10-18

- Each wallpaper remembers the theme it was last worn with, with nothing to set: its palette, or matugen with the scheme it was read with (tonal spot, content, expressive…). Going back to a picture brings its theme back. Pictures a carousel runs past are not paired.
- Fixed: switching back to matugen after changing wallpaper under a manual palette showed the previous wallpaper's colours.
- Fixed: a wallpaper changed before the theme cell was ever opened (e.g. by a quick action) did not regenerate matugen's colours.

## 1.0.0-beta.51 — 2026-10-18

- Custom palettes: Settings → Appearance lists every palette and makes your own (NEW starts from the colours on screen, matugen's included). Edit the four interface roles by hex, hue/saturation/value or niri's eyedropper; the desktop follows live. Kept as one JSON per palette in ~/.config/bioma/palettes/, shareable by copying the file; the greeter gets them too.
- Settings: the SOUNDS category has a glyph of its own.

## 1.0.0-beta.50 — 2026-10-18

- Quick actions: the ring now spreads out of the pill and retracts into it. Every capsule leaves the pill's edge and travels out to its place, growing as it goes; on closing it goes back in before the pill leaves.
- Quick actions: the ring plays the cell open and close sounds (Settings → Sounds → cells).

## 1.0.0-beta.49 — 2026-10-18

Quick actions.

- **A ring of macros at the pointer.** Mod+Alt+Space, or Mod+Alt and the middle button, brings it to where the pointer is, on whichever monitor that is. Near an edge it moves inward until it fits.
- **Up to eight** round capsules on a circle round a pill, tied to it by threads. The one the pointer points at is lit and named; a press, 1–8, or the arrows and Enter run it. Escape or a press outside closes.
- **Steps run in order:** launch an application, open a file, volume, brightness, a monitor on or off (one at a time, never the last one on), a layout preset, a favourite wallpaper, do not disturb, power profile, timer, wait, a shell command — and **captured settings**: Appearance and/or Sounds as they were at CAPTURE NOW, put back in one write. A step that cannot run stops the macro and a notification says why.
- **Settings → Actions:** write them — name, icon from twelve drawn for them, steps edited in place. With none written, the ring offers the way there.
- `qs ipc call actions run <name>` runs one from a key of its own; `actions list`, `actions ring`.
- Fixes: icons drawn above 24 px are sharp (they were rasterised at 24 and stretched); a surface no longer reports the pointer where it last left it.

## 1.0.0-beta.48 — 2026-10-17

Sound effects.

- **Bioma has sounds of its own**, synthesised for it (`tools/sounds`) and played through `pw-play`: nothing is loaded or held open between them.
- **Login:** a chord when the desktop first appears after logging in. Restarting the shell does not play it again.
- **Notifications:** two droplets when a notification appears. One whose sender brings its own sound (`sound-file`, `sound-name`) plays that instead, so the application stays recognisable; `suppress-sound` plays nothing.
- **Cells:** a bubble rising when a cell opens, a fourth lower when it closes — only when it was opened on purpose.
- **Alerts:** an alarm call when the processor, memory or graphics card passes 80%, or the battery falls under 20% on battery. Once, until the value has rested five minutes (`sounds.alert_gap`).
- **Settings → Sounds:** one volume for the effects and a switch for each event. A sound switched on plays once.
- `qs ipc call sounds play <login|notification|open|close|alert>` plays one.

## 1.0.0-beta.47 — 2026-10-16

Fixes from a bug-hunting pass over the scripts and services.

- **Login keyring:** with Bioma's greeter, the login password now unlocks gnome-keyring (`pam_gnome_keyring` is added to `/etc/pam.d/greetd` by `greeter-setup enable`, under a `# bioma:` mark, and removed again by `disable` or uninstalling). Without it GNOME's own dialog asked for the password again after every login.
- **Mod+Alt+B** no longer stops Bioma when Noctalia is not installed. Before, it left the session with no shell, and every later login too.
- **VPN import** works on non-English desktops: nmcli's translated answer made a working import look refused.
- **Network:** on a laptop with a dock, the connected wired port is the one shown.
- **Privacy:** a camera plugged in after login is seen.
- **Workspaces:** the wheel over another monitor's workspaces cell turns that monitor's workspaces.
- **Printers:** with CUPS installed but not running, the shell no longer retries every five seconds forever.
- **Dictation:** a recorder or paster that dies no longer leaves dictation stuck until a restart.
- **Calendar:** a redirect can no longer carry the sign-in to another domain or to plain http.
- **Alarm** on the hour rings; **proxy** changes close together are both applied; **downloads** folder created after login is watched; **reveal in folder** works with `#` or `?` in the name; app icons no longer borrowed from short labels; launching an app whose `Path=` is gone works.

## 1.0.0-beta.46 — 2026-10-15

- Settings → Session fits its panel on a machine with a battery: the power profile section no longer runs out of the capsule. The "If the lock fails" section is gone; it was not a setting.
- If a scale or a font ever makes the page taller than the panel, it scrolls instead of overflowing.

## 1.0.0-beta.45 — 2026-10-15

- Bioma now starts by itself at the first niri login after installing the package, and opens the setup. The package installs `/etc/xdg/autostart/bioma.desktop` (shown only in niri). Before this, nothing started it until `bioma -d` was run by hand.
- Starting niri from a TTY instead of a login manager runs no autostart entries: run `bioma -d` once inside niri; the setup adds a `spawn-at-startup` line for the next logins.
- `shell start` is safe to run twice at once (autostart and niri's line both fire at login): one shell starts.
- To keep Bioma from starting: copy the entry to `~/.config/autostart/` and add `Hidden=true`.

## 1.0.0-beta.44 — 2026-10-15

- Settings: one panel width and a taller panel; opens on Structure and comes back to the page left open last, on any screen; Structure presses work again when it opens first.
- Settings pages laid out across the panel: long Appearance sliders, Structure slots across the page with a MONITOR title and a hairline under the presets, Monitors controls clear of the area.
- Muted text only for secondary labels and unchosen options; buttons, titles and setting values are full text.
- The pointer slot is no longer offered in Structure (the engine keeps the anchor).
- Session: sleep after a time idle (Never by default, 15/30 min, 1/2 h).

## 1.0.0-beta.43 — 2026-10-15

**Setup hands the session over to Bioma's polkit agent.** polkit allows one agent per session, and an agent started at login — polkit-gnome from niri, a systemd user unit, an autostart entry — either holds the session or races Bioma's at every start. The SYSTEM step now names it and where it starts, with **Use Bioma's agent**, which turns it off where it starts (a niri line commented out under a note, a unit disabled, an autostart entry hidden; nothing deleted) and registers Bioma's at once, or **Keep** it, which switches Bioma's off.

**Microsoft calendars.** Outlook.com and Microsoft 365 accounts added to GNOME Online Accounts now list their calendars in the clock's + Calendar and show their events. Microsoft has no CalDAV, so they are read through Microsoft Graph with the sign-in GOA already holds.

## 1.0.0-beta.42 — 2026-10-15

**Bioma is the session's authentication agent.** When something asks for permission — mounting a disk, `pkexec`, a system service — a floating cell appears in the middle of the screen with the asking app's icon, polkit's message and the same password field as the lock screen. Enter answers; Escape, a press outside or Cancel says no at once. A session that already runs another agent keeps it (`polkit.agent` turns Bioma's off); Setup → System offers to switch.

**Drives.** A new conditional cell, there only while a removable drive is attached: a stick for each, and — while the kernel is still writing to one — the thread the bytes run along, so you know when it is not yet safe to pull. Opened, each drive has OPEN and EJECT; eject unmounts, waits for the writing, and powers it off, or says which file is still holding it.

**Colour picker.** The utility cell has a Colour tab: PICK uses niri's own crosshair and copies the hex, and the last two colours stay beside it to copy again. `capture colour` is a new IPC call, bound to Mod+Alt+C in the shipped keybinds.

**Sums in the launcher.** An expression or a conversion — `2^10`, `30 eur to usd`, `5 ft in cm`, or anything after `=` — is answered by qalc on the first row; Enter copies the result.

**Variable refresh per monitor.** Settings → Monitors has a second line for the chosen monitor: Off, On demand or Always, written into its `output` sections and offered only where niri says the monitor supports it. On demand warns while no window rule asks for it, and a Games switch puts Bioma's own rule for Steam and gamescope windows in place.

**Titles elide.** The window title and media cells now shorten their text instead of pushing their neighbours off the membrane.

New dependencies: `libqalculate`, `udisks2`.

## 1.0.0-beta.41 — 2026-10-14

**The battery indicator says the charger.** While charging, drops fall inside the vitals battery and melt into the level, as often as watts go in — one a second for every 20 W, the same language as the nucleus organism. Full with the charger in, a still bolt is cut out of the charge.

**A low battery no longer reads as empty.** The charge is now measured against the inside of the ring, as the memory's level is, so the first 15% is visible instead of hidden behind the ring.

Applies to the contracted vitals cell, its expanded pods and the vitals organism.

## 1.0.0-beta.40 — 2026-10-14

**niri's configuration is found where niri finds it.** If you start niri with `NIRI_CONFIG` pointing at a custom file, Bioma now reads window gaps and struts from that file too, as the setup and `bioma-install` already did.

The setup's NIRI step shortens the config path to `~` from your actual home, so homes outside `/home` (Silverblue, Bazzite, root) read short as well.

## 1.0.0-beta.39 — 2026-10-14

**Primary means the monitor you made primary.** A layout block on `primary` (the shipped presets, the base layout, organisms with no monitor named) used to land on whichever screen Quickshell listed first. It now lands on the output marked `focus-at-startup` in niri, the one Settings → Monitors → ROLE calls Primary, and falls back to the first screen only when none is marked. The first-run setup opens there and applies its presets there, and changing the primary moves those blocks live.

If your layout has blocks on `primary` and a different monitor is marked `focus-at-startup`, they move to that monitor after updating.

## 1.0.0-beta.38 — 2026-10-14

**Run the setup again whenever you like.** Settings → Structure now has a **SETUP** button at the right end of the PRESET row. It turns the panel back into the first-run walk-through, starting from Welcome, with the choices of the last run cleared.

Your saved presets are never touched. The Layout step only changes what is on screen, and asks first if the layout there is not saved under a name, so press SAVE AS before running it if you want to keep it.

## 1.0.0-beta.37 — 2026-10-13

**A first run that walks you through.** The first time Bioma starts on an account with no configuration, the settings cell opens as a setup. It uses the same capsules and thread as Settings, and each capsule's line says what you chose:

- **Welcome**: the logotype, and what the steps are for.
- **Layout**: one of three starting layouts, applied live behind the panel.
  - **Complete**: every cell, the dock, and a few organisms.
  - **Minimal**: workspaces, title, sound and connections.
  - **Empty**: settings and system only.
- **Look**: palette, wallpaper, and whether other applications wear the palette.
- **niri**: Bioma's keys, includes and autostart, with niri's verdict shown rather than printed.
- **Login**: Bioma's login screen, or the one the machine already has.
- **Conflicts**, only when found: another bar or notification daemon still starting with niri, stopped and taken out of startup in one press.
- **System**, only when something is missing: packages with the one command that installs them, and services to switch on.
- **Keys**: the seven to start with.

Escape means *later*; SKIP SETUP closes it for good. `qs ipc call setup open` brings it back.

**Installing no longer changes your login screen.** The greeter is set up only if you choose it in the setup, through pkexec. Uninstalling still restores greetd, and now also the login manager it replaced. After installing, start Bioma once with `bioma -d` from a terminal inside niri.

The three layouts also appear on the Structure page, after your own presets.

Also in this release: the clock's calendars from GNOME Online Accounts and from pasted iCalendar feeds, the agenda organism, monitors switched on and off from Settings → Monitors, and new keys reaching an existing binds file on upgrade.

New dependencies: `libsecret`, `polkit`.

## 1.0.0-beta.36 — 2026-10-11

The media band can now be drawn four ways, chosen from a dropdown on the Media row of Settings → Cells. The cell, its open capsule and the media organism all follow the choice (`sinestesia.effect`).

- **Bars**: the default, as before.
- **Plasma**: a drop for every band on the middle line, as large as the band is loud, all of them one body whose outline is the spectrum. The whole body stays inside the band.
- **Vesicles**: a drop for every band that divides as the band gets louder. Its two halves move apart across the middle line, as far as the band is loud.
- **Eardrum**: a membrane held at both ends, with the umbo at its centre. The lows move it as a whole in long, slow waves, the highs ripple it at the ends, and silent it is a taut, still line.

All four keep the band's stereo picture: the left channel on the left, the right channel on the right, the low frequencies meeting at the middle.

The README also has a section on the organisms, a catalogue of every cell, and photographs of the new ones.

## 1.0.0-beta.35 — 2026-10-11

- New emoji cell: asked for by its key (Mod+Alt+Period in the template), it comes up in the middle of the screen; on a membrane it is a glyph with the same panel. A field, the six skin tones, a grid of emoji ten to a row (RECENT, then the set by group) and the chosen one's name
- Search by Unicode name and CLDR's English keywords ("lol" finds 😂); whole words, shorter names and recent picks rank first
- Arrows move, Enter sends, Tab and Shift+Tab change the tone, Escape empties the field then closes. Sending pastes into the window that had the focus, as dictation does, and puts the clipboard back; with no window or no uinput the emoji is left on the clipboard
- Emoji 17.0 set (1914 emoji, 306 with tones) shipped in assets/emoji, generated by tools/emoji-data. New dependency: noto-fonts-emoji

## 1.0.0-beta.34 — 2026-10-10

- Every open cell can be driven from the keyboard: arrows move, Enter or Space act, Tab and Shift+Tab walk in reading order, Escape closes. Nothing is marked until a key is pressed, and the mark is the launcher's selection fill
- Left and Right change a value where there is one: sliders, segmented controls, the calendar month, the wallpaper carousel, timer and alarm, media seek; in tray menus they enter and leave submenus
- Delete removes the marked row (devices, layouts, clipboard entries, places, processes, presets, cells in a tissue); anything that asks first still asks, with the mark on Cancel/Keep
- Fields reached from the keyboard (Wi-Fi password, VPN and proxy forms, filters) take the keys even on a membrane; dropdown lists and pickers keep the arrows inside while open
- Still pointer-only: placing a monitor, reordering a tissue's cells, a wallpaper's star

## 1.0.0-beta.33 — 2026-10-09

- Launcher: on a top or bottom membrane it takes the keyboard when opened, so typing reaches the search field whether it was opened by click or by shortcut
- Settings → Appearance: a blur strength slider beside the blur switch. niri only accepts blur strength globally, so it writes `bioma-blur.kdl` and affects every surface niri blurs, windows included; step 5 is niri's default

## 1.0.0-beta.32 — 2026-10-09

- Settings → Structure: a new bottom membrane set to Fixed reserves its strip at once, instead of only after switching to Auto-hide and back
- Audio: in a floating tissue that is always visible it is the dial at rest; the capsule with figure and slider is only the invoked form

## 1.0.0-beta.31 — 2026-10-09

- The media organism's band moves at the display's rate again: a layer drawn only to be masked was hidden with `visible: false`, so the surface redrew only on the progress bar's one-second tick
- Lock: locking works again after an unlock on Quickshell 0.3.2
- Settings → Structure: the tissues of a membrane always share it whole — widening one narrows its neighbour
- Settings: Appearance now comes after Organisms

## 1.0.0-beta.30 — 2026-10-09

- Settings → Structure: layout presets — save the whole composition (membranes, floating tissues, organisms, every monitor) under a name, pick one from a dropdown, or start from an empty desktop
- Presets answer keys too: `ipc call presets apply <name>`, `save`, `create`, `list`, `current`
- Growth rings mark months, then years, when days are too thin to draw

## 1.0.0-beta.29 — 2026-10-08

- OSD: the keyboard layout, shown on change where no keyboard cell says it
- Growth rings organism counts the machine's age from its birth
- New organism: adipose, the disks as the cells that store (services/Storage)

## 1.0.0-beta.28 — 2026-10-07

### Organisms
- **Photoperiod** (2×1): the sky over the weather's city — the sun's arc and the moon's, the light left today, sunrise and sunset, the moon's phase. Worked out locally from the coordinates; no extra network.
- **Vacuole** (2×2): unread notifications as drops, one body per application, fused. Read when closed by you or by the app, or when the history is opened.
- **Sediment** (2×2): recently used files (`recently-used.xbel`) as strata, the newest on top, pressed thinner with age. DEPTH and NAMES in Settings.
- **Nucleus** (2×1, laptops): the battery as the cell's mass; drops come in while charging, it beats while discharging, both at a rate set by the watts.

### Cells
- **Privacy**: there only while the microphone, a camera or the screen is in use, and says which application. Microphone from PipeWire, cameras via inotify on `/dev/video*`, the screen from niri's screencasts.
- **Timer**: there while the timer runs — a ring that empties in real time. `ipc call timer start <minutes>` / `toggle` / `stop`, and *Timer: start or pause* in Keybinds.
- **Downloads**: there while a browser download grows in the downloads folder; a thread whose light runs as fast as the bytes come, with size and speed when opened.
- **Media** is the new name of the Sinestesia cell. Existing layouts and keybinds that say `sinestesia` keep working.
- **Notifications** can now be *always* visible: the bell at rest, the bell and its name when opened, unchanged when something arrives.
- New cells are in the default layout next to Media; add them to your own from Settings → Structure.

### Settings
- Adding a cell to a tissue works like adding an organism: the + opens a row of kinds under the tissue's cells, below a dashed rule. Kinds that do not fit say NO ROOM.

### Fixes
- Media organism and cell: the timeline no longer disappears a few seconds after playing in Firefox/Zen (they drop the track length from MPRIS while playing; the last known length is now kept).
- Notifications: the first notification after start no longer arrives as an empty pill in the always form.

## 1.0.0-beta.27 — 2026-10-06

### Organisms
- **Templates**: every organism has a size in grid units, so they fall into tidy clusters. Clock, weather and cytoplasm 2×1; media, calendar and growth rings 2×2; lava lamp and osmosis 1×2; the note 2×1, 2×2 or 2×3 by its height; vitals a row (3×1 with a battery) or a 2×2 square.
- **Grid in Arrange mode**: organisms snap to a grid whose module is one unit plus the gap. The scroll wheel divides it into 1, 2, 4 or 8 squares, and edges always land on whole squares. The squares an organism will cover light up while dragging; it slides onto them when released.
- Positions are written as `col`/`row` on the grid and shown on each organism while arranging. Existing `x`/`y` positions still load and move to the nearest grid point.

## 1.0.0-beta.26 — 2026-10-06

### New organism
- **Osmosis**: network traffic as water crossing a membrane. Downloads bud off the membrane and fall into the pool, uploads rise from the pool into the membrane, as often as bytes cross each way (log scale, from 4 KB/s). Still when the link is quiet. IN and OUT rates shown.

### Vitals
- The battery shows the time left instead of "discharging", and the time until full while charging (`FULL 1 H 05 M`).

## 1.0.0-beta.25 — 2026-10-06

### Theme
- GTK 3 or GTK 4 can now be switched on alone in App templates. Before, switching on just one failed with "bioma.css not found" for the other, and Nautilus kept its old colours.
- Open GTK 4 windows (Nautilus) follow a new palette in the same mode without being reopened.

## 1.0.0-beta.24 — 2026-10-05

### New organisms
- **Lava lamp**: metaballs heated by the CPU temperature. Still when cool, rising higher and faster as it warms. Colour by state or theme.
- **Cytoplasm**: running applications as cells pressed together. Size is memory, the lobes are processes, rotation is CPU. Optional names.
- **Growth rings**: one ring per day of active time, today's ring growing live. 30, 90 or 365 days.

### Theme
- Bioma's own cursors and icon themes, drawn in the palette.
- A fresh install switches to them on its first start, once.
- The icons, base and cursor controls now line up with the rest of the panel.

### Packaging
- New dependency: `librsvg` (cursor rendering).

## 1.0.0-beta.23 — 2026-10-05

**Organisms you can always place**

- **Blank forms while arranging** — an organism with nothing to show (media with nothing playing, a note without a readable file) now comes up in arrange mode as its own empty panel, saying what is missing, so it can be dragged into place. Leaving the mode, it goes quiet again.
- **Weather is always there** — without a fresh reading it is blank: no figures, the glyph unlit, and its hours well says why, or where to set the city: *Settings → Organisms → Weather → City*.

🤖 Generated with [Claude Code](https://claude.com/claude-code)

## 1.0.0-beta.22 — 2026-10-04

**Organisms** — read-only surfaces on the desktop, under the windows, in the part of the screen the membranes leave free. They speak at rest, hang from nothing and take no input; each is a glass panel with the rim, born by growing from its own centre.

- **Clock** — the time, the clock cell's face beside it, the date in words.
- **Media** — the cover as the surface, edge to edge, with a 48-bar visualiser rising out of it; present while a track is playing or paused.
- **Vitals** — the cell's rings and rhythms in one panel, each figure in its state's light; a row or a 2 × 2 square.
- **Calendar** — this month, read-only.
- **Weather** — from Open-Meteo, for the city set in Settings; now and the next five hours. Eight new weather glyphs.
- **Note** — a Markdown file, read and never written, watched for changes: headings, tasks as rings and lit discs, items, quotes, code. Longer than its height, it fades at the foot and says how many lines are not shown.
- **Arranging** — `qs ipc call organisms arrange`, or Settings → Organisms → Arrange, lifts them above the windows to be dragged, snapped to edges, centre lines and each other, across monitors.
- **Settings → Organisms** — a category of its own: one well per monitor, add with the dashed chip, remove with the cross, and every option under the organism's chip.

Also: the Sinestesia capture is held by everything that draws it (two membranes' cells no longer switch each other off). New dependency: `curl`.

🤖 Generated with [Claude Code](https://claude.com/claude-code)

## 1.0.0-beta.21 — 2026-10-04

- The launcher finds files: from the third letter, files and folders in the home whose names hold the words typed arrive under the applications, set apart by a FILES label. Enter opens one with its default application; Ctrl+Enter or Ctrl+click shows it selected in the file manager.
- No index: `fd` walks the home on each settled query (about 50 ms), skipping hidden and git-ignored paths. An `~/.fdignore` tunes what is searched.
- The files land after the applications and never move the first result: two letters and Enter still launch.
- New dependencies: `fd`, `xdg-utils`.

🤖 Generated with [Claude Code](https://claude.com/claude-code)

## 1.0.0-beta.20 — 2026-10-02

- A floating tissue anchored to the top or the bottom never takes a membrane's place. Without margins of its own it sits past the membrane's strip, whether that membrane is there, hidden, or not declared at all: a bottom-left notification on a screen with no bottom membrane no longer sits where a cell on the left of one would.
- That strip follows the density: measured at the step the membranes run at, so compact, normal and comfortable each move the tissue with them (bottom-left notification: 61, 70 and 78 px from the edge).
- The density setting now scales the floating tissues too, so notifications and the launcher grow and shrink with the rest of the shell.

🤖 Generated with [Claude Code](https://claude.com/claude-code)

## 1.0.0-beta.19 — 2026-10-02

- Installing the package makes Bioma the login screen. post_install makes the greeter's copy for the user who installed it, keeps greetd's configuration as `/etc/greetd/config.toml.before-bioma`, points greetd at `/usr/share/bioma/scripts/greeter-session`, and enables greetd when no other login manager is enabled (another one is left in place and named, with the line that switches). It takes effect at the next boot; nothing is restarted. Upgrades leave the greeter alone.
- While there is no copy to run, the greeter falls back to greetd's agreety, so the login screen is never empty. `greetd-agreety` is a new dependency.
- Removing the package restores greetd's configuration and deletes the copy.
- The package is the whole shell: everything Bioma draws or runs is now a dependency. Only dictation (its model is 547 MB) and the Business Network Wizard stay optional. `bioma-install` names system services that are not enabled, with the command that enables them.

🤖 Generated with [Claude Code](https://claude.com/claude-code)

## 1.0.0-beta.18 — 2026-10-02

- Membranes declare their blur again once niri's overview settles (`timing.overview_settle`, 800 ms): niri 26.04 kept the old blur when a region shrank during the overview's own animation, leaving the window title's glass on the backdrop.
- The full-screen catcher asks for a frame whenever its holes change, so a mask rebuilt while it was mapping is no longer lost.
- A cell's configured minimum width takes the density step.

🤖 Generated with [Claude Code](https://claude.com/claude-code)

## 1.0.0-beta.17 — 2026-10-02

- Workspaces: an unnamed workspace's pill fits its number; the configured minimum now applies to names only.

🤖 Generated with [Claude Code](https://claude.com/claude-code)

## 1.0.0-beta.16 — 2026-10-02

- System cell: power profile selector (saver, balanced, performance), shown when power-profiles-daemon or tuned-ppd answers.
- On a laptop the profile can follow the plug: Settings → Session → Power profile (`power.on_battery`, `power.on_mains`).
- Vitals with a battery open as the 2 × 2 matrix of vertical capsules the design specifies; the fourth pod is connected again.

🤖 Generated with [Claude Code](https://claude.com/claude-code)

## 1.0.0-beta.15 — 2026-10-01

- Business Network Wizard (AUR `business-network-wizard`) is a new optional dependency: when it is installed, the connectivity cell's proxy well offers a COMPANY NETWORK pill that opens it. Installing or removing it shows or hides the pill without restarting the shell.

## 1.0.0-beta.14 — 2026-09-30

- The wallpaper folder is chosen in a folder picker from the theme cell (needs `zenity`, now an optional dependency).
- A dropdown list closes back into the dropdown that opened it; its rows no longer hang out past the capsule while it shrinks.
- A dropdown list is glass over the capsules under it: what it covers is blurred, and it no longer lets hover or clicks through to the controls beneath.

## 1.0.0-beta.13 — 2026-09-29

- No bright thread round the corners on light wallpapers. The shadow was cut exactly along each surface, and on a curve the unshaded desktop showed through between it and the rim; it now runs on under the rim.
- The cell picker in the structure settings says when every cell is already on the monitor, instead of showing an empty capsule.

## 1.0.0-beta.12 — 2026-09-29

- Outlines are never thinner than two physical pixels. At one pixel a curved rim on a scale-1 screen faded in and out along its radius and vanished on light wallpapers; from scale 2 up nothing changes.
- niri's focus ring is two pixels wide, like the cells' rim.

## 1.0.0-beta.11 — 2026-09-29

- The launcher's search field has room above it: the panel's inset is now on the top as well as the sides and the bottom, as in the vitals process search.
- Floating panels no longer show a pale outline. Their shadow was cut along the tissue rather than the cell, leaving a two-pixel ring of unshaded desktop round the launcher.

## 1.0.0-beta.10 — 2026-09-29

- Every Bioma surface blurs what is really underneath it. Floating tissues and the OSD used niri's default xray and blurred the wallpaper, while panels on a membrane blurred the windows under them; one `xray false` rule now covers all three.
- xray is not offered as a setting: on niri 26.04 it paints the backdrop over the whole layer surface, and a membrane's surface is as tall as the screen. `appearance.xray`, which had no effect, is gone from the configuration.

After updating, niri reads the new rule from `/usr/share/bioma/config/niri/bioma.kdl` on its next config reload.

## 1.0.0-beta.9 — 2026-09-29

- Panels show the desktop through them as their opacity says. The shadow of opened panels, floating tissues and the OSD was drawn under their translucent fill and darkened the inside (black at 45–60 %); it is now drawn only outside the shape, as the design's box-shadow is. Floating tissues no longer draw a band under their cells.

## 1.0.0-beta.8 — 2026-09-29

- Sinestesia appears on a pro-audio interface. Quickshell's peak monitor cannot read a sink whose channels are AUX, and read zero; `sinestesia-bands --peak` measures the signal there instead.
- Settings: the category capsules carry a glyph and a line saying what is inside.
- Settings, Session: three wells, each saying what the current choice does, and what takes over if the lock screen fails.
- Dictation: the stream's opening click no longer makes the level jump at the start.

## 1.0.0-beta.7 — 2026-09-29

- **Dictation**, in the utility cell: the Text tab's middle button, or Mod+Alt+D. whisper.cpp transcribes locally, on the GPU through Vulkan when there is one, and the text is pasted into the focused window. The package brings the engine, the model (large-v3-turbo q5_0, from the AUR) and a udev rule giving the seat's user /dev/uinput for the paste. See the README's Dictation section for what that access means.
- Recording counters hold their width: Orbitron has no tabular figures, and the pill changed width every second.
- Settings, Structure: a tissue is called a tissue, not a band.
- README: Flatpak notifications need the portal's gtk backend under niri.

## 1.0.0-beta.6 — 2026-09-29

- The focused window now casts the shadow of an invoked cell. Inactive windows lie flat.
- A notification closed by its sender no longer brings the cell back empty when the next one arrives.
- A notification with only a body shows the body's first line.

## 1.0.0-beta.5 — 2026-09-28

```sh
paru -Syu bioma-shell
/usr/share/bioma/scripts/shell restart
```

### Fixed

- **Applications start at normal priority.** Everything the launcher and the dock started was a child of the shell and inherited its scheduling. On CachyOS the ananicy rules renice any process named `qs` to 10, so applications started from Bioma ran at nice 10 too. Audio work in Ardour was affected, for example. Applications now start as their own systemd user service (`app-bioma-<id>-….service`), at their normal priority and in their own cgroup. Without a systemd user manager, they start directly as before.
- **Applications get the session's Qt platform theme.** Bioma sets `xdgdesktopportal` for its own file picker, and every application it started inherited that setting. They now get the session's theme, `qt6ct` for example.
- **No stray watchers after a restart.** When the shell was killed rather than quit, it left its clipboard watcher, `nmcli monitor` and the printer monitor running. Each copy then went through every stray clipboard watcher. These processes now exit with the shell.
- **Settings closes towards its cell.** With the cell at the end of an edge, the expansion used to close away from the cell. It now grows out of the cell's thread and closes back into it.

### New

- **A launcher at the head of the dock**, optional (`dock.launcher`, off by default, switched on in Settings → Cells). It uses the shell's own glyph and does the same as Mod+Space.
- **Dock icons centred to the pixel**, with the first and last icons concentric with the capsule's ends.

### Packaging

- `util-linux` is now a dependency (for `setpriv`).

## 1.0.0-beta.4 — 2026-09-28

A fix release for beta.3. **If you installed beta.3, update.** In beta.3 the settings' categories and the theme grid stopped responding to the pointer.

```sh
paru -Syu bioma-shell
/usr/share/bioma/scripts/shell restart
```

### Fixed

- **The settings cell answers again.** The halo added in beta.3 sat inside each tissue, and while it was there no panel on that membrane received the pointer, even where the halo was switched off. Clicks went to the window underneath. The halo is now drawn beside the tissues and looks the same.
- **Cells opened by their key on an auto-hiding membrane can be clicked.** The membrane stayed hidden, so only its 2 px edge took clicks, and presses on the open panel went to the window underneath. An open cell now brings its membrane out, and the membrane leaves again when the cell closes.

## 1.0.0-beta.3 — 2026-09-28

A small beta on top of beta.2.

### Install or update

```sh
paru -S bioma-shell        # or yay
bioma-install --autostart  # once per user, on a first install
```

After an update, `/usr/share/bioma/scripts/shell restart` starts the new version.

### What is new since beta.2

- **Halos on membranes that lie over the windows.** An auto-hiding membrane, or a fixed one that does not reserve space, covers the windows. Each of its tissues now has a soft halo in the palette's background while it is out, so its cells stay readable against a busy window. The window is left clean everywhere else. `scrim.opacity` and `scrim.reach` set its strength and extent.
- **Favourite wallpapers.** A star in the corner of each picture in the theme cell's grid marks a favourite. Favourites come first in the grid and in the carousel, and the grid keeps its scroll position when you mark one.

## 1.0.0-beta.2 — 2026-09-28

The second beta of **Bioma**, a Wayland desktop shell for niri, built with Quickshell. It is the first one on the AUR.

### Install

```sh
paru -S bioma-shell        # or yay
bioma-install --autostart
```

The package puts Bioma in `/usr/share/bioma` and builds the spectrum tool for Sinestesia. `bioma-install` writes the keys next to niri's `config.kdl` and includes Bioma's niri files, once per user. If you are coming from a clone, it points the includes, the autostart line and the keys at the package, and keeps your keys as they are. After an update, `/usr/share/bioma/scripts/shell restart` starts the new version.

### What is new since beta.1

**The lock screen and the greeter.** Bioma has its own lock screen, a separate process with a hyprlock or swaylock fallback. It also has its own greetd greeter, which is kept in step with the desktop: wallpaper and span, palette, appearance, keyboard layout, cursor and avatar.

**Layout.**
- The Structure page moves a tissue with **MOVE**, or copies it to another monitor with **COPY**, onto any free band or floating anchor.
- A floating tissue anchored to an edge now sits just past that edge's membrane, not over it.

**Theme.**
- Bioma ships its own wallpapers: the forest, and *Tissue* in dark and paper versions.
- The wallpaper picker has a scrolling grid beside the carousel.
- niri's focus ring is a gradient, lit like a cell's rim.
- On a first start the palette reaches niri alone. The other applications are switched on under APPS.

**Cells.**
- Printers in the connectivity cell.
- The Wi-Fi signal shown in its glyph.
- Alt+Print for the focused window, and Shift+Print to stop a recording.
- A clock dial that fills with the hour, with a second hand that moves instead of ticking.
- Notifications that count their time down and leave whole.
- An empty dock that says how to fill it.
- Touch input: a long press acts as the right button.

**Fixes.**
- A closing cell no longer lets its neighbours slide over it.
- A band that stays keeps its cells when another band is removed, so an open settings cell no longer closes.
- The floating System cell's capsule sits under its thread.
- A floating launcher opens where it is anchored.
- No binding loop in the tray menu.
- Matugen no longer reports its own stop as a failure.
- The scripts work when started through a symlink.
- `qt6-5compat` is now listed as required.

The full list is in the commits since `v1.0.0-beta.1`.

## 1.0.0-beta.1 — 2026-09-23

The first beta of **Bioma**, a Wayland desktop shell for niri, built with Quickshell. It is not a bar. It is a set of independent surfaces that appear when they have something to say and go quiet when nothing is happening.

![The desktop at rest](https://raw.githubusercontent.com/AkusenArcade/Bioma/v1.0.0-beta.1/docs/media/at-rest.webp)

### What is in it

**The layout engine.** Each edge of a monitor is a membrane that carries tissues, and each tissue carries cells. Floating tissues sit at a corner, in the middle, or at the pointer. A cell is on screen always or only when it has something to say, and every cell answers a key: it opens where it is placed, or floating when it is placed nowhere.

**Eighteen cells:**

| Cell | What it does |
|---|---|
| Clock | Other time zones, a month calendar, a timer and an alarm |
| Workspaces | The workspaces and their windows |
| Window title | The focused window's title |
| Vitals | CPU, memory and GPU, with the tasks using them |
| Sinestesia | Audio made visible |
| Audio | Outputs, inputs, per-application volume |
| Connectivity | Wi-Fi, Bluetooth search and pairing, VPN profiles (`.ovpn` import), proxies that follow the network |
| Tray | The system tray |
| Theme | Wallpaper carousel and palette (Bioma's own or computed by matugen); icon theme, cursor, and templates that carry the palette to niri, GTK, Qt, the terminals and more |
| Utility | Screenshots, regions, text recognition, recording |
| Recording | Elapsed recording time, and the control to stop it |
| System | The account, the machine, and the ways to leave |
| Dock | Pinned applications and open windows |
| Notifications | Notifications and their history, with do-not-disturb |
| Launcher | Applications |
| Clipboard | Bioma's own clipboard history (sensitive entries are never kept) |
| Keyboard | Layouts: switch, add and remove |
| Settings | Appearance, structure (which cell goes where, per monitor), cells, monitors, keybinds |

**Beyond the cells:**
- On-screen display for volume and brightness where no cell shows them.
- The wallpaper, blurred, behind niri's overview.
- The palette applied to niri's borders and to window corners that follow the shell's radius.

### Install

Requirements: **niri 26.04+** and **Quickshell 0.3.1**, plus a few programs that the installer checks for.

```sh
git clone https://github.com/AkusenArcade/Bioma.git
cd Bioma
scripts/install --autostart
scripts/shell bioma
```

The installer writes Bioma's keys next to your niri `config.kdl`, adds the includes, and validates the result with niri, restoring your config if niri refuses it. The keys are under `Mod+Alt`, clear of niri's own defaults. `Mod+Space` is the launcher and `Mod+Alt+S` is settings. `Print` takes a screenshot of a region, and `Mod+Print` one of the whole monitor. See the [README](https://github.com/AkusenArcade/Bioma#install) for the rest.

### Known limitations

- **No lock screen.** The System cell's Lock runs `loginctl lock-session`, which needs a locker such as hyprlock or swaylock.
- **One notification owner per session.** Bioma cannot run beside another shell that shows notifications. `scripts/shell` switches between them.
- **Not yet verified on real hardware:**
  - pairing a real Bluetooth device;
  - a VPN that actually connects;
  - a proxy switched on by a Wi-Fi network;
  - the conditions of the tray and connectivity cells.
- **Screen zoom** waits for niri to ship compositor zoom ([niri#3246](https://github.com/niri-wm/niri/pull/3246)).
- **Tested on Arch Linux (CachyOS)** with two monitors at scale 1. Fractional scaling has not been tried.

Bug reports are welcome.
