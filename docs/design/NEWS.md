# Bioma — what's new

*2026-12-08, at Akusen's request: after every update, what the new version brings. Built the same
day: `CHANGELOG.md`, `genoma/services/news.luau`, `genoma/cells/news_release.luau`,
`genoma/core/markdown.luau` (the note organism's reader, shared).*

An update used to change the desktop under its user with nothing said: the release notes were on
GitHub, where nobody looks after `yay -Syu`. Now the shell says it once, itself, after it restarts
on the new version. Read it with `SETUP.md`, whose shape it takes.

---

## What it is

**The news is the settings cell in another form**, as the setup is (`SETUP.md`, "Why the settings
cell"): the releases where the categories stand, each one's notes on the page, and a thread from
the chosen one. It grows from the settings cell and goes back into it. A window or a toast of its
own would appear from nowhere, and a notification would hold three lines of what needs a page.

- It **opens by itself** once the shell has settled (`Timing.settle`) after a start on a version
  other than the one last shown, in the settings cell of the primary monitor. Since beta.71 the
  shell restarts itself when pacman is done (`services/upgrade.luau`), so an update is followed
  by its notes without anything asked.
- **Once per version.** `news.seen` in the override is written as it opens, so Escape, a press
  outside, CLOSE or a restart halfway all mean the same: read. It is never asked again for that
  version.
- **A first start shows nothing.** An account with no override file, or with the setup pending,
  has the setup to say what Bioma is; it takes the running version as seen.
- **The setup comes first.** While the setup is shown, the news waits for the next start.
- Afterwards it is opened on purpose: **READ** on Settings → About turns the panel there into
  the news, the newest releases, and its CLOSE becomes **BACK**, which returns to About.
  `scripts/ipc news open [output]` opens it from outside; `news go <version>`, `news close` and
  `news state` exist for keys and tests.

## Shape

As `CELLS.md` §12 Settings, with three differences:

- **The column holds releases, newest first**: every version since the one last shown, at most
  six (an account that skipped more reads them on GitHub). An account from before the notes
  existed sees only the running version. Each capsule has the `download` glyph, the pre-release
  in Orbitron (`BETA.86`) and, in IBM Plex Serif, the version it belongs to and its date
  (`1.0.0 · 7 December 2026`). The newest is chosen when it opens.
- **The page is the release's section of `CHANGELOG.md`, as it reads.** What comes before its
  first heading sits in a well under the version, with the date at the well's right; then a well
  for each `###` heading (NEW, FIXED, GROUNDWORK…), in order, its label in the wells' own
  technical voice. Paragraphs and lists are the human voice at the secondary size, bold and
  italic as written; code is the technical voice, as in the note organism; a quote is muted
  italic behind a hairline. A long release scrolls in the fixed page and fades at its foot, as
  every settings page does.
- **The panel ends in a footer**: **EVERY RELEASE** on the left in Orbitron 11 (the releases
  page on GitHub, through `xdg-open`), **CLOSE** (filled primary) on the right. There is no NEXT:
  the capsules are the way through, and Up and Down move between them.

## The notes

`CHANGELOG.md` at the top of the tree, shipped in `/usr/share/bioma`. One section per release,
newest first: `## <version> — <YYYY-MM-DD>`, then `###` headings, paragraphs and `-` lists, with
`**bold**`, `*italic*`, `` `code` `` and `[links](url)` (drawn as their words). **The first section
is the version the shell runs**: there is no other version number at runtime.

At each release the section is written **before the tag**, and the release's body on GitHub is a
copy of it. The sections up to 1.0.0-beta.86 were taken from the GitHub releases on 2026-12-08,
their headings set to `###`.
