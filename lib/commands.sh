#!/bin/bash
# =====================================================================
# lib/commands.sh - Module 9: Command Execution (sourced, not run).
#
# The user can only CHOOSE from a fixed list of safe commands - nothing
# is typed. The case statement maps every choice to one fixed command,
# so no user text is ever run (no eval, no bash -c, no sudo).
# =====================================================================

CE="Command Execution"          # module name for titles and breadcrumbs

command_execution() {
    local choice cmd_name output
    while true; do
        # Columns: hidden number, the command, what it does.
        choice=$(ui_table "$CE" \
            "$(ui_page "⌨️ Command Execution" "Only these safe commands can be run" "$CE")" \
            "No.|Command|Description" --hide-column=1 \
            1 "date"     "Show the current date and time" \
            2 "whoami"   "Show the current user name" \
            3 "pwd"      "Show the current folder" \
            4 "ls"       "List the files of the project folder" \
            5 "uptime"   "Show how long the system has been running" \
            6 "uname -a" "Show kernel and system information" \
            7 "🔙 Back"  "Back to Main Menu") || return     # Cancel -> main menu

        # Some Zenity versions return "1|1" on double-click.
        choice="${choice%%|*}"

        # Each number runs exactly one fixed command. 2>&1 also keeps errors.
        case "$choice" in
            1) cmd_name="date";     output=$(date 2>&1) ;;
            2) cmd_name="whoami";   output=$(whoami 2>&1) ;;
            3) cmd_name="pwd";      output=$(pwd 2>&1) ;;
            4) cmd_name="ls";       output=$(ls -l . 2>&1) ;;   # "." = project folder
            5) cmd_name="uptime";   output=$(uptime 2>&1) ;;
            6) cmd_name="uname -a"; output=$(uname -a 2>&1) ;;
            7) return ;;
            *) ui_error "$CE" "" "Please select a command from the list."
               continue ;;
        esac

        log_action "Command Execution: ran \"$cmd_name\""
        { echo "\$ $cmd_name"; echo; echo "$output"; } | ui_text "$CE" "$cmd_name"
    done
}
