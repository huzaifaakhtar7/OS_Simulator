#!/bin/bash
# =====================================================================
# os_simulator.sh - Entry point of the OS Simulator (v2.0 Premium).
#
# This file only starts the program. The modules live in lib/ and are
# loaded here with "source" (it reads a file and runs it in THIS shell,
# so all its functions become available here):
#
#   lib/ui.sh          design system: colors, theme, dialog helpers
#   lib/log.sh         activity log and saved reports
#   lib/files.sh       Module 2: File Management (workspace/ only)
#   lib/process.sh     Module 3: Process Management
#   lib/scheduling.sh  Module 4: CPU Scheduling (Python algorithms)
#   lib/memory.sh      Module 5: Memory Allocation (Python algorithms)
#   lib/sync.sh        Module 6: Process Synchronization (Python)
#   lib/sysinfo.sh     Modules 7 + 8: System / Memory and Disk Info
#   lib/commands.sh    Module 9: Command Execution (safe commands only)
#   lib/settings.sh    ⚙️ Settings saved in config/settings.conf
#
# This file itself has: start-up checks, splash and welcome screens,
# Help, About, Exit (Module 10) and the main menu loop (Module 1).
#
# Zenity exit codes: 0 = OK/Yes, 1 = Cancel/No, -1 = error,
#                    and the window close button (X) also returns non-zero.
# =====================================================================

# ---------------------------------------------------------------------
# Step 1: Go into the folder where this script is saved.
# "$0" is the path of the script, dirname gives its folder.
# This way lib/, algorithms/, workspace/ and output/ are always found,
# even if the script is started from another folder or from the
# desktop launcher.
# ---------------------------------------------------------------------
cd "$(dirname "$0")" || exit 1

# Project information (shown in "About").
APP_VERSION="2.0"
APP_EDITION="Premium Edition"
STUDENT_NAME="Huzaifa Akhtar"
STUDENT_ID="25SP-028-AI"
COURSE="CSC-203 Operating Systems"
SEMESTER="Fall 2026"
UNIVERSITY="UIT University"

# ---------------------------------------------------------------------
# Step 2: zenity must exist before anything can be shown.
# If it is missing we cannot show a window, so we print to the terminal.
# ---------------------------------------------------------------------
if ! command -v zenity > /dev/null 2>&1; then
    echo "Error: zenity is not installed. Install it with: sudo apt install zenity"
    exit 1
fi

# ---------------------------------------------------------------------
# Step 3: load the modules. ui.sh and log.sh come first, because all
# the other files use their helper functions.
# ---------------------------------------------------------------------
for lib_file in ui log files process scheduling memory sync sysinfo commands settings; do
    if [ ! -f "lib/$lib_file.sh" ]; then
        echo "Error: lib/$lib_file.sh is missing. Please download the whole project."
        exit 1
    fi
    # shellcheck source=/dev/null
    source "lib/$lib_file.sh"
done

# Step 4: python3 is needed for Modules 4, 5 and 6.
if ! command -v python3 > /dev/null 2>&1; then
    ui_error "Start-up" "" "python3 is not installed.\nInstall it with: sudo apt install python3"
    exit 1
fi

# Make sure the working folders exist (-p = no error if already there).
mkdir -p algorithms workspace output logs config

# Read config/settings.conf (safe key=value parser, see lib/settings.sh).
settings_load

# ---------------------------------------------------------------------
# Start-up screens: splash (boot progress bar) and welcome message.
# ---------------------------------------------------------------------

# show_splash: "booting" progress bar, about 2.5 seconds.
# Lines with a number set the bar (0-100); lines starting with "#"
# change the text. The real checks already ran above.
show_splash() {
    {
        echo "10";  echo "# Loading kernel modules...";  sleep 0.5
        echo "35";  echo "# Checking Python...";         sleep 0.5
        echo "60";  echo "# Preparing workspace...";     sleep 0.5
        echo "85";  echo "# Starting services...";       sleep 0.5
        echo "95";  echo "# Ready!";                     sleep 0.5
        echo "100"
    } | ui_progress "Boot" "Booting OS Simulator $APP_VERSION..." --percentage=0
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

    zen --info --title="$(ui_title "Welcome")" --width="$MSG_W" \
        --text="$(ui_header "$greeting, $(escape_markup "$(whoami)")!" "OS Simulator $APP_VERSION · $APP_EDITION")\n\n<big>Welcome to <b>OS Simulator</b></big>\n<span foreground='$C_MUTED'>Bash • Zenity • Python 3</span>"
}

