# Project Report – OS Simulator

---

## 1. Project Title

**OS Simulator: A GUI-based Operating System Simulator using Bash, Zenity, Python 3 and Linux Commands**

| | |
|---|---|
| **Student Name** | Huzaifa Akhtar |
| **Student ID** | 25SP-028-AI |
| **Course** | CSC-203 Operating Systems |
| **Semester** | Fall 2026 |
| **University** | UIT University |
| **Lab** | Lab 14 – Open-Ended Project |
| **Version** | 1.0 |
| **Repository** | https://github.com/huzaifaakhtar7/OS_Simulator |

---

## 2. Introduction

An operating system manages files, processes, the CPU and memory. Many of
these ideas are hard to see directly. This project builds a small desktop
application, the **OS Simulator**, that shows these ideas through simple
graphical windows on Ubuntu.

The main program is a Bash script (`os_simulator.sh`). All windows are made
with **Zenity**. The CPU scheduling, memory allocation and synchronization
algorithms are written in **Python 3**. File, process and system information
features use real Linux commands such as `ls`, `cp`, `ps`, `kill`, `free`
and `df`.

The scheduling, memory allocation and synchronization modules are
**simulations**: they calculate and display results for the data the user
enters, but they do not change the real Linux kernel.

---

## 3. Project Objectives

1. Build a menu-driven GUI application with Zenity that loops until the user exits.
2. Perform file operations (create, display, read, rename, copy, delete, create/delete directory) safely inside one folder.
3. View, search and safely terminate processes.
4. Simulate CPU scheduling: FCFS, SJF (non-preemptive), Priority (non-preemptive) and Round Robin, and calculate CT, TAT, WT and averages.
5. Simulate memory allocation: First Fit, Best Fit and Worst Fit.
6. Show a race condition with shared memory and fix it with a lock.
7. Show system, memory and disk information.
8. Run only a fixed list of safe commands.
9. Pass data from Bash to Python with command-line arguments and show the result in Zenity.
10. Validate all input and handle the Cancel button everywhere.

---

## 4. Software and Tools Used

| Tool | Use in the project |
|---|---|
| **Ubuntu Linux** | Operating system where the project runs |
| **Bash** | Main program, menus, input validation, safety rules |
| **Zenity** | All GUI windows (lists, forms, messages, progress bars, notifications) |
| **Python 3** | Scheduling, memory allocation and synchronization algorithms |
| **Python `multiprocessing`** | Shared memory (`Value`), processes (`Process`), `Lock`, `Event` |
| **Linux commands** | `touch`, `ls`, `cat`, `cp`, `mv`, `rm`, `mkdir`, `rmdir`, `ps`, `pgrep`, `top`, `kill`, `uname`, `hostname`, `whoami`, `date`, `uptime`, `free`, `df`, `du` |
| **Git and GitHub** | Version control and project hosting |

---

## 5. Explanation of Bash and Zenity

### Bash
Bash is the Linux command-line shell and scripting language. In this project
Bash:

- runs the **main menu loop** (`while true; do ... done`) and every sub-menu loop;
- calls a **function** for every module (for example `file_management`, `cpu_scheduling`);
- **validates input** with regular expressions, for example `[[ "$n" =~ ^[1-9][0-9]*$ ]]`;
- runs Linux commands and Python programs and checks their **exit codes** (`$?`, `if ...; then`).

### Zenity
Zenity shows GTK dialog windows from a shell script. The value the user
enters is printed to standard output, so Bash can catch it with `$( ... )`.
The **exit code** tells which button was pressed: `0` = OK / Yes,
`1` = Cancel / No (closing the window also gives a non-zero code).

| Zenity dialog | Used for |
|---|---|
| `--list` | Main menu, sub-menus, choosing a file or algorithm |
| `--entry` | One value (file name, PID, number of processes, time quantum) |
| `--forms` | Several values at once (Arrival Time, Burst Time, Priority; block sizes) |
| `--info`, `--error`, `--question` | Success, error and "Are you sure?" messages |
| `--text-info` | Long output (process lists, algorithm results, help, activity log) |
| `--progress` | Boot splash, "please wait" while syncing, shutdown |
| `--notification` | Small pop-up after a successful operation |

Example from the project (Cancel handling):

```bash
name=$(zenity --entry --width="$FORM_W" --title="$1" --text="$2") || return 1   # Cancel
```

