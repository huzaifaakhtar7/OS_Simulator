#!/bin/bash
# =====================================================================
# lib/sync.sh - Module 6: Process Synchronization (sourced, not run).
#
# Runs algorithms/sync_counter.py, which shows shared memory between
# processes in two ways:
#   Value demo : ONE shared counter (multiprocessing.Value) - a race
#                condition WITHOUT a lock and its fix WITH a Lock.
#   Array demo : MANY shared numbers (multiprocessing.Array) - every
#                process writes into its own slot, plus a locked total.
#   Run both   : Value demo and Array demo in one result window.
# =====================================================================

PS_MOD="Process Synchronization"   # module name for titles and breadcrumbs

# sync_run MODE PAGE
# Asks for the two numbers, checks them, runs sync_counter.py with
# MODE (value, array or both) and shows the result.
sync_run() {
    local mode="$1" page="$2" result n_proc n_inc out_file="output/sync_result.txt" rc

    # One form with two fields. Values come back separated by "|".
    result=$(ui_form "$PS_MOD" \
        "$(ui_page "🔒 $page" "Suggested: 4 processes, 50000 increments" "$PS_MOD" "$page")" \
        --add-entry="Number of processes (1-10)" \
        --add-entry="Increments per process (1-100000)") || return   # Cancel

    # Split "4|50000" into the two variables.
    IFS='|' read -r n_proc n_inc <<< "$result"

    if ! [[ "$n_proc" =~ ^[1-9][0-9]*$ ]] || [ ${#n_proc} -gt 2 ] || [ "$n_proc" -gt 10 ]; then
        ui_error "$PS_MOD" "$page" "Number of processes must be a whole number from 1 to 10."
        return
    fi
    # ${#n_inc} = number of digits; more than 6 digits is surely too big.
    if ! [[ "$n_inc" =~ ^[1-9][0-9]*$ ]] || [ ${#n_inc} -gt 6 ] || [ "$n_inc" -gt 100000 ]; then
        ui_error "$PS_MOD" "$page" "Increments per process must be a whole number from 1 to 100000."
        return
    fi

    # Run Python while a pulsating "Running ..." window is shown
    # (ui_run_python in lib/ui.sh). It returns Python's exit code.
    # The 3rd argument tells Python which part(s) to run.
    ui_run_python "$PS_MOD" "$page ($n_proc processes)" "$out_file" \
        algorithms/sync_counter.py "$n_proc" "$n_inc" "$mode"
    rc=$?

    if [ "$rc" -eq 0 ]; then
        log_action "Ran Process Synchronization ($mode) with $n_proc processes, $n_inc increments"
        ui_result "$PS_MOD" "$page Result" "$out_file" "sync"
    else
        ui_error "$PS_MOD" "$page" "$(cat "$out_file")"
    fi
}

# ----- Process Synchronization sub-menu -----
# Loops until the user chooses "Back to Main Menu" or presses Cancel.
process_sync() {
    local choice
    while true; do
        choice=$(ui_menu "$PS_MOD" \
            "$(ui_page "🔒 Process Synchronization" "Shared memory between processes: Value and Array" "$PS_MOD")" \
            1 "🔁 Run Both"           "Value demo + Array demo together" \
            2 "🔢 Value Demo"         "ONE shared counter: without / with Lock" \
            3 "📚 Array Demo"         "MANY shared numbers: one slot per process" \
            4 "🔙 Back to Main Menu"  "") || return     # Cancel -> main menu

        case "$choice" in
            1) sync_run both  "Shared Memory (Value + Array)" ;;
            2) sync_run value "Shared Memory using Value" ;;
            3) sync_run array "Shared Memory using Array" ;;
            4) return ;;
            *) ui_error "$PS_MOD" "" "Please select an option from the list." ;;
        esac
    done
}
