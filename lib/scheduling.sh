#!/bin/bash
# =====================================================================
# lib/scheduling.sh - Module 4: CPU Scheduling (sourced, not run).
#
# FCFS, SJF, Priority and Round Robin (+ Compare All and Example Data).
# Bash collects the input with Zenity forms, runs the Python algorithm
# in algorithms/ with command-line arguments, saves the output in
# output/ and shows it. All values are limited to 3 digits (0-999).
#
# run_algorithm (below) is also used by lib/memory.sh.
# =====================================================================

CS="CPU Scheduling"             # module name for titles and breadcrumbs

# run_algorithm MODULE NAME FILE ARGS...
# Runs algorithms/FILE.py with ARGS (the numbers) while a pulsating
# "Running NAME..." window is shown, saves the output (text version)
# in output/FILE_result.txt and writes a line in the activity log.
# Then the result is shown:
#   * CPU scheduling algorithms -> colored Gantt chart (cpu_gantt_view)
#   * memory methods            -> colored block picture (mem_block_view)
#   * Compare All               -> the text table
# If Python exits with code 1, its "Error: ..." is shown.
run_algorithm() {
    local module="$1" name="$2" file="$3"
    shift 3                              # now "$@" = only the numbers
    local out_file="output/${file}_result.txt"

    # Run Python directly with the argument list (no eval / bash -c).
    if ui_run_python "$module" "$name" "$out_file" "algorithms/$file.py" "$@"; then
        log_action "Ran $name with input: $*"
        case "$file" in
            fcfs|sjf|priority|round_robin)  cpu_gantt_view "$name" "$out_file" "$file" ;;
            first_fit|best_fit|worst_fit)   mem_block_view "$name" "$out_file" "$file" ;;
            *) ui_result "$module" "$name" "$out_file" "$file" ;;
        esac
    else
        ui_error "$module" "$name" "$(cat "$out_file")"
    fi
}