---

## 6. Project Architecture

```
+-------------+      +-------------------+      +---------------------------+
|    User     | ---> |    Zenity GUI     | ---> |  Bash: os_simulator.sh    |
| (mouse and  |      | menus, forms,     |      |  menu loops, validation,  |
|  keyboard)  |      | messages          |      |  safety rules, logging    |
+-------------+      +-------------------+      +-------------+-------------+
       ^                                                      |
       |                                   +------------------+------------------+
       |                                   |                                     |
       |                                   v                                     v
       |                     +---------------------------+       +---------------------------+
       |                     |  Python: algorithms/*.py  |       |      Linux commands       |
       |                     |  input: sys.argv          |       |  ps, kill, free, df, ls,  |
       |                     |  output: text table       |       |  cp, mv, rm, uname ...    |
       |                     +-------------+-------------+       +-------------+-------------+
       |                                   |                                   |
       |                                   v                                   |
       |                         output/*.txt (results)                        |
       |                         logs/activity.log                             |
       |                                   |                                   |
       |                                   v                                   v
       +--------------------------- Zenity result window (--text-info) <-------+
```

- **Zenity** shows windows and returns what the user entered.
- **Bash** controls everything: menus, checks, safety rules, logging.
- **Python** only calculates and prints results.
- **Linux commands** do the real work for files, processes and system information.

---

## 7. Folder Structure

```
OS_Simulator/
├── os_simulator.sh              # main application: Zenity GUI + all modules (Bash)
├── zenity.sh                    # practice task: basic Zenity dialogs
├── algorithms/
│   ├── fcfs.py                  # First Come First Serve scheduling
│   ├── sjf.py                   # Shortest Job First (non-preemptive)
│   ├── priority.py              # Priority scheduling (non-preemptive)
│   ├── round_robin.py           # Round Robin scheduling
│   ├── compare_scheduling.py    # runs all 4 schedulers on the same data
│   ├── first_fit.py             # First Fit memory allocation
│   ├── best_fit.py              # Best Fit memory allocation
│   ├── worst_fit.py             # Worst Fit memory allocation
│   ├── compare_memory.py        # runs all 3 memory methods on the same data
│   └── sync_counter.py          # shared counter: race condition and Lock
├── workspace/                   # the ONLY folder File Management may change
├── output/                      # algorithm results and saved reports
├── logs/                        # activity.log (created when the app runs)
├── docs/
│   ├── Project_Report.md        # this report
│   └── screenshots/             # screenshots of the GUI and outputs
├── README.md                    # project documentation
└── .gitignore                   # keeps output, logs and caches out of git
```

---

## 8. Explanation of Each Module

### 8.1 Main Menu
When the app starts, it checks that `zenity` and `python3` are installed and
creates the working folders. Then it shows a boot progress bar (splash
screen) and a welcome message with a time-based greeting. The main menu is a
`zenity --list` with an icon and a description for every option. Above the
list is a status line with the user, host name, time and RAM usage. The menu
runs in a `while true` loop and only `exit` (after confirmation) stops it.

### 8.2 File Management (`file_management`)
All operations work only inside `workspace/`. The user types only a plain
name; the script always builds the path `workspace/<name>`. Names are checked
by `validate_name`: not empty, no `/`, no `..`, no `|`, and not starting with
`-`.

| Operation | Command | Notes |
|---|---|---|
| Create File | `touch` | error if the name already exists |
| Display Files | `ls -l` | "workspace is empty" if nothing is there |
| Read File | `cat` | file chosen from a list |
| Rename File | `mv` | error if the new name exists |
| Copy File | `cp` | error if the copy name exists |
| Delete File | `rm` | asks "Are you sure?" first |
| Create Directory | `mkdir` | error if it exists |
| Delete Directory | `rmdir` | asks first; clear error if not empty |

### 8.3 Process Management (`process_management`)
A summary line shows the total, running and sleeping processes (from
`ps -eo stat=`). Options: View All Processes (`ps aux`), Search Process
(`pgrep -a`), View Process ID (`pgrep`), CPU and Memory Usage (top 20 by
CPU with `ps --sort=-%cpu`, or a `top -b -n 1` snapshot), Top 5 CPU-hungry
processes, and Terminate Process.

