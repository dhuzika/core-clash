#!/bin/sh
# Run the Windows build (build/windows/CoreClash.exe) on Linux with Steam's Proton Wine.
# Usage: tools/run_windows.sh            (extra args go to the game, e.g. -- --show-class)
PROTON="$HOME/.steam/steam/steamapps/common/Proton 9.0 (Beta)/files/bin/wine"
export WINEPREFIX="$HOME/.local/share/coreclash-wine"
export WINEDEBUG=-all
mkdir -p "$WINEPREFIX"
cd "$(dirname "$0")/.." && exec "$PROTON" build/windows/CoreClash.exe "$@"
