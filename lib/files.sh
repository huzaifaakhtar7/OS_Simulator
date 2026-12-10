#!/bin/bash
# =====================================================================
# lib/files.sh - Module 2: File Management (sourced, not run).
#
# Create, display, read, rename, copy and delete files, and create and
# delete directories, using touch, ls, cat, mv, cp, rm, mkdir, rmdir.
# Everything works ONLY inside the workspace/ folder: the user types a
# plain name (like notes.txt) and we always build "$WORKSPACE/name".
# =====================================================================

WORKSPACE="workspace"
FM="File Management"            # module name for titles and breadcrumbs

# validate_name PAGE NAME
# Checks a name typed by the user. Returns 0 if valid, 1 if invalid
# (and shows an error explaining why).
validate_name() {
    local page="$1" name="$2"

    if [ -z "$name" ]; then
        ui_error "$FM" "$page" "Name cannot be empty."
        return 1
    fi
    # "/" would let the user point to another folder.
    if [[ "$name" == */* ]]; then
        ui_error "$FM" "$page" "Name must not contain \"/\"."
        return 1
    fi
    # ".." means "parent folder" - not allowed (stay inside workspace).
    if [[ "$name" == *..* ]]; then
        ui_error "$FM" "$page" "Name must not contain \"..\"."
        return 1
    fi
    # A name starting with "-" looks like a command option (e.g. -rf).
    if [[ "$name" == -* ]]; then
        ui_error "$FM" "$page" "Name must not start with \"-\"."
        return 1
    fi
    # "|" is used by Zenity to separate values, so we do not allow it.
    if [[ "$name" == *"|"* ]]; then
        ui_error "$FM" "$page" "Name must not contain \"|\"."
        return 1
    fi
    return 0
}

# name_exists NAME
# Returns 0 if a file, folder or link with this name is already in workspace.
name_exists() {
    [ -e "$WORKSPACE/$1" ] || [ -L "$WORKSPACE/$1" ]
}

# ask_name PAGE PROMPT
# Asks for a name and prints it. Returns 1 on Cancel or invalid name.
ask_name() {
    local name
    name=$(ui_entry "$FM" "$1" "$2") || return 1        # Cancel
    validate_name "$1" "$name" || return 1
    echo "$name"
}

# pick_item TYPE PAGE
# TYPE is "f" (files) or "d" (directories).
# Shows the matching items of workspace/ and prints the chosen name.
# Returns 1 if nothing is there, Cancel is pressed, or no row is chosen.
pick_item() {
    local type="$1" page="$2" items choice what="files"
    [ "$type" = "d" ] && what="directories"

    # find: only direct children of workspace (-mindepth/-maxdepth 1),
    # only the given type, print just the name (%f). sort = A to Z.
    # ! -name .gitkeep hides the empty placeholder file that git needs.
    # mapfile puts each line into one element of the "items" array.
    mapfile -t items < <(find "$WORKSPACE" -mindepth 1 -maxdepth 1 -type "$type" \
        ! -name .gitkeep -printf '%f\n' | sort)

    if [ ${#items[@]} -eq 0 ]; then
        ui_info "$FM" "$page" "No $what found in workspace."
        return 1
    fi

    choice=$(ui_table "$FM" "$(ui_page "$page" "Select one of the ${#items[@]} $what:" "$FM" "$page")" \
        "Name" "${items[@]}") || return 1                  # Cancel

    if [ -z "$choice" ]; then
        ui_error "$FM" "$page" "Please select an item from the list."
        return 1
    fi
    echo "${choice%%|*}"
}

# ----- 1. Create File (touch) -----
fm_create_file() {
    local page="Create File" name
    name=$(ask_name "$page" "Enter the new file name:") || return

    if name_exists "$name"; then
        ui_error "$FM" "$page" "\"$name\" already exists."
        return
    fi
    if touch "$WORKSPACE/$name"; then
        ui_success "$FM" "$page" "File \"$name\" created successfully."
    else
        ui_error "$FM" "$page" "Could not create file \"$name\"."
    fi
}

# ----- 2. Display Files (ls -l) -----
fm_display_files() {
    # ls -A lists everything (also hidden files) except . and ..
    # -I .gitkeep ignores the empty placeholder file that git needs.
    if [ -z "$(ls -A -I .gitkeep "$WORKSPACE")" ]; then
        ui_info "$FM" "Display Files" "workspace is empty"
        return
    fi
    ls -lA -I .gitkeep "$WORKSPACE" | ui_text "$FM" "Display Files"
}

# ----- 3. Read File (cat) -----
fm_read_file() {
    local page="Read File" name
    name=$(pick_item f "$page") || return

    if [ ! -s "$WORKSPACE/$name" ]; then      # -s = file has some content
        ui_info "$FM" "$page" "File \"$name\" is empty."
        return
    fi
    ui_text "$FM" "$page: $name" < "$WORKSPACE/$name"
}

# ----- 4. Rename File (mv) -----
fm_rename_file() {
    local page="Rename File" old new
    old=$(pick_item f "$page") || return
    new=$(ask_name "$page" "Enter the new name for \"$old\":") || return

    if name_exists "$new"; then
        ui_error "$FM" "$page" "\"$new\" already exists."
        return
    fi
    if mv "$WORKSPACE/$old" "$WORKSPACE/$new"; then
        ui_success "$FM" "$page" "\"$old\" renamed to \"$new\" successfully."
    else
        ui_error "$FM" "$page" "Could not rename \"$old\"."
    fi
}

# ----- 5. Copy File (cp) -----
fm_copy_file() {
    local page="Copy File" src dest
    src=$(pick_item f "$page") || return
    dest=$(ask_name "$page" "Enter the name for the copy of \"$src\":") || return

    if name_exists "$dest"; then
        ui_error "$FM" "$page" "\"$dest\" already exists."
        return
    fi
    if cp "$WORKSPACE/$src" "$WORKSPACE/$dest"; then
        ui_success "$FM" "$page" "\"$src\" copied to \"$dest\" successfully."
    else
        ui_error "$FM" "$page" "Could not copy \"$src\"."
    fi
}

# ----- 6. Delete File (rm) - with confirmation -----
fm_delete_file() {
    local page="Delete File" name
    name=$(pick_item f "$page") || return

    # No / Cancel -> return without deleting.
    ui_confirm "$FM" "$page" "Are you sure you want to delete $name?" || return

    if rm "$WORKSPACE/$name"; then
        ui_success "$FM" "$page" "File \"$name\" deleted successfully."
    else
        ui_error "$FM" "$page" "Could not delete \"$name\"."
    fi
}

# ----- 7. Create Directory (mkdir) -----
fm_create_dir() {
    local page="Create Directory" name
    name=$(ask_name "$page" "Enter the new directory name:") || return

    if name_exists "$name"; then
        ui_error "$FM" "$page" "\"$name\" already exists."
        return
    fi
    if mkdir "$WORKSPACE/$name"; then
        ui_success "$FM" "$page" "Directory \"$name\" created successfully."
    else
        ui_error "$FM" "$page" "Could not create directory \"$name\"."
    fi
}

# ----- 8. Delete Directory (rmdir) - with confirmation -----
fm_delete_dir() {
    local page="Delete Directory" name
    name=$(pick_item d "$page") || return

    # rmdir only removes EMPTY folders, so check first and explain clearly.
    if [ -n "$(ls -A "$WORKSPACE/$name")" ]; then
        ui_warning "$FM" "$page" \
            "Directory \"$name\" is not empty.\nDelete the files inside it first."
        return
    fi

    ui_confirm "$FM" "$page" "Are you sure you want to delete $name?" || return

    if rmdir "$WORKSPACE/$name"; then
        ui_success "$FM" "$page" "Directory \"$name\" deleted successfully."
    else
        ui_error "$FM" "$page" "Could not delete directory \"$name\"."
    fi
}

# ----- File Management sub-menu -----
# Loops until the user chooses "Back to Main Menu" or presses Cancel.
file_management() {
    local choice
    while true; do
        choice=$(ui_menu "$FM" \
            "$(ui_page "📁 File Management" "Everything happens inside the <b>workspace/</b> folder" "$FM")" \
            1 "📄 Create File"         "Make a new empty file (touch)" \
            2 "📂 Display Files"       "List everything in workspace (ls -l)" \
            3 "📖 Read File"           "Show the content of a file (cat)" \
            4 "✏️ Rename File"          "Give a file a new name (mv)" \
            5 "📋 Copy File"           "Make a copy of a file (cp)" \
            6 "🗑️ Delete File"          "Remove a file, after confirmation (rm)" \
            7 "📁 Create Directory"    "Make a new folder (mkdir)" \
            8 "🗂️ Delete Directory"     "Remove an empty folder (rmdir)" \
            9 "🔙 Back to Main Menu"   "") || return          # Cancel -> main menu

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
            *) ui_error "$FM" "" "Please select an option from the list." ;;
        esac
    done
}