Before `pm_terminate` runs `kill <pid>` (SIGTERM), it checks that the PID:

1. is a positive number;
2. is not PID 1;
3. is not the simulator itself (`$$`) or its parent shell (`$PPID`);
4. exists (`ps -p`);
5. belongs to the current user (owner equals `whoami`);
6. is not an essential process (`systemd*`, `gnome-shell`, `Xorg`, `Xwayland`, `dbus-daemon`, `pipewire*`, `sshd`, `login`, ...);

and finally asks "Are you sure you want to terminate <name> (PID <pid>)?".

### 8.4 CPU Scheduling (`cpu_scheduling`)
The user chooses FCFS, SJF, Priority or Round Robin, enters the number of
processes (1–10) and fills one form per process. Bash validates every value
and runs the Python program. Two extra options: **Compare All** runs all four
algorithms on the same data, and **Use Example Data** runs the lab manual
example in one click. See section 9.

### 8.5 Memory Allocation (`memory_allocation`)
The user chooses First Fit, Best Fit or Worst Fit and enters the block sizes
and process sizes in two forms. **Compare All** and **Use Example Data** are
also available. See section 10.

### 8.6 Process Synchronization (`process_sync`)
The user enters the number of processes (1–10) and increments per process
(1–100000). A progress bar is shown while `sync_counter.py` runs. See
section 11.

### 8.7 System Information (`system_info`)
Shows user name (`whoami`), host name (`hostname`), date (`date`),
architecture (`uname -m`), uptime (`uptime -p`), and the full `uname -a` and
`uptime` output.

### 8.8 Memory and Disk Information (`memory_disk_info`)
Shows total, used and available RAM (from `free -h`), usage bars for RAM and
disk `/` like `[████████░░░░░░░░░░░░] 41%`, the full `free -h` and `df -h`
output, and the project folder size (`du -sh .`).

### 8.9 Command Execution (`command_execution`)
The user picks one of six fixed commands: `date`, `whoami`, `pwd`, `ls`,
`uptime`, `uname -a`. A `case` statement maps each choice to one fixed
command, so no typed text is ever executed.

### 8.10 Extra features
- **Activity Log:** every operation is written with date and time to `logs/activity.log`; it can be viewed and cleared (with confirmation) from the main menu.
- **Save Report:** every algorithm result window has a "Save Report" button that saves a timestamped copy in `output/`.
- **Help** and **About** windows.
- **Exit:** "Are you sure you want to exit?", then a shutdown progress bar.

---

## 9. CPU Scheduling Algorithms

**Formulas:** `TAT = CT - AT` (turnaround time), `WT = TAT - BT` (waiting time).
If no process has arrived, the CPU is idle until the next arrival. Ties are
broken by arrival time, then by process ID.

**Lab example:** `3 0 5 0 3 0 2` → P1 (AT 0, BT 5), P2 (AT 0, BT 3), P3 (AT 0, BT 2).
For Priority, PR = 2, 1, 3. For Round Robin, quantum = 2.

### 9.1 FCFS (First Come First Serve)
Processes run in arrival order, each until it finishes (non-preemptive).

```text
$ python3 algorithms/fcfs.py 3 0 5 0 3 0 2
FCFS Scheduling
=========================================
PID    AT     BT     CT     TAT    WT
-----------------------------------------
P1     0      5      5      5      0
P2     0      3      8      8      5
P3     0      2      10     10     8
-----------------------------------------
Average TAT = 7.67
Average WT  = 4.33

Gantt Chart (box width = duration):
|       P1      |    P2   |  P3  |
0               5         8      10
```

### 9.2 SJF (Shortest Job First, non-preemptive)
When the CPU is free, the arrived process with the shortest burst time runs to the end.

```text
$ python3 algorithms/sjf.py 3 0 5 0 3 0 2
SJF Scheduling (Non-Preemptive)
=========================================
PID    AT     BT     CT     TAT    WT
-----------------------------------------
P1     0      5      10     10     5
P2     0      3      5      5      2
P3     0      2      2      2      0
-----------------------------------------
Average TAT = 5.67
Average WT  = 2.33

Gantt Chart (box width = duration):
|  P3  |    P2   |       P1      |
0      2         5               10
```

### 9.3 Priority Scheduling (non-preemptive)
When the CPU is free, the arrived process with the lowest priority number
(highest priority) runs to the end.

