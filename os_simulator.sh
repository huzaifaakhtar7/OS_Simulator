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
# Module functions (others are still "Coming soon" placeholders)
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
        zenity --error --title="Invalid Name" --text="Name cannot be empty."
        return 1
    fi
    # "/" would let the user point to another folder.
    if [[ "$name" == */* ]]; then
        zenity --error --title="Invalid Name" --text="Name must not contain \"/\"."
        return 1
    fi
    # ".." means "parent folder" - not allowed (stay inside workspace).
    if [[ "$name" == *..* ]]; then
        zenity --error --title="Invalid Name" --text="Name must not contain \"..\"."
        return 1
    fi
    # A name starting with "-" looks like a command option (e.g. -rf).
    if [[ "$name" == -* ]]; then
        zenity --error --title="Invalid Name" --text="Name must not start with \"-\"."
        return 1
    fi
    # "|" is used by Zenity to separate values, so we do not allow it.
    if [[ "$name" == *"|"* ]]; then
        zenity --error --title="Invalid Name" --text="Name must not contain \"|\"."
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
    name=$(zenity --entry --title="$1" --text="$2") || return 1   # Cancel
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
    # mapfile puts each line into one element of the "items" array.
    mapfile -t items < <(find "$WORKSPACE" -mindepth 1 -maxdepth 1 -type "$type" -printf '%f\n' | sort)

    if [ ${#items[@]} -eq 0 ]; then
        if [ "$type" = "f" ]; then
            zenity --error --title="$title" --text="No files found in workspace."
        else
            zenity --error --title="$title" --text="No directories found in workspace."
        fi
        return 1
    fi

    choice=$(zenity --list --title="$title" --text="Select one:" \
        --column="Name" "${items[@]}" --width=400 --height=400) || return 1  # Cancel

    if [ -z "$choice" ]; then
        zenity --error --title="$title" --text="Please select an item from the list."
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
        zenity --error --title="Create File" --text="\"$name\" already exists."
        return
    fi
    if touch "$WORKSPACE/$name"; then
        zenity --info --title="Create File" --text="File \"$name\" created successfully."
    else
        zenity --error --title="Create File" --text="Could not create file \"$name\"."
    fi
}

# ----- 2. Display Files (ls -l) -----
fm_display_files() {
    # ls -A lists everything (also hidden files) except . and ..
    if [ -z "$(ls -A "$WORKSPACE")" ]; then
        zenity --info --title="Display Files" --text="workspace is empty"
        return
    fi
    ls -l "$WORKSPACE" | zenity --text-info --title="Files in workspace" \
        --width=650 --height=400
}

# ----- 3. Read File (cat) -----
fm_read_file() {
    local name
    name=$(pick_item f "Read File") || return

    if [ ! -s "$WORKSPACE/$name" ]; then      # -s = file has some content
        zenity --info --title="Read File" --text="File \"$name\" is empty."
        return
    fi
    cat "$WORKSPACE/$name" | zenity --text-info --title="Content of $name" \
        --width=650 --height=450
}

# ----- 4. Rename File (mv) -----
fm_rename_file() {
    local old new
    old=$(pick_item f "Rename File") || return
    new=$(ask_name "Rename File" "Enter the new name for \"$old\":") || return

    if name_exists "$new"; then
        zenity --error --title="Rename File" --text="\"$new\" already exists."
        return
    fi
    if mv "$WORKSPACE/$old" "$WORKSPACE/$new"; then
        zenity --info --title="Rename File" --text="\"$old\" renamed to \"$new\" successfully."
    else
        zenity --error --title="Rename File" --text="Could not rename \"$old\"."
    fi
}

# ----- 5. Copy File (cp) -----
fm_copy_file() {
    local src dest
    src=$(pick_item f "Copy File") || return
    dest=$(ask_name "Copy File" "Enter the name for the copy of \"$src\":") || return

    if name_exists "$dest"; then
        zenity --error --title="Copy File" --text="\"$dest\" already exists."
        return
    fi
    if cp "$WORKSPACE/$src" "$WORKSPACE/$dest"; then
        zenity --info --title="Copy File" --text="\"$src\" copied to \"$dest\" successfully."
    else
        zenity --error --title="Copy File" --text="Could not copy \"$src\"."
    fi
}

# ----- 6. Delete File (rm) - with confirmation -----
fm_delete_file() {
    local name
    name=$(pick_item f "Delete File") || return

    # No / Cancel -> return without deleting.
    zenity --question --title="Delete File" \
        --text="Are you sure you want to delete $name?" || return

    if rm "$WORKSPACE/$name"; then
        zenity --info --title="Delete File" --text="File \"$name\" deleted successfully."
    else
        zenity --error --title="Delete File" --text="Could not delete \"$name\"."
    fi
}

# ----- 7. Create Directory (mkdir) -----
fm_create_dir() {
    local name
    name=$(ask_name "Create Directory" "Enter the new directory name:") || return

    if name_exists "$name"; then
        zenity --error --title="Create Directory" --text="\"$name\" already exists."
        return
    fi
    if mkdir "$WORKSPACE/$name"; then
        zenity --info --title="Create Directory" --text="Directory \"$name\" created successfully."
    else
        zenity --error --title="Create Directory" --text="Could not create directory \"$name\"."
    fi
}

# ----- 8. Delete Directory (rmdir) - with confirmation -----
fm_delete_dir() {
    local name
    name=$(pick_item d "Delete Directory") || return

    # rmdir only removes EMPTY folders, so check first and explain clearly.
    if [ -n "$(ls -A "$WORKSPACE/$name")" ]; then
        zenity --error --title="Delete Directory" \
            --text="Directory \"$name\" is not empty.\nDelete the files inside it first."
        return
    fi

    zenity --question --title="Delete Directory" \
        --text="Are you sure you want to delete $name?" || return

    if rmdir "$WORKSPACE/$name"; then
        zenity --info --title="Delete Directory" --text="Directory \"$name\" deleted successfully."
    else
        zenity --error --title="Delete Directory" --text="Could not delete directory \"$name\"."
    fi
}

# ----- File Management sub-menu -----
# Loops until the user chooses "Back to Main Menu" or presses Cancel.
file_management() {
    local choice
    while true; do
        choice=$(zenity --list \
            --title="File Management" \
            --text="Workspace folder: $WORKSPACE/\nSelect an operation:" \
            --column="No." --column="Operation" \
            1 "Create File" \
            2 "Display Files" \
            3 "Read File" \
            4 "Rename File" \
            5 "Copy File" \
            6 "Delete File" \
            7 "Create Directory" \
            8 "Delete Directory" \
            9 "Back to Main Menu" \
            --width=500 --height=500) || return   # Cancel -> back to main menu

        if [ -z "$choice" ]; then
            zenity --error --title="No Selection" --text="Please select an option from the list."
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
            *) zenity --error --title="Invalid Option" --text="Invalid option selected." ;;
        esac
    done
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
