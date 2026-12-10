#!/bin/bash
# =====================================================================
# os_simulator.sh - Main application of the OS Simulator.
# Module 1  : Main menu (Zenity) that loops until the user chooses Exit.
# Module 2  : File Management (inside workspace/ only)
# Module 3  : Process Management
# Module 4  : CPU Scheduling (Python: fcfs, sjf, priority, round_robin)
# Module 5  : Memory Allocation (Python: first_fit, best_fit, worst_fit)
# Module 6  : Process Synchronization (Python: sync_counter)
# Module 7  : System Information
# Module 8  : Memory and Disk Information
# Module 9  : Command Execution (fixed list of safe commands)
# Module 10 : Exit with a "Are you sure?" confirmation.
#
# Every menu option calls its own Bash function.
#
# Zenity exit codes: 0 = OK/Yes, 1 = Cancel/No, -1 = error,
#                    and the window close button (X) also returns non-zero.
#
# Look and feel: all messages go through the helper functions
# msg_success / msg_error / msg_info / ask_confirm (see "Look and feel"
# below). They add colors and emojis with Pango markup and escape the
# text, so names with "&" or "<" (e.g. "a&b.txt") are shown safely.
# =====================================================================

# ---------------------------------------------------------------------
# Step 1: Go into the folder where this script is saved.
# "$0" is the path of the script, dirname gives its folder.
# This way algorithms/, workspace/ and output/ are always found,
# even if the script is started from some other folder.
# ---------------------------------------------------------------------
cd "$(dirname "$0")" || exit 1

# ---------------------------------------------------------------------
# Look and feel (only Zenity + Pango markup)
# Pango markup = small HTML-like tags inside --text:
#   <b>bold</b>   <big>bigger</big>   <span foreground='#c62828'>red</span>
# ---------------------------------------------------------------------
APP_ICON="computer"          # icon name from the system icon theme

# Same window sizes everywhere, so all windows look alike.
MSG_W=460                    # info / error / question / progress
FORM_W=460                   # entry and forms dialogs
MENU_W=680; MENU_H=520       # all menus and pick lists
TEXT_W=950; TEXT_H=580       # all text-info (output) windows

# Colors used in messages.
C_GREEN="#2e7d32"; C_RED="#c62828"; C_ORANGE="#ef6c00"; C_BLUE="#1565c0"

# escape_markup TEXT
# Replaces & < > with &amp; &lt; &gt; so user text (file or process
# names) cannot break the markup. The replacement is in quotes because
# in new bash versions an unquoted "&" means "the matched text".
escape_markup() {
    local s="$1"
    s="${s//&/"&amp;"}"
    s="${s//</"&lt;"}"
    s="${s//>/"&gt;"}"
    printf '%s' "$s"
}

# notify TEXT
# Small desktop pop-up. Runs in the background with a 5 second limit,
# and all output is hidden, so if notifications do not work on this
# system nothing happens (it is skipped silently).
notify() {
    ( timeout 5 zenity --notification --icon="$APP_ICON" --text="$1" > /dev/null 2>&1 & )
}

# msg_success TITLE TEXT  -> green ✅ message + notification pop-up
msg_success() {
    zenity --info --title="$1" --icon="emblem-default" --width="$MSG_W" \
        --text="<span foreground='$C_GREEN'><big><b>✅ Success</b></big></span>\n\n$(escape_markup "$2")"
    notify "✅ $2"
}

# msg_error TITLE TEXT  -> red ❌ message
msg_error() {
    zenity --error --title="$1" --icon="dialog-error" --width="$MSG_W" \
        --text="<span foreground='$C_RED'><big><b>❌ Error</b></big></span>\n\n$(escape_markup "$2")"
}

# msg_info TITLE TEXT  -> blue ℹ️ message (neither success nor error)
msg_info() {
    zenity --info --title="$1" --icon="dialog-information" --width="$MSG_W" \
        --text="<span foreground='$C_BLUE'><big><b>ℹ️ Information</b></big></span>\n\n$(escape_markup "$2")"
}

# ask_confirm TITLE TEXT  -> orange ⚠️ Yes/No question
# Returns 0 for Yes and 1 for No (or window closed), like zenity --question.
ask_confirm() {
    zenity --question --title="$1" --icon="dialog-warning" --width="$MSG_W" \
        --text="<span foreground='$C_ORANGE'><big><b>⚠️ Please Confirm</b></big></span>\n\n$(escape_markup "$2")"
}

# ---------------------------------------------------------------------
# Step 2: Check that the required programs are installed.
# "command -v" prints the path of a program, or fails if it is missing.
# If zenity is missing we cannot show a window, so we print to terminal.
# ---------------------------------------------------------------------
if ! command -v zenity > /dev/null 2>&1; then
    echo "Error: zenity is not installed. Install it with: sudo apt install zenity"
    exit 1
fi

if ! command -v python3 > /dev/null 2>&1; then
    msg_error "Missing Program" \
        "python3 is not installed.\nInstall it with: sudo apt install python3"
    exit 1
fi

# Make sure the working folders exist (-p = no error if already there).
mkdir -p algorithms workspace output

# ---------------------------------------------------------------------
# Module functions
# ---------------------------------------------------------------------
# ---------------------------------------------------------------------
# Module 2: File Management
# Every operation works ONLY inside the workspace/ folder.
# The user only types a plain name (like notes.txt); we always build the
# path ourselves as "$WORKSPACE/name", so the user can never leave it.
# ---------------------------------------------------------------------
WORKSPACE="workspace"

