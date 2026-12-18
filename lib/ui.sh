#!/bin/bash
# =====================================================================
# lib/ui.sh - Design system of the OS Simulator (sourced, not run).
#
# Everything that LOOKS like something is decided here, once:
#   * one color palette (primary, success, warning, danger, muted)
#   * one set of window sizes and one monospace font
#   * one icon (assets/logo.png) and one title format
#     "OS Simulator · <Module>"
#   * a dark look for our own Zenity windows only
# and the helper functions that EVERY module uses to show a window:
#   ui_header, ui_breadcrumb, ui_page, ui_success, ui_error, ui_warning,
#   ui_info, ui_confirm, ui_text, ui_result, ui_table, ui_menu,
#   ui_entry, ui_form, ui_progress, ui_notify, ask_count, ui_bar,
#   ui_run_python, ui_visual, ui_color.
# No module calls zenity directly; they all call these helpers.
# =====================================================================

# ---------------------------------------------------------------------
# Palette - colors chosen to be easy to read on a dark background.
# Pango markup uses them like: <span foreground='#4f8cff'>text</span>
# ---------------------------------------------------------------------
C_PRIMARY="#4f8cff"     # blue   - titles and highlights
C_SUCCESS="#34c759"     # green  - success messages
C_WARNING="#f5a623"     # orange - warnings and "are you sure?"
C_DANGER="#ff5c5c"      # red    - errors
C_MUTED="#9aa4b2"       # grey   - subtitles, breadcrumb, dividers
C_IDLE="#5b6472"        # dark grey - IDLE time and free memory

# One background color per process (P1 = first color, P2 = second...).
# Light colors, so black text on them is easy to read. 10 colors,
# because at most 10 processes can be entered.
PROC_COLORS=("#7cb7ff" "#7ee2a8" "#ffd166" "#ff9f7a" "#c3a6ff"
             "#5ce1e6" "#ff8fc7" "#b8e986" "#f7b267" "#a0c4ff")

# ---------------------------------------------------------------------
# Same sizes and font in every window, so all windows look alike.
# ---------------------------------------------------------------------
MSG_W=500                    # info / error / warning / question / progress
FORM_W=500                   # entry and forms
MENU_W=720; MENU_H=640       # menus and lists
# MAIN_MENU_H is used in os_simulator.sh (shellcheck cannot see that).
# shellcheck disable=SC2034
MAIN_MENU_H=720              # main menu: dashboard + 13 options, no scrolling
TEXT_W=960; TEXT_H=600       # text (output) windows
MONO_FONT="Monospace 10"     # keeps the columns of tables straight

APP_NAME="OS Simulator"
UI_DIVIDER="━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"   # under every header
UI_RULE="════════════════════════════════════════════════════════════"

# ---------------------------------------------------------------------
# Icon. Zenity 4 shows --icon inside the dialog. (The old --window-icon
# is only another name for --icon in Zenity 4 and prints a "deprecated"
# warning, so we use --icon.) We give the full path of our logo; if the
# file is missing, a standard icon of the system theme is used instead.
# ---------------------------------------------------------------------
if [ -f "$PWD/assets/logo.png" ]; then
    UI_ICON="$PWD/assets/logo.png"
else
    UI_ICON="computer"
fi

# ---------------------------------------------------------------------
# Dark theme ONLY for our own windows.
# Zenity 4 is built with libadwaita, which reads ADW_DEBUG_COLOR_SCHEME.
# Older Zenity (GTK 3) reads GTK_THEME instead. The variable is given
# only to the zenity command (env VAR=value zenity ...), so the system
# settings and all other programs stay exactly as they are. If a
# variable is not supported, GTK just ignores it (skipped silently).
# ---------------------------------------------------------------------
UI_DARK="yes"                # set from config/settings.conf (lib/settings.sh)

