#!/usr/bin/env bash
# Outtrigger for Linux: first-run recompile.
#
# This repository holds no game data. The installer takes your own copy of the disc (a .gdi dump
# of the USA release, MK-51102), reads the game's program from it, translates that program from
# SH-4 machine code into C++ with dreamcomp (dream-recomp), and compiles a native Linux program:
# "Outtrigger/outtrigger". Everything it makes stays inside this folder, apart from the menu
# entry (~/.local/share/applications) and, if you want one, a desktop shortcut.
#
# Usage:  bash install.sh                        (finds the .gdi in this folder or asks)
#         bash install.sh --gdi /path/game.gdi
#         bash install.sh --no-shortcut          (no menu entry or desktop shortcut)
#         bash install.sh --yes                  (answer yes to every question)
#         bash install.sh --launch               (start the game when done; used by the updater)
set -uo pipefail

Gdi=""; Yes=0; NoShortcut=0; Launch=0; SettingsFile=""
while [ $# -gt 0 ]; do
    case "$1" in
        --gdi) Gdi="${2:-}"; shift ;;
        --yes|-y) Yes=1 ;;
        --no-shortcut) NoShortcut=1 ;;
        --launch) Launch=1 ;;
        # Where the game keeps its settings (the disc's location is written there). For tests.
        --settings-file) SettingsFile="${2:-}"; shift ;;
        -h|--help) sed -n '2,15p' "$0"; exit 0 ;;
        *) echo "unknown option $1 (see --help)"; exit 2 ;;
    esac
    shift
done

Root="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
Dreamcomp="$Root/dreamcomp"
Installer="$Root/installer"
Helper="$Installer/install_helper.py"
Toml="$Root/game/outtrigger.toml"
Boot="$Root/game/extracted/fs/1ST_READ.BIN"
Build="$Root/build"
Tools="$Root/.tools"
Downloads="$Tools/downloads"
Logs="$Root/install-logs"
GameDir="$Root/Outtrigger"
GameExe="$GameDir/outtrigger"
if [ -z "$SettingsFile" ]; then
    SettingsFile="${DREAMCOMP_SETTINGS:-${XDG_CONFIG_HOME:-$HOME/.config}/dreamcomp/outtrigger/settings.ini}"
fi

# The program on the supported disc. The translation settings in game/outtrigger.toml (relocations,
# extra functions) are addresses in exactly this file, so any other version is refused.
ExpectedProduct="MK-51102"
MinClang=17
MinCMake="3.24"

# Everything downloaded, pinned to its SHA-256 (the same archives install.ps1 uses where both
# need one). All are build-time only; none is game data.
SDL3_URL="https://github.com/libsdl-org/SDL/releases/download/release-3.4.18/SDL3-3.4.18.tar.gz"
SDL3_SHA="9c75cf16330322c217dedd2e0609f1124f1b54b8633e763467b4684d0f4334a3"
FREETYPE_URL="https://github.com/freetype/freetype/archive/refs/tags/VER-2-14-3.zip"
FREETYPE_SHA="3F624983444F9E9149707853A792DC5A897F3AFC9F23A9B8669C03AC564779D1"
RMLUI_URL="https://github.com/mikke89/RmlUi/archive/refs/tags/6.3.zip"
RMLUI_SHA="BFB340660E4BCE38D4211CFFC836CFBE1BE676AA36EF9CC48E7DF3855EE74FE3"
ASIO_URL="https://github.com/chriskohlhoff/asio/archive/d3402006e84efb6114ff93e4f2b8508412ed80d5.zip"
ASIO_SHA="333E5EB6B568C27F2C1A0BEB5D0147DCD1DF62D4C03F28A56C30FF005506D953"

if [ -t 1 ]; then C_STEP=$'\e[36m'; C_ERR=$'\e[31m'; C_OK=$'\e[32m'; C_HI=$'\e[33m'; C_0=$'\e[0m'
else C_STEP=""; C_ERR=""; C_OK=""; C_HI=""; C_0=""; fi
step() { echo; echo "${C_STEP}== $1${C_0}"; }
note() { echo "   $1"; }
stop_install() { echo; echo "${C_ERR}Install stopped: $1${C_0}"; exit 1; }
confirm() {
    [ "$Yes" = 1 ] && return 0
    local a; read -r -p "$1 [Y/n] " a || return 1
    [ -z "$a" ] || [[ "$a" =~ ^[Yy] ]]
}

