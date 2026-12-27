#!/bin/bash
# =====================================================================
# lib/process.sh - Module 3: Process Management (sourced, not run).
#
# View, search and terminate processes with ps, pgrep, top and kill.
# Never uses sudo, so the user can only ever affect his/her own
# processes, and kill sends the normal SIGTERM only (never kill -9).
# =====================================================================

PM="Process Management"         # module name for titles and breadcrumbs

# ask_process_name PAGE
# Asks a process name and prints it. Returns 1 on Cancel or bad input.
ask_process_name() {
    local name
    name=$(ui_entry "$PM" "$1" "Enter the process name (e.g. bash, firefox):") || return 1

    if [ -z "$name" ]; then
        ui_error "$PM" "$1" "Process name cannot be empty."
        return 1
    fi
    # A name starting with "-" would look like a pgrep option.
    if [[ "$name" == -* ]]; then
        ui_error "$PM" "$1" "Process name must not start with \"-\"."
        return 1
    fi
    echo "$name"
}

# ----- 1. Process Table (top 50 by CPU, with a search filter) -----
# Shows PID, User, CPU%, MEM%, Command in a real table. The button
# "🔍 Filter" asks for a word; then only rows whose command or user
# contains it are shown (upper/lower case does not matter).
# "📋 ps aux" shows the full old text list.
FILTER_LABEL="🔍 Filter"
PSAUX_LABEL="📋 ps aux"
pm_view_all() {
    local page="Process Table" filter="" pid user cpu mem cmd choice subtitle
    local -a rows
    while true; do
        rows=()
        # "=" after each field hides the header. user:32 = do not cut
        # long names. Sorted by CPU (highest first). Command is last, so
        # "read" puts the whole rest (also spaces) into cmd.
        while read -r pid user cpu mem cmd; do
            [ "$cmd" = "ps" ] && continue     # hide the ps that makes this list
            # ${x,,} = lower case. The filter is in quotes, so * or ?
            # inside it are normal characters, not patterns.
            if [ -z "$filter" ] || [[ "${cmd,,}" == *"${filter,,}"* ]] \
                               || [[ "${user,,}" == *"${filter,,}"* ]]; then
                rows+=("$pid" "$user" "$cpu" "$mem" "$cmd")
            fi
        done < <(ps -eo pid=,user:32=,%cpu=,%mem=,comm= --sort=-%cpu)

        # Keep only the top 50 rows (5 values per row).
        rows=("${rows[@]:0:250}")

        if [ -n "$filter" ]; then
            subtitle="Filter: <b>$(escape_markup "$filter")</b>   ($(( ${#rows[@]} / 5 )) shown)"
        else
            subtitle="Top 50 processes, sorted by CPU usage"
        fi
        if [ ${#rows[@]} -eq 0 ]; then
            ui_info "$PM" "$page" "No process matches \"$filter\"."
            filter=""
            continue
        fi

        choice=$(ui_table "$PM" "$(ui_page "📋 $page" "$subtitle" "$PM" "$page")" \
            "PID|User|CPU %|MEM %|Command" --ok-label="Close" \
            --extra-button="$FILTER_LABEL" --extra-button="$PSAUX_LABEL" "${rows[@]}")
        # The extra buttons print their label; Close/Cancel end the loop.
        if [ "$choice" = "$FILTER_LABEL" ]; then
            # Empty filter = show everything again.
            filter=$(ui_entry "$PM" "$page" \
                "Show only processes whose command or user contains (empty = all):" "$filter") || filter=""
        elif [ "$choice" = "$PSAUX_LABEL" ]; then
            ps aux | ui_text "$PM" "All Processes (ps aux)"
        else
            return              # Close (rc 0), Cancel or window closed (rc 1)
        fi
    done
}

# ----- 2. Search Process (pgrep -a) -----
pm_search() {
    local page="Search Process" name result
    name=$(ask_process_name "$page") || return

    # pgrep -a prints "PID full-command". "--" ends the options.
    result=$(pgrep -a -- "$name")
    if [ -z "$result" ]; then
        ui_info "$PM" "$page" "No process found matching \"$name\"."
        return
    fi
    { echo "Processes matching \"$name\":"; echo; echo "PID   COMMAND"; echo "$result"; } \
        | ui_text "$PM" "$page: $name"
}

# ----- 3. View Process ID (pgrep) -----
pm_view_pid() {
    local page="View Process ID" name pids
    name=$(ask_process_name "$page") || return

    # pgrep without options prints only the PIDs, one per line.
    pids=$(pgrep -- "$name")
    if [ -z "$pids" ]; then
        ui_info "$PM" "$page" "No process found with name \"$name\"."
        return
    fi
    ui_info "$PM" "$page" "PID(s) of \"$name\":\n\n$pids"
}

# ----- 4. CPU and Memory Usage (ps sorted / top snapshot) -----
pm_usage() {
    local page="CPU and Memory Usage" choice
    choice=$(ui_menu "$PM" "$(ui_page "📊 $page" "Choose a view" "$PM" "$page")" \
        1 "📋 Top 20 by CPU"   "ps sorted by CPU usage" \
        2 "📸 top snapshot"    "One snapshot of the top command") || return   # Cancel

    case "$choice" in
        1) ps -eo pid,user,%cpu,%mem,comm --sort=-%cpu | head -n 20 \
               | ui_text "$PM" "Top 20 by CPU" ;;
        # -b = batch mode (plain text), -n 1 = only one update.
        2) top -b -n 1 | head -n 25 | ui_text "$PM" "top Snapshot" ;;
        *) ui_error "$PM" "$page" "Please select an option from the list." ;;
    esac
}