if ldd "$(command -v zenity)" 2>/dev/null | grep -q libadwaita; then
    UI_THEME_ENV=(ADW_DEBUG_COLOR_SCHEME=prefer-dark)
else
    UI_THEME_ENV=(GTK_THEME=Adwaita:dark)
fi

# zen ARGS...
# The ONLY place that starts zenity. Adds the dark theme (if enabled)
# and our logo icon to every dialog.
zen() {
    if [ "$UI_DARK" = "yes" ]; then
        env "${UI_THEME_ENV[@]}" zenity --icon="$UI_ICON" "$@"
    else
        zenity --icon="$UI_ICON" "$@"
    fi
}

# ---------------------------------------------------------------------
# Small text helpers
# ---------------------------------------------------------------------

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

# ui_title MODULE  ->  "OS Simulator · MODULE"  (window title format)
ui_title() {
    printf '%s' "$APP_NAME · $1"
}

# ui_crumb_plain PART...  ->  "Home › PART › PART"  (no markup)
ui_crumb_plain() {
    local crumb="Home" part
    for part in "$@"; do
        [ -n "$part" ] && crumb+=" › $part"
    done
    printf '%s' "$crumb"
}

# ui_breadcrumb PART...
# Grey "where am I" line, e.g. ui_breadcrumb "CPU Scheduling" "FCFS"
# gives  🏠 Home › CPU Scheduling › FCFS  (the last part in bold).
ui_breadcrumb() {
    local crumb="Home" part
    for part in "$@"; do
        [ -n "$part" ] && crumb+=" › $part"
    done
    # Bold only the last part: everything after the last "› ".
    if [[ "$crumb" == *" › "* ]]; then
        printf '%s' "<span foreground='$C_MUTED'>🏠 $(escape_markup "${crumb% › *}") › <b>$(escape_markup "${crumb##* › }")</b></span>"
    else
        printf '%s' "<span foreground='$C_MUTED'>🏠 <b>Home</b></span>"
    fi
}

# ui_header TITLE [SUBTITLE]
# Big colored title, grey subtitle and a divider line (Pango markup).
# TITLE and SUBTITLE may contain markup, so user text inside them must
# be escaped with escape_markup by the caller.
# The "\n" stays as backslash-n here; zenity turns it into a new line.
ui_header() {
    printf '%s' "<span size='x-large' weight='bold' foreground='$C_PRIMARY'>$1</span>"
    if [ -n "$2" ]; then
        printf '%s' "\n<span foreground='$C_MUTED'>$2</span>"
    fi
    printf '%s' "\n<span foreground='$C_MUTED'>$UI_DIVIDER</span>"
}

# ui_page TITLE SUBTITLE PART...
# The standard top of a menu or form: breadcrumb, then the header.
ui_page() {
    local title="$1" subtitle="$2"
    shift 2
    printf '%s' "$(ui_breadcrumb "$@")\n\n$(ui_header "$title" "$subtitle")"
}

# ---------------------------------------------------------------------
# Message windows. All have the same form:
#   ui_xxx MODULE PAGE TEXT
# MODULE goes into the window title, "PAGE" into the breadcrumb
# (may be ""), TEXT is escaped, so names with & < > are safe.
# ---------------------------------------------------------------------

# _ui_message TYPE COLOR HEADING MODULE PAGE TEXT  (used by the 5 below)
_ui_message() {
    local type="$1" color="$2" heading="$3" module="$4" page="$5" text="$6"
    zen "--$type" --title="$(ui_title "$module")" --width="$MSG_W" \
        --text="$(ui_breadcrumb "$module" "$page")\n\n<span size='large' weight='bold' foreground='$color'>$heading</span>\n\n$(escape_markup "$text")"
}

# ui_success: green message + desktop pop-up, also written to the log.
ui_success() {
    log_action "${2:-$1}: $3"
    _ui_message info "$C_SUCCESS" "✔  Success" "$1" "$2" "$3"
    ui_notify "✔ $3"
}

ui_error()   { _ui_message error   "$C_DANGER"  "✖  Error"          "$1" "$2" "$3"; }
ui_warning() { _ui_message warning "$C_WARNING" "⚠  Warning"        "$1" "$2" "$3"; }
ui_info()    { _ui_message info    "$C_PRIMARY" "ℹ  Information"    "$1" "$2" "$3"; }

# ui_confirm: Yes/No question. Returns 0 for Yes, 1 for No (or closed).
ui_confirm() { _ui_message question "$C_WARNING" "⚠  Please Confirm" "$1" "$2" "$3"; }

# ui_notify TEXT
# Small desktop pop-up. Runs in the background with a 5 second limit and
# all output hidden, so if notifications do not work nothing happens.
# If notifications are switched off in Settings, nothing is shown.
#
# "timeout" is an external program, so it cannot run our shell function
# "zen". Instead it runs the real zenity through "env", with the same
# theme variables and icon that zen adds.
ui_notify() {
    local -a theme_env=()               # empty = no theme variables
    [ "$SET_NOTIFICATIONS" = "off" ] && return 0
    if [ "$UI_DARK" = "yes" ]; then
        theme_env=("${UI_THEME_ENV[@]}")
    fi
    ( timeout 5 env "${theme_env[@]}" zenity --icon="$UI_ICON" \
        --notification --text="$1" > /dev/null 2>&1 & )
}

# ---------------------------------------------------------------------
# Text, tables and input
# ---------------------------------------------------------------------

# ui_text MODULE PAGE [EXTRA_BUTTON]
# Shows the text that comes from stdin (a pipe) in a monospace window.
# Every output window starts with the same two lines: the breadcrumb
# and a double line. With EXTRA_BUTTON a second button is added; when
# it is clicked, zenity prints its label and the caller checks it.
ui_text() {
    local module="$1" page="$2" extra="$3"
    local -a opts=(--text-info --title="$(ui_title "$module")" --font="$MONO_FONT"
                   --width="$TEXT_W" --height="$TEXT_H" --ok-label="Close")
    if [ -n "$extra" ]; then
        opts+=(--extra-button="$extra")
    fi
    {
        ui_crumb_plain "$module" "$page"
        echo
        echo "$UI_RULE"
        echo
        cat                     # the real content from the pipe
    } | zen "${opts[@]}"
}

# ui_result MODULE PAGE FILE REPORT_NAME
# Shows a result file with "Close" and "💾 Save Report" buttons.
SAVE_LABEL="💾 Save Report"
ui_result() {
    local button
    button=$(ui_text "$1" "$2" "$SAVE_LABEL" < "$3")
    if [ "$button" = "$SAVE_LABEL" ]; then
        save_report "$1" "$3" "$4"          # defined in lib/log.sh
    fi
}

# ui_table MODULE TEXT "COL1|COL2|..." [OPTIONS] VALUES...
# A zenity --list with the given columns. Prints the chosen row (first
# column). Returns 1 on Cancel. Extra zenity options (like
# --hide-column=1) may be given before the values.
#
# Default row: the FIRST row is the default. GTK 4 already highlights
# the first row when the list opens, and if OK is pressed while no row
# is selected we still return the first row, never an empty answer.
# So every list puts its most sensible choice first.
# With an --extra-button, zenity prints the button label and returns 1;
# that output is passed on unchanged so the caller can check it.
ui_table() {
    local module="$1" text="$2" columns="$3" col arg first="" choice rc print_col=1
    local -a names col_args values
    shift 3
    IFS='|' read -r -a names <<< "$columns"
    for col in "${names[@]}"; do
        col_args+=(--column="$col")
    done
    # Options start with "--", everything else is a table value.
    # --print-column=N says which column zenity prints (default 1).
    for arg in "$@"; do
        if [[ "$arg" == --print-column=* ]]; then
            print_col="${arg#--print-column=}"
        elif [[ "$arg" != --* ]]; then
            values+=("$arg")
        fi
    done
    # The default answer = the printed column of the FIRST row.
    first="${values[$((print_col - 1))]}"
    choice=$(zen --list --title="$(ui_title "$module")" --text="$text" \
        --width="$MENU_W" --height="$MENU_H" "${col_args[@]}" "$@")
    rc=$?
    # OK with no row selected -> use the default (first) row.
    if [ "$rc" -eq 0 ] && [ -z "$choice" ]; then
        choice="$first"
    fi
    printf '%s' "$choice"
    return "$rc"
}

# ui_menu MODULE TEXT  ID LABEL DESCRIPTION  ID LABEL DESCRIPTION ...
# A menu with a hidden number column, an option and a description.
# Prints the chosen ID (the first row's ID if OK was pressed with no
# row selected, see ui_table). Returns 1 on Cancel or window closed.
ui_menu() {
    local module="$1" text="$2" choice
    shift 2
    choice=$(ui_table "$module" "$text" "No.|Option|Description" --hide-column=1 "$@") || return 1
    # Some Zenity versions return "1|1" on double-click: keep the part before "|".
    printf '%s' "${choice%%|*}"
}

# ui_editor MODULE PAGE
# An empty, editable text window. Prints the text the user typed;
# returns 1 on Cancel. "< /dev/null" = start with an empty box.
ui_editor() {
    zen --text-info --editable --title="$(ui_title "$1") · $2" \
        --font="$MONO_FONT" --width="$TEXT_W" --height="$TEXT_H" \
        --ok-label="Append" < /dev/null
}

# ui_entry MODULE PAGE PROMPT [DEFAULT]
# One-line input. Prints what was typed; returns 1 on Cancel.
# DEFAULT (optional) is already written in the box when it opens.
# The entry label is plain text in Zenity (no markup), and "_" would
# be read as a keyboard shortcut marker, so "_" is written as "__".
ui_entry() {
    local prompt="$3"
    zen --entry --title="$(ui_title "$1")" --width="$FORM_W" \
        --text="$(ui_crumb_plain "$1" "$2")\n\n${prompt//_/__}" \
        --entry-text="${4:-}"
}

# ui_form MODULE TEXT FIELDS...
# A zenity --forms window; values come back separated by "|".
# FIELDS are options like --add-entry="Arrival Time".
ui_form() {
    local module="$1" text="$2"
    shift 2
    zen --forms --title="$(ui_title "$module")" --width="$FORM_W" \
        --text="$text" --separator="|" "$@"
}

# ui_progress MODULE TEXT [OPTIONS]
# Progress window fed from stdin (numbers = percent, "# text" = label).
# Closes itself at 100 and has no Cancel button.
ui_progress() {
    local module="$1" text="$2"
    shift 2
    zen --progress --title="$(ui_title "$module")" --width="$MSG_W" \
        --text="$text" --auto-close --no-cancel "$@"
}

# ask_count MODULE PAGE WHAT
# Asks "how many" (1-10) and prints the number. Returns 1 on Cancel or
# bad input. Used by CPU Scheduling and Memory Allocation.
ask_count() {
    local n
    n=$(ui_entry "$1" "$2" "Enter the number of $3 (1-10):") || return 1

    # ^[1-9][0-9]*$ = whole number without leading zero, minus or letters.
    # ${#n} = number of digits; checked first so a huge number cannot
    # break the "-gt" test (bash cannot compare numbers that big).
    if ! [[ "$n" =~ ^[1-9][0-9]*$ ]] || [ ${#n} -gt 2 ] || [ "$n" -gt 10 ]; then
        ui_error "$1" "$2" "Number of $3 must be a whole number from 1 to 10."
        return 1
    fi
    echo "$n"
}

# ---------------------------------------------------------------------
# Visual helpers (bars, colors, running Python, picture dialogs)
# ---------------------------------------------------------------------

# ui_bar PERCENT
# A colored 10-block bar like ▓▓▓▓▓░░░░░ 52% (Pango markup).
# Green below 60%, orange below 85%, red from 85%.
ui_bar() {
    local pct="$1" filled i bar="" color="$C_SUCCESS"
    [ "$pct" -ge 60 ] && color="$C_WARNING"
    [ "$pct" -ge 85 ] && color="$C_DANGER"
    filled=$(( (pct + 5) / 10 ))            # round to the nearest block
    [ "$filled" -gt 10 ] && filled=10
    for ((i = 0; i < 10; i++)); do
        if [ "$i" -lt "$filled" ]; then bar+="▓"; else bar+="░"; fi
    done
    printf '%s' "<span foreground='$color'><tt>$bar</tt></span> <b>$pct%</b>"
}

# ui_color LABEL
# Background color of a process label: P1 -> first color, P2 -> second
# ... ; anything else (IDLE, free memory) -> grey.
ui_color() {
    if [[ "$1" =~ ^P([0-9]+)$ ]]; then
        # BASH_REMATCH[1] = the number after "P".
        printf '%s' "${PROC_COLORS[$(( (BASH_REMATCH[1] - 1) % 10 ))]}"
    else
        printf '%s' "$C_IDLE"
    fi
}

# ui_box LABEL WIDTH [COLOR_KEY]
# One colored box of WIDTH characters with LABEL in the middle.
# The color comes from COLOR_KEY (e.g. "P1"); without it, from LABEL.
# So the memory picture can show "P1 212" in the color of P1.
# Process boxes have black text, grey (IDLE / free) boxes white text.
ui_box() {
    local label="$1" width="$2" key="${3:-$1}" color left right box fg="#111111"
    color=$(ui_color "$key")
    [ "$color" = "$C_IDLE" ] && fg="#ffffff"
    left=$(( (width - ${#label}) / 2 ))
    right=$(( width - ${#label} - left ))
    # printf '%*s' N "" prints N spaces.
    printf -v box '%*s%s%*s' "$left" "" "$label" "$right" ""
    printf '%s' "<span background='$color' foreground='$fg'><b>$box</b></span>"
}

# ui_run_python MODULE LABEL OUT_FILE SCRIPT ARGS...
# Runs "python3 SCRIPT ARGS" and saves everything it prints in OUT_FILE.
# Meanwhile a pulsating "Running LABEL..." window is shown. The group
# { ... } writes nothing while Python works; "echo 100" at the end
# closes the window (--auto-close). The group ends with Python's exit
# code, which we read from PIPESTATUS[0] (exit codes of a pipeline).
# Returns Python's exit code (0 = success).
ui_run_python() {
    local module="$1" label="$2" out_file="$3"
    shift 3                                  # now "$@" = SCRIPT ARGS...
    {
        python3 "$@" > "$out_file" 2>&1
        rc=$?
        echo 100
        exit "$rc"                           # only leaves this group
    } | ui_progress "$module" "⏳ Running $label..." --pulsate
    return "${PIPESTATUS[0]}"
}

# ui_visual MODULE PAGE MARKUP FILE REPORT_NAME
# Shows a picture made of Pango markup (Gantt chart, memory blocks)
# with a "📋 View Full Table" button that opens the full text result
# (which also has the "💾 Save Report" button).
TABLE_LABEL="📋 View Full Table"
ui_visual() {
    local button
    button=$(zen --info --title="$(ui_title "$1")" --width="$TEXT_W" --no-wrap \
        --ok-label="Close" --extra-button="$TABLE_LABEL" \
        --text="$(ui_breadcrumb "$1" "$2")\n\n$3")
    if [ "$button" = "$TABLE_LABEL" ]; then
        ui_result "$1" "$2" "$4" "$5"
    fi
}