```text
$ python3 algorithms/priority.py 3 0 5 2 0 3 1 0 2 3
Priority Scheduling (Non-Preemptive, lower number = higher priority)
================================================
PID    AT     BT     PR     CT     TAT    WT
------------------------------------------------
P1     0      5      2      8      8      3
P2     0      3      1      3      3      0
P3     0      2      3      10     10     8
------------------------------------------------
Average TAT = 7.00
Average WT  = 3.67

Gantt Chart (box width = duration):
|    P2   |       P1      |  P3  |
0         3               8      10
```

### 9.4 Round Robin
Processes wait in a ready queue. Each runs for at most one time quantum and
then goes to the back of the queue if it still needs time. New arrivals join
the queue before the process that just ran.

```text
$ python3 algorithms/round_robin.py 2 3 0 5 0 3 0 2
Round Robin Scheduling (Time Quantum = 2)
=========================================
PID    AT     BT     CT     TAT    WT
-----------------------------------------
P1     0      5      10     10     5
P2     0      3      9      9      6
P3     0      2      6      6      4
-----------------------------------------
Average TAT = 8.33
Average WT  = 5.00

Gantt Chart (box width = duration):
|  P1  |  P2  |  P3  |  P1  | P2 | P1 |
0      2      4      6      8    9    10
```

### 9.5 Comparison

| Algorithm | Avg TAT | Avg WT |
|---|---|---|
| FCFS | 7.67 | 4.33 |
| **SJF (best)** | **5.67** | **2.33** |
| Priority | 7.00 | 3.67 |
| Round Robin (q = 2) | 8.33 | 5.00 |

SJF gives the lowest average waiting time because short jobs finish first and
fewer processes wait behind long jobs. Round Robin has the highest average
waiting time here, but it is the fairest: every process gets the CPU quickly.

---

## 10. Memory Allocation Algorithms

A block can hold more than one process while it still has enough remaining
space (`remaining = block size - already allocated`).

- **First Fit:** the first block with enough remaining space.
- **Best Fit:** the block with the smallest remaining space that is still enough.
- **Worst Fit:** the block with the largest remaining space.

**Lab example:** blocks `100 500 200 300 600`, processes `212 417 112 426`.

```text
$ python3 algorithms/first_fit.py 5 100 500 200 300 600 4 212 417 112 426
First Fit Memory Allocation
==============================================================
Process ID   Process Size   Allocated Block      Status
--------------------------------------------------------------
P1           212            Block 2 (500)        Allocated
P2           417            Block 5 (600)        Allocated
P3           112            Block 2 (500)        Allocated
P4           426            Not Allocated        Not Allocated

Block No   Original Size   Remaining Memory
--------------------------------------------
1          100             100
2          500             176
3          200             200
4          300             300
5          600             183
```

```text
$ python3 algorithms/best_fit.py 5 100 500 200 300 600 4 212 417 112 426
Best Fit Memory Allocation
==============================================================
Process ID   Process Size   Allocated Block      Status
--------------------------------------------------------------
P1           212            Block 4 (300)        Allocated
P2           417            Block 2 (500)        Allocated
P3           112            Block 3 (200)        Allocated
P4           426            Block 5 (600)        Allocated

Block No   Original Size   Remaining Memory
--------------------------------------------
1          100             100
2          500             83
3          200             88
4          300             88
5          600             174
```

```text
$ python3 algorithms/worst_fit.py 5 100 500 200 300 600 4 212 417 112 426
Worst Fit Memory Allocation
==============================================================
Process ID   Process Size   Allocated Block      Status
--------------------------------------------------------------
P1           212            Block 5 (600)        Allocated
P2           417            Block 2 (500)        Allocated
P3           112            Block 5 (600)        Allocated
P4           426            Not Allocated        Not Allocated

Block No   Original Size   Remaining Memory
--------------------------------------------
1          100             100
2          500             83
3          200             200
4          300             300
5          600             276
```

**Comparison** (from `compare_memory.py`):

| Method | Allocated | Free Memory | Largest Free Block |
|---|---|---|---|
| First Fit | 3 / 4 | 959 | 300 |
| **Best Fit (best)** | **4 / 4** | **533** | 174 |
| Worst Fit | 3 / 4 | 959 | 300 |

