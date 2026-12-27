#!/usr/bin/env python3
"""
compare_scheduling.py - run FCFS, SJF, Priority and Round Robin on the
SAME processes and compare their average TAT and average WT.

It does not repeat the algorithms: it IMPORTS the schedule() functions
from fcfs.py, sjf.py, priority.py and round_robin.py (same folder).

Input (command-line arguments):
    quantum n AT1 BT1 PR1 AT2 BT2 PR2 ...
    (quantum is used only by Round Robin, PR only by Priority)
Example:
    python3 algorithms/compare_scheduling.py 2 3 0 5 2 0 3 1 0 2 3

The BEST algorithm is the one with the LOWEST average waiting time.
"""

import sys
import textwrap

import fcfs
import sjf
import priority
import round_robin

# Why an algorithm can win (shown for the best one).
REASONS = {
    "FCFS": "Processes simply ran in arrival order, and for this data that "
            "order already kept the waiting short (no long job blocked "
            "many short jobs).",
    "SJF": "It always runs the SHORTEST available job first, so short jobs "
           "finish early and fewer processes wait behind long ones. "
           "SJF is sure to give the minimum average waiting time only "
           "when all processes arrive at the same time.",
    "Priority": "The priority order happened to put short jobs first, so "
                "it behaved like SJF for this data.",
    "Round Robin": "The time quantum let short jobs finish after a few turns "
                   "instead of waiting for a long job to finish completely.",
}


def averages(procs):
    """Return (average TAT, average WT) using TAT = CT - AT, WT = TAT - BT."""
    tat = [p["ct"] - p["at"] for p in procs]
    wt = [tat[i] - procs[i]["bt"] for i in range(len(procs))]
    return sum(tat) / len(procs), sum(wt) / len(procs)


def main():
    args = sys.argv[1:]
    if len(args) < 1:
        print("Error: no input given. Usage: quantum n AT1 BT1 PR1 ...")
        sys.exit(1)
    try:
        quantum = int(args[0])
    except ValueError:
        print("Error: time quantum must be a whole number.")
        sys.exit(1)
    if quantum < 1:
        print("Error: time quantum must be 1 or more.")
        sys.exit(1)

    # Reuse the input check of priority.py (format: n AT BT PR ...).
    procs = priority.read_input(args[1:])

    # Each algorithm gets its OWN copy of the processes, because
    # schedule() writes the completion time "ct" into them.
    runs = [
        ("FCFS", fcfs.schedule),
        ("SJF", sjf.schedule),
        ("Priority", priority.schedule),
        ("Round Robin", lambda ps: round_robin.schedule(ps, quantum)),
    ]
    results = []                         # (name, avg TAT, avg WT, gantt)
    for name, schedule in runs:
        copy = [dict(p) for p in procs]
        gantt = schedule(copy)
        avg_tat, avg_wt = averages(copy)
        results.append((name, avg_tat, avg_wt, gantt))

    # ----- Input data -----
    print("CPU Scheduling Comparison")
    print("=" * 50)
    print("Round Robin time quantum = %d" % quantum)
    print("Priority: lower number = higher priority")
    print()
    print("%-6s %-6s %-6s %-6s" % ("PID", "AT", "BT", "PR"))
    for p in procs:
        print("%-6s %-6d %-6d %-6d" % ("P%d" % p["pid"], p["at"], p["bt"], p["pr"]))
    print()

    # ----- Comparison table -----
    best_wt = min(r[2] for r in results)
    # round() avoids tiny float differences when checking for a tie
    best = [r[0] for r in results if round(r[2], 6) == round(best_wt, 6)]

    print("%-14s %-10s %-10s" % ("Algorithm", "Avg TAT", "Avg WT"))
    print("-" * 50)
    for name, avg_tat, avg_wt, _ in results:
        mark = "  <-- BEST" if name in best else ""
        print("%-14s %-10.2f %-10.2f%s" % (name, avg_tat, avg_wt, mark))
    print("-" * 50)
    print()

    # ----- Best algorithm and why -----
    if len(best) == 1:
        print("BEST ALGORITHM: %s (lowest average WT = %.2f)" % (best[0], best_wt))
    else:
        print("BEST ALGORITHMS (tie): %s (average WT = %.2f)"
              % (", ".join(best), best_wt))
    print()
    print("Why:")
    for name in best:
        # textwrap.fill breaks the long sentence into lines of 64 characters
        print(textwrap.fill("%s: %s" % (name, REASONS[name]), width=64,
                            initial_indent="  ", subsequent_indent="    "))
    print()
    print("Note: Round Robin often has a higher average WT, but it is fair")
    print("and gives every process a quick first response.")

    # ----- Gantt chart of every algorithm -----
    for name, _, _, gantt in results:
        print()
        print("=== %s ===" % name)
        fcfs.print_gantt(gantt)


if __name__ == "__main__":
    main()
