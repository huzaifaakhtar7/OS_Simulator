#!/bin/bash
# =====================================================================
# lib/sysinfo.sh - Modules 7 and 8 (sourced, not run).
#
#   system_info      : user, host, date, architecture, kernel, uptime
#   memory_disk_info : RAM and disk usage bars, free -h, df -h, du -sh
#   dashboard        : live status panel shown above the main menu
# =====================================================================

# ---------------------------------------------------------------------
# Module 7: System Information
# The report is built inside { ... } and sent through a pipe to ui_text.
# ---------------------------------------------------------------------
system_info() {
    {
        echo "SYSTEM INFORMATION"
        echo
        echo "User Name      : $(whoami)"
        echo "Host Name      : $(hostname)"
        echo "Date and Time  : $(date)"
        echo "Architecture   : $(uname -m)"
        echo "Uptime         : $(uptime -p)"
        echo
        echo "Kernel and System (uname -a):"
        echo "--------------------------------------------------"
        uname -a
        echo
        echo "Uptime and Load (uptime):"
        echo "--------------------------------------------------"
        uptime
    } | ui_text "System Information" ""
}

# ---------------------------------------------------------------------
# Module 8: Memory and Disk Information
# RAM values are taken from the "Mem:" line of free -h:
#   Mem:  total  used  free  shared  buff/cache  available
#         $2     $3    $4    $5      $6          $7
# ---------------------------------------------------------------------

# make_bar PERCENT
# Prints a text bar like [██████████░░░░░░░░░░] 50%  (20 blocks = 100%).
make_bar() {
    local percent="$1" filled i bar=""
    filled=$((percent * 20 / 100))       # how many of the 20 blocks are full
    for ((i = 0; i < 20; i++)); do
        if [ "$i" -lt "$filled" ]; then
            bar+="█"
        else
            bar+="░"
        fi
    done
    echo "[$bar] $percent%"
}

# ram_percent: used RAM in percent (free in KB: $2 = total, $3 = used).
ram_percent() {
    free | awk '/^Mem:/ {printf "%d", $3 * 100 / $2}'
}

memory_disk_info() {
    local total used avail ram_pct disk_pct

    ram_pct=$(ram_percent)
    disk_pct=$(disk_percent)

    # awk finds the line starting with "Mem:" and prints one column.
    total=$(free -h | awk '/^Mem:/ {print $2}')
    used=$(free -h | awk '/^Mem:/ {print $3}')
    avail=$(free -h | awk '/^Mem:/ {print $7}')

    {
        echo "MEMORY AND DISK INFORMATION"
        echo
        echo "Total RAM      : $total"
        echo "Used RAM       : $used"
        echo "Available RAM  : $avail"
        echo
        echo "RAM Usage      : $(make_bar "$ram_pct")"
        echo "Disk Usage (/) : $(make_bar "$disk_pct")"
        echo
        echo "Memory Usage (free -h):"
        echo "--------------------------------------------------"
        free -h
        echo
        echo "Disk Usage (df -h):"
        echo "--------------------------------------------------"
        df -h
        echo
        echo "Project Folder Size (du -sh .):"
        echo "--------------------------------------------------"
        # "." = current folder; os_simulator.sh did "cd" into the project.
        du -sh .
    } | ui_text "Memory and Disk Info" ""
}

# disk_percent: used space of "/" in percent. df prints e.g. " 41%";
# tr -dc '0-9' deletes everything except the digits.
disk_percent() {
    df --output=pcent / | tail -n 1 | tr -dc '0-9'
}

# dashboard
# The live panel above the main menu (Pango markup), built again every
# time the menu is shown, so all numbers are fresh:
#   line 1: user, host, time, uptime
#   line 2: CPU load, number of processes (and how many are running)
#   line 3: RAM bar and disk bar, e.g. ▓▓▓▓▓░░░░░ 52%
dashboard() {
    local up load total running
    # uptime -p prints "up 2 hours, 5 minutes"; we drop the "up ".
    up=$(uptime -p | sed 's/^up //')
    # /proc/loadavg starts with the load of the last 1, 5 and 15 minutes;
    # "read -r load _" keeps only the first number.
    read -r load _ < /proc/loadavg
    # ps -e = every process; wc -l counts the lines = the processes.
    total=$(ps -e --no-headers | wc -l)
    # stat= prints only the state (R = running); grep -c counts them.
    # (pgrep cannot select by state, so ps + grep is right here.)
    # shellcheck disable=SC2009
    running=$(ps -eo stat= | grep -c '^R')

    printf '%s' "👤 <b>$(escape_markup "$(whoami)")</b>   🖥️ <b>$(escape_markup "$(hostname)")</b>   🕒 <b>$(date '+%H:%M')</b>   ⏱️ Up <b>$(escape_markup "$up")</b>"
    printf '%s' "\n⚡ CPU load <b>$load</b>   ⚙️ Processes <b>$total</b> (<span foreground='$C_SUCCESS'><b>$running</b> running</span>)"
    printf '%s' "\n🧠 RAM  $(ui_bar "$(ram_percent)")      💾 Disk  $(ui_bar "$(disk_percent)")"
}
