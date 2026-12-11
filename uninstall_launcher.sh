#!/bin/bash
# =====================================================================
# uninstall_launcher.sh - Removes the "OS Simulator" menu launcher.
#
# Deletes ONLY ~/.local/share/applications/os-simulator.desktop
# (the file made by install_launcher.sh), after asking for
# confirmation. The project folder itself is not touched.
# =====================================================================

DESKTOP_DIR="$HOME/.local/share/applications"
DESKTOP_FILE="$DESKTOP_DIR/os-simulator.desktop"

if [ ! -f "$DESKTOP_FILE" ]; then
    echo "The launcher is not installed. Nothing to remove."
    exit 0
fi

# Confirmation before deleting. Anything other than y / Y = No.
read -r -p "Remove the OS Simulator launcher ($DESKTOP_FILE)? [y/N] " answer
if [ "$answer" != "y" ] && [ "$answer" != "Y" ]; then
    echo "Cancelled. Nothing was removed."
    exit 0
fi

rm -f -- "$DESKTOP_FILE"

if command -v update-desktop-database > /dev/null 2>&1; then
    update-desktop-database "$DESKTOP_DIR" > /dev/null 2>&1
fi
echo "Launcher removed."