# cpu_gantt_view NAME FILE REPORT_NAME
# Reads the text Gantt chart that Python printed, for example
#     |  P3  |    P2   |       P1      |
#     0      2         5               10
# (the "|" line has the names, the next line the times; long charts
# have several such pairs) and draws it again in color with Pango:
# every process has its own background color, the width of a box
# depends on its duration, IDLE is grey, the times are below.
GANTT_MAX=64                    # widest row in characters
cpu_gantt_markup() {
    local file="$1" line labels="" in_gantt=0 i total
    local -a names nums seg_label seg_start seg_end

    # Step 1: collect the segments (label, start, end).
    while IFS= read -r line; do
        if [[ "$line" == "Gantt Chart"* ]]; then
            in_gantt=1
        elif [ "$in_gantt" = 1 ] && [[ "$line" == "|"* ]]; then
            labels="${line#|}"           # names line, without the first "|"
        elif [ "$in_gantt" = 1 ] && [ -n "$labels" ] && [[ "$line" =~ ^[0-9] ]]; then
            # Split the names at "|" and the times at spaces.
            IFS='|' read -r -a names <<< "$labels"
            read -r -a nums <<< "$line"
            for ((i = 0; i < ${#names[@]}; i++)); do
                seg_label+=("${names[$i]// /}")      # remove the spaces
                seg_start+=("${nums[$i]}")
                seg_end+=("${nums[$((i + 1))]}")
            done
            labels=""
        fi
    done < "$file"

    [ ${#seg_label[@]} -eq 0 ] && return 1
    # More than 60 boxes do not fit in one window: show the text table.
    [ ${#seg_label[@]} -gt 60 ] && return 1
    total=${seg_end[$(( ${#seg_end[@]} - 1 ))]}       # last end time

    # Step 2: draw. A box is (duration * GANTT_MAX / total) characters
    # wide, but at least 5, so the label and the times always fit.
    # When a row is full, a new row starts (like the text version).
    local bar="" times="${seg_start[0]}" col=0 w min dur out=""
    for ((i = 0; i < ${#seg_label[@]}; i++)); do
        dur=$(( seg_end[i] - seg_start[i] ))
        w=$(( dur * GANTT_MAX / total ))
        min=$(( ${#seg_label[$i]} + 2 ))
        [ "$min" -lt 5 ] && min=5
        [ "$w" -lt "$min" ] && w=$min

        # Row full? Save it and start a new row at this start time.
        if [ "$col" -gt 0 ] && [ $((col + w)) -gt $((GANTT_MAX + 6)) ]; then
            out+="$bar\n$times\n\n"
            bar=""; times="${seg_start[$i]}"; col=0
        fi

        bar+="$(ui_box "${seg_label[$i]}" "$w")"
        col=$((col + w))
        # Put the end time under the right edge of this box:
        # fill the times line with spaces up to column "col".
        while [ ${#times} -lt "$col" ]; do times+=" "; done
        times+="${seg_end[$i]}"
    done
    out+="$bar\n$times"
    # <tt> = monospace font, so every character has the same width.
    printf '%s' "<tt>$out</tt>"
}

cpu_gantt_view() {
    local name="$1" file="$2" report="$3" chart avg_tat avg_wt
    if ! chart=$(cpu_gantt_markup "$file"); then
        ui_result "$CS" "$name" "$file" "$report"    # no chart: just the table
        return
    fi
    # The two "Average ..." lines of the result. tr -s ' ' squeezes the
    # extra spaces ("Average WT  = 4.33" -> "Average WT = 4.33").
    avg_tat=$(grep '^Average TAT' "$file" | tr -s ' ')
    avg_wt=$(grep '^Average WT' "$file" | tr -s ' ')
    ui_visual "$CS" "$name" \
        "$(ui_header "📊 $name · Gantt Chart" "Box width = burst duration · grey = CPU idle")\n\n$chart\n\n<b>$(escape_markup "$avg_tat")</b>        <b>$(escape_markup "$avg_wt")</b>\n<span foreground='$C_MUTED'>Text result saved in $file</span>" \
        "$file" "$report"
}

# Lab manual example (used by "Use Example Data"):
# P1 (AT 0, BT 5), P2 (AT 0, BT 3), P3 (AT 0, BT 2) = "3 0 5 0 3 0 2".
# Priority (2, 1, 3) and quantum (2) are added for Priority / Round Robin.
EX_CPU_AT=(0 0 0)
EX_CPU_BT=(5 3 2)
EX_CPU_PR=(2 1 3)
EX_CPU_Q=2

# The input of one run is kept in these global arrays
# (filled by cpu_ask_input or copied from the example).
CPU_AT=(); CPU_BT=(); CPU_PR=(); CPU_Q=""

# cpu_ask_input NAME NEED_PR NEED_Q
# Asks the quantum (if NEED_Q = yes), the number of processes, then one
# form per process. Fills CPU_AT, CPU_BT, CPU_PR and CPU_Q.
# Returns 1 on Cancel or invalid input.
cpu_ask_input() {
    local name="$1" need_pr="$2" need_q="$3" n i result at bt pr
    local -a fields=(--add-entry="Arrival Time" --add-entry="Burst Time")
    CPU_AT=(); CPU_BT=(); CPU_PR=(); CPU_Q=""

    if [ "$need_q" = "yes" ]; then
        # The default value comes from Settings (Default RR quantum).
        CPU_Q=$(ui_entry "$CS" "$name" "Enter the Time Quantum (1-999):" "$SET_RR_QUANTUM") || return 1
        if ! [[ "$CPU_Q" =~ ^[1-9][0-9]{0,2}$ ]]; then
            ui_error "$CS" "$name" "Time quantum must be a whole number from 1 to 999."
            return 1
        fi
    fi

    n=$(ask_count "$CS" "$name" "processes") || return 1

    # Priority needs a third field in the form.
    [ "$need_pr" = "yes" ] && fields+=(--add-entry="Priority (lower = higher)")

    # One form per process: Arrival Time, Burst Time (and Priority).
    for ((i = 1; i <= n; i++)); do
        result=$(ui_form "$CS" \
            "$(ui_page "Process P$i of $n" "Enter the details of process P$i" "$CS" "$name")" \
            "${fields[@]}") || return 1

        # Split "AT|BT|PR" at "|" into at, bt, pr.
        IFS='|' read -r at bt pr <<< "$result"

        # AT: 0 or more. ^[0-9]{1,3}$ = 1 to 3 digits, nothing else.
        if ! [[ "$at" =~ ^[0-9]{1,3}$ ]]; then
            ui_error "$CS" "$name" "Arrival Time of P$i must be a whole number from 0 to 999."
            return 1
        fi
        # BT: 1 or more (first digit cannot be 0).
        if ! [[ "$bt" =~ ^[1-9][0-9]{0,2}$ ]]; then
            ui_error "$CS" "$name" "Burst Time of P$i must be a whole number from 1 to 999."
            return 1
        fi
        if [ "$need_pr" = "yes" ] && ! [[ "$pr" =~ ^[0-9]{1,3}$ ]]; then
            ui_error "$CS" "$name" "Priority of P$i must be a whole number from 0 to 999."
            return 1
        fi
        CPU_AT+=("$at"); CPU_BT+=("$bt"); CPU_PR+=("$pr")
    done
}

# cpu_run NAME FILE MODE
# NAME = shown in titles, FILE = python file without .py,
# MODE = "manual" (ask the user) or "example" (lab manual data).
cpu_run() {
    local name="$1" file="$2" mode="$3" need_pr="no" need_q="no" i
    local -a args

    # Which extra values does this algorithm need?
    case "$file" in
        priority)           need_pr="yes" ;;
        round_robin)        need_q="yes" ;;
        compare_scheduling) need_pr="yes"; need_q="yes" ;;
    esac

    if [ "$mode" = "example" ]; then
        CPU_AT=("${EX_CPU_AT[@]}"); CPU_BT=("${EX_CPU_BT[@]}")
        CPU_PR=("${EX_CPU_PR[@]}"); CPU_Q="$EX_CPU_Q"
    else
        cpu_ask_input "$name" "$need_pr" "$need_q" || return
    fi

    # Build the argument list, e.g. FCFS: n AT1 BT1 AT2 BT2 ...
    # Round Robin starts with the quantum, Priority adds PR per process,
    # Compare All needs both: quantum n AT1 BT1 PR1 ...
    [ "$need_q" = "yes" ] && args+=("$CPU_Q")
    args+=("${#CPU_AT[@]}")              # n = number of processes
    for ((i = 0; i < ${#CPU_AT[@]}; i++)); do
        args+=("${CPU_AT[$i]}" "${CPU_BT[$i]}")
        [ "$need_pr" = "yes" ] && args+=("${CPU_PR[$i]}")
    done

    run_algorithm "$CS" "$name" "$file" "${args[@]}"
}

# cpu_example_menu
# Small menu to choose which algorithm runs with the lab manual example.
cpu_example_menu() {
    local page="Example Data" choice
    choice=$(ui_menu "$CS" \
        "$(ui_page "📘 Lab Manual Example" "P1 (AT 0, BT 5)   P2 (AT 0, BT 3)   P3 (AT 0, BT 2)\nPriority: P1=2, P2=1, P3=3     Round Robin quantum = 2" "$CS" "$page")" \
        1 "1️⃣ FCFS"                "First Come First Serve" \
        2 "⏱️ SJF"                 "Shortest Job First" \
        3 "⭐ Priority Scheduling" "Lower number = higher priority" \
        4 "🔄 Round Robin"         "Time quantum = 2" \
        5 "📊 Compare All"         "All 4 algorithms, best one marked") || return   # Cancel

    case "$choice" in
        1) cpu_run "FCFS" fcfs example ;;
        2) cpu_run "SJF" sjf example ;;
        3) cpu_run "Priority Scheduling" priority example ;;
        4) cpu_run "Round Robin" round_robin example ;;
        5) cpu_run "Compare All Scheduling" compare_scheduling example ;;
        *) ui_error "$CS" "$page" "Please select an algorithm from the list." ;;
    esac
}

# ----- CPU Scheduling sub-menu -----
# Loops until the user chooses "Back to Main Menu" or presses Cancel.
cpu_scheduling() {
    local choice
    while true; do
        choice=$(ui_menu "$CS" \
            "$(ui_page "🖥️ CPU Scheduling" "Shows CT, TAT, WT, averages and a Gantt chart" "$CS")" \
            1 "1️⃣ FCFS"                 "First Come First Serve" \
            2 "⏱️ SJF"                  "Shortest Job First (non-preemptive)" \
            3 "⭐ Priority Scheduling"  "Non-preemptive, lower number = higher" \
            4 "🔄 Round Robin"          "Time quantum, preemptive" \
            5 "📊 Compare All"          "Same data, all 4 algorithms" \
            6 "📘 Use Example Data"     "Lab manual example in one click" \
            7 "🔙 Back to Main Menu"    "") || return     # Cancel -> main menu

        case "$choice" in
            1) cpu_run "FCFS" fcfs manual ;;
            2) cpu_run "SJF" sjf manual ;;
            3) cpu_run "Priority Scheduling" priority manual ;;
            4) cpu_run "Round Robin" round_robin manual ;;
            5) cpu_run "Compare All Scheduling" compare_scheduling manual ;;
            6) cpu_example_menu ;;
            7) return ;;
            *) ui_error "$CS" "" "Please select an option from the list." ;;
        esac
    done
}
