#!/bin/bash
# =====================================================================
# lib/settings.sh - ⚙️ Settings (sourced, not run).
#
# The settings are saved in config/settings.conf as simple lines:
#     DARK_THEME=on
#     RR_QUANTUM=2
# SAFE reading: the file is NEVER run with "source" or "eval" (then any
# command written in it would run). We read it line by line, accept only
# the 5 known keys and only valid values; everything else is ignored.
# =====================================================================

ST="Settings"                       # module name for titles and breadcrumbs
SETTINGS_FILE="config/settings.conf"

# Default values (used when the file or a line is missing or wrong).
SET_DARK_THEME="on"
SET_SPLASH="on"
SET_NOTIFICATIONS="on"
SET_RR_QUANTUM="2"
SET_CONFIRM_EXIT="on"

# settings_apply: use the values (only the theme needs extra work).
# UI_DARK is read by zen() in lib/ui.sh (shellcheck cannot see that).
# shellcheck disable=SC2034
settings_apply() {
    if [ "$SET_DARK_THEME" = "on" ]; then UI_DARK="yes"; else UI_DARK="no"; fi
}

# settings_load: read config/settings.conf with a key=value parser.
settings_load() {
    local key value
    # Create the file with the default values the first time.
    [ -f "$SETTINGS_FILE" ] || settings_save

    # IFS='=' splits each line at the first "=" into key and value.
    # "|| [ -n "$key" ]" also reads a last line without a newline.
    while IFS='=' read -r key value || [ -n "$key" ]; do
        # Remove spaces and Windows line endings (\r).
        key="${key//[[:space:]]/}"
        value="${value//[[:space:]]/}"

        # Skip empty lines and comments (lines starting with #).
        [ -z "$key" ] && continue
        [[ "$key" == \#* ]] && continue

        # Only known keys, only valid values. The value is copied into a
        # FIXED variable by the case statement - never run as a command.
        case "$key" in
            DARK_THEME|SPLASH|NOTIFICATIONS|CONFIRM_EXIT)
                if [ "$value" = "on" ] || [ "$value" = "off" ]; then
                    case "$key" in
                        DARK_THEME)    SET_DARK_THEME="$value" ;;
                        SPLASH)        SET_SPLASH="$value" ;;
                        NOTIFICATIONS) SET_NOTIFICATIONS="$value" ;;
                        CONFIRM_EXIT)  SET_CONFIRM_EXIT="$value" ;;
                    esac
                fi ;;
            RR_QUANTUM)
                # 1 to 999, like the quantum check in CPU Scheduling.
                [[ "$value" =~ ^[1-9][0-9]{0,2}$ ]] && SET_RR_QUANTUM="$value" ;;
        esac                        # unknown keys are simply ignored
    done < "$SETTINGS_FILE"

    settings_apply
}

# settings_save: write all values to config/settings.conf.
settings_save() {
    mkdir -p config
    {
        echo "# OS Simulator settings (key=value). Edit with ⚙️ Settings in the app."
        echo "DARK_THEME=$SET_DARK_THEME"
        echo "SPLASH=$SET_SPLASH"
        echo "NOTIFICATIONS=$SET_NOTIFICATIONS"
        echo "RR_QUANTUM=$SET_RR_QUANTUM"
        echo "CONFIRM_EXIT=$SET_CONFIRM_EXIT"
    } > "$SETTINGS_FILE"
}

# flip VALUE  ->  "on" becomes "off", "off" becomes "on"
flip() {
    if [ "$1" = "on" ]; then echo "off"; else echo "on"; fi
}

# onoff VALUE  ->  "🟢 On" or "⚪ Off" (shown in the table)
onoff() {
    if [ "$1" = "on" ]; then echo "🟢 On"; else echo "⚪ Off"; fi
}

# ----- Settings menu -----
# Choosing an on/off row switches it; the quantum row asks a number.
# Every change is saved at once. Loops until Back or Cancel.
settings_menu() {
    local choice q
    while true; do
        choice=$(ui_table "$ST" \
            "$(ui_page "⚙️ Settings" "Select a setting and press OK to change it\nSaved in <b>$SETTINGS_FILE</b>" "$ST")" \
            "No.|Setting|Value" --hide-column=1 \
            1 "🌙 Dark theme"                  "$(onoff "$SET_DARK_THEME")" \
            2 "🚀 Splash screen at start"      "$(onoff "$SET_SPLASH")" \
            3 "🔔 Desktop notifications"       "$(onoff "$SET_NOTIFICATIONS")" \
            4 "🔄 Default Round Robin quantum" "$SET_RR_QUANTUM" \
            5 "🚪 Confirm before exit"         "$(onoff "$SET_CONFIRM_EXIT")" \
            6 "🔙 Back to Main Menu"           "") || return     # Cancel
        choice="${choice%%|*}"         # "1|1" on double-click -> "1"

        case "$choice" in
            1) SET_DARK_THEME=$(flip "$SET_DARK_THEME") ;;
            2) SET_SPLASH=$(flip "$SET_SPLASH") ;;
            3) SET_NOTIFICATIONS=$(flip "$SET_NOTIFICATIONS") ;;
            4) q=$(ui_entry "$ST" "Round Robin Quantum" \
                   "Default time quantum for Round Robin (1-999):" "$SET_RR_QUANTUM") || continue
               if ! [[ "$q" =~ ^[1-9][0-9]{0,2}$ ]]; then
                   ui_error "$ST" "Round Robin Quantum" "Time quantum must be a whole number from 1 to 999."
                   continue
               fi
               SET_RR_QUANTUM="$q" ;;
            5) SET_CONFIRM_EXIT=$(flip "$SET_CONFIRM_EXIT") ;;
            6) return ;;
            *) ui_error "$ST" "" "Please select a setting from the list."
               continue ;;
        esac

        settings_save
        settings_apply                 # e.g. the new theme is used at once
        log_action "Settings changed (theme=$SET_DARK_THEME splash=$SET_SPLASH notify=$SET_NOTIFICATIONS quantum=$SET_RR_QUANTUM confirm=$SET_CONFIRM_EXIT)"
    done
}
