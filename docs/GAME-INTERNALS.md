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

### Network Battle screens (1.1.2, 2026-12-15)

| Fact | Value | Source |
|---|---|---|
| Dialog build | each dialog (CONFIRM CONNECTION, DHCP ERROR, LOGIN, ENTRANCE, LOBBY, NO ROOM...) is untextured flat type-4 polygons (frame, tab, panel, rules) + title sprites TCW `0x40063900` + text sprites TCW `0x5006fc00`, one depth per dialog (1/w 0.45-0.52) | `--dump-ta` on LOBBY (local kage-server), Shift+F2 list on CONFIRM / DHCP ERROR (`--bba-offline`) |
| Shared textures | `0x40063900` (orange font) also on Device Select, Settings, the header clock; untextured polygons on the main menu; `0x5006fc00` seen only on the network screens (not main menu, settings, course select, briefing, missions) | Shift+F2 lists, 16:9 |
| Header row | screen name (`0x50068700`, z 100) and clock (`0x40063900`, z 50) at y 40-60 | same dump |
| LOCATION bar | 605 px wide (over the rule's 600 `full_width`) | same dump |

Symptom (owner, 16:9): titles off their tabs, lines and highlight bars off their panels; right at 4:3.
Cause: the panels are polygons (left stretched), the text sprites are anchored by screen third.
Fix: `game/hud_overrides.ini` line 2, `rect=0,64,640,480 anchor=center tcw=0x00000000,0x40063900,0x5006fc00 full=1 if=0x5006fc00`
(dreamcomp's `if=` condition: only while the network text font is drawn). The screens keep their
4:3 layout, centred. Verified: network screens aligned at 16:9 (offline + local kage-server);
attract, menus, briefing and mission gameplay pixel-identical with and without the line. Owner
(2026-12-15, `dc.ps1 play --set aspect=16:9`, Dreamcast Live, LOGIN and LOBBY): "the network
screens look good now". Room screens (create/join, room chat, results) not yet seen at 16:9.
Also tried: `hud.polygons = true` split each dialog into misaligned layers (rejected again).
