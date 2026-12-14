# Changelog

## 1.1.1 (2026-12-14)

Fix for updating. Notes: [docs/releases/1.1.1.md](docs/releases/1.1.1.md).

- An update could leave changed files uncompiled: the release zip's file dates are older than the
  previous build, so the build skipped them. Updating from 1.0.x to 1.1.0 kept the 1.0.x menu (no
  Online tab). The installer now keeps a SHA-256 list of the files each build was made from and
  rebuilds whatever changed; installs without that list rebuild everything once.

## 1.1.0 (2026-12-14)

Online play. Notes: [docs/releases/1.1.0.md](docs/releases/1.1.0.md).

- Network Battle on the Dreamcast Live servers through an emulated Broadband Adapter (Flycast's
  adapter model, network gateway and picoTCP), switched on in the menu's new Online tab (off by
  default).
- The in-game menu stays closed during online sessions.
- The installer also downloads asio (pinned, SHA-256 checked).

## 1.0.1 (2026-12-14)

Fixes only; the first update delivered through the game's update check. Notes:
[docs/releases/1.0.1.md](docs/releases/1.0.1.md).

- Settings menu: the 8BITPLUS logo under the Build card is no longer squashed.

## 1.0.0 (2026-12-13)

First release. Notes: [docs/releases/1.0.0.md](docs/releases/1.0.0.md).

- Native Windows port of Outtrigger (Dreamcast, USA MK-51102 V1.003) on dreamcomp; your own disc required.
- 60 Hz play with music and effects; Dreamcast mouse and keyboard; controllers.
- Widescreen 4:3 / 16:10 / 16:9 / 21:9 with HUD correction; resolution up to 8x; fullscreen by default.
- Attract movie fixed and kept 4:3 with decorated side panels.
- "Console Light" menu on F1 (pauses the game), start-up hint, Restart.
- First-run install from your own disc (install.cmd); update check at start, Update now / update.cmd rebuild the latest release.
- Mouse and keyboard on by default; no console window when double-clicked (last-session.log).