# ----- 5. Top 5 CPU-hungry processes (quick view) -----
# head -n 6 = the header line + the first 5 processes.
pm_top5() {
    ps -eo pid,user,%cpu,%mem,comm --sort=-%cpu | head -n 6 \
        | ui_text "$PM" "Top 5 CPU-hungry Processes"
}

# sim_pids
# Prints the PIDs of the simulator ($$) and of all its parents, one per
# line, up to PID 1 (e.g. bash -> terminal -> ... -> systemd).
# Killing one of them would also close the simulator, so they are blocked.
sim_pids() {
    local pid=$$
    while [ -n "$pid" ] && [ "$pid" -gt 1 ]; do
        echo "$pid"
        pid=$(ps -o ppid= -p "$pid" | tr -d ' ')   # go one parent up
    done
    echo 1
}

# pm_check_pid PAGE PID
# All safety checks before a process may be terminated. Shows an error
# and returns 1 if the PID must NOT be killed, returns 0 if it is safe.
pm_check_pid() {
    local page="$1" pid="$2" owner pname
    # Check 1: positive whole number (no 0, no minus, no letters).
    # ${#pid} -gt 7: a PID never has more than 7 digits, and a huge
    # number would break the "-eq" tests below.
    if ! [[ "$pid" =~ ^[1-9][0-9]*$ ]] || [ ${#pid} -gt 7 ]; then
        ui_error "$PM" "$page" "PID must be a positive number."
        return 1
    fi
    # Check 2: PID 1 is init/systemd - the most important process.
    if [ "$pid" -eq 1 ]; then
        ui_error "$PM" "$page" "PID 1 is the init process. It cannot be terminated."
        return 1
    fi
    # Check 3: not this simulator ($$) and not one of its parents (sim_pids).
    # grep -x = the whole line must match, -q = quiet (only the exit code).
    if sim_pids | grep -qx "$pid"; then
        ui_error "$PM" "$page" "You cannot terminate the OS Simulator itself."
        return 1
    fi
    # Check 4: process must still exist (it may have ended meanwhile).
    if ! ps -p "$pid" > /dev/null 2>&1; then
        ui_error "$PM" "$page" "No process exists with PID $pid."
        return 1
    fi
    # Read the owner and the name. "=" after the field hides the header,
    # user:32 stops ps from cutting long user names. tr removes spaces.
    owner=$(ps -o user:32= -p "$pid" | tr -d ' ')
    pname=$(ps -o comm= -p "$pid")

    # Check 5: only the current user's own processes.
    if [ "$owner" != "$(whoami)" ]; then
        ui_error "$PM" "$page" \
            "Process $pid ($pname) belongs to user \"$owner\".\nYou can only terminate your own processes."
        return 1
    fi
    # Check 6: essential desktop/system processes are protected.
    # The "*" patterns also match longer names (e.g. gnome-session-binary).
    case "$pname" in
        systemd*|gnome-shell|gnome-session*|Xorg|Xwayland|dbus-daemon|dbus-broker*|\
        pulseaudio|pipewire*|wireplumber|sshd|login)
            ui_error "$PM" "$page" \
                "\"$pname\" is an essential system process.\nIt cannot be terminated."
            return 1 ;;
    esac
    return 0
}

# ----- 6. Terminate Process (kill = SIGTERM) -----
# The user SELECTS one of his/her own processes in a table (no typing
# of PIDs). ps -u = only processes of this user. The simulator, all its
# parents (sim_pids), its helper processes and "ps" are not even shown. The chosen PID still goes
# through all the checks in pm_check_pid, then a confirmation.
pm_terminate() {
    local page="Terminate Process" me pid ppid cpu mem cmd pname blocked
    local -a rows
    me=$(whoami)
    blocked=$(sim_pids)                   # the simulator and all its parents

    while read -r pid ppid cpu mem cmd; do
        # Skip the simulator and its parents, its own helper processes
        # (parent = $$) and the "ps" command that makes this list.
        if grep -qx "$pid" <<< "$blocked" || [ "$ppid" -eq $$ ] || [ "$cmd" = "ps" ]; then
            continue
        fi
        rows+=("$pid" "$cpu" "$mem" "$cmd")
    done < <(ps -u "$me" -o pid=,ppid=,%cpu=,%mem=,comm= --sort=-%cpu)

    if [ ${#rows[@]} -eq 0 ]; then
        ui_info "$PM" "$page" "You have no processes that can be terminated."
        return
    fi

    pid=$(ui_table "$PM" \
        "$(ui_page "⛔ $page" "Select one of YOUR processes (sorted by CPU usage)\nOnly SIGTERM is sent, after a confirmation" "$PM" "$page")" \
        "PID|CPU %|MEM %|Command" --ok-label="Terminate…" "${rows[@]}") || return   # Cancel
    pid="${pid%%|*}"                      # "1234|1234" on double-click -> "1234"

    pm_check_pid "$page" "$pid" || return
    pname=$(ps -o comm= -p "$pid")

    # Confirmation. No / Cancel -> nothing is killed.
    ui_confirm "$PM" "$page" \
        "Are you sure you want to terminate $pname (PID $pid)?" || return

    # kill without options sends SIGTERM (polite "please stop").
    if kill "$pid" 2>/dev/null; then
        ui_success "$PM" "$page" \
            "Process $pname (PID $pid) terminated successfully (SIGTERM sent)."
    else
        ui_error "$PM" "$page" "Could not terminate process $pid."
    fi
}

# process_summary
# Counts processes by their STATE (first letter of the STAT column):
#   R = running, S = sleeping, D = waiting for disk (uninterruptible
#   sleep), I = idle kernel thread (counted as sleeping, like top does),
#   T = stopped, Z = zombie.
# Prints one line of markup for the subtitle of the menu.
process_summary() {
    local states total running sleeping other
    # stat= prints only the state, no header; cut -c1 keeps the first letter
    states=$(ps -eo stat= | cut -c1)
    total=$(echo "$states" | wc -l)
    running=$(echo "$states" | grep -c '^R')
    sleeping=$(echo "$states" | grep -c '^[SDI]')
    other=$((total - running - sleeping))     # stopped, zombie, ...
    printf '%s' "📊 Total <b>$total</b>   🟢 Running <b>$running</b>   💤 Sleeping <b>$sleeping</b>   ⚪ Other <b>$other</b>"
}

# ----- Process Management sub-menu -----
# Loops until the user chooses "Back to Main Menu" or presses Cancel.
process_management() {
    local choice
    while true; do
        # The summary is built again every time, so the numbers are fresh.
        choice=$(ui_menu "$PM" "$(ui_page "🧩 Process Management" "$(process_summary)" "$PM")" \
            1 "📋 Process Table"               "Top 50 by CPU, with a search filter" \
            2 "🔍 Search Process"              "Find processes by name (pgrep -a)" \
            3 "🆔 View Process ID"             "Show the PIDs of a name (pgrep)" \
            4 "📊 CPU and Memory Usage"        "Sorted ps list or a top snapshot" \
            5 "🔥 Top 5 CPU-hungry Processes"  "The 5 busiest processes right now" \
            6 "⛔ Terminate Process"           "Select one of YOUR processes to stop" \
            7 "🔙 Back to Main Menu"           "") || return     # Cancel -> main menu

        case "$choice" in
            1) pm_view_all ;;
            2) pm_search ;;
            3) pm_view_pid ;;
            4) pm_usage ;;
            5) pm_top5 ;;
            6) pm_terminate ;;
            7) return ;;
            *) ui_error "$PM" "" "Please select an option from the list." ;;
        esac
    done
}
