#!/usr/bin/env python3
"""
worst_fit.py - Worst Fit memory allocation algorithm.

Idea: give each process the LARGEST block that has enough
remaining space (so a big piece is left over for others).

Input (command-line arguments):
    nb B1 B2 ... np P1 P2 ...
    nb = number of memory blocks, B1.. = block sizes
    np = number of processes,     P1.. = process sizes
Example:
    python3 algorithms/worst_fit.py 5 100 500 200 300 600 4 212 417 112 426

One block can hold more than one process, as long as its
remaining space (block size - already allocated) is enough.
"""

import sys


def error(message):
    """Print an error message and stop with exit code 1."""
    print("Error: " + message)
    sys.exit(1)


def read_input(args):
    """Read and validate the arguments. Returns (blocks, processes)."""
    # Every argument must be a whole number.
    try:
        numbers = [int(a) for a in args]
    except ValueError:
        error("all values must be whole numbers.")

    if len(numbers) < 1:
        error("no input given. Usage: nb B1 .. Bnb np P1 .. Pnp")

    nb = numbers[0]                      # number of blocks
    if nb < 1:
        error("number of blocks must be at least 1.")
    if len(numbers) < nb + 2:            # nb, the blocks, then np
        error("number of block sizes does not match nb.")

    blocks = numbers[1:1 + nb]
    np_ = numbers[1 + nb]                # number of processes
    processes = numbers[2 + nb:]

    if np_ < 1:
        error("number of processes must be at least 1.")
    if len(processes) != np_:
        error("number of process sizes does not match np.")
    if min(blocks) < 1 or min(processes) < 1:
        error("all sizes must be 1 or more.")

    return blocks, processes


def find_block(size, remaining):
    """
    Worst Fit: among all blocks with enough remaining space,
    return the one with the LARGEST remaining space.
    (On a tie the lower block number wins.)
    Returns the block index, or -1 if no block is big enough.
    """
    worst = -1
    for i in range(len(remaining)):
        if remaining[i] >= size:
            if worst == -1 or remaining[i] > remaining[worst]:
                worst = i
    return worst


def allocate(blocks, processes):
    """
    Give every process a block using find_block().
    Returns (allocation, remaining):
      allocation[j] = block index given to process j (-1 = not allocated)
      remaining[i]  = free space still left in block i
    (compare_memory.py also uses this function.)
    """
    remaining = blocks[:]                # starts = full block sizes
    allocation = []
    for size in processes:
        b = find_block(size, remaining)
        if b != -1:
            remaining[b] -= size         # use part of the block
        allocation.append(b)
    return allocation, remaining


def main():
    blocks, processes = read_input(sys.argv[1:])
    allocation, remaining = allocate(blocks, processes)

    # ----- Table 1: processes -----
    print("Worst Fit Memory Allocation")
    print("=" * 62)
    print("%-12s %-14s %-20s %s" % ("Process ID", "Process Size",
                                    "Allocated Block", "Status"))
    print("-" * 62)
    for j, size in enumerate(processes):
        b = allocation[j]
        if b == -1:
            block_text, status = "Not Allocated", "Not Allocated"
        else:
            block_text = "Block %d (%d)" % (b + 1, blocks[b])
            status = "Allocated"
        print("%-12s %-14d %-20s %s" % ("P%d" % (j + 1), size,
                                        block_text, status))

    # ----- Table 2: blocks -----
    print()
    print("%-10s %-15s %s" % ("Block No", "Original Size", "Remaining Memory"))
    print("-" * 44)
    for i, size in enumerate(blocks):
        print("%-10d %-15d %d" % (i + 1, size, remaining[i]))


if __name__ == "__main__":
    main()