Best Fit is the only method that allocates all four processes, because it
keeps the large 600 block free until the 426 process needs it.

---

## 11. Process Synchronization

`sync_counter.py` uses the Python `multiprocessing` module:

1. **Shared memory:** `multiprocessing.Value('i', 0, lock=False)` – one integer shared by all processes.
2. **Multiple processes:** `multiprocessing.Process(target=...)`, then `start()` and `join()`.
3. **Shared variable access:** every process reads the counter, adds 1 and writes it back, many times.
4. **Lock:** `multiprocessing.Lock()` with `with lock:` around READ-ADD-WRITE (the critical section).
5. **Final value** of the counter is printed.

A `multiprocessing.Event` is used as a "go" signal so that all processes
really start at the same time.

**Race condition:** adding 1 is three steps (READ, ADD, WRITE). If two
processes read the same old value, both write `old + 1`, and one increment is
lost. With the lock, only one process can be in the critical section at a
time, so the final value is always correct.

```text
$ python3 algorithms/sync_counter.py 4 50000
Process Synchronization - Shared Counter
=======================================================
Number of processes     : 4
Increments per process  : 50000
Expected final counter  : 4 x 50000 = 200000

Experiment 1: WITHOUT Lock
-------------------------------------------------------
Final counter value     : 91621
Result                  : WRONG - 108379 updates were lost

Experiment 2: WITH Lock
-------------------------------------------------------
Final counter value     : 200000
Result                  : Correct
```

The value without the lock is different on every run. It can be correct by
luck (for example with one process), but it is never guaranteed.

---

## 12. Screenshots of the GUI

Real screenshots of the running application (Ubuntu, GNOME).

**Figure 1: Boot splash screen**

![Boot splash screen](screenshots/01-splash.png)

**Figure 2: Main menu with status line**

![Main menu with status line](screenshots/02-main-menu.png)

**Figure 3: File Management**

![File Management](screenshots/03-file-management.png)

**Figure 4: Process Management**

![Process Management](screenshots/04-process-management.png)

**Figure 5: System Information**

![System Information](screenshots/11-system-info.png)

**Figure 6: Memory and Disk Information**

![Memory and Disk Information](screenshots/12-memory-disk.png)

**Figure 7: Command Execution**

![Command Execution](screenshots/13-command-execution.png)

**Figure 8: Activity Log**

![Activity Log](screenshots/14-activity-log.png)

**Figure 9: Exit / shutdown**

![Exit / shutdown](screenshots/15-exit.png)

---

## 13. Screenshots of Algorithm Outputs

These windows show the lab manual Example Data.

**Figure 10: FCFS result with Gantt chart**

![FCFS result with Gantt chart](screenshots/05-fcfs-result.png)

**Figure 11: Round Robin result**

![Round Robin result](screenshots/06-round-robin-result.png)

**Figure 12: Compare All (CPU scheduling)**

![Compare All (CPU scheduling)](screenshots/07-compare-scheduling.png)

**Figure 13: Memory allocation result**

![Memory allocation result](screenshots/08-memory-allocation.png)

**Figure 14: Compare All (memory)**

![Compare All (memory)](screenshots/09-compare-memory.png)

**Figure 15: Shared counter: race condition vs Lock**

![Shared counter: race condition vs Lock](screenshots/10-sync-counter.png)

---

## 14. Testing and Results

