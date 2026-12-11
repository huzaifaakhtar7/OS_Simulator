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

# mem_block_view NAME FILE REPORT_NAME
# Reads the result that Python printed and draws every block in color:
#   B2 (500)  [ P1 212 ][P3 112][  free 176  ]
# The used part has the color of each process, the free part is grey.
# The bar of the biggest block is MEM_BAR characters wide; other blocks
# are shorter in proportion to their size.
#
# Two kinds of lines are read from the Python output:
#   "P1   212   Block 2 (500)   Allocated"  -> P1 (212) is in block 2
#   "2    500   176"                        -> block 2: size 500, 176 free
MEM_BAR=56
mem_block_markup() {
    local file="$1" line max=0 b w used_w pw free_w label out="" missing="" p size pwid
    local -a bsize bfree bprocs

    while IFS= read -r line; do
        if [[ "$line" =~ ^P([0-9]+)\ +([0-9]+)\ +Block\ ([0-9]+) ]]; then
            # The index of an array is calculated like $(( )), so
            # BASH_REMATCH[3] (the block number) needs no "$".
            # bprocs[block] collects "P1:212 P3:112" for that block.
            bprocs[BASH_REMATCH[3]]+="P${BASH_REMATCH[1]}:${BASH_REMATCH[2]} "
        elif [[ "$line" =~ ^P([0-9]+)\ +([0-9]+)\ +Not\ Allocated ]]; then
            missing+="P${BASH_REMATCH[1]} (${BASH_REMATCH[2]})  "
        elif [[ "$line" =~ ^([0-9]+)\ +([0-9]+)\ +([0-9]+)$ ]]; then
            bsize[BASH_REMATCH[1]]=${BASH_REMATCH[2]}
            bfree[BASH_REMATCH[1]]=${BASH_REMATCH[3]}
            [ "${BASH_REMATCH[2]}" -gt "$max" ] && max=${BASH_REMATCH[2]}
        fi
    done < "$file"

    [ "$max" -eq 0 ] && return 1

    # "${!bsize[@]}" = the block numbers (the array indexes), in order.
    for b in "${!bsize[@]}"; do
        w=$(( bsize[b] * MEM_BAR / max ))           # width of the whole block
        [ "$w" -lt 8 ] && w=8
        printf -v label '%-12s' "B$b (${bsize[b]})"  # same width for all
        out+="<b>$label</b>"
        used_w=0
        for pw in ${bprocs[$b]}; do                  # e.g. "P1:212"
            # Width of this process = its size as a part of the block.
            p="${pw%%:*}"; size="${pw##*:}"
            pwid=$(( size * w / bsize[b] ))
            [ "$pwid" -lt $(( ${#p} + 2 )) ] && pwid=$(( ${#p} + 2 ))
            # Show the size too if there is enough room.
            if [ "$pwid" -ge $(( ${#p} + ${#size} + 3 )) ]; then
                out+="$(ui_box "$p $size" "$pwid" "$p")"
            else
                out+="$(ui_box "$p" "$pwid")"
            fi
            used_w=$((used_w + pwid))
        done
        # The rest of the bar is the free part (grey).
        free_w=$(( w - used_w ))
        if [ "${bfree[b]}" -gt 0 ] && [ "$free_w" -lt 2 ]; then free_w=2; fi
        if [ "$free_w" -gt 0 ]; then
            if [ "$free_w" -ge $(( ${#bfree[b]} + 6 )) ]; then
                out+="$(ui_box "free ${bfree[b]}" "$free_w")"
            else
                out+="$(ui_box "" "$free_w")"
            fi
        fi
        out+="\n"
    done
    printf '%s' "<tt>$out</tt>"
    if [ -n "$missing" ]; then
        printf '%s' "\n<span foreground='$C_DANGER'><b>✖ Not allocated:</b> $missing</span>"
    fi
}

mem_block_view() {
    local name="$1" file="$2" report="$3" picture
    if ! picture=$(mem_block_markup "$file"); then
        ui_result "$MA" "$name" "$file" "$report"    # no picture: just the table
        return
    fi
    ui_visual "$MA" "$name" \
        "$(ui_header "🧠 $name · Memory Blocks" "Colored = used by a process · grey = free memory")\n\n$picture\n<span foreground='$C_MUTED'>Text result saved in $file</span>" \
        "$file" "$report"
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
