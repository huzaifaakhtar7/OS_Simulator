#!/bin/bash
# =====================================================================
# lib/memory.sh - Module 5: Memory Allocation (sourced, not run).
#
# First Fit, Best Fit and Worst Fit (+ Compare All and Example Data).
# Bash collects the block and process sizes with Zenity forms, then
# run_algorithm (lib/scheduling.sh) runs the Python file in algorithms/.
# =====================================================================

MA="Memory Allocation"          # module name for titles and breadcrumbs

# Lab manual example (used by "Use Example Data").
EX_MEM_BLOCKS=(100 500 200 300 600)
EX_MEM_PROCS=(212 417 112 426)

# ask_sizes PAGE LABEL COUNT
# Shows one form with COUNT fields (e.g. "Block 1 size").
# Prints the sizes separated by spaces. Returns 1 on Cancel/bad input.
ask_sizes() {
    local page="$1" label="$2" count="$3" i result v
    local -a fields sizes

    # Build the list of form fields: --add-entry="Block 1 size" ...
    for ((i = 1; i <= count; i++)); do
        fields+=(--add-entry="$label $i size")
    done

    # zenity --forms returns all values in one line, separated by "|".
    result=$(ui_form "$MA" \
        "$(ui_page "$label Sizes" "Enter the size of every $label (whole numbers, 1 or more)" "$MA" "$page")" \
        "${fields[@]}") || return 1        # Cancel

    # Split the line at "|" into the array "sizes".
    IFS='|' read -r -a sizes <<< "$result"

    if [ ${#sizes[@]} -ne "$count" ]; then
        ui_error "$MA" "$page" "Please fill in all $count $label sizes."
        return 1
    fi
    for v in "${sizes[@]}"; do
        # Up to 6 digits keeps the result table readable.
        if ! [[ "$v" =~ ^[1-9][0-9]{0,5}$ ]]; then
            ui_error "$MA" "$page" \
                "Invalid $label size: \"$v\"\nSizes must be whole numbers from 1 to 999999."
            return 1
        fi
    done
    echo "${sizes[*]}"
}

# mem_run NAME FILE MODE
# NAME = shown in titles, FILE = python file without .py,
# MODE = "manual" (ask the user) or "example" (lab manual data).
mem_run() {
    local name="$1" file="$2" mode="$3" nb np blocks procs
    local -a b_arr p_arr

    if [ "$mode" = "example" ]; then
        b_arr=("${EX_MEM_BLOCKS[@]}")
        p_arr=("${EX_MEM_PROCS[@]}")
    else
        nb=$(ask_count "$MA" "$name" "memory blocks") || return
        blocks=$(ask_sizes "$name" "Block" "$nb") || return
        np=$(ask_count "$MA" "$name" "processes") || return
        procs=$(ask_sizes "$name" "Process" "$np") || return
        # $blocks and $procs only contain checked numbers, so splitting
        # them at spaces with "read -a" is safe.
        read -r -a b_arr <<< "$blocks"
        read -r -a p_arr <<< "$procs"
    fi

    # Argument list: nb B1 B2 .. np P1 P2 ..  (${#array[@]} = its length)
    run_algorithm "$MA" "$name" "$file" "${#b_arr[@]}" "${b_arr[@]}" "${#p_arr[@]}" "${p_arr[@]}"
}

# mem_example_menu: choose which method runs with the lab manual example.
mem_example_menu() {
    local page="Example Data" choice
    choice=$(ui_menu "$MA" \
        "$(ui_page "📘 Lab Manual Example" "Blocks: 100, 500, 200, 300, 600\nProcesses: 212, 417, 112, 426" "$MA" "$page")" \
        1 "🥇 First Fit"   "First block that is big enough" \
        2 "🎯 Best Fit"    "Smallest block that is big enough" \
        3 "📦 Worst Fit"   "Largest block" \
        4 "📊 Compare All" "All 3 methods, best one marked") || return   # Cancel

    case "$choice" in
        1) mem_run "First Fit" first_fit example ;;
        2) mem_run "Best Fit" best_fit example ;;
        3) mem_run "Worst Fit" worst_fit example ;;
        4) mem_run "Compare All Memory" compare_memory example ;;
        *) ui_error "$MA" "$page" "Please select a method from the list." ;;
    esac
}

# ----- Memory Allocation sub-menu -----
# Loops until the user chooses "Back to Main Menu" or presses Cancel.
memory_allocation() {
    local choice
    while true; do
        choice=$(ui_menu "$MA" \
            "$(ui_page "🧠 Memory Allocation" "Place processes into memory blocks" "$MA")" \
            1 "🥇 First Fit"          "First block that is big enough" \
            2 "🎯 Best Fit"           "Smallest block that is big enough" \
            3 "📦 Worst Fit"          "Largest block" \
            4 "📊 Compare All"        "Same data, all 3 methods" \
            5 "📘 Use Example Data"   "Lab manual example in one click" \
            6 "🔙 Back to Main Menu"  "") || return     # Cancel -> main menu

        case "$choice" in
            1) mem_run "First Fit" first_fit manual ;;
            2) mem_run "Best Fit" best_fit manual ;;
            3) mem_run "Worst Fit" worst_fit manual ;;
            4) mem_run "Compare All Memory" compare_memory manual ;;
            5) mem_example_menu ;;
            6) return ;;
            *) ui_error "$MA" "" "Please select an option from the list." ;;
        esac
    done
}
