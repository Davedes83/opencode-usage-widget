#!/usr/bin/env bash
# Install or update the OpenCode Usage plasmoid for the current user.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PKG="$HERE/package"
ID="com.davedes.opencodeusage"

for bin in sqlite3 jq kpackagetool6; do
    if ! command -v "$bin" >/dev/null 2>&1; then
        echo "error: missing required tool: $bin" >&2
        echo "Install it with: sudo pacman -S $bin" >&2
        exit 1
    fi
done

chmod +x "$PKG/contents/code/opencode-usage.sh"

if kpackagetool6 -t Plasma/Applet --show "$ID" >/dev/null 2>&1; then
    echo "Updating $ID ..."
    kpackagetool6 -t Plasma/Applet -u "$PKG"
else
    echo "Installing $ID ..."
    kpackagetool6 -t Plasma/Applet -i "$PKG"
fi

echo
echo "Installed. Add it via: Right-click panel -> Add Widgets -> search \"OpenCode Usage\""