#!/usr/bin/env python3
"""
round_robin.py - Round Robin CPU scheduling.

Idea: processes wait in a READY QUEUE (first in, first out).
Each one runs for at most QUANTUM time units, then goes to the back
of the queue if it still needs more time (preemptive).
New arrivals join the queue before the process that just ran.
Tie (same arrival time): smaller process ID first.

Input (command-line arguments):
    quantum n AT1 BT1 AT2 BT2 ...
Example:
    python3 algorithms/round_robin.py 2 3 0 5 0 3 0 2

Formulas: TAT = CT - AT (turnaround time), WT = TAT - BT (waiting time)
If no process has arrived yet, the CPU stays IDLE until the next arrival.
"""

import sys


def error(message):
    """Print an error message and stop with exit code 1."""
    print("Error: " + message)
    sys.exit(1)


def read_input(args):
    """Read and validate the arguments. Returns (quantum, list of processes)."""
    # Every argument must be a whole number.
    try:
        nums = [int(a) for a in args]
    except ValueError:
        error("all values must be whole numbers.")

    if len(nums) < 2:
        error("no input given. Usage: quantum n AT1 BT1 AT2 BT2 ...")
    quantum = nums[0]                        # time quantum
    n = nums[1]                              # number of processes
    if quantum < 1:
        error("time quantum must be 1 or more.")
    if n < 1:
        error("number of processes must be at least 1.")
    if len(nums) != 2 + 2 * n:               # quantum, n, 2 numbers each
        error("expected %d numbers after n (AT and BT for each process)."
              % (2 * n))

    procs = []
    for i in range(n):
        # each process has 2 numbers: AT, BT
        p = {"pid": i + 1, "at": nums[2 + 2 * i], "bt": nums[3 + 2 * i]}
        if p["at"] < 0:
            error("arrival time of P%d must be 0 or more." % (i + 1))
        if p["bt"] < 1:
            error("burst time of P%d must be 1 or more." % (i + 1))
        procs.append(p)
    return quantum, procs


def schedule(procs, quantum):
    """
    Round Robin with a ready queue.
    Sets p["ct"] (completion time) and returns the Gantt chart list.
    """
    # waiting = processes that have not arrived yet, in arrival order
    waiting = sorted(procs, key=lambda p: (p["at"], p["pid"]))
    remaining = {p["pid"]: p["bt"] for p in procs}   # time still needed
    queue = []                               # the ready queue
    gantt = []
    time = 0

    def add_arrivals():
        """Move every process that has arrived by 'time' into the queue."""
        while waiting and waiting[0]["at"] <= time:
            queue.append(waiting.pop(0))

    add_arrivals()
    while queue or waiting:
        if not queue:
            # CPU idle: jump to the next arrival time
            nxt = waiting[0]["at"]
            gantt.append(("IDLE", time, nxt))
            time = nxt
            add_arrivals()
            continue
        p = queue.pop(0)                     # take the first in the queue
        run = min(quantum, remaining[p["pid"]])
        # join with the previous box if the same process runs again
        if gantt and gantt[-1][0] == "P%d" % p["pid"]:
            gantt[-1] = (gantt[-1][0], gantt[-1][1], time + run)
        else:
            gantt.append(("P%d" % p["pid"], time, time + run))
        time += run
        remaining[p["pid"]] -= run
        add_arrivals()                       # new arrivals go first
        if remaining[p["pid"]] > 0:
            queue.append(p)                  # not finished: back of queue
        else:
            p["ct"] = time                   # finished
    return gantt


def print_table(procs, title):
    """Print the result table (in PID order) and the two averages."""
    print(title)
    print("=" * 41)
    print("%-6s %-6s %-6s %-6s %-6s %-6s" % ("PID", "AT", "BT", "CT", "TAT", "WT"))
    print("-" * 41)
    for p in procs:
        p["tat"] = p["ct"] - p["at"]          # TAT = CT - AT
        p["wt"] = p["tat"] - p["bt"]          # WT  = TAT - BT
        print("%-6s %-6d %-6d %-6d %-6d %-6d" % ("P%d" % p["pid"], p["at"], p["bt"], p["ct"], p["tat"], p["wt"]))
    print("-" * 41)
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
    quantum, procs = read_input(sys.argv[1:])
    gantt = schedule(procs, quantum)
    print_table(procs, "Round Robin Scheduling (Time Quantum = %d)" % quantum)
    print_gantt(gantt)


if __name__ == "__main__":
    main()