# validate_name NAME
# Checks a name typed by the user. Returns 0 if valid, 1 if invalid
# (and shows a Zenity error explaining why).
validate_name() {
    local name="$1"

    if [ -z "$name" ]; then
        msg_error "Invalid Name" "Name cannot be empty."
        return 1
    fi
    # "/" would let the user point to another folder.
    if [[ "$name" == */* ]]; then
        msg_error "Invalid Name" "Name must not contain \"/\"."
        return 1
    fi
    # ".." means "parent folder" - not allowed (stay inside workspace).
    if [[ "$name" == *..* ]]; then
        msg_error "Invalid Name" "Name must not contain \"..\"."
        return 1
    fi
    # A name starting with "-" looks like a command option (e.g. -rf).
    if [[ "$name" == -* ]]; then
        msg_error "Invalid Name" "Name must not start with \"-\"."
        return 1
    fi
    # "|" is used by Zenity to separate values, so we do not allow it.
    if [[ "$name" == *"|"* ]]; then
        msg_error "Invalid Name" "Name must not contain \"|\"."
        return 1
    fi
    return 0
}

# name_exists NAME
# Returns 0 if a file, folder or link with this name is already in workspace.
name_exists() {
    [ -e "$WORKSPACE/$1" ] || [ -L "$WORKSPACE/$1" ]
}

# ask_name TITLE TEXT
# Asks for a name with zenity --entry and prints it.
# Returns 1 if the user pressed Cancel or the name is invalid.
ask_name() {
    local name
    name=$(zenity --entry --width="$FORM_W" --title="$1" --text="$2") || return 1   # Cancel
    validate_name "$name" || return 1
    echo "$name"
}

# pick_item TYPE TITLE
# TYPE is "f" (files) or "d" (directories).
# Shows a list of matching items in workspace/ and prints the chosen name.
# Returns 1 if nothing is there, Cancel is pressed, or no row is chosen.
pick_item() {
    local type="$1" title="$2" items choice

    # find: only direct children of workspace (-mindepth/-maxdepth 1),
    # only the given type, print just the name (%f). sort = A to Z.
    # ! -name .gitkeep hides the empty placeholder file that git needs.
    # mapfile puts each line into one element of the "items" array.
    mapfile -t items < <(find "$WORKSPACE" -mindepth 1 -maxdepth 1 -type "$type" \
        ! -name .gitkeep -printf '%f\n' | sort)

    if [ ${#items[@]} -eq 0 ]; then
        if [ "$type" = "f" ]; then
            msg_error "$title" "No files found in workspace."
        else
            msg_error "$title" "No directories found in workspace."
        fi
        return 1
    fi

    choice=$(zenity --list --title="$title" --text="Select one:" \
        --column="Name" "${items[@]}" --width="$MENU_W" --height="$MENU_H") || return 1  # Cancel

    if [ -z "$choice" ]; then
        msg_error "$title" "Please select an item from the list."
        return 1
    fi
    # Some Zenity versions return "name|name" on double-click.
    echo "${choice%%|*}"
}

# ----- 1. Create File (touch) -----
fm_create_file() {
    local name
    name=$(ask_name "Create File" "Enter the new file name:") || return

    if name_exists "$name"; then
        msg_error "Create File" "\"$name\" already exists."
        return
    fi
    if touch "$WORKSPACE/$name"; then
        msg_success "Create File" "File \"$name\" created successfully."
    else
        msg_error "Create File" "Could not create file \"$name\"."
    fi
}

# ----- 2. Display Files (ls -l) -----
fm_display_files() {
    # ls -A lists everything (also hidden files) except . and ..
    # -I .gitkeep ignores the empty placeholder file that git needs.
    if [ -z "$(ls -A -I .gitkeep "$WORKSPACE")" ]; then
        msg_info "Display Files" "workspace is empty"
        return
    fi
    ls -lA -I .gitkeep "$WORKSPACE" | zenity --text-info --title="📂 Files in workspace" \
        --font="Monospace 10" --width="$TEXT_W" --height="$TEXT_H"
}

# ----- 3. Read File (cat) -----
fm_read_file() {
    local name
    name=$(pick_item f "Read File") || return

    if [ ! -s "$WORKSPACE/$name" ]; then      # -s = file has some content
        msg_info "Read File" "File \"$name\" is empty."
        return
    fi
    cat "$WORKSPACE/$name" | zenity --text-info --title="📄 Content of $name" \
        --font="Monospace 10" --width="$TEXT_W" --height="$TEXT_H"
}

# ----- 4. Rename File (mv) -----
fm_rename_file() {
    local old new
    old=$(pick_item f "Rename File") || return
    new=$(ask_name "Rename File" "Enter the new name for \"$old\":") || return

    if name_exists "$new"; then
        msg_error "Rename File" "\"$new\" already exists."
        return
    fi
    if mv "$WORKSPACE/$old" "$WORKSPACE/$new"; then
        msg_success "Rename File" "\"$old\" renamed to \"$new\" successfully."
    else
        msg_error "Rename File" "Could not rename \"$old\"."
    fi
}

# ----- 5. Copy File (cp) -----
fm_copy_file() {
    local src dest
    src=$(pick_item f "Copy File") || return
    dest=$(ask_name "Copy File" "Enter the name for the copy of \"$src\":") || return

    if name_exists "$dest"; then
        msg_error "Copy File" "\"$dest\" already exists."
        return
    fi
    if cp "$WORKSPACE/$src" "$WORKSPACE/$dest"; then
        msg_success "Copy File" "\"$src\" copied to \"$dest\" successfully."
    else
        msg_error "Copy File" "Could not copy \"$src\"."
    fi
}

# ----- 6. Delete File (rm) - with confirmation -----
fm_delete_file() {
    local name
    name=$(pick_item f "Delete File") || return

    # No / Cancel -> return without deleting.
    ask_confirm "Delete File" \
        "Are you sure you want to delete $name?" || return

    if rm "$WORKSPACE/$name"; then
        msg_success "Delete File" "File \"$name\" deleted successfully."
    else
        msg_error "Delete File" "Could not delete \"$name\"."
    fi
}

# ----- 7. Create Directory (mkdir) -----
fm_create_dir() {
    local name
    name=$(ask_name "Create Directory" "Enter the new directory name:") || return

    if name_exists "$name"; then
        msg_error "Create Directory" "\"$name\" already exists."
        return
    fi
    if mkdir "$WORKSPACE/$name"; then
        msg_success "Create Directory" "Directory \"$name\" created successfully."
    else
        msg_error "Create Directory" "Could not create directory \"$name\"."
    fi
}

# ----- 8. Delete Directory (rmdir) - with confirmation -----
fm_delete_dir() {
    local name
    name=$(pick_item d "Delete Directory") || return

    # rmdir only removes EMPTY folders, so check first and explain clearly.
    if [ -n "$(ls -A "$WORKSPACE/$name")" ]; then
        msg_error "Delete Directory" \
            "Directory \"$name\" is not empty.\nDelete the files inside it first."
        return
    fi

    ask_confirm "Delete Directory" \
        "Are you sure you want to delete $name?" || return

    if rmdir "$WORKSPACE/$name"; then
        msg_success "Delete Directory" "Directory \"$name\" deleted successfully."
    else
        msg_error "Delete Directory" "Could not delete directory \"$name\"."
    fi
}

# ----- File Management sub-menu -----
# Loops until the user chooses "Back to Main Menu" or presses Cancel.
file_management() {
    local choice
    while true; do
        choice=$(zenity --list \
            --title="📁 File Management" \
            --text="Workspace folder: $WORKSPACE/\nSelect an operation:" \
            --column="No." --column="Operation" \
            1 "📄 Create File" \
            2 "📂 Display Files" \
            3 "📖 Read File" \
            4 "✏️ Rename File" \
            5 "📋 Copy File" \
            6 "🗑️ Delete File" \
            7 "📁 Create Directory" \
            8 "🗂️ Delete Directory" \
            9 "🔙 Back to Main Menu" \
            --width="$MENU_W" --height="$MENU_H") || return   # Cancel -> back to main menu

        if [ -z "$choice" ]; then
            msg_error "No Selection" "Please select an option from the list."
            continue
        fi
        choice="${choice%%|*}"

        case "$choice" in
            1) fm_create_file ;;
            2) fm_display_files ;;
            3) fm_read_file ;;
            4) fm_rename_file ;;
            5) fm_copy_file ;;
            6) fm_delete_file ;;
            7) fm_create_dir ;;
            8) fm_delete_dir ;;
            9) return ;;
            *) msg_error "Invalid Option" "Invalid option selected." ;;
        esac
    done
}

# ---------------------------------------------------------------------
# Module 3: Process Management
# Uses ps, pgrep, top and kill. Never uses sudo, so the user can only
# ever affect his/her own processes. kill sends normal SIGTERM only.
# ---------------------------------------------------------------------

# show_text TITLE
# Reads text from stdin (a pipe) and shows it in a wide text window.
# Monospace font keeps the columns of ps/top straight.
show_text() {
    zenity --text-info --title="$1" --font="Monospace 10" \
        --width="$TEXT_W" --height="$TEXT_H"
}

# ask_process_name TITLE
# Asks a process name and prints it. Returns 1 on Cancel or bad input.
ask_process_name() {
    local name
    name=$(zenity --entry --width="$FORM_W" --title="$1" --text="Enter the process name (e.g. bash, firefox):") || return 1

    if [ -z "$name" ]; then
        msg_error "$1" "Process name cannot be empty."
        return 1
    fi
    # A name starting with "-" would look like a pgrep option.
    if [[ "$name" == -* ]]; then
        msg_error "$1" "Process name must not start with \"-\"."
        return 1
    fi
    echo "$name"
}

# ----- 1. View All Processes (ps aux) -----
pm_view_all() {
    ps aux | show_text "All Processes (ps aux)"
}

# ----- 2. Search Process (pgrep -a) -----
pm_search() {
    local name result
    name=$(ask_process_name "Search Process") || return

    # pgrep -a prints "PID full-command". "--" ends the options.
    result=$(pgrep -a -- "$name")
    if [ -z "$result" ]; then
        msg_info "Search Process" "No process found matching \"$name\"."
        return
    fi
    # Add a small header and show the result.
    { echo "Processes matching \"$name\":"; echo "PID   COMMAND"; echo "$result"; } \
        | show_text "Search Result: $name"
}

# ----- 3. View Process ID (pgrep) -----
pm_view_pid() {
    local name pids
    name=$(ask_process_name "View Process ID") || return

    # pgrep without options prints only the PIDs, one per line.
    pids=$(pgrep -- "$name")
    if [ -z "$pids" ]; then
        msg_info "View Process ID" "No process found with name \"$name\"."
        return
    fi
    msg_info "View Process ID" \
        "PID(s) of \"$name\":\n\n$pids"
}

# ----- 4. CPU and Memory Usage (ps sorted / top snapshot) -----
pm_usage() {
    local choice
    choice=$(zenity --list --title="CPU and Memory Usage" --text="Select a view:" \
        --column="No." --column="View" \
        1 "Top 20 processes by CPU usage (ps)" \
        2 "Snapshot of top command (top)" \
        --width="$MENU_W" --height="$MENU_H") || return   # Cancel

    case "${choice%%|*}" in
        1) ps -eo pid,user,%cpu,%mem,comm --sort=-%cpu | head -n 20 \
               | show_text "Top Processes by CPU Usage" ;;
        # -b = batch mode (plain text), -n 1 = only one update.
        2) top -b -n 1 | head -n 25 | show_text "top Snapshot" ;;
        *) msg_error "No Selection" "Please select an option from the list." ;;
    esac
}

# ----- 5. Terminate Process (kill = SIGTERM) -----
pm_terminate() {
    local pid owner pname me
    pid=$(zenity --entry --width="$FORM_W" --title="Terminate Process" --text="Enter the PID to terminate:") || return

    # Check 1: positive whole number (no 0, no minus, no letters).
    if ! [[ "$pid" =~ ^[1-9][0-9]*$ ]]; then
        msg_error "Terminate Process" "PID must be a positive number."
        return
    fi
    # Check 2: PID 1 is init/systemd - the most important process.
    if [ "$pid" -eq 1 ]; then
        msg_error "Terminate Process" "PID 1 is the init process. It cannot be terminated."
        return
    fi
    # Check 3: not this simulator ($$) and not its parent ($PPID, the terminal shell).
    if [ "$pid" -eq $$ ] || [ "$pid" -eq "$PPID" ]; then
        msg_error "Terminate Process" "You cannot terminate the OS Simulator itself."
        return
    fi
    # Check 4: process must exist. ps -p returns non-zero if it does not.
    if ! ps -p "$pid" > /dev/null 2>&1; then
        msg_error "Terminate Process" "No process exists with PID $pid."
        return
    fi

    # Read the owner and the name. "=" after the field hides the header,
    # user:32 stops ps from cutting long user names. tr removes spaces.
    owner=$(ps -o user:32= -p "$pid" | tr -d ' ')
    pname=$(ps -o comm= -p "$pid")
    me=$(whoami)

    # Check 5: only the current user's own processes.
    if [ "$owner" != "$me" ]; then
        msg_error "Terminate Process" \
            "Process $pid ($pname) belongs to user \"$owner\".\nYou can only terminate your own processes."
        return
    fi
    # Check 6: essential desktop/system processes are protected.
    # The "*" patterns also match longer names (e.g. gnome-session-binary).
    case "$pname" in
        systemd*|gnome-shell|gnome-session*|Xorg|Xwayland|dbus-daemon|dbus-broker*|\
        pulseaudio|pipewire*|wireplumber|sshd|login)
            msg_error "Terminate Process" \
                "\"$pname\" is an essential system process.\nIt cannot be terminated."
            return ;;
    esac

    # Confirmation. No / Cancel -> nothing is killed.
    ask_confirm "Terminate Process" \
        "Are you sure you want to terminate $pname (PID $pid)?" || return

    # kill without options sends SIGTERM (polite "please stop").
    if kill "$pid" 2>/dev/null; then
        msg_success "Terminate Process" \
            "Process $pname (PID $pid) terminated successfully (SIGTERM sent)."
    else
        msg_error "Terminate Process" "Could not terminate process $pid."
    fi
}

# ----- Process Management sub-menu -----
# Loops until the user chooses "Back to Main Menu" or presses Cancel.
process_management() {
    local choice
    while true; do
        choice=$(zenity --list \
            --title="⚙️ Process Management" \
            --text="Select an operation:" \
            --column="No." --column="Operation" \
            1 "📋 View All Processes" \
            2 "🔍 Search Process" \
            3 "🆔 View Process ID" \
            4 "📊 CPU and Memory Usage" \
            5 "⛔ Terminate Process" \
            6 "🔙 Back to Main Menu" \
            --width="$MENU_W" --height="$MENU_H") || return   # Cancel -> back to main menu

        if [ -z "$choice" ]; then
            msg_error "No Selection" "Please select an option from the list."
            continue
        fi
        choice="${choice%%|*}"

        case "$choice" in
            1) pm_view_all ;;
            2) pm_search ;;
            3) pm_view_pid ;;
            4) pm_usage ;;
            5) pm_terminate ;;
            6) return ;;
            *) msg_error "Invalid Option" "Invalid option selected." ;;
        esac
    done
}

# ---------------------------------------------------------------------
# Module 4: CPU Scheduling Algorithms (FCFS, SJF, Priority, Round Robin)
# Bash collects the input with Zenity, runs the Python algorithm with
# command-line arguments, saves the result in output/ and shows it.
# All values are limited to 3 digits (0-999) to keep the output readable.
# ---------------------------------------------------------------------

# run_cpu_algorithm NAME FILE
# NAME = shown in titles, FILE = python file name without .py
run_cpu_algorithm() {
    local name="$1" file="$2" n i result at bt pr quantum out_file
    local -a args

    # Round Robin needs the time quantum first (it is the first argument).
    if [ "$file" = "round_robin" ]; then
        quantum=$(zenity --entry --width="$FORM_W" --title="$name" --text="Enter the Time Quantum (1-999):") || return
        if ! [[ "$quantum" =~ ^[1-9][0-9]{0,2}$ ]]; then
            msg_error "$name" "Time quantum must be a whole number from 1 to 999."
            return
        fi
        args+=("$quantum")
    fi

    # ask_count is defined in Module 5 (checks 1-10).
    n=$(ask_count "$name" "processes") || return
    args+=("$n")

    # One form per process: Arrival Time, Burst Time (and Priority).
    for ((i = 1; i <= n; i++)); do
        if [ "$file" = "priority" ]; then
            result=$(zenity --forms --width="$FORM_W" --title="Process P$i" --separator="|" \
                --text="Enter the details of process P$i\n(lower priority number = higher priority)" \
                --add-entry="Arrival Time" --add-entry="Burst Time" \
                --add-entry="Priority") || return
        else
            result=$(zenity --forms --width="$FORM_W" --title="Process P$i" --separator="|" \
                --text="Enter the details of process P$i" \
                --add-entry="Arrival Time" --add-entry="Burst Time") || return
        fi

        # Split "AT|BT|PR" at "|" into at, bt, pr.
        IFS='|' read -r at bt pr <<< "$result"

        # AT: 0 or more. ^[0-9]{1,3}$ = 1 to 3 digits, nothing else.
        if ! [[ "$at" =~ ^[0-9]{1,3}$ ]]; then
            msg_error "Process P$i" "Arrival Time of P$i must be a whole number from 0 to 999."
            return
        fi
        # BT: 1 or more (first digit cannot be 0).
        if ! [[ "$bt" =~ ^[1-9][0-9]{0,2}$ ]]; then
            msg_error "Process P$i" "Burst Time of P$i must be a whole number from 1 to 999."
            return
        fi
        args+=("$at" "$bt")

        if [ "$file" = "priority" ]; then
            if ! [[ "$pr" =~ ^[0-9]{1,3}$ ]]; then
                msg_error "Process P$i" "Priority of P$i must be a whole number from 0 to 999."
                return
            fi
            args+=("$pr")
        fi
    done

    out_file="output/${file}_result.txt"

    # Run Python directly with the argument list (no eval / bash -c).
    if python3 "algorithms/$file.py" "${args[@]}" > "$out_file" 2>&1; then
        zenity --text-info --title="$name Result" --filename="$out_file" \
            --font="Monospace 10" --width="$TEXT_W" --height="$TEXT_H"
    else
        # exit code 1 -> the file contains the "Error: ..." message
        msg_error "$name Error" "$(cat "$out_file")"
    fi
}

# ----- CPU Scheduling sub-menu -----
# Loops until the user chooses "Back to Main Menu" or presses Cancel.
cpu_scheduling() {
    local choice
    while true; do
        choice=$(zenity --list \
            --title="🖥️ CPU Scheduling Algorithms" \
            --text="Select an algorithm:" \
            --column="No." --column="Algorithm" \
            1 "1️⃣ FCFS (First Come First Serve)" \
            2 "⏱️ SJF (Shortest Job First, Non-Preemptive)" \
            3 "⭐ Priority Scheduling (Non-Preemptive)" \
            4 "🔄 Round Robin" \
            5 "🔙 Back to Main Menu" \
            --width="$MENU_W" --height="$MENU_H") || return   # Cancel -> back to main menu

        if [ -z "$choice" ]; then
            msg_error "No Selection" "Please select an option from the list."
            continue
        fi
        choice="${choice%%|*}"

        case "$choice" in
            1) run_cpu_algorithm "FCFS" fcfs ;;
            2) run_cpu_algorithm "SJF" sjf ;;
            3) run_cpu_algorithm "Priority Scheduling" priority ;;
            4) run_cpu_algorithm "Round Robin" round_robin ;;
            5) return ;;
            *) msg_error "Invalid Option" "Invalid option selected." ;;
        esac
    done
}

# ---------------------------------------------------------------------
# Module 5: Memory Allocation Algorithms (First Fit, Best Fit, Worst Fit)
# Bash collects the input with Zenity, runs the Python algorithm with
# command-line arguments, saves the result in output/ and shows it.
# ---------------------------------------------------------------------

# ask_count TITLE WHAT
# Asks "how many" (1-10) and prints the number. Returns 1 on Cancel/bad input.
ask_count() {
    local n
    n=$(zenity --entry --width="$FORM_W" --title="$1" --text="Enter the number of $2 (1-10):") || return 1

    # ^[1-9][0-9]*$ = whole number without leading zero, minus or letters.
    # ${#n} = number of digits; checked first so a huge number cannot
    # break the "-gt" test (bash cannot compare numbers that big).
    if ! [[ "$n" =~ ^[1-9][0-9]*$ ]] || [ ${#n} -gt 2 ] || [ "$n" -gt 10 ]; then
        msg_error "$1" "Number of $2 must be a whole number from 1 to 10."
        return 1
    fi
    echo "$n"
}

# ask_sizes TITLE LABEL COUNT
# Shows one zenity --forms window with COUNT fields (e.g. "Block 1 size").
# Prints the sizes separated by spaces. Returns 1 on Cancel/bad input.
ask_sizes() {
    local title="$1" label="$2" count="$3" i result sizes v
    local fields=()

    # Build the list of form fields: --add-entry="Block 1 size" ...
    for ((i = 1; i <= count; i++)); do
        fields+=(--add-entry="$label $i size")
    done

    # zenity --forms returns all values in one line, separated by "|".
    result=$(zenity --forms --width="$FORM_W" --title="$title" --text="Enter the $label sizes:" \
        --separator="|" "${fields[@]}") || return 1   # Cancel

    # Split the line at "|" into the array "sizes".
    IFS='|' read -r -a sizes <<< "$result"

    if [ ${#sizes[@]} -ne "$count" ]; then
        msg_error "$title" "Please fill in all $count $label sizes."
        return 1
    fi
    for v in "${sizes[@]}"; do
        if ! [[ "$v" =~ ^[1-9][0-9]*$ ]]; then
            msg_error "$title" \
                "Invalid $label size: \"$v\"\nSizes must be whole numbers of 1 or more."
            return 1
        fi
    done
    echo "${sizes[*]}"
}

# run_memory_algorithm NAME FILE
# NAME = shown in titles (e.g. "First Fit"), FILE = python file without .py
run_memory_algorithm() {
    local name="$1" file="$2" nb np blocks procs out_file
    local -a args b_arr p_arr

    nb=$(ask_count "$name" "memory blocks") || return
    blocks=$(ask_sizes "$name" "Block" "$nb") || return
    np=$(ask_count "$name" "processes") || return
    procs=$(ask_sizes "$name" "Process" "$np") || return

    # Build the argument list: nb B1 B2 .. np P1 P2 ..
    # $blocks and $procs only contain checked numbers, so splitting
    # them at spaces with "read -a" is safe.
    read -r -a b_arr <<< "$blocks"
    read -r -a p_arr <<< "$procs"
    args=("$nb" "${b_arr[@]}" "$np" "${p_arr[@]}")

    out_file="output/${file}_result.txt"

    # Run Python directly (no eval / bash -c). 2>&1 saves errors too.
    if python3 "algorithms/$file.py" "${args[@]}" > "$out_file" 2>&1; then
        zenity --text-info --title="$name Result" --filename="$out_file" \
            --font="Monospace 10" --width="$TEXT_W" --height="$TEXT_H"
    else
        msg_error "$name Error" "$(cat "$out_file")"
    fi
}

# ----- Memory Allocation sub-menu -----
# Loops until the user chooses "Back to Main Menu" or presses Cancel.
memory_allocation() {
    local choice
    while true; do
        choice=$(zenity --list \
            --title="🧠 Memory Allocation Algorithms" \
            --text="Select an algorithm:" \
            --column="No." --column="Algorithm" \
            1 "🥇 First Fit" \
            2 "🎯 Best Fit" \
            3 "📦 Worst Fit" \
            4 "🔙 Back to Main Menu" \
            --width="$MENU_W" --height="$MENU_H") || return   # Cancel -> back to main menu

        if [ -z "$choice" ]; then
            msg_error "No Selection" "Please select an option from the list."
            continue
        fi
        choice="${choice%%|*}"

        case "$choice" in
            1) run_memory_algorithm "First Fit" first_fit ;;
            2) run_memory_algorithm "Best Fit"  best_fit ;;
            3) run_memory_algorithm "Worst Fit" worst_fit ;;
            4) return ;;
            *) msg_error "Invalid Option" "Invalid option selected." ;;
        esac
    done
}

# ---------------------------------------------------------------------
# Module 6: Process Synchronization
# Runs algorithms/sync_counter.py, which shows a race condition
# (without lock) and its fix (with multiprocessing.Lock).
# ---------------------------------------------------------------------
process_sync() {
    local result n_proc n_inc out_file="output/sync_result.txt" rc

    # One form with two fields. Values come back separated by "|".
    result=$(zenity --forms --width="$FORM_W" --title="Process Synchronization" \
        --text="Shared counter demo (race condition and Lock)\nSuggested: 4 processes, 50000 increments" \
        --separator="|" \
        --add-entry="Number of processes (1-10)" \
        --add-entry="Increments per process (1-100000)") || return   # Cancel

    # Split "4|50000" into the two variables.
    IFS='|' read -r n_proc n_inc <<< "$result"

    if ! [[ "$n_proc" =~ ^[1-9][0-9]*$ ]] || [ ${#n_proc} -gt 2 ] || [ "$n_proc" -gt 10 ]; then
        msg_error "Process Synchronization" \
            "Number of processes must be a whole number from 1 to 10."
        return
    fi
    # ${#n_inc} = number of digits; more than 6 digits is surely too big.
    if ! [[ "$n_inc" =~ ^[1-9][0-9]*$ ]] || [ ${#n_inc} -gt 6 ] || [ "$n_inc" -gt 100000 ]; then
        msg_error "Process Synchronization" \
            "Increments per process must be a whole number from 1 to 100000."
        return
    fi

    # Run Python while a pulsating progress window is shown.
    # The group { ... } writes nothing to the pipe while Python runs,
    # then "echo 100" tells zenity we are done and --auto-close closes it.
    # The exit code of Python is saved in a small file, because the
    # group runs in a pipeline (a sub-shell) and cannot set our variables.
    {
        python3 algorithms/sync_counter.py "$n_proc" "$n_inc" > "$out_file" 2>&1
        echo $? > output/sync_status.txt
        echo 100
    } | zenity --progress --pulsate --auto-close --no-cancel --width="$MSG_W" \
        --title="Process Synchronization" --text="Running, please wait..."

    rc=$(cat output/sync_status.txt 2>/dev/null)
    rm -f output/sync_status.txt

    if [ "$rc" = "0" ]; then
        zenity --text-info --title="Process Synchronization Result" \
            --filename="$out_file" --font="Monospace 10" --width="$TEXT_W" --height="$TEXT_H"
    else
        msg_error "Process Synchronization" "$(cat "$out_file")"
    fi
}

# ---------------------------------------------------------------------
# Module 7: System Information
# Collects information with standard commands and shows one report.
# The report is built inside { ... } and sent through a pipe to
# show_text (defined in Module 3), which opens a zenity --text-info window.
# ---------------------------------------------------------------------
system_info() {
    {
        echo "SYSTEM INFORMATION"
        echo "=================================================="
        echo "User Name      : $(whoami)"
        echo "Host Name      : $(hostname)"
        echo "Date and Time  : $(date)"
        echo "Architecture   : $(uname -m)"
        echo "Uptime         : $(uptime -p)"
        echo
        echo "Kernel and System (uname -a):"
        echo "--------------------------------------------------"
        uname -a
        echo
        echo "Uptime and Load (uptime):"
        echo "--------------------------------------------------"
        uptime
    } | show_text "ℹ️ System Information"
}

# ---------------------------------------------------------------------
# Module 8: Memory and Disk Information
# RAM values are taken from the "Mem:" line of free -h:
#   Mem:  total  used  free  shared  buff/cache  available
#         $2     $3    $4    $5      $6          $7
# ---------------------------------------------------------------------
memory_disk_info() {
    local total used avail

    # awk finds the line starting with "Mem:" and prints one column.
    total=$(free -h | awk '/^Mem:/ {print $2}')
    used=$(free -h | awk '/^Mem:/ {print $3}')
    avail=$(free -h | awk '/^Mem:/ {print $7}')

    {
        echo "MEMORY AND DISK INFORMATION"
        echo "=================================================="
        echo "Total RAM      : $total"
        echo "Used RAM       : $used"
        echo "Available RAM  : $avail"
        echo
        echo "Memory Usage (free -h):"
        echo "--------------------------------------------------"
        free -h
        echo
        echo "Disk Usage (df -h):"
        echo "--------------------------------------------------"
        df -h
        echo
        echo "Project Folder Size (du -sh .):"
        echo "--------------------------------------------------"
        # "." = current folder; the script did "cd" into the project folder.
        du -sh .
    } | show_text "💾 Memory and Disk Information"
}

# ---------------------------------------------------------------------
# Module 9: Command Execution (safe commands only)
# The user can only CHOOSE from a fixed list - nothing is typed.
# The case statement maps every choice to one fixed command, so no
# user text is ever run (no eval, no bash -c, no sudo).
# ---------------------------------------------------------------------
command_execution() {
    local choice cmd_name output
    while true; do
        choice=$(zenity --list \
            --title="⌨️ Command Execution" \
            --text="Select a safe command to run:" \
            --column="No." --column="Command" --column="Description" \
            1 "date"     "Show the current date and time" \
            2 "whoami"   "Show the current user name" \
            3 "pwd"      "Show the current folder" \
            4 "ls"       "List the files of the project folder" \
            5 "uptime"   "Show how long the system has been running" \
            6 "uname -a" "Show kernel and system information" \
            7 "🔙 Back to Main Menu" "" \
            --width="$MENU_W" --height="$MENU_H") || return   # Cancel -> back to main menu

        if [ -z "$choice" ]; then
            msg_error "No Selection" "Please select a command from the list."
            continue
        fi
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
            *) msg_error "Invalid Option" "Invalid option selected."
               continue ;;
        esac

        # Show the command and its output. show_text is defined in Module 3.
        { echo "\$ $cmd_name"; echo; echo "$output"; } | show_text "⌨️ Command: $cmd_name"
    done
}

# ---------------------------------------------------------------------
# Module 10: Exit with confirmation.
# ask_confirm returns 0 for Yes and 1 for No.
# Yes -> shutdown animation, then close.  No -> return to the menu.
# ---------------------------------------------------------------------
confirm_exit() {
    if ask_confirm "🚪 Exit" "Are you sure you want to exit?"; then
        show_shutdown
        exit 0
    fi
}

# show_shutdown: progress bar shown while "shutting down".
# Lines with a number set the bar (0-100); lines starting with "#"
# change the text. --auto-close closes the window at 100%.
show_shutdown() {
    {
        echo "20";  echo "# Saving session...";        sleep 0.5
        echo "45";  echo "# Stopping services...";     sleep 0.5
        echo "70";  echo "# Unmounting workspace...";  sleep 0.5
        echo "95";  echo "# Goodbye, $(whoami)! 👋";   sleep 0.6
        echo "100"
    } | zenity --progress --title="🚪 OS Simulator" --width="$MSG_W" \
        --text="Shutting down OS Simulator..." --percentage=0 \
        --auto-close --no-cancel
}

# ---------------------------------------------------------------------
# Start-up screens: splash (boot progress bar) and welcome message.
# ---------------------------------------------------------------------

# show_splash: "booting" progress bar, about 2.5 seconds.
# The real checks (zenity, python3, folders) already ran above;
# this window only shows the steps in a nice way.
show_splash() {
    {
        echo "10";  echo "# Loading kernel modules...";  sleep 0.5
        echo "35";  echo "# Checking Python...";         sleep 0.5
        echo "60";  echo "# Preparing workspace...";     sleep 0.5
        echo "85";  echo "# Starting services...";       sleep 0.5
        echo "95";  echo "# Ready!";                     sleep 0.5
        echo "100"
    } | zenity --progress --title="🖥️ OS Simulator" --width="$MSG_W" \
        --text="Booting OS Simulator..." --percentage=0 \
        --auto-close --no-cancel
}

# show_welcome: greeting that depends on the time of day.
show_welcome() {
    local hour greeting
    # date +%H gives the hour 00-23. "10#" makes bash read "08" and
    # "09" as normal decimal numbers (a leading 0 would mean octal).
    hour=$((10#$(date +%H)))
    if [ "$hour" -lt 12 ]; then
        greeting="🌅 Good Morning"
    elif [ "$hour" -lt 17 ]; then
        greeting="☀️ Good Afternoon"
    else
        greeting="🌙 Good Evening"
    fi

    zenity --info --title="👋 Welcome" --icon="$APP_ICON" --width="$MSG_W" \
        --text="<span size='x-large' foreground='$C_BLUE'><b>$greeting, $(escape_markup "$(whoami)")!</b></span>\n\n<big>Welcome to <b>OS Simulator</b></big>\n<span foreground='gray'>Bash • Zenity • Python 3</span>"
}

# status_line: one coloured line for the top of the main menu:
# user, host name, current time and RAM usage in percent.
status_line() {
    local ram
    # free (in KB): on the "Mem:" line $2 = total, $3 = used.
    ram=$(free | awk '/^Mem:/ {printf "%d", $3 * 100 / $2}')
    echo "<span foreground='$C_BLUE'>👤 <b>$(escape_markup "$(whoami)")</b>    🖥️ <b>$(escape_markup "$(hostname)")</b>    🕒 <b>$(date '+%H:%M')</b>    🧠 RAM used: <b>${ram}%</b></span>"
}

# ---------------------------------------------------------------------
# Program start: splash screen, then the welcome message.
# ---------------------------------------------------------------------
show_splash
show_welcome

# ---------------------------------------------------------------------
# Module 1: Main menu loop.
# "while true" repeats forever; the only way out is "exit" in confirm_exit.
# ---------------------------------------------------------------------
while true; do
    # Show the menu. Column 1 (No.) is hidden with --hide-column=1, but it
    # is still the value that zenity returns when a row is chosen.
    # The status line is built again every time, so time and RAM are fresh.
    choice=$(zenity --list \
        --title="🖥️ Operating System Simulator" \
        --text="$(status_line)\n\n<b>Select a module:</b>" \
        --column="No." --column="Module" --column="Description" \
        --hide-column=1 \
        1 "📁 File Management"            "Create, read, copy, rename and delete files" \
        2 "⚙️ Process Management"         "View, search and terminate processes" \
        3 "🖥️ CPU Scheduling"             "FCFS, SJF, Priority and Round Robin" \
        4 "🧠 Memory Allocation"          "First Fit, Best Fit and Worst Fit" \
        5 "🔒 Process Synchronization"    "Race condition and Lock demo" \
        6 "ℹ️ System Information"         "User, host, kernel and uptime" \
        7 "💾 Memory and Disk Info"       "RAM, disk usage and folder size" \
        8 "⌨️ Command Execution"          "Run safe commands (date, ls, ...)" \
        9 "🚪 Exit"                       "Shut down the simulator" \
        --width="$MENU_W" --height="$MENU_H")

    # $? = exit code of zenity. Non-zero means Cancel or window closed.
    # In that case we treat it like Exit and ask for confirmation.
    if [ $? -ne 0 ]; then
        confirm_exit
        continue        # user said No -> show the menu again
    fi

    # OK pressed but no row selected -> show error and show menu again.
    if [ -z "$choice" ]; then
        msg_error "No Selection" "Please select an option from the list."
        continue
    fi

    # Some Zenity versions return "1|1" when a row is double-clicked.
    # ${choice%%|*} keeps only the part before the first "|".
    choice="${choice%%|*}"

    # Call the function that matches the chosen option number.
    case "$choice" in
        1) file_management ;;
        2) process_management ;;
        3) cpu_scheduling ;;
        4) memory_allocation ;;
        5) process_sync ;;
        6) system_info ;;
        7) memory_disk_info ;;
        8) command_execution ;;
        9) confirm_exit ;;
        *) msg_error "Invalid Option" "Invalid option selected." ;;
    esac
done
