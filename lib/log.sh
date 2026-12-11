#!/bin/bash
# =====================================================================
# lib/log.sh - Activity log and saved reports (sourced, not run).
#
#   log_action        : writes one line with date and time to the log
#   save_report       : saves a copy of a result in output/
#   view_activity_log : shows the log with a "Clear Log" button
# =====================================================================

LOG_FILE="logs/activity.log"

# log_action TEXT
# Adds one line like "[2026-12-10 22:30:15] Create File: ..." to the log.
# ">>" appends to the end of the file (">" would overwrite it).
log_action() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" >> "$LOG_FILE"
}

# save_report MODULE FILE NAME
# Copies FILE to output/NAME_<date>_<time>.txt, for example
# output/fcfs_2026-12-10_22-30-15.txt (the seconds avoid overwriting).
save_report() {
    local dest
    dest="output/${3}_$(date '+%Y-%m-%d_%H-%M-%S').txt"
    if cp "$2" "$dest"; then
        ui_success "$1" "Save Report" "Report saved successfully to: $PWD/$dest"
    else
        ui_error "$1" "Save Report" "Could not save the report."
    fi
}

# view_activity_log
# Shows logs/activity.log. The extra button "Clear Log" empties it
# (after a confirmation).
CLEAR_LABEL="🗑️ Clear Log"

view_activity_log() {
    local button
    # -s = file exists and is not empty
    if [ ! -s "$LOG_FILE" ]; then
        ui_info "Activity Log" "" "The activity log is empty."
        return
    fi
    button=$(ui_text "Activity Log" "" "$CLEAR_LABEL" < "$LOG_FILE")

    if [ "$button" = "$CLEAR_LABEL" ]; then
        if ui_confirm "Activity Log" "Clear Log" "Are you sure you want to clear the activity log?"; then
            # ": >" empties the file (":" does nothing, ">" truncates).
            : > "$LOG_FILE"
            ui_success "Activity Log" "Clear Log" "Activity log cleared successfully."
        fi
    fi
}