| # | Module | Test case | Expected result | Result |
|---|---|---|---|---|
| 1 | Main Menu | Start the app, choose each option | Each module opens; menu returns after Back/Cancel | Pass |
| 2 | Main Menu | Exit → Yes | Shutdown progress bar, app closes | Pass |
| 3 | File Management | Create `notes.txt` twice | 1st success, 2nd "already exists" | Pass |
| 4 | File Management | Name `../x`, `a/b`, `-rf`, empty | Error message, nothing created | Pass |
| 5 | File Management | Delete file: No, then Yes | No → file stays, Yes → deleted | Pass |
| 6 | File Management | Delete a non-empty directory | "Directory is not empty" error | Pass |
| 7 | Process Management | Search `bash`, PID of `bash` | Matching processes / PIDs shown | Pass |
| 8 | Process Management | Terminate own `sleep 500 &` | Confirmation, then process terminated | Pass |
| 9 | Process Management | PID 1, root process, `abc`, `999999` | Error, nothing killed | Pass |
| 10 | CPU Scheduling | FCFS lab example | Avg TAT 7.67, Avg WT 4.33 | Pass |
| 11 | CPU Scheduling | SJF lab example | Avg TAT 5.67, Avg WT 2.33 | Pass |
| 12 | CPU Scheduling | Priority (PR 2, 1, 3) | Avg TAT 7.00, Avg WT 3.67 | Pass |
| 13 | CPU Scheduling | Round Robin, q = 2 | Avg TAT 8.33, Avg WT 5.00 | Pass |
| 14 | CPU Scheduling | FCFS `3 2 3 4 2 10 1` (idle time) | Avg TAT 2.33, Avg WT 0.33, IDLE in Gantt chart | Pass |
| 15 | CPU Scheduling | Negative burst time / zero quantum | `Error: ...`, exit code 1, Zenity error | Pass |
| 16 | CPU Scheduling | Process count `0`, `11`, `abc` | "must be a whole number from 1 to 10" | Pass |
| 17 | Memory Allocation | Lab example, all 3 methods | Results as in section 10 | Pass |
| 18 | Memory Allocation | Process bigger than every block | "Not Allocated" | Pass |
| 19 | Synchronization | 4 processes, 50000 increments | Without lock < 200000, with lock = 200000 | Pass |
| 20 | System / Memory and Disk Info | Open both modules | Correct values, usage bars | Pass |
| 21 | Command Execution | Run all 6 commands | Output shown with the command name | Pass |
| 22 | All modules | Press Cancel in every dialog | Back to the previous menu, no crash | Pass |

---

## 15. Challenges Faced

1. **Zenity Cancel handling.** Zenity returns exit code `1` for Cancel and a
   non-zero code when the window is closed, but the program must not crash or
   continue with empty data. Every dialog is written as
   `value=$(zenity ...) || return`, so Cancel always goes back to the previous
   menu. An empty selection (OK without choosing a row) is also checked.

2. **Input validation.** Users can type letters, negative numbers, zero,
   empty values or very large numbers. Bash checks every value with regular
   expressions such as `^[1-9][0-9]{0,2}$`. A very large number broke the
   Bash `-gt` comparison, so the number of digits is now checked first.
   Python checks the input again and exits with code 1 on errors.

3. **Passing data from Bash to Python.** `zenity --forms` returns all values in
   one line separated by `|`. Bash splits the line with `IFS='|' read`, puts
   the numbers in an array and calls Python with `"${args[@]}"`, without
   `eval` or `bash -c`. Python reads `sys.argv`, and Bash uses the exit code
   to decide between a result window and an error window.

4. **Showing the race condition.** At first the "without lock" result was
   often correct, because each process finished before the next one started.
   A `multiprocessing.Event` "go" signal now makes all processes start
   together, so lost updates appear clearly with 4 processes and 50000
   increments.

5. **Safe process termination.** Killing the wrong process could crash the
   desktop. The PID is checked step by step: positive number, not PID 1, not
   the simulator or its parent shell, exists, owned by the current user, not
   an essential system process. Only `kill` (SIGTERM) is used, never `kill -9`
   or `sudo`, and the user must confirm.

---

## 16. Conclusion

The OS Simulator joins Bash, Zenity, Python 3 and Linux commands into one
working application. It covers file management, process management, CPU
scheduling, memory allocation, process synchronization, system information,
memory and disk information and safe command execution. The scheduling and
memory results match the lab manual examples, and the synchronization demo
clearly shows a race condition and how a lock fixes it.

The project also showed the importance of safety in system programs: limiting
file operations to one folder, validating every input, asking for
confirmation and protecting important processes. Extra features such as
Compare All, Example Data, Save Report and the Activity Log make the simulator
easier to demonstrate and to learn from.

---

## 17. References

1. *CSC-203 Operating Systems Lab Manual*, UIT University, Fall 2026.
2. GNOME Project, *Zenity Manual*. https://help.gnome.org/users/zenity/stable/
3. Python Software Foundation, *multiprocessing – Process-based parallelism*. https://docs.python.org/3/library/multiprocessing.html
4. A. Silberschatz, P. B. Galvin and G. Gagne, *Operating System Concepts*, 10th ed., Wiley, 2018.
5. GNU Project, *Bash Reference Manual*. https://www.gnu.org/software/bash/manual/
