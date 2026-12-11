#!/bin/bash
# =====================================================================
# install_launcher.sh - Adds "OS Simulator" to the applications menu.
#
# Creates ~/.local/share/applications/os-simulator.desktop for the
# CURRENT user only (no sudo, nothing outside your home folder).
# A .desktop file tells the desktop: name, icon and which program to
# start. Remove it again with ./uninstall_launcher.sh
# =====================================================================

# Full path of the project folder (the folder of this script).
# cd + pwd turns a relative path into a full one.
APP_DIR="$(cd "$(dirname "$0")" && pwd)" || exit 1
DESKTOP_DIR="$HOME/.local/share/applications"
DESKTOP_FILE="$DESKTOP_DIR/os-simulator.desktop"

# The Exec line of a .desktop file treats  " ` $ \ %  as special
# characters. To keep this script simple we do not escape them; we
# just refuse such a folder name and explain why.
# ('\' in the pattern is one backslash, as intended.)
# shellcheck disable=SC1003
case "$APP_DIR" in
    *'"'*|*'`'*|*'$'*|*'\'*|*'%'*)
        echo "Error: the project folder path contains one of  \" \` \$ \\ %"
        echo "Please move the project to a simpler folder name and try again."
        exit 1 ;;
esac

for f in os_simulator.sh assets/logo.png; do
    if [ ! -f "$APP_DIR/$f" ]; then
        echo "Error: $APP_DIR/$f is missing."
        exit 1
    fi
done

# The simulator must be executable to be started from the menu.
chmod +x "$APP_DIR/os_simulator.sh"
mkdir -p "$DESKTOP_DIR"

# Write the .desktop file. The path is in double quotes, so a folder
# name with spaces also works. Terminal=false: only Zenity windows.
cat > "$DESKTOP_FILE" <<DESKTOP
[Desktop Entry]
Type=Application
Version=1.0
Name=OS Simulator
GenericName=Operating System Simulator
Comment=GUI OS lab simulator: files, processes, scheduling, memory
Exec="$APP_DIR/os_simulator.sh"
Path=$APP_DIR
Icon=$APP_DIR/assets/logo.png
Terminal=false
Categories=Education;System;
Keywords=OS;Operating System;Scheduling;Memory;Process;
DESKTOP

chmod 644 "$DESKTOP_FILE"

# Refresh the menu cache if the tool exists (skip silently if not).
if command -v update-desktop-database > /dev/null 2>&1; then
    update-desktop-database "$DESKTOP_DIR" > /dev/null 2>&1
fi

echo "Launcher installed: $DESKTOP_FILE"
echo "Open the applications menu and search for \"OS Simulator\"."
