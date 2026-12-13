# Outtrigger: native Windows recompilation

Brought to you by **8bitplus** ([www.8bitplus.co.uk](https://www.8bitplus.co.uk)).

**Version 1.0.0**: see [CHANGELOG.md](CHANGELOG.md) and [the release notes](docs/releases/1.0.0.md).

A static recompilation of the Sega Dreamcast game *Outtrigger* (USA, MK-51102) to a native
Windows program, built with [dreamcomp](dreamcomp/README.md) on
[dream-recomp](https://github.com/phobos665/dream-recomp). The game's SH-4 machine code is
translated into C++. The console's hardware is emulated: the PowerVR2 graphics run on Vulkan, and
the AICA sound chip is emulated too.

**This repository contains no game data.** You need your own copy of the disc, dumped to a
`.gdi` image. The installer reads the game's program from that image and compiles it on your
machine. Nothing from the disc leaves your computer or goes into this repository.

## Features

- Plays at the original 60 Hz, with music and sound effects.
- Dreamcast mouse and keyboard, from your PC's own: the game supports both natively. Game
  controllers work too.
- Widescreen at 4:3, 16:10, 16:9 or 21:9 (16:9 by default), with the HUD kept in proportion.
  The resolution goes up to 8x the console's.
- Opens fullscreen. **F1** opens the menu and pauses the game: display, audio, controls, restart
  and quit.

## Requirements

- Windows 10 or 11, 64-bit.
- A GPU with a Vulkan driver (any recent NVIDIA, AMD or Intel GPU).
- Your *Outtrigger* disc image: **USA release, MK-51102 (V1.003), `.gdi` format**. The installer
  checks the game program on the disc and refuses other versions, because the recompilation
  settings are specific to this exact program.
- The build tools below. The installer offers to install any that are missing, with `winget`.
  They are needed only to build the game, not to play it.
  - **Visual Studio Build Tools** with "Desktop development with C++": a one-time download of
    several GB from Microsoft.
  - **LLVM** (the clang compiler).
  - **CMake** and **Ninja**. These normally come with the Build Tools.
- About 3 GB of free disk space for the build, and 10 to 30 minutes of compiling.

## Install

1. Download this repository (**Code → Download ZIP**, or the release's source zip) and extract it
   to a folder of your choice, for example `C:\Games\Outtrigger Recomp`.
2. **Copy your disc image into that same folder**, next to `install.cmd`: the `.gdi` file
   *and all the track files it lists* (`.bin` and `.raw`). A `.gdi` is only a small index; the
   game is in the track files, and they must stay together.

   ```
   Outtrigger Recomp\
     install.cmd
     install.ps1
     README.md
     dreamcomp\
     ...
     outtrigger.gdi        <- your disc image
     track01.bin           <- ...and its track files
     track02.raw
     track03.bin
   ```
3. Double-click **`install.cmd`**. It finds the `.gdi` in the folder by itself. If there is
   none, or more than one, it asks you to choose.
4. Wait for it to finish. It shows a progress bar and the elapsed time.

The installer:

1. checks the build tools and offers to install any that are missing;
2. downloads the helper libraries it compiles with: Python (to read the disc), SDL3, the Vulkan
   headers, FreeType and RmlUi. Each one is checked against a fixed SHA-256;
3. checks that the disc is the USA release, and verifies the game program's SHA-1;
4. recompiles the game;
5. puts the finished game in the **`Outtrigger`** folder, as `Outtrigger.exe`. Then it offers to
   put a shortcut on the desktop.

Logs of each step are kept in `install-logs\`. Include them if you report a problem.

Option: `install.cmd -Gdi "D:\path\game.gdi"` uses a disc image somewhere else.

Keep the disc image where it is after installing, because the game reads stage data and music
from it while it runs. If you move it, run `install.cmd` again (or choose it in the menu).

## Play

Double-click **`Outtrigger\Outtrigger.exe`**, or the desktop shortcut.

- **F1**: menu (the game pauses). **F2**: HUD layout editor.
- Mouse aims, the keyboard moves: the game's own Dreamcast mouse and keyboard controls.
- Settings, the memory card and a log of the last session (`last-session.log`) are in
  `%APPDATA%\dreamcomp\outtrigger\`.

## Updates

When the game starts it asks GitHub once whether a newer release exists. That is the only
time it goes online. If there is one, the start-up message says so, and the menu (**F1**) shows
it on the Updates card.

- **Update now** (on the card) closes the game and opens the updater window. The updater
  downloads the new release's source, compiles it from your disc the same way as the first
  install, and starts the game again. Only what changed is recompiled.
- Or close the game and double-click **`update.cmd`** in this folder.
- Your disc image, memory card and settings are kept. If the new version does not build, the
  game you had stays in `Outtrigger\` and still works.
- **Check at start: Off** on the Updates card stops the automatic check. **Check for updates**
  still checks when you press it.

## Credits

- [dreamcomp](dreamcomp/README.md) by Daniel Gomes Vieira: the port framework, launcher and menu.
- [dream-recomp](https://github.com/phobos665/dream-recomp) by phobos665: the SH-4 to C++
  translator and emulated Dreamcast hardware, with portions of Flycast (flyinghead and
  contributors).
- Menu design ("Console Light") and 8BITPLUS logo: 8BITPLUS.
- Fonts: Poppins, Inter and PromptFont (SIL Open Font License 1.1). Interface: RmlUi (MIT),
  FreeType, SDL3 (zlib). Full list: [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

## Licence

GPL-2.0 (`LICENSE`), like dream-recomp.

*Outtrigger* is © SEGA. This project is not affiliated with or endorsed by SEGA, and it does
not distribute any part of the game.
