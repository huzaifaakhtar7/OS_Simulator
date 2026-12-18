#!/usr/bin/env python3
"""
sync_counter.py - Process Synchronization demo with shared memory.

Part A - Shared memory using Value (ONE shared number):
  Several processes add 1 to ONE shared counter many times.
  Experiment 1: WITHOUT a lock -> race condition, the final value is
                usually LESS than expected (some updates are lost).
  Experiment 2: WITH a lock    -> only one process changes the counter
                at a time, so the final value is ALWAYS correct.

Part B - Shared memory using Array (MANY shared numbers):
  Experiment 3: every process has its OWN slot in a shared Array and
                also adds 1 to one shared total (protected by a Lock).

Input (command-line arguments, all optional):
    number_of_processes increments_per_process [mode]
    defaults: 4 10000 both   limits: 1-10 processes, 1-100000 increments
    mode: value = Part A only, array = Part B only, both = A and B
Examples:
    python3 algorithms/sync_counter.py 4 10000
    python3 algorithms/sync_counter.py 4 10000 array
"""

import sys
import multiprocessing

MAX_PROCESSES = 10
MAX_INCREMENTS = 100000
MODES = ("value", "array", "both")      # which part(s) to run


def error(message):
    """Print an error message and stop with exit code 1."""
    print("Error: " + message)
    sys.exit(1)


def read_input(args):
    """Read and validate the arguments. Returns (processes, increments, mode)."""
    if len(args) == 0:
        return 4, 10000, "both"          # default values
    if len(args) not in (2, 3):
        error("give 2 or 3 values: number_of_processes "
              "increments_per_process [value|array|both]")
    try:
        n_proc = int(args[0])
        n_inc = int(args[1])
    except ValueError:
        error("both values must be whole numbers.")

    if n_proc < 1 or n_proc > MAX_PROCESSES:
        error("number of processes must be from 1 to %d." % MAX_PROCESSES)
    if n_inc < 1 or n_inc > MAX_INCREMENTS:
        error("increments per process must be from 1 to %d." % MAX_INCREMENTS)

    mode = "both"
    if len(args) == 3:
        mode = args[2].lower()
        if mode not in MODES:
            error("mode must be value, array or both.")
    return n_proc, n_inc, mode


# =====================================================================
# Part A: shared memory using Value (Experiments 1 and 2)
# =====================================================================

def increment_without_lock(counter, start, times):
    """
    (3) Access the shared variable WITHOUT any protection.
    "counter.value += 1" is really 3 steps: READ, ADD 1, WRITE.
    If two processes READ the same old value at the same time,
    both write back old+1, so one increment is lost (race condition).
    """
    start.wait()                         # wait for the "go" signal
    for _ in range(times):
        temp = counter.value             # READ
        temp = temp + 1                  # ADD
        counter.value = temp             # WRITE


def increment_with_lock(counter, lock, start, times):
    """
    (4) Access the shared variable INSIDE a lock (critical section).
    "with lock:" = acquire the lock, run the block, then release it.
    Only one process at a time can be inside, so nothing is lost.
    """
    start.wait()                         # wait for the "go" signal
    for _ in range(times):
        with lock:
            temp = counter.value
            temp = temp + 1
            counter.value = temp


def run_experiment(use_lock, n_proc, n_inc):
    """Run one experiment and return the final counter value."""
    # (1) Shared memory: an integer ('i') that starts at 0 and is shared
    # by all processes. lock=False means Value has NO built-in lock,
    # so the only protection is the Lock we create ourselves.
    counter = multiprocessing.Value('i', 0, lock=False)
    lock = multiprocessing.Lock()
    # An Event is a "go" signal. All processes wait for it, so they
    # really run at the SAME time (otherwise the first process could
    # finish before the next one even starts, and no race would happen).
    start = multiprocessing.Event()

    # (2) Create the processes. Each one runs the target function.
    processes = []
    for _ in range(n_proc):
        if use_lock:
            p = multiprocessing.Process(target=increment_with_lock,
                                        args=(counter, lock, start, n_inc))
        else:
            p = multiprocessing.Process(target=increment_without_lock,
                                        args=(counter, start, n_inc))
        processes.append(p)

    for p in processes:                  # start all processes
        p.start()
    start.set()                          # "go!" - all begin together
    for p in processes:                  # wait until all are finished
        p.join()

    # (5) Final value of the shared counter.
    return counter.value


# =====================================================================
# Part B: shared memory using Array (Experiment 3)
# =====================================================================

def array_worker(slots, total, lock, index, times):
    """
    One process of Experiment 3.
    slots[index] is THIS process's own slot. No other process writes
    to it, so it needs NO lock. "total" is shared by ALL processes,
    so it is changed only inside the lock (critical section).
    """
    for _ in range(times):
        slots[index] = slots[index] + 1      # own slot: safe without lock
        with lock:                           # shared total: needs the lock
            total.value = total.value + 1


