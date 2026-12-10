#!/bin/bash
# =====================================================================
# os_simulator.sh - Main application of the OS Simulator.
# Module 1  : Main menu (Zenity) that loops until the user chooses Exit.
# Module 10 : Exit with a "Are you sure?" confirmation.
#
# Every menu option calls its own Bash function. For now each function
# only shows a "Coming soon" message; the real work is added later.
#
# Zenity exit codes: 0 = OK/Yes, 1 = Cancel/No, -1 = error,
#                    and the window close button (X) also returns non-zero.
# =====================================================================

# ---------------------------------------------------------------------
# Step 1: Go into the folder where this script is saved.
# "$0" is the path of the script, dirname gives its folder.
# This way algorithms/, workspace/ and output/ are always found,
# even if the script is started from some other folder.
# ---------------------------------------------------------------------
cd "$(dirname "$0")" || exit 1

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
    zenity --error --title="Missing Program" \
        --text="python3 is not installed.\nInstall it with: sudo apt install python3"
    exit 1
fi

# Make sure the working folders exist (-p = no error if already there).
mkdir -p algorithms workspace output

# ---------------------------------------------------------------------
# Module functions (placeholders for now - "Coming soon")
# ---------------------------------------------------------------------
file_management() {
    zenity --info --title="File Management" --text="Coming soon"
}

process_management() {
    zenity --info --title="Process Management" --text="Coming soon"
}

cpu_scheduling() {
    zenity --info --title="CPU Scheduling Algorithms" --text="Coming soon"
}

memory_allocation() {
    zenity --info --title="Memory Allocation Algorithms" --text="Coming soon"
}

process_sync() {
    zenity --info --title="Process Synchronization" --text="Coming soon"
}

system_info() {
    zenity --info --title="System Information" --text="Coming soon"
}

memory_disk_info() {
    zenity --info --title="Memory and Disk Information" --text="Coming soon"
}

command_execution() {
    zenity --info --title="Command Execution" --text="Coming soon"
}

# ---------------------------------------------------------------------
# Module 10: Exit with confirmation.
# zenity --question returns 0 for Yes and 1 for No.
# Yes -> close the app.  No -> just return, the loop shows the menu again.
# ---------------------------------------------------------------------
confirm_exit() {
    if zenity --question --title="Exit" --text="Are you sure you want to exit?"; then
        zenity --info --title="Goodbye" --text="Thank you for using OS Simulator!" --timeout=2
        exit 0
    fi
}

# ---------------------------------------------------------------------
# Module 1: Main menu loop.
# "while true" repeats forever; the only way out is "exit" in confirm_exit.
# ---------------------------------------------------------------------
while true; do
    # Show the menu. The first column (No.) is returned when a row is chosen.
    # Width/height are big enough so all 9 options fit without scrolling.
    choice=$(zenity --list \
        --title="Operating System Simulator" \
        --text="Select an option:" \
        --column="No." --column="Option" \
        1 "File Management" \
        2 "Process Management" \
        3 "CPU Scheduling Algorithms" \
        4 "Memory Allocation Algorithms" \
        5 "Process Synchronization" \
        6 "System Information" \
        7 "Memory and Disk Information" \
        8 "Command Execution" \
        9 "Exit" \
        --width=500 --height=480)

    # $? = exit code of zenity. Non-zero means Cancel or window closed.
    # In that case we treat it like Exit and ask for confirmation.
    if [ $? -ne 0 ]; then
        confirm_exit
        continue        # user said No -> show the menu again
    fi

    # OK pressed but no row selected -> show error and show menu again.
    if [ -z "$choice" ]; then
        zenity --error --title="No Selection" --text="Please select an option from the list."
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
        *) zenity --error --title="Invalid Option" --text="Invalid option selected." ;;
    esac
done