# Runs a long step with its output going to a log, and shows that it is still working: a
# spinner, the elapsed time and, for the compile, the build step.
long_step() {
    local log="$1"; shift
    "$@" > "$log" 2>&1 &
    local pid=$! start=$SECONDS tick=0 spin='|/-\' status
    while kill -0 "$pid" 2>/dev/null; do
        sleep 0.5; tick=$((tick + 1))
        status="Still working... elapsed $(printf '%02d:%02d' $(((SECONDS - start) / 60)) $(((SECONDS - start) % 60)))"
        local last; last="$(grep -o '^\[[0-9]*/[0-9]*\]' "$log" 2>/dev/null | tail -1)"
        if [ -n "$last" ]; then
            local d="${last#[}"; d="${d%%/*}"; local t="${last#*/}"; t="${t%]}"
            status="$status, step $d of $t"
        fi
        [ -t 1 ] && printf '\r   %s %s   ' "${spin:tick % 4:1}" "$status"
    done
    wait "$pid"; local rc=$?
    local e=$((SECONDS - start))
    if [ -t 1 ]; then printf '\r   Done in %02d:%02d.%40s\n' $((e / 60)) $((e % 60)) ""
    else printf '   Done in %02d:%02d.\n' $((e / 60)) $((e % 60)); fi
    if [ $rc -ne 0 ]; then
        echo; echo "${C_HI}   The last lines of the log ($log):${C_0}"
        tail -n 30 "$log" | sed 's/^/   /'
    fi
    return $rc
}

version_ge() { [ "$(printf '%s\n%s\n' "$2" "$1" | sort -V | head -1)" = "$2" ]; }

echo
echo "  Outtrigger - native Linux recompilation"
echo "  ${C_HI}Brought to you by 8bitplus (www.8bitplus.co.uk)${C_0}"
echo
echo "  This builds the game from your own disc image. Only build tools are downloaded."
mkdir -p "$Logs"

# ---------------------------------------------------------------------------------------------
step "1/7  Build tools (compiler, CMake, Ninja, libraries)"
# The packages that build the game and SDL3 (window, sound, gamepads: X11 and Wayland, PipeWire,
# PulseAudio and ALSA), by package manager. Vulkan drivers come with Mesa or the GPU driver.
if command -v apt-get > /dev/null; then
    Pm=apt
    Pkgs="build-essential clang cmake ninja-build python3 curl pkg-config libvulkan-dev mesa-vulkan-drivers
          libx11-dev libxext-dev libxrandr-dev libxcursor-dev libxi-dev libxss-dev libxfixes-dev libxtst-dev
          libxkbcommon-dev libwayland-dev wayland-protocols libdecor-0-dev libpulse-dev libasound2-dev
          libpipewire-0.3-dev libudev-dev libdbus-1-dev libdrm-dev libgbm-dev libegl-dev libgl-dev"
    missing() { for p in $Pkgs; do dpkg-query -W -f='${Status}' "$p" 2>/dev/null | grep -q 'ok installed' || echo "$p"; done; }
    install_cmd() { sudo apt-get update && sudo apt-get install -y "$@"; }
elif command -v dnf > /dev/null; then
    Pm=dnf
    Pkgs="gcc-c++ make clang cmake ninja-build python3 curl pkgconf-pkg-config vulkan-loader-devel mesa-vulkan-drivers
          libX11-devel libXext-devel libXrandr-devel libXcursor-devel libXi-devel libXScrnSaver-devel libXfixes-devel
          libXtst-devel libxkbcommon-devel wayland-devel wayland-protocols-devel libdecor-devel pulseaudio-libs-devel
          alsa-lib-devel pipewire-devel systemd-devel dbus-devel libdrm-devel mesa-libgbm-devel mesa-libEGL-devel mesa-libGL-devel"
    missing() { for p in $Pkgs; do rpm -q "$p" > /dev/null 2>&1 || echo "$p"; done; }
    install_cmd() { sudo dnf install -y "$@"; }
elif command -v pacman > /dev/null; then
    Pm=pacman
    Pkgs="base-devel clang cmake ninja python curl pkgconf vulkan-icd-loader vulkan-headers libx11 libxext libxrandr
          libxcursor libxi libxss libxfixes libxtst libxkbcommon wayland wayland-protocols libdecor libpulse alsa-lib
          pipewire systemd-libs dbus libdrm mesa"
    missing() { for p in $Pkgs; do pacman -Q "$p" > /dev/null 2>&1 || echo "$p"; done; }
    install_cmd() { sudo pacman -S --needed --noconfirm "$@"; }