# ---------------------------------------------------------------------
# Help: a short guide for every module (main menu option "❓ Help").
# The text is written with a "here-document" (cat <<'HELP' ... HELP):
# everything between the two HELP lines is printed exactly as written.
# ---------------------------------------------------------------------
show_help() {
    cat <<'HELP' | ui_text "Help" ""
OS SIMULATOR - HELP

Choose a module in the main menu and press OK (or double-click it).
Cancel always goes back to the previous menu. The grey line at the
top of every window ("Home › ...") shows where you are.

The panel at the top of the main menu shows user, host, time, uptime,
CPU load, RAM and disk bars and the number of processes. In every list
the first row is selected by default.

1. FILE MANAGEMENT
   Create, display, read, rename, copy and delete files, and create
   and delete directories. Everything happens ONLY inside workspace/.
   Display Files shows a table (Type, Name, Size, Modified), and the
   same table is used to pick a file. Write to File appends the text
   you type; File Info shows size, permissions and modified time.
   Names must not be empty, contain "/" or "..", or start with "-".
   Deleting always asks "Are you sure?". A directory must be empty
   before it can be deleted.

2. PROCESS MANAGEMENT
   The top line shows how many processes are running / sleeping.
   Process Table: top 50 by CPU (PID, User, CPU%, MEM%, Command),
   with a "Filter" button to search by command or user name.
   Also: search by name, PIDs of a name, CPU and memory usage, Top 5.
   Terminate: select one of YOUR processes in a table (no typing).
   Never PID 1, the simulator itself or system processes.

3. CPU SCHEDULING
   FCFS, SJF, Priority (lower number = higher priority), Round Robin.
   Enter the number of processes (1-10), then Arrival Time and Burst
   Time (and Priority) of each process. Round Robin also needs the
   time quantum (default from Settings). Result: a colored Gantt
   chart (IDLE in grey) and "View Full Table" with CT, TAT, WT and
   the averages. The text result is saved in output/.
   Compare All      : runs all 4 on the same data, shows the best.
   Use Example Data : runs the lab manual example in one click.

4. MEMORY ALLOCATION
   First Fit, Best Fit, Worst Fit. Enter the block sizes and the
   process sizes. Result: a colored picture of every block (used part
   per process, free part grey) and "View Full Table".
   Compare All and Use Example Data work like above.

5. PROCESS SYNCHRONIZATION
   Several processes add 1 to a shared counter. Without a lock some
   updates are lost (race condition); with a lock it is always right.
   Try 4 processes and 50000 increments.

6. SYSTEM INFORMATION      : user, host, date, kernel, uptime.
7. MEMORY AND DISK INFO    : RAM and disk usage bars, free, df, du.
8. COMMAND EXECUTION       : run date, whoami, pwd, ls, uptime, uname -a.

EXTRA
   Save Report        : button in every result window; saves a copy
                        in output/ with the date and time in the name.
   View Activity Log  : history of all operations (logs/activity.log),
                        with a Clear Log button.
   Desktop launcher   : ./install_launcher.sh adds OS Simulator to the
                        app menu, ./uninstall_launcher.sh removes it.
   Settings           : dark theme, splash screen, notifications,
                        default Round Robin quantum, confirm before
                        exit. Saved in config/settings.conf.
   Exit               : asks for confirmation before closing.
HELP
}

# ---------------------------------------------------------------------
# About: project information (main menu option "ℹ️ About").
# The student name and ID are escaped, so even "<NAME>" is shown
# correctly and does not break the markup.
# ---------------------------------------------------------------------
show_about() {
    zen --info --title="$(ui_title "About")" --width="$MSG_W" \
        --text="$(ui_breadcrumb "About")\n\n$(ui_header "🖥️ OS Simulator" "Version $APP_VERSION · $APP_EDITION")\n\n<b>Course:</b> $COURSE\n<b>Semester:</b> $SEMESTER\n<b>University:</b> $UNIVERSITY\n\n<b>Student Name:</b> $(escape_markup "$STUDENT_NAME")\n<b>Student ID:</b> $(escape_markup "$STUDENT_ID")\n\n<span foreground='$C_MUTED'>Built with Bash, Zenity, Python 3 and Linux commands</span>"
}

