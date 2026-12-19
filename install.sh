#!/usr/bin/env bash
# mac-executor (Rove, macOS / Apple Silicon) — one-shot installer.
#
# Downloads the exact Roblox build these offsets are locked to (0.751.0.7511587,
# arm64) straight from Roblox's own CDN, then swaps in the single-image
# libmimalloc.3.dylib shipped next to this script (mimalloc v3.1.6 + the executor
# folded into one file). No separate injector, no extra dylib. It then listens on
# a loopback socket, first free port in 127.0.0.1:7243-7248.
set -euo pipefail

VERSION="version-946bb971ab374656"   # == Roblox 0.751.0.7511587 (arm64)
URL="https://setup.rbxcdn.com/mac/arm64/${VERSION}-RobloxPlayer.zip"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DYLIB="$HERE/libmimalloc.3.dylib"
APP="/Applications/Roblox.app"

c(){ printf '\033[1;36m==>\033[0m %s\n' "$1"; }
die(){ printf '\033[31m✖\033[0m %s\n' "$1" >&2; exit 1; }

[ "$(uname -m)" = "arm64" ] || die "Apple Silicon (arm64) only — this dylib is arm64."
[ -f "$DYLIB" ] || die "libmimalloc.3.dylib not found next to install.sh"

TEMP="$(mktemp -d)"; trap 'rm -rf "$TEMP"' EXIT

c "Stopping any running Roblox"
killall -9 RobloxPlayer 2>/dev/null || true

c "Removing old Roblox (if any)"
[ -e "$APP" ] && rm -rf "$APP"

c "Downloading Roblox 0.751.0.7511587 (arm64) from Roblox CDN (~160 MB)"
curl -# -L "$URL" -o "$TEMP/RobloxPlayer.zip"
unzip -oq "$TEMP/RobloxPlayer.zip" -d "$TEMP"
[ -d "$TEMP/RobloxPlayer.app" ] || die "download/unzip failed (no RobloxPlayer.app)"
mv "$TEMP/RobloxPlayer.app" "$APP"
xattr -cr "$APP" 2>/dev/null || true

c "Installing the executor (single-image libmimalloc.3.dylib)"
cp -f "$DYLIB" "$APP/Contents/MacOS/libmimalloc.3.dylib"

c "Signing (ad-hoc)"
codesign --remove-signature "$APP/Contents/MacOS/RobloxPlayer" 2>/dev/null || true
codesign --force --sign - "$APP/Contents/MacOS/libmimalloc.3.dylib"
codesign --force --deep --sign - "$APP"

c "Done. Launch Roblox, log in, join any game, then execute:"
echo "      open -a Roblox"
echo "      python3 '$HERE/send.py' yourscript.lua      # or: echo 'print(\"hi\")' | python3 send.py -"
