#!/bin/bash
# =====================================================================
# lib/sync.sh - Module 6: Process Synchronization (sourced, not run).
#
# Runs algorithms/sync_counter.py, which shows a race condition
# (shared counter WITHOUT a lock) and its fix (WITH multiprocessing.Lock).
# =====================================================================

PS_MOD="Process Synchronization"   # module name for titles and breadcrumbs

process_sync() {
    local result n_proc n_inc out_file="output/sync_result.txt" rc

    # One form with two fields. Values come back separated by "|".
    result=$(ui_form "$PS_MOD" \
        "$(ui_page "🔒 Process Synchronization" "Shared counter: race condition and Lock\nSuggested: 4 processes, 50000 increments" "$PS_MOD")" \
        --add-entry="Number of processes (1-10)" \
        --add-entry="Increments per process (1-100000)") || return   # Cancel

    # Split "4|50000" into the two variables.
    IFS='|' read -r n_proc n_inc <<< "$result"

    if ! [[ "$n_proc" =~ ^[1-9][0-9]*$ ]] || [ ${#n_proc} -gt 2 ] || [ "$n_proc" -gt 10 ]; then
        ui_error "$PS_MOD" "" "Number of processes must be a whole number from 1 to 10."
        return
    fi
    # ${#n_inc} = number of digits; more than 6 digits is surely too big.
    if ! [[ "$n_inc" =~ ^[1-9][0-9]*$ ]] || [ ${#n_inc} -gt 6 ] || [ "$n_inc" -gt 100000 ]; then
        ui_error "$PS_MOD" "" "Increments per process must be a whole number from 1 to 100000."
        return
    fi

    # Run Python while a pulsating progress window is shown.
    # The group { ... } writes nothing to the pipe while Python runs,
    # then "echo 100" tells zenity we are done and it closes itself.
    # The exit code of Python is saved in a small file, because the
    # group runs in a pipeline (a sub-shell) and cannot set our variables.
    {
        python3 algorithms/sync_counter.py "$n_proc" "$n_inc" > "$out_file" 2>&1
        echo $? > output/sync_status.txt
        echo 100
    } | ui_progress "$PS_MOD" "Running $n_proc processes, please wait..." --pulsate

    rc=$(cat output/sync_status.txt 2>/dev/null)
    rm -f output/sync_status.txt

    if [ "$rc" = "0" ]; then
        log_action "Ran Process Synchronization with $n_proc processes, $n_inc increments"
        ui_result "$PS_MOD" "Shared Counter Result" "$out_file" "sync"
    else
        ui_error "$PS_MOD" "" "$(cat "$out_file")"
    fi
}