def run_array_experiment(n_proc, n_inc):
    """Run Experiment 3. Returns (list of slot values, shared total)."""
    # (1) Shared memory: an Array of n_proc integers ('i'), all 0.
    # It is ONE block of shared memory that holds many numbers:
    # slot 0 belongs to process 1, slot 1 to process 2, and so on.
    slots = multiprocessing.Array('i', n_proc, lock=False)
    # One extra shared number for the grand total, and our own Lock.
    total = multiprocessing.Value('i', 0, lock=False)
    lock = multiprocessing.Lock()

    # (2) One process per slot. "i" tells each process its slot number.
    processes = []
    for i in range(n_proc):
        p = multiprocessing.Process(target=array_worker,
                                    args=(slots, total, lock, i, n_inc))
        processes.append(p)
    for p in processes:                  # start all processes
        p.start()
    for p in processes:                  # wait until all are finished
        p.join()

    # (3) slots[:] copies the shared array into a normal Python list.
    return slots[:], total.value


# =====================================================================
# Printing the results
# =====================================================================

def show_value_part(n_proc, n_inc, expected):
    """Part A: print Experiments 1 and 2."""
    print("=" * 55)
    print("PART A: Shared memory using Value")
    print("        multiprocessing.Value = ONE shared number")
    print("=" * 55)
    print()

    # ----- Experiment 1: without lock -----
    result1 = run_experiment(False, n_proc, n_inc)
    print("Experiment 1: WITHOUT Lock")
    print("-" * 55)
    print("Final counter value     : %d" % result1)
    if result1 == expected:
        print("Result                  : Correct (only by luck this time)")
    else:
        print("Result                  : WRONG - %d updates were lost"
              % (expected - result1))
    print()

    # ----- Experiment 2: with lock -----
    result2 = run_experiment(True, n_proc, n_inc)
    print("Experiment 2: WITH Lock")
    print("-" * 55)
    print("Final counter value     : %d" % result2)
    if result2 == expected:
        print("Result                  : Correct")
    else:
        print("Result                  : WRONG (this should never happen)")
    print()

    # ----- Explanation -----
    print("What is a race condition?")
    print("-" * 55)
    print("A race condition happens when two or more processes use")
    print("the same shared data at the same time and the result")
    print("depends on their timing. Adding 1 is READ, ADD, WRITE:")
    print("if two processes read the same old value, both write")
    print("old+1 and one increment is lost.")
    print()
    print("A Lock makes the READ-ADD-WRITE a critical section:")
    print("only one process can be inside it at a time, so the")
    print("final value is always correct.")
    print()
    print("Note: without a lock the result can sometimes be correct")
    print("by luck (for example with 1 process or few increments),")
    print("but it is never guaranteed.")
    print()


def show_array_part(n_proc, n_inc, expected):
    """Part B: print Experiment 3 as a table."""
    print("=" * 55)
    print("PART B: Shared memory using Array")
    print("        multiprocessing.Array = MANY shared numbers")
    print("=" * 55)
    print()

    slots, total = run_array_experiment(n_proc, n_inc)

    print("Experiment 3: Array('i', %d) - one slot per process" % n_proc)
    print("-" * 55)
    print("%-7s| %-10s| %s" % ("Index", "Process", "Value"))
    print("-------+-----------+------------")
    for i in range(n_proc):
        print("%-7d| %-10s| %d" % (i, "P%d" % (i + 1), slots[i]))
    print("-------+-----------+------------")
    print("Sum of the array        : %d" % sum(slots))
    print("Shared total (with Lock): %d" % total)
    print("Expected result         : %d x %d = %d" % (n_proc, n_inc, expected))
    if sum(slots) == expected and total == expected:
        print("Result                  : Correct")
    else:
        print("Result                  : WRONG (this should never happen)")
    print()

    # ----- Explanation -----
    print("Value vs Array")
    print("-" * 55)
    print("Value : ONE shared number. All processes change the")
    print("        same number, so it needs a Lock.")
    print("Array : MANY shared numbers in ONE block of shared")
    print("        memory, used with an index: slots[0], slots[1]...")
    print()
    print("Here every process writes only into its OWN slot, so")
    print("the slots need no lock and no update is lost. The")
    print("shared total is used by all processes, so it is")
    print("changed inside the Lock. Sum of array = shared total.")


def main():
    n_proc, n_inc, mode = read_input(sys.argv[1:])
    expected = n_proc * n_inc

    print("Process Synchronization - Shared Memory")
    print("=" * 55)
    print("Number of processes     : %d" % n_proc)
    print("Increments per process  : %d" % n_inc)
    print("Expected final counter  : %d x %d = %d" % (n_proc, n_inc, expected))
    print()

    if mode in ("value", "both"):
        show_value_part(n_proc, n_inc, expected)
    if mode in ("array", "both"):
        show_array_part(n_proc, n_inc, expected)


if __name__ == "__main__":
    main()
