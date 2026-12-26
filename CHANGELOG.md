# Changelog

## 1.1.2 Linux (2026-12-23)

The first Linux version: the same game as 1.1.2, nothing changes on Windows. Notes:
[docs/releases/1.1.2-linux.md](docs/releases/1.1.2-linux.md).

- `install.sh` / `update.sh`: first-run recompile and updater for Linux, the same steps as
  `install.ps1` / `update.ps1` (apt/dnf/pacman packages; pinned SDL3 built static, FreeType,
  RmlUi, asio; prebuilt SPIR-V; disc check; source-hash stamps; `Outtrigger/outtrigger`, menu
  entry, optional desktop shortcut). `installer/install_helper.py` does the downloads, stamps and
  settings.
- dreamcomp on Linux: update check through `curl`, Update now opens `update.sh` in a terminal,
  Restart, `last-session.log` when started from the desktop, menu texts name `update.sh`.
- Renderer threads use host floating-point rounding (`fenv::HostScope`): on Linux they inherited
  the guest's round-toward-zero mode, which broke mirrored textures in llvmpipe.
- Linux build fixes (headless and windowed builds).

## 1.1.2 (2026-12-15)

Notes: [docs/releases/1.1.2.md](docs/releases/1.1.2.md).

- Online play help: README "Can't log on?" (Windows Firewall / antivirus firewall on a PC's first
  online session) and why the LOGIN screen's server name `kage-bootstrap.dreamcast.com` is right;
  the menu's Online tab says the same. Three-PC test added to "What was tested".
- Widescreen: the Network Battle screens (CONFIRM CONNECTION, LOGIN, LOBBY...) no longer slide
  their titles off the tabs and their lines and highlight bars off the panels; at 16:10, 16:9 and
  21:9 they keep their 4:3 layout, centred (a HUD override that applies only while those screens'
  text is drawn; dreamcomp's new `if=` override condition). Everything else unchanged.
- Attract movie: the whole picture shows again at every aspect ratio. Only its left 62.5 % was
  drawn, stretched across the screen. Stride textures now keep their TSP width and use
  TEXT_CONTROL's stride as the row pitch (dreamcomp engine fix, corrects the 1.0 change).
- Two more game routines translated (seen in the owner's session; they ran interpreted before).
- Start menu: only Start Game, Settings and Quit (Controls and Mods are in Settings); the new
  "Outtrigger: Recompiled" logo replaces the title text there and in the settings header; the red
  "Outtrigger" wordmark at the bottom left of Settings is gone.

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
