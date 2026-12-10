#!/usr/bin/env python3
"""
priority.py - Priority Scheduling (non-preemptive) CPU scheduling.

Idea: whenever the CPU is free, run the ARRIVED process with the
HIGHEST priority. LOWER number = HIGHER priority (0 is the highest).
It runs until it finishes (non-preemptive).
Tie: earlier arrival time first, then smaller process ID.

Input (command-line arguments):
    n AT1 BT1 PR1 AT2 BT2 PR2 ...   (PR = priority)
Example:
    python3 algorithms/priority.py 3 0 5 2 0 3 1 0 2 3

Formulas: TAT = CT - AT (turnaround time), WT = TAT - BT (waiting time)
If no process has arrived yet, the CPU stays IDLE until the next arrival.
"""

import sys


def error(message):
    """Print an error message and stop with exit code 1."""
    print("Error: " + message)
    sys.exit(1)


def read_input(args):
    """Read and validate the arguments. Returns the list of processes."""
    # Every argument must be a whole number.
    try:
        nums = [int(a) for a in args]
    except ValueError:
        error("all values must be whole numbers.")

    if len(nums) < 1:
        error("no input given. Usage: n AT1 BT1 PR1 AT2 BT2 PR2 ...")
    n = nums[0]                              # number of processes
    if n < 1:
        error("number of processes must be at least 1.")
    if len(nums) != 1 + 3 * n:               # n, then 3 numbers per process
        error("expected %d numbers after n (AT, BT and PR for each process)."
              % (3 * n))

    procs = []
    for i in range(n):
        # each process has 3 numbers: AT, BT, PR
        p = {"pid": i + 1, "at": nums[1 + 3 * i], "bt": nums[2 + 3 * i],
             "pr": nums[3 + 3 * i]}
        if p["at"] < 0:
            error("arrival time of P%d must be 0 or more." % (i + 1))
        if p["bt"] < 1:
            error("burst time of P%d must be 1 or more." % (i + 1))
        if p["pr"] < 0:
            error("priority of P%d must be 0 or more." % (i + 1))
        procs.append(p)
    return procs


def schedule(procs):
    """
    Priority: when the CPU is free, pick the arrived process with
    the LOWEST priority number (= highest priority).
    Sets p["ct"] (completion time) and returns the Gantt chart list.
    """
    time = 0
    gantt = []
    done = []                                # finished processes
    while len(done) < len(procs):
        # processes that have arrived and are not finished yet
        ready = [p for p in procs if p["at"] <= time and p not in done]
        if not ready:
            # CPU idle: jump to the next arrival time
            nxt = min(p["at"] for p in procs if p not in done)
            gantt.append(("IDLE", time, nxt))
            time = nxt
            continue
        # lowest priority number first; tie -> earlier arrival, then smaller PID
        p = min(ready, key=lambda x: (x["pr"], x["at"], x["pid"]))
        gantt.append(("P%d" % p["pid"], time, time + p["bt"]))
        time += p["bt"]                      # runs to the end (non-preemptive)
        p["ct"] = time
        done.append(p)
    return gantt


def print_table(procs, title):
    """Print the result table (in PID order) and the two averages."""
    print(title)
    print("=" * 48)
    print("%-6s %-6s %-6s %-6s %-6s %-6s %-6s" % ("PID", "AT", "BT", "PR", "CT", "TAT", "WT"))
    print("-" * 48)
    for p in procs:
        p["tat"] = p["ct"] - p["at"]          # TAT = CT - AT
        p["wt"] = p["tat"] - p["bt"]          # WT  = TAT - BT
        print("%-6s %-6d %-6d %-6d %-6d %-6d %-6d" % ("P%d" % p["pid"], p["at"], p["bt"], p["pr"],
                                 p["ct"], p["tat"], p["wt"]))
    print("-" * 48)
    n = len(procs)
    print("Average TAT = %.2f" % (sum(p["tat"] for p in procs) / n))
    print("Average WT  = %.2f" % (sum(p["wt"] for p in procs) / n))


def print_gantt(gantt):
    """
    Print a text Gantt chart. The width of each box is PROPORTIONAL to
    its duration, so a longer burst gets a wider box:
        |      P1      |   P2    | P3  |
        0              5         8     10
    gantt is a list of (label, start, end). "IDLE" boxes show the time
    when the CPU had nothing to run. Long charts are split into rows of
    10 boxes so they fit in the window.
    """
    print()
    print("Gantt Chart (box width = duration):")
    for r in range(0, len(gantt), 10):
        row = gantt[r:r + 10]
        # scale = characters per time unit. Up to 3, but smaller when the
        # row is long, so one row is never much wider than ~80 characters.
        total = row[-1][2] - row[0][1]
        scale = min(3.0, 80.0 / total)
        top = "|"
        bottom = str(row[0][1])               # start time of the row
        for label, start, end in row:
            # box must also fit the label and the time printed under it
            width = max(round((end - start) * scale),
                        len(label) + 2, len(str(end)) + 1)
            top += label.center(width) + "|"
            # put the end time exactly under the "|" just added
            bottom = bottom.ljust(len(top) - 1) + str(end)
        print(top)
        print(bottom)
        print()


def main():
    procs = read_input(sys.argv[1:])
    gantt = schedule(procs)
    print_table(procs, "Priority Scheduling (Non-Preemptive, lower number = higher priority)")
    print_gantt(gantt)


if __name__ == "__main__":
    main()