# ---------------------------------------------------------------------
# Module 10: Exit with confirmation.
# ui_confirm returns 0 for Yes and 1 for No.
# Yes -> shutdown animation, then close.  No -> return to the menu.
# The question is asked unless "Confirm before exit" is Off in Settings
# (it is On by default).
# ---------------------------------------------------------------------
show_shutdown() {
    {
        echo "20";  echo "# Saving session...";        sleep 0.5
        echo "45";  echo "# Stopping services...";     sleep 0.5
        echo "70";  echo "# Unmounting workspace...";  sleep 0.5
        echo "95";  echo "# Goodbye, $(whoami)! 👋";   sleep 0.6
        echo "100"
    } | ui_progress "Exit" "Shutting down OS Simulator..." --percentage=0
}

confirm_exit() {
    if [ "$SET_CONFIRM_EXIT" = "off" ] || ui_confirm "Exit" "" "Are you sure you want to exit?"; then
        log_action "OS Simulator closed"
        show_shutdown
        exit 0
    fi
}

# ---------------------------------------------------------------------
# Program start: splash screen, then the welcome message.
# ---------------------------------------------------------------------
log_action "OS Simulator started by $(whoami)"
# The splash screen can be switched off in Settings.
[ "$SET_SPLASH" = "on" ] && show_splash
show_welcome

# ---------------------------------------------------------------------
# Module 1: Main menu loop.
# "while true" repeats forever; the only way out is "exit" in confirm_exit.
# The number column is hidden (ui_menu), but it is still the value that
# is returned. Exit keeps number 9; Activity Log (10), Settings (13),
# Help (11) and About (12) are shown above it. The dashboard (user,
# time, CPU, RAM, disk, processes) is built again every time, so the
# numbers are always fresh. The first row is the default selection.
# --height=MAIN_MENU_H comes after the normal menu height in the zenity
# command, and zenity uses the LAST value, so only this window is taller
# (all 13 options fit without scrolling).
# ---------------------------------------------------------------------
while true; do
    # "if ! choice=$(...)" runs the menu and checks its exit code at once:
    # non-zero means Cancel or window closed. We treat that like Exit
    # and ask for confirmation.
    if ! choice=$(ui_menu "Home" \
        "$(ui_page "🖥️ OS Simulator" "Version $APP_VERSION · $APP_EDITION" "")\n$(dashboard)\n\n<b>Select a module:</b>" \
        --height="$MAIN_MENU_H" \
        1  "📁 File Management"          "Files table, write, info, copy, delete" \
        2  "🧩 Process Management"       "Process table, search and terminate" \
        3  "🖥️ CPU Scheduling"           "FCFS, SJF, Priority and Round Robin" \
        4  "🧠 Memory Allocation"        "First Fit, Best Fit and Worst Fit" \
        5  "🔒 Process Synchronization"  "Race condition and Lock demo" \
        6  "ℹ️ System Information"       "User, host, kernel and uptime" \
        7  "💾 Memory and Disk Info"     "RAM, disk usage and folder size" \
        8  "⌨️ Command Execution"        "Run safe commands (date, ls, ...)" \
        10 "📜 View Activity Log"        "History of all operations" \
        13 "⚙️ Settings"                 "Theme, splash, notifications, quantum" \
        11 "❓ Help"                     "How to use every module" \
        12 "ℹ️ About"                    "Project, course and student info" \
        9  "🚪 Exit"                     "Shut down the simulator"); then
        confirm_exit
        continue        # user said No -> show the menu again
    fi

    # Call the function that matches the chosen option number.
    case "$choice" in
        1)  file_management ;;
        2)  process_management ;;
        3)  cpu_scheduling ;;
        4)  memory_allocation ;;
        5)  process_sync ;;
        6)  system_info ;;
        7)  memory_disk_info ;;
        8)  command_execution ;;
        9)  confirm_exit ;;
        10) view_activity_log ;;
        11) show_help ;;
        12) show_about ;;
        13) settings_menu ;;
        *)  ui_error "Home" "" "Please select an option from the list." ;;
    esac
done