else
    Pm=""
fi
if [ -n "$Pm" ]; then
    Missing="$(missing | tr '\n' ' ')"
    if [ -n "${Missing// /}" ]; then
        note "These packages are needed to build the game (not to play it):"
        note "  $Missing"
        confirm "   Install them now with $Pm (asks for your password)?" || stop_install "the packages above are needed to compile the game."
        # shellcheck disable=SC2086
        install_cmd $Missing || stop_install "the package install failed. Install the packages above yourself and run this again."
        Missing="$(missing | tr '\n' ' ')"
        [ -z "${Missing// /}" ] || stop_install "still missing: $Missing"
    fi
    note "Packages: all present ($Pm)."
else
    note "No apt, dnf or pacman here: the build tools are checked one by one. If a step below"
    note "fails, install the development packages for X11, Wayland, PulseAudio, ALSA and Vulkan."
fi
for t in clang clang++ cmake ninja python3 curl; do
    command -v "$t" > /dev/null || stop_install "$t is needed and was not found."
done
ClangV="$(clang --version | head -1 | grep -o 'version [0-9]*' | grep -o '[0-9]*')"
[ "${ClangV:-0}" -ge $MinClang ] || stop_install "clang $MinClang or newer is needed (this system has ${ClangV:-none}). A newer distribution release has it."
CMakeV="$(cmake --version | head -1 | grep -o '[0-9][0-9.]*')"
version_ge "$CMakeV" "$MinCMake" || stop_install "CMake $MinCMake or newer is needed (this system has $CMakeV)."
note "Compiler: $(clang --version | head -1)"
note "CMake: $CMakeV, Ninja: $(ninja --version)"

# ---------------------------------------------------------------------------------------------
step "2/7  Helper downloads (SDL3, FreeType, RmlUi, asio)"
fetch() { python3 -B "$Helper" fetch "$@"; }
NoNet="a download failed (see above). Check the internet connection and run this again."
Sdl3Src="$(fetch "$SDL3_URL" "$SDL3_SHA" "$Downloads" "$Tools" "SDL3-3.4.18")" || stop_install "$NoNet"
FreeType="$(fetch "$FREETYPE_URL" "$FREETYPE_SHA" "$Downloads" "$Tools" "freetype-VER-2-14-3")" || stop_install "$NoNet"
RmlUi="$(fetch "$RMLUI_URL" "$RMLUI_SHA" "$Downloads" "$Tools" "RmlUi-6.3")" || stop_install "$NoNet"
Asio="$(fetch "$ASIO_URL" "$ASIO_SHA" "$Downloads" "$Tools" "asio-d3402006e84efb6114ff93e4f2b8508412ed80d5")" || stop_install "$NoNet"
# SDL3 is built once, as a static library linked into the game: nothing to install system-wide,
# and the game runs on distributions that do not package SDL3 yet (Ubuntu 24.04).
Sdl3="$Tools/SDL3-3.4.18-linux"
if [ ! -f "$Sdl3/.built-${SDL3_SHA:0:12}" ]; then
    note "Building SDL3 (once, about 2-5 minutes)..."
    rm -rf "$Sdl3" "$Sdl3Src/build"
    long_step "$Logs/sdl3.log" bash -c "CC=clang CXX=clang++ cmake -S '$Sdl3Src' -B '$Sdl3Src/build' -G Ninja \
        -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX='$Sdl3' -DSDL_SHARED=OFF -DSDL_STATIC=ON \
        -DSDL_TESTS=OFF -DSDL_EXAMPLES=OFF && cmake --build '$Sdl3Src/build' && cmake --install '$Sdl3Src/build'" \
        || stop_install "SDL3 did not build. The full log is in $Logs/sdl3.log."
    touch "$Sdl3/.built-${SDL3_SHA:0:12}"
fi
Sdl3Cmake="$(dirname "$(find "$Sdl3" -name SDL3Config.cmake | head -1)")"
[ -f "$Sdl3Cmake/SDL3Config.cmake" ] || stop_install "SDL3's CMake files are missing in $Sdl3."
note "Ready."

