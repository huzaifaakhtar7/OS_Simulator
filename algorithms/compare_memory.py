#!/usr/bin/env python3
"""
compare_memory.py - run First Fit, Best Fit and Worst Fit on the SAME
input and compare them.

It does not repeat the algorithms: it IMPORTS read_input() and allocate()
from first_fit.py, best_fit.py and worst_fit.py (same folder).

Input (command-line arguments, same as the single algorithms):
    nb B1 B2 ... np P1 P2 ...
Example:
    python3 algorithms/compare_memory.py 5 100 500 200 300 600 4 212 417 112 426

Which method is best?
  1. the one that ALLOCATED the most processes;
  2. on a tie: the one with the LEAST free (remaining) memory, because
     more of the memory was really used;
  3. still a tie: the one with the BIGGEST single free block, because a
     big hole can still hold a big process later (less fragmentation).
"""

import sys

import first_fit
import best_fit
import worst_fit


def main():
    # Same input check as the single algorithms.
    blocks, processes = first_fit.read_input(sys.argv[1:])

    methods = [("First Fit", first_fit.allocate),
               ("Best Fit", best_fit.allocate),
               ("Worst Fit", worst_fit.allocate)]

    results = []         # (name, allocated, not allocated, free, largest, allocation)
    for name, allocate in methods:
        allocation, remaining = allocate(blocks, processes)
        done = sum(1 for b in allocation if b != -1)
        results.append((name, done, len(processes) - done,
                        sum(remaining), max(remaining), allocation))

    print("Memory Allocation Comparison")
    print("=" * 66)
    print("Blocks    : " + "  ".join("B%d=%d" % (i + 1, b) for i, b in enumerate(blocks)))
    print("Processes : " + "  ".join("P%d=%d" % (j + 1, p) for j, p in enumerate(processes)))
    print()

    # ----- Who got which block -----
    print("%-10s %-6s %-16s %-16s %-16s" % ("Process", "Size", "First Fit",
                                            "Best Fit", "Worst Fit"))
    print("-" * 66)
    for j, size in enumerate(processes):
        cells = []
        for r in results:
            b = r[5][j]
            cells.append("Not Allocated" if b == -1 else "B%d (%d)" % (b + 1, blocks[b]))
        print("%-10s %-6d %-16s %-16s %-16s" % ("P%d" % (j + 1), size,
                                                cells[0], cells[1], cells[2]))
    print()

    # ----- Comparison table -----
    print("%-11s %-11s %-15s %-13s %s" % ("Method", "Allocated", "Not Allocated",
                                          "Free Memory", "Largest Free Block"))
    print("-" * 66)
    # sort key: most allocated, then least free memory, then biggest hole
    key = lambda r: (-r[1], r[3], -r[4])
    best_key = min(key(r) for r in results)
    best = [r[0] for r in results if key(r) == best_key]
    for r in results:
        mark = "  <-- BEST" if r[0] in best else ""
        print("%-11s %-11s %-15d %-13d %d%s" % (r[0], "%d/%d" % (r[1], len(processes)),
                                                r[2], r[3], r[4], mark))
    print("-" * 66)
    print()

    if len(best) == 1:
        winner = [r for r in results if r[0] == best[0]][0]
        print("BEST METHOD: %s" % best[0])
        print("Why: it allocated %d of %d processes" % (winner[1], len(processes)), end="")
        others = [r for r in results if r[0] != best[0]]
        if all(winner[1] > o[1] for o in others):
            print(", more than the other methods.")
        else:
            print(" (same as another method), and it left the memory in a")
            print("better state (less free memory wasted / bigger free block).")
    else:
        print("BEST METHODS (tie): %s - same result for this input." % ", ".join(best))
    print()
    print("Free Memory = total space left in all blocks after allocation.")
    print("Best Fit leaves the smallest holes, Worst Fit keeps big holes,")
    print("First Fit is the fastest because it stops at the first match.")


if __name__ == "__main__":
    main()
