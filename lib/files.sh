#!/bin/bash
# =====================================================================
# lib/files.sh - Module 2: File Management (sourced, not run).
#
# Create, display, read, rename, copy and delete files, and create and
# delete directories, write to files and show file info, using touch,
# ls, cat, mv, cp, rm, mkdir, rmdir, find and stat.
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

# fm_rows TYPE
# Fills the global array FM_ROWS with the table rows of workspace/:
#   Type (📄 file / 📁 folder) | Name | Size | Modified
# TYPE is "f" (files only), "d" (directories only) or "all".
# find prints one line per item: type, size in bytes, date, name,
# separated by TABs (\t). The name is last, so "read" keeps any spaces
# in it. ! -name .gitkeep hides the placeholder file that git needs.
FM_ROWS=()
fm_rows() {
    local type="$1" kind bytes when name size icon
    local -a filter=()
    [ "$type" != "all" ] && filter=(-type "$type")
    FM_ROWS=()
    while IFS=$'\t' read -r kind bytes when name; do
        if [ "$kind" = "d" ]; then
            icon="📁"
            # For a folder we show how many items are inside it.
            size="$(find "$WORKSPACE/$name" -mindepth 1 -maxdepth 1 | wc -l) items"
        else
            icon="📄"
            # numfmt turns 2048 into 2.0KB (easier to read).
            size=$(numfmt --to=iec --suffix=B "$bytes")
        fi
        FM_ROWS+=("$icon" "$name" "$size" "$when")
    done < <(find "$WORKSPACE" -mindepth 1 -maxdepth 1 "${filter[@]}" ! -name .gitkeep \
                 -printf '%y\t%s\t%TY-%Tm-%Td %TH:%TM\t%f\n' | sort -t $'\t' -k4)
}

# pick_item TYPE PAGE
# TYPE is "f" (files) or "d" (directories).
# Shows the matching items of workspace/ in a table (Type, Name, Size,
# Modified) and prints the chosen NAME (--print-column=2). The first
# row is selected by default. Returns 1 if nothing is there, or Cancel.
pick_item() {
    local type="$1" page="$2" choice what="files"
    [ "$type" = "d" ] && what="directories"

    fm_rows "$type"
    if [ ${#FM_ROWS[@]} -eq 0 ]; then
        ui_info "$FM" "$page" "No $what found in workspace."
        return 1
    fi

    # 4 values per row, so number of rows = values / 4.
    choice=$(ui_table "$FM" "$(ui_page "$page" "Select one of the $(( ${#FM_ROWS[@]} / 4 )) $what:" "$FM" "$page")" \
        "Type|Name|Size|Modified" --print-column=2 "${FM_ROWS[@]}") || return 1   # Cancel
    # "name|name" on double-click in some Zenity versions -> keep one.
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

# ----- 2. Display Files (table + ls -l) -----
# Shows everything in workspace/ as a table. The button "📋 ls -l"
# shows the classic ls -l text list (with permissions and owner).
LSL_LABEL="📋 ls -l"
fm_display_files() {
    local page="Display Files" choice
    fm_rows all
    if [ ${#FM_ROWS[@]} -eq 0 ]; then
        ui_info "$FM" "$page" "workspace is empty"
        return
    fi
    choice=$(ui_table "$FM" "$(ui_page "📂 $page" "$(( ${#FM_ROWS[@]} / 4 )) item(s) in <b>workspace/</b>" "$FM" "$page")" \
        "Type|Name|Size|Modified" --print-column=2 --ok-label="Close" \
        --extra-button="$LSL_LABEL" "${FM_ROWS[@]}")
    if [ "$choice" = "$LSL_LABEL" ]; then
        # ls -A lists everything except . and ..; -I hides .gitkeep.
        # (ls is wanted here: the user asked for the classic ls -l view.)
        # shellcheck disable=SC2012
        ls -lA -I .gitkeep "$WORKSPACE" | ui_text "$FM" "$page: ls -l"
    fi
}

# ----- 9. Write to File (append with >>) -----
# The user types text in an editable window; it is ADDED to the end of
# the file (">>"), the old content stays.
fm_write_file() {
    local page="Write to File" name text
    name=$(pick_item f "$page") || return
    text=$(ui_editor "$FM" "$page: $name") || return       # Cancel

    if [ -z "$text" ]; then
        ui_error "$FM" "$page" "Nothing was typed, so nothing was written."
        return
    fi
    # $( ) removes the last newline, so printf adds one back.
    if printf '%s\n' "$text" >> "$WORKSPACE/$name"; then
        ui_success "$FM" "$page" "Text appended to \"$name\" successfully."
    else
        ui_error "$FM" "$page" "Could not write to \"$name\"."
    fi
}

# ----- 10. File Info (stat) -----
# stat -c FORMAT prints only what we ask for:
#   %F type  %s size in bytes  %A permissions (rwx)  %a (octal)
#   %U owner  %y last modified time
fm_file_info() {
    local page="File Info" name f
    name=$(pick_item f "$page") || return
    f="$WORKSPACE/$name"
    ui_info "$FM" "$page" "📄 $name

Type          : $(stat -c '%F' "$f")
Size          : $(stat -c '%s' "$f") bytes ($(numfmt --to=iec --suffix=B "$(stat -c '%s' "$f")"))
Permissions   : $(stat -c '%A (%a)' "$f")
Owner         : $(stat -c '%U' "$f")
Last modified : $(stat -c '%y' "$f" | cut -d. -f1)
Lines         : $(wc -l < "$f")"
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
            2 "📂 Display Files"       "Table of everything in workspace" \
            3 "📖 Read File"           "Show the content of a file (cat)" \
            4 "✏️ Rename File"          "Give a file a new name (mv)" \
            5 "📋 Copy File"           "Make a copy of a file (cp)" \
            6 "🗑️ Delete File"          "Remove a file, after confirmation (rm)" \
            7 "📁 Create Directory"    "Make a new folder (mkdir)" \
            8 "🗂️ Delete Directory"     "Remove an empty folder (rmdir)" \
            10 "📝 Write to File"      "Append typed text to a file (>>)" \
            11 "ℹ️ File Info"           "Size, permissions, modified time (stat)" \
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
            10) fm_write_file ;;
            11) fm_file_info ;;
            9) return ;;
            *) ui_error "$FM" "" "Please select an option from the list." ;;
        esac
    done
}