# ---------------------------------------------------------------------------------------------
step "3/7  Your disc image"
if [ -z "$Gdi" ]; then
    shopt -s nullglob; here=("$Root"/*.gdi); shopt -u nullglob
    if [ ${#here[@]} -eq 1 ]; then
        Gdi="${here[0]}"
        note "Found $(basename "$Gdi") in this folder."
    else
        if [ ${#here[@]} -gt 1 ]; then note "There are several .gdi files in this folder; choose one."
        else note "No .gdi file in this folder. Choose your Outtrigger disc image (USA, $ExpectedProduct)."; fi
        if [ -n "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ] && command -v zenity > /dev/null; then
            Gdi="$(zenity --file-selection --title="Choose your Outtrigger disc image (.gdi)" \
                   --file-filter="GD-ROM image (*.gdi) | *.gdi" --filename="$Root/" 2>/dev/null)"
        elif [ -n "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ] && command -v kdialog > /dev/null; then
            Gdi="$(kdialog --getopenfilename "$Root" "*.gdi" 2>/dev/null)"
        elif [ "$Yes" = 0 ]; then
            read -r -e -p "   Path of the .gdi file: " Gdi
        fi
        [ -n "$Gdi" ] || stop_install "no disc image was chosen."
    fi
fi
Gdi="${Gdi/#\~/$HOME}"
[ -f "$Gdi" ] || stop_install "$Gdi does not exist."
Gdi="$(cd "$(dirname "$Gdi")" && pwd)/$(basename "$Gdi")"
note "Disc image: $Gdi"

# ---------------------------------------------------------------------------------------------
step "4/7  Reading the game program from the disc"
Want="$(grep -oE '^\s*sha1_1st_read\s*=\s*"[0-9a-fA-F]{40}"' "$Toml" | grep -oE '[0-9a-fA-F]{40}' | tr 'A-F' 'a-f')"
[ -n "$Want" ] || stop_install "game/outtrigger.toml has no sha1_1st_read."
InfoText="$(python3 -B "$Installer/disc.py" "$Gdi" "$Boot" "$Want" 2>&1)"
Info="$(printf '%s\n' "$InfoText" | tail -1)"
field() { printf '%s' "$Info" | python3 -c "import json,sys
try: v=json.load(sys.stdin).get(sys.argv[1], '')
except ValueError: v=''
print(str(v).lower() if isinstance(v, bool) else v)" "$1"; }
if [ -z "$(field product)" ] || [ -n "$(field error)" ]; then
    echo "$InfoText"
    stop_install "that disc image could not be read. Check that the track files it lists (.bin/.raw) are in the same folder as the .gdi."
fi
[ "$(field product)" = "$ExpectedProduct" ] || stop_install "this is not the USA release of Outtrigger ($ExpectedProduct): the disc says '$(field title)' $(field product) $(field version)."
[ "$(field ok)" = "true" ] || stop_install "the game program on this disc differs from the supported version (SHA-1 $(field sha1)). A modified or different release cannot use this translation."
note "Found $(field title) $(field product) $(field version); game program verified."

# ---------------------------------------------------------------------------------------------
step "5/7  Preparing the build"
# A build folder from another location (the folder was moved) cannot be reused.
if [ -f "$Build/CMakeCache.txt" ]; then
    Was="$(sed -n 's/^CMAKE_HOME_DIRECTORY:INTERNAL=//p' "$Build/CMakeCache.txt" | head -1)"
    [ "$Was" = "$Root" ] || rm -rf "$Build"
fi
# Updates replace the sources with files from the release zip, whose dates are the release's:
# often older than this build's outputs, so Ninja would skip changed files. The build keeps a
# SHA-256 of every source file it was made from (build/source-hashes.txt); a changed file is
# stamped with the current time so it is rebuilt. Unchanged files are not recompiled. The list is
# written before compiling: an interrupted build then resumes where it stopped (Ninja still
# rebuilds whatever is newer than its output), instead of looking as if every file changed.
HashList="$Build/source-hashes.txt"
if [ -d "$Build" ]; then
    Stamped="$(python3 -B "$Helper" stamp "$Root" "$HashList")"
    [ "${Stamped:-0}" -gt 0 ] && note "$Stamped source file(s) changed since the last build: they will be rebuilt."
fi
mkdir -p "$Build"
python3 -B "$Helper" save-hashes "$Root" "$HashList"
long_step "$Logs/configure.log" env CC=clang CXX=clang++ cmake -S "$Root" -B "$Build" -G Ninja \
    -DCMAKE_BUILD_TYPE=Release \
    -DDREAMCOMP_DIR="$Dreamcomp" \
    -DSDL3_DIR="$Sdl3Cmake" \
    -DDREAM_SPIRV_DIR="$Installer/spirv" \
    -DFETCHCONTENT_SOURCE_DIR_DREAMCOMP_FREETYPE="$FreeType" \
    -DFETCHCONTENT_SOURCE_DIR_DREAMCOMP_RMLUI="$RmlUi" \
    -DFETCHCONTENT_SOURCE_DIR_DREAM_ASIO="$Asio" \
    -DFETCHCONTENT_FULLY_DISCONNECTED=ON \
    || stop_install "CMake could not configure the build. The full log is in $Logs/configure.log."
grep -q "prebuilt SPIR-V" "$Logs/configure.log" \
    || stop_install "the graphics part of the build was not configured (Vulkan or SDL3 not found). See $Logs/configure.log."

# ---------------------------------------------------------------------------------------------
step "6/7  Recompiling the game"
note "Please wait, this part takes a while (15-45 minutes, depending on the PC)."
note "Near the end the step counter can stop for several minutes while the largest"
note "translated files compile. That is normal."
long_step "$Logs/build.log" cmake --build "$Build" --target outtrigger_boot --parallel \
    || stop_install "the build failed. The full log is in $Logs/build.log."
Exe="$Build/game/outtrigger-recomp"
[ -x "$Exe" ] || stop_install "the build finished but $Exe is missing."

# ---------------------------------------------------------------------------------------------
step "7/7  Making Outtrigger/outtrigger"
for p in /proc/[0-9]*; do
    [ "$(readlink "$p/exe" 2>/dev/null)" = "$GameExe" ] && stop_install "Outtrigger is running. Close it and run this again."
done
mkdir -p "$GameDir"
cp -f "$Exe" "$GameExe.new" && mv -f "$GameExe.new" "$GameExe"
rm -rf "$GameDir/frontend"
cp -r "$Build/game/frontend" "$GameDir/frontend"
cp -f "$Root/game/hud_overrides.ini" "$GameDir/"
cp -f "$Boot" "$GameDir/1ST_READ.BIN"
cp -f "$Installer/outtrigger.png" "$GameDir/outtrigger.png"
python3 -B "$Helper" game-toml "$Toml" "$GameDir/outtrigger.toml"
# The game finds the disc through its settings (the menu can change it later). Other settings
# the player chose are kept.
python3 -B "$Helper" set-disc "$SettingsFile" "$Gdi"
# The installed version, for update.sh (the source here may be newer if an update failed).
python3 -B "$Helper" cmake-version "$Root/CMakeLists.txt" > "$GameDir/version.txt"
note "Made $GameExe."
note "Settings and the memory card: $(dirname "$SettingsFile")"

# The menu entry is (re)written on every install: it holds this folder's path.
Apps="${XDG_DATA_HOME:-$HOME/.local/share}/applications"
Entry="$Apps/outtrigger-recomp.desktop"
if [ "$NoShortcut" = 0 ] || [ -f "$Entry" ]; then
    mkdir -p "$Apps"
    cat > "$Entry" <<EOF
[Desktop Entry]
Type=Application
Name=Outtrigger
Comment=Outtrigger: Recompiled (native port of the Dreamcast game)
Exec="$GameExe"
Path=$GameDir
Icon=$GameDir/outtrigger.png
Terminal=false
Categories=Game;ActionGame;
StartupWMClass=outtrigger
EOF
    chmod +x "$Entry"
    command -v update-desktop-database > /dev/null && update-desktop-database "$Apps" > /dev/null 2>&1
    note "Menu entry: Outtrigger (in your applications)."
fi
if [ "$NoShortcut" = 0 ] && [ "$Launch" = 0 ]; then
    Desktop="$(command -v xdg-user-dir > /dev/null && xdg-user-dir DESKTOP 2>/dev/null)"
    [ -n "$Desktop" ] || Desktop="$HOME/Desktop"
    if [ -d "$Desktop" ] && confirm "   Put an Outtrigger shortcut on the desktop?"; then
        cp -f "$Entry" "$Desktop/outtrigger-recomp.desktop"
        chmod +x "$Desktop/outtrigger-recomp.desktop"
        # GNOME runs a desktop file only once it is marked trusted.
        command -v gio > /dev/null && gio set "$Desktop/outtrigger-recomp.desktop" metadata::trusted true 2>/dev/null
        note "Shortcut created."
    fi
fi

echo
echo "${C_OK}Done. Start the game from your applications menu (Outtrigger) or with Outtrigger/outtrigger.${C_0}"
echo "Keep the disc image where it is: the game reads it while it runs. Press F1 in game for the menu."
if [ "$Launch" = 1 ]; then
    (cd "$GameDir" && setsid "$GameExe" < /dev/null > /dev/null 2>&1 &)
fi
exit 0
