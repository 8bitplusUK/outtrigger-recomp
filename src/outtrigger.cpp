// Copyright (C) 2026 8BITPLUS
// SPDX-License-Identifier: GPL-2.0-or-later
//
// This file is part of Outtrigger: Recompiled. It is free software: you can redistribute it and/or
// modify it under the terms of the GNU General Public License as published by the Free Software
// Foundation, either version 2 of the License, or (at your option) any later version. It is
// distributed WITHOUT ANY WARRANTY; see the LICENSE file for details.

// Outtrigger: what this port tells dreamcomp. Game facts with sources: docs/GAME-INTERNALS.md.
#include "dreamcomp/hook.h"
#include "dreamcomp/port.h"

#include <cstring>

#include "dream/runtime/system.h"

namespace {

// Widescreen (anamorphic). 0x8C83E284 holds the projection's horizontal scale: the game writes
// 320.0 there at boot (measured, frame 20) and never again. Flycast's widescreen table
// (core/cheats.cpp, MK-51102) writes 240.0 for 16:9; in general 320 * (4/3) / aspect. Written
// only while the address still holds the original or our own last value, so nothing else that
// might live there is ever overwritten. At 4:3 it puts 320 back.
constexpr std::uint32_t kProjScaleX = 0x8C83E284u;
constexpr float kProjScaleX43 = 320.0f;

std::uint32_t f32_bits(float f) {
    std::uint32_t u;
    std::memcpy(&u, &f, 4);
    return u;
}

void apply_widescreen(dream::System& sys, float aspect) {
    static std::uint32_t written = 0;
    const std::uint32_t now = sys.memory.read32(kProjScaleX);
    if (now != f32_bits(kProjScaleX43) && now != written)
        return;  // not set yet (0 before frame 20), or not ours to change
    const std::uint32_t want = f32_bits(kProjScaleX43 * (4.0f / 3.0f) / aspect);
    if (now != want)
        sys.memory.write32(kProjScaleX, want);
    written = want;
}

const dreamcomp::PortInfo kInfo = [] {
    dreamcomp::PortInfo p;
    p.id = "outtrigger";
    p.title = "Outtrigger";
    // The owner's "Console Light" menu design, styled in frontend/port.rcss.
    p.menu_layout = "console";
    // The game reads the Dreamcast keyboard, Escape included: the menu is on F1 instead, and a
    // hint says so for the first 5 seconds (owner, 2026-12-13).
    p.menu_key = "F1";
    p.menu_hint_seconds = 5.0f;
    // New players start fullscreen at 16:9 (owner, 2026-12-13); saved choices are kept.
    p.default_settings = "fullscreen=true;aspect=16:9";
    p.widescreen = &apply_widescreen;
    p.max_aspect = 21.0f / 9.0f;  // verified shapes: 16:10, 16:9, 21:9
    p.fixed_aspects = true;       // the owner's choice: 4:3, 16:10, 16:9, 21:9 in the menu
    // The 2D overlay (PRESS START BUTTON, the corner logo) is sprites sharing one 1/w (50 or 100,
    // measured with --dump-ta in the 3D attract demo): the default sprite rule un-stretches it.
    p.hud.enabled = true;
    // Every HUD piece sits at 1/w 33.3, 50, 66.7 or 100; the 3D scene never above ~5 (measured,
    // mission gameplay). The life gauge's red damage bar is alone at 66.7, so the shared-depth test
    // missed it and it stuck out of its frame at 16:9: count everything at 1/w >= 20 as overlay.
    p.hud.overlay_z = 20.0f;
    // The attract movie stays 4:3 (game/hud_overrides.ini); its bars get the port's soft blue
    // scanline panels (frontend/pbox-*.png) instead of black (owner, 2026-12-13).
    p.pillarbox_decor = true;
    // The game holds while the F1 menu is open (owner, 2026-12-13).
    p.pause_in_menu = true;
    // The game supports the Dreamcast mouse and keyboard natively: a double-clicked game has them.
    p.kbm = true;
    // The menu's Updates card checks this repository's releases (one request at start; the
    // setting check_updates = false switches it off). update.ps1 in the release installs one.
    p.update_repo = "8bitplusUK/outtrigger-recomp";
    p.online = true;  // Network Battle on Dreamcast Live (Broadband Adapter, 1.1.0)
    return p;
}();
dreamcomp::RegisterPort g_register(kInfo);

}  // namespace
