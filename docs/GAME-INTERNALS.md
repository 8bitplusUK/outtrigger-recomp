# Outtrigger -- game internals

Facts about the game, measured by this port, with how each was found.

## Input (2026-12-09)

Outtrigger polls every Maple port each frame (Device Request to 0x20/0x60/0xA0/0xE0) and reads
whatever answers: with `--kbm` it issues Get Condition to the pad (A), the mouse (B) and the
keyboard (C) every frame (17931 = 3 x 5977 condition reads over 6000 frames). The owner confirmed
mouse aim and keyboard movement work in menus and missions with those ports.

## Widescreen (2026-12-13)

| Fact | Value | Source |
|---|---|---|
| Projection horizontal scale | `0x8C83E284`, float 320.0 at 4:3; written once at boot (frame 20) and never again | Flycast `core/cheats.cpp` (MK-51102 writes 240.0 = 16:9); logged per vblank in this port |
| Formula | 320 x (4/3) / aspect: 16:10 266.7, 16:9 240, 21:9 182.9 | |
| 2D overlay depths | every HUD/2D piece is a sprite at 1/w 33.3, 50, 66.7 or 100; 3D never above ~5 | `--dump-ta` in Arcade mission gameplay and the 3D attract demo |
| Lone HUD depth | the life gauge's red damage bar sprite is alone at 1/w 66.7 (shared-depth test misses it) | same dump, 4:3 |

Port code: `src/outtrigger.cpp` `apply_widescreen` (writes only while the address holds 320 or its
own last value), `hud.enabled`, `hud.overlay_z = 20`, `max_aspect = 21:9`, `fixed_aspects`.
Tried and rejected: `hud.polygons = true` stretched the title logo and did not catch the red bar.
