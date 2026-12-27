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
| **Version** | 2.1 (Premium Edition) |
| **Repository** | https://github.com/huzaifaakhtar7/OS_Simulator |

---

## 2. Introduction

An operating system manages files, processes, the CPU and memory. Many of
these ideas are hard to see directly. This project builds a small desktop
application, the **OS Simulator**, that shows these ideas through simple
graphical windows on Ubuntu.

The main program is a Bash script (`os_simulator.sh`) that loads small
Bash modules from the `lib/` folder. All windows are made with **Zenity**,
through one set of helper functions (`lib/ui.sh`) so that every window looks
the same. The CPU scheduling, memory allocation and synchronization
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
| **Linux commands** | `touch`, `ls`, `cat`, `cp`, `mv`, `rm`, `mkdir`, `rmdir`, `find`, `stat`, `numfmt`, `ps`, `pgrep`, `top`, `kill`, `uname`, `hostname`, `whoami`, `date`, `uptime`, `free`, `df`, `du` |
| **Pango markup** | Colors, bold text, bars and charts inside Zenity windows |
| **Git and GitHub** | Version control and project hosting |

---

## 5. Explanation of Bash and Zenity

### Bash
Bash is the Linux command-line shell and scripting language. In this project
Bash:

- runs the **main menu loop** (`while true; do ... done`) and every sub-menu loop;
- loads the module files from `lib/` with `source` and calls a **function** for every module (for example `file_management`, `cpu_scheduling`);
- **validates input** with regular expressions, for example `[[ "$n" =~ ^[1-9][0-9]*$ ]]`;
- runs Linux commands and Python programs and checks their **exit codes** (`$?`, `if ...; then`).

### Zenity
Zenity shows GTK dialog windows from a shell script. The value the user
enters is printed to standard output, so Bash can catch it with `$( ... )`.
The **exit code** tells which button was pressed: `0` = OK / Yes,
`1` = Cancel / No (closing the window also gives a non-zero code).

| Zenity dialog | Used for |
|---|---|
| `--list` | Main menu, sub-menus, Settings, process table, file table |
| `--entry` | One value (file name, filter text, number of processes, time quantum) |
| `--forms` | Several values at once (Arrival Time, Burst Time, Priority; block sizes) |
| `--info`, `--error`, `--question` | Success, error and "Are you sure?" messages; colored Gantt chart and memory picture (Pango markup) |
| `--text-info` | Long output (algorithm results, help, activity log); `--editable` for Write to File |
| `--progress` | Boot splash, pulsating "Running ..." while Python runs, shutdown |
| `--notification` | Small pop-up after a successful operation |

No module calls `zenity` directly. Every window is opened by a helper in
`lib/ui.sh`, and the only function that starts `zenity` is `zen`, which adds
the dark theme and the logo icon. Example from the project (Cancel handling):

```bash
# lib/files.sh - ask_name(): Cancel -> return 1 -> back to the menu
name=$(ui_entry "$FM" "$1" "$2") || return 1
```

---

## 6. Project Architecture

```
+-------------+      +-------------------+      +---------------------------+
|    User     | ---> |    Zenity GUI     | ---> |  lib/ui.sh (helpers) +    |
| (mouse and  |      | menus, tables,    |      |  os_simulator.sh, lib/*.sh|
|  keyboard)  |      | forms, charts     |      |  menus, checks, logging   |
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
       |                         config/settings.conf                          |
       |                                   |                                   |
       |                                   v                                   v
       +------------ Gantt chart / memory picture / text window <--------------+
```

- **Zenity** shows windows and returns what the user entered.
- **`lib/ui.sh`** is the design system: one palette, one set of window sizes,
  the dark theme and every dialog helper (`ui_menu`, `ui_table`, `ui_entry`,
  `ui_error`, `ui_confirm`, `ui_run_python`, `ui_visual`, ...).
- **Bash** controls everything: menus, checks, safety rules, logging.
- **Python** only calculates and prints results.
- **Linux commands** do the real work for files, processes and system information.

### Bash modules in `lib/`

| File | Contents |
|---|---|
| `os_simulator.sh` | Entry point: start-up checks, loads `lib/`, reads the settings, splash, welcome, Help, About, Exit and the main menu loop |
| `lib/ui.sh` | Design system and all dialog helpers; `zen` is the only place that starts `zenity`; bars (`ui_bar`), colored boxes (`ui_box`), pulsating Python runner (`ui_run_python`), chart window (`ui_visual`) |
| `lib/log.sh` | Activity log (`log_action`, `view_activity_log`) and Save Report (`save_report`) |
| `lib/files.sh` | File Management, file table (`fm_rows`, `pick_item`), Write to File, File Info |
| `lib/process.sh` | Process Management, process table with filter, safe terminate (`pm_check_pid`) |
| `lib/scheduling.sh` | CPU Scheduling input, `run_algorithm`, colored Gantt chart (`cpu_gantt_markup`) |
| `lib/memory.sh` | Memory Allocation input and colored block picture (`mem_block_markup`) |
| `lib/sync.sh` | Process Synchronization |
| `lib/sysinfo.sh` | System Information, Memory and Disk Information, main menu `dashboard` |
| `lib/commands.sh` | Command Execution (fixed list of safe commands) |
| `lib/settings.sh` | ⚙️ Settings: safe `key=value` parser, save, Settings menu |

`os_simulator.sh` loads every file with `source`, so all functions are
available in the one running shell. `lib/ui.sh` and `lib/log.sh` are loaded
first, because all other modules use their helpers.

---

## 7. Folder Structure

```
OS_Simulator/
├── os_simulator.sh              # entry point: start-up, splash, main menu loop
├── lib/                         # Bash modules (see the table in section 6)
│   ├── ui.sh  log.sh  files.sh  process.sh  scheduling.sh
│   └── memory.sh  sync.sh  sysinfo.sh  commands.sh  settings.sh
├── assets/                      # logo.png and logo.svg (window and launcher icon)
├── config/                      # settings.conf (created on the first start)
├── install_launcher.sh          # adds OS Simulator to the applications menu
├── uninstall_launcher.sh        # removes the launcher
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
│   └── sync_counter.py          # shared memory: Value (race condition, Lock) and Array
├── workspace/                   # the ONLY folder File Management may change
├── output/                      # algorithm results and saved reports
├── logs/                        # activity.log (created when the app runs)
├── docs/
│   ├── Project_Report.md        # this report
│   ├── Project_Report.pdf       # this report as a PDF
│   ├── make_pdf.sh              # builds the PDF
│   └── screenshots/             # screenshots of the GUI and outputs
├── README.md                    # project documentation
└── .gitignore                   # keeps output, logs and caches out of git
```

---

## 8. Explanation of Each Module

### 8.1 Main Menu
When the app starts, it checks that `zenity` and `python3` are installed and
creates the working folders. Then it shows a boot progress bar (splash
screen, can be switched off in Settings) and a welcome message with a
time-based greeting. The main menu is a `zenity --list` with an icon and a
description for every option. Above the list is a live **dashboard** (Pango
markup) with the user, host name, time, uptime, CPU load (from
`/proc/loadavg`), colored RAM and disk bars like `▓▓▓▓▓░░░░░ 52%` and the
number of processes (and how many are running). The menu runs in a
`while true` loop and only `exit` (after confirmation) stops it.

**Default row:** Zenity 4 cannot pre-select a row in a list. GTK 4 normally
highlights the first row, and `ui_table` returns the first row if OK is
pressed with nothing selected. So every list puts its most sensible choice
first.

### 8.2 File Management (`file_management`)
All operations work only inside `workspace/`. The user types only a plain
name; the script always builds the path `workspace/<name>`. Names are checked
by `validate_name`: not empty, no `/`, no `..`, no `|`, and not starting with
`-`.

| Operation | Command | Notes |
|---|---|---|
| Create File | `touch` | error if the name already exists |
| Display Files | `find`, `numfmt` | table: Type (📄/📁), Name, Size, Modified; "📋 ls -l" button for the classic view |
| Read File | `cat` | file chosen from the file table |
| Rename File | `mv` | error if the new name exists |
| Copy File | `cp` | error if the copy name exists |
| Delete File | `rm` | asks "Are you sure?" first |
| Create Directory | `mkdir` | error if it exists |
| Delete Directory | `rmdir` | asks first; clear error if not empty |
| Write to File | `>>` (append) | text typed in an editable `zenity --text-info` window is added to the end |
| File Info | `stat`, `wc -l` | type, size, permissions, owner, last modified, number of lines |

Files and folders are always chosen from the same table (`pick_item`), which
prints only the Name column (`--print-column=2`).

### 8.3 Process Management (`process_management`)
A summary line shows the total, running and sleeping processes (from
`ps -eo stat=`). Options: **Process Table** — the top 50 processes sorted by
CPU in a `zenity --list` table (PID, User, CPU%, MEM%, Command) with a
**🔍 Filter** button that keeps only rows whose command or user contains the
typed text (the `ps` command that builds the list is hidden), and a "📋 ps aux" button for the full list; Search Process
(`pgrep -a`), View Process ID (`pgrep`), CPU and Memory Usage (top 20 by
CPU with `ps --sort=-%cpu`, or a `top -b -n 1` snapshot), Top 5 CPU-hungry
processes, and Terminate Process.

**Terminate Process** no longer asks the user to type a PID. It shows a
table of the user's **own** processes only (`ps -u $(whoami)`), and the user
selects one. Not shown are: the simulator and all its parents up to PID 1
(`sim_pids` walks up with `ps -o ppid=`), the simulator's helper processes
(parent PID = `$$`) and `ps` itself. Before `pm_terminate`
runs `kill <pid>` (SIGTERM), `pm_check_pid` still checks that the PID:

1. is a positive number;
2. is not PID 1;
3. is not the simulator itself (`$$`) or one of its parents (`sim_pids`);
4. exists (`ps -p`);
5. belongs to the current user (owner equals `whoami`);
6. is not an essential process (`systemd*`, `gnome-shell`, `Xorg`, `Xwayland`, `dbus-daemon`, `pipewire*`, `sshd`, `login`, ...);

and finally asks "Are you sure you want to terminate <name> (PID <pid>)?".

### 8.4 CPU Scheduling (`cpu_scheduling`)
The user chooses FCFS, SJF, Priority or Round Robin, enters the number of
processes (1–10) and fills one form per process. Bash validates every value
and runs the Python program while a pulsating "Running ..." window is shown.
The Round Robin quantum box is pre-filled with the default from Settings.

The result is drawn as a **colored Gantt chart** in a `zenity --info` window
with Pango markup: Bash reads the text Gantt chart that Python printed
(`cpu_gantt_markup`), gives every process its own background color, makes
every box as wide as its duration (at least 5 characters), shows IDLE in grey
and writes the times below. The button "📋 View Full Table" opens the full
text result with CT, TAT, WT and the averages; the text version is always
saved in `output/`. With more than 60 segments the chart would not fit, so
`cpu_gantt_markup` returns 1 and the text table opens instead.

Two extra options: **Compare All** runs all four algorithms on the same data,
and **Use Example Data** runs the lab manual example in one click. See
section 9. (When SJF wins, the reason says that SJF is sure to give the
minimum average WT only when all processes arrive at the same time.)

### 8.5 Memory Allocation (`memory_allocation`)
The user chooses First Fit, Best Fit or Worst Fit and enters the block sizes
and process sizes in two forms. The result is a **colored picture** of every
block (`mem_block_markup`): the bar of a block is as long as its size
compared with the biggest block, the part used by each process has the color
of that process, and the free part is grey. Processes that did not fit are
listed in red. "📋 View Full Table" shows the text result. **Compare All** and
**Use Example Data** are also available. See section 10.

### 8.6 Process Synchronization (`process_sync`, `sync_run`)
A sub-menu offers **Run Both**, **Value Demo** and **Array Demo**. The user
then enters the number of processes (1–10) and increments per process
(1–100000); `sync_run` passes them to Python with the mode
(`both`, `value` or `array`) as the third argument. A pulsating progress window is shown while `sync_counter.py`
runs (the same `ui_run_python` helper as the other algorithms). See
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
- **⚙️ Settings:** dark theme, splash screen, notifications, default Round Robin quantum and confirm before exit, saved in `config/settings.conf`. The file is **never** run with `source` or `eval`: `settings_load` reads it line by line with `IFS='=' read`, accepts only the 5 known keys and only valid values (`on`/`off`, quantum 1–999) and ignores everything else, so a line like `RR_QUANTUM=$(rm -rf x)` does nothing.
- **Dark theme:** only the simulator's own windows are dark; system settings are not changed.
- **Desktop launcher:** `./install_launcher.sh` adds OS Simulator with its logo to the applications menu (for the current user only, no `sudo`).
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

`sync_counter.py` shows **shared memory** between processes in two ways,
both from the Python `multiprocessing` module. The result window has two
sections: **Shared memory using Value** and **Shared memory using Array**.

Command line: `sync_counter.py processes increments [value|array|both]`
(default mode `both`).

### 11.1 Shared memory using Value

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

- **Experiment 1:** Value **without** a Lock – updates are lost.
- **Experiment 2:** Value **with** a Lock – always correct.

### 11.2 Shared memory using Array

- **Experiment 3:** `multiprocessing.Array('i', n, lock=False)` creates **one
  block of shared memory with n integers**, all 0 – one slot per process.
- Process `i` adds 1 to **its own slot** `slots[i]` many times. No other
  process writes that slot, so it needs **no lock**.
- Every process also adds 1 to a **shared total** (`multiprocessing.Value`)
  inside `with lock:`, because all processes use that one number.
- After `join()`, `slots[:]` copies the array into a normal list, which is
  printed as a table (Index | Process | Value) with the sum of the array, the
  shared total and the expected result (`processes × increments`).

| | `multiprocessing.Value` | `multiprocessing.Array` |
|---|---|---|
| Holds | one shared number | many shared numbers in one block of shared memory |
| Access | `counter.value` | `slots[i]` (with an index) |
| In this demo | all processes change the same number, so a Lock is needed | each process has its own slot, so the slots need no lock |

### 11.3 Sample output

```text
$ python3 algorithms/sync_counter.py 4 50000
Process Synchronization - Shared Memory
=======================================================
Number of processes     : 4
Increments per process  : 50000
Expected final counter  : 4 x 50000 = 200000

=======================================================
PART A: Shared memory using Value
        multiprocessing.Value = ONE shared number
=======================================================

Experiment 1: WITHOUT Lock
-------------------------------------------------------
Final counter value     : 111070
Result                  : WRONG - 88930 updates were lost

Experiment 2: WITH Lock
-------------------------------------------------------
Final counter value     : 200000
Result                  : Correct

=======================================================
PART B: Shared memory using Array
        multiprocessing.Array = MANY shared numbers
=======================================================

Experiment 3: Array('i', 4) - one slot per process
-------------------------------------------------------
Index  | Process   | Value
-------+-----------+------------
0      | P1        | 50000
1      | P2        | 50000
2      | P3        | 50000
3      | P4        | 50000
-------+-----------+------------
Sum of the array        : 200000
Shared total (with Lock): 200000
Expected result         : 4 x 50000 = 200000
Result                  : Correct
```

(The short explanation text printed after each part is left out here.)

The value without the lock is different on every run. It can be correct by
luck (for example with one process), but it is never guaranteed. The Array
part is always correct: every slot equals the increments per process, and
sum of the array = shared total = expected result.

---

## 12. Screenshots of the GUI

Real screenshots running on Ubuntu (dark theme). The main menu screenshot
(Figure 2) is from version 2.1; all other screenshots are from version 2.0.

**Figure 1: Boot splash screen**

![Boot splash screen](screenshots/01-splash.png)

**Figure 2: Main menu with the live dashboard**

![Main menu with the live dashboard](screenshots/02-main-menu.png)

**Figure 3: File Management: file table (Type, Name, Size, Modified)**

![File Management: file table (Type, Name, Size, Modified)](screenshots/03-file-management.png)

**Figure 4: Process Table (top 50 by CPU, with Filter)**

![Process Table (top 50 by CPU, with Filter)](screenshots/17-process-table.png)

**Figure 5: Process Management menu with the process summary**

![Process Management menu with the process summary](screenshots/04-process-management.png)

**Figure 6: Settings**

![Settings](screenshots/16-settings.png)

**Figure 7: System Information**

![System Information](screenshots/11-system-info.png)

**Figure 8: Memory and Disk Information**

![Memory and Disk Information](screenshots/12-memory-disk.png)

**Figure 9: Command Execution**

![Command Execution](screenshots/13-command-execution.png)

**Figure 10: Activity Log**

![Activity Log](screenshots/14-activity-log.png)

**Figure 11: Exit confirmation**

![Exit confirmation](screenshots/15-exit.png)

---

## 13. Screenshots of Algorithm Outputs

These windows show the lab manual Example Data.

**Figure 12: FCFS: colored Gantt chart**

![FCFS: colored Gantt chart](screenshots/05-fcfs-result.png)

**Figure 13: Round Robin (quantum 2): colored Gantt chart**

![Round Robin (quantum 2): colored Gantt chart](screenshots/06-round-robin-result.png)

**Figure 14: Compare All (CPU scheduling)**

![Compare All (CPU scheduling)](screenshots/07-compare-scheduling.png)

**Figure 15: First Fit: colored memory blocks**

![First Fit: colored memory blocks](screenshots/08-memory-allocation.png)

**Figure 16: Compare All (memory)**

![Compare All (memory)](screenshots/09-compare-memory.png)

**Figure 17: Process Synchronization: shared memory using Array (Array Demo)**

![Process Synchronization: shared memory using Array (Array Demo)](screenshots/10-sync-counter.png)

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
| 9 | Process Management (`pm_check_pid` called directly; the GUI has no PID typing) | PID 1, root process, `abc`, `999999` | Error, nothing killed | Pass |
| 10 | CPU Scheduling | FCFS lab example | Avg TAT 7.67, Avg WT 4.33 | Pass |
| 11 | CPU Scheduling | SJF lab example | Avg TAT 5.67, Avg WT 2.33 | Pass |
| 12 | CPU Scheduling | Priority (PR 2, 1, 3) | Avg TAT 7.00, Avg WT 3.67 | Pass |
| 13 | CPU Scheduling | Round Robin, q = 2 | Avg TAT 8.33, Avg WT 5.00 | Pass |
| 14 | CPU Scheduling | FCFS `3 2 3 4 2 10 1` (idle time) | Avg TAT 2.33, Avg WT 0.33, IDLE in Gantt chart | Pass |
| 15 | CPU Scheduling | Negative burst time / zero quantum | `Error: ...`, exit code 1, Zenity error | Pass |
| 16 | CPU Scheduling | Process count `0`, `11`, `abc` | "must be a whole number from 1 to 10" | Pass |
| 17 | Memory Allocation | Lab example, all 3 methods | Results as in section 10 | Pass |
| 18 | Memory Allocation | Process bigger than every block | "Not Allocated" | Pass |
| 19 | Synchronization | Run Both, 4 processes, 50000 increments | Value: without lock < 200000, with lock = 200000; Array: every slot 50000, sum = 200000 | Pass |
| 20 | System / Memory and Disk Info | Open both modules | Correct values, usage bars | Pass |
| 21 | Command Execution | Run all 6 commands | Output shown with the command name | Pass |
| 22 | All modules | Press Cancel in every dialog | Back to the previous menu, no crash | Pass |
| 23 | Settings | `settings.conf` with an unknown key, a bad value and `$(rm -rf x)` | Ignored, defaults kept, nothing runs | Pass |
| 24 | v2.0 GUI | Dashboard, process/file tables, Gantt chart, memory picture, Settings | As described in section 8 | Pass |
| 25 | v2.1 Synchronization | Array Demo, 4 processes, 10000 increments; mode `xyz` | Table of 4 slots of 10000, sum 40000; `Error: mode must be value, array or both.` | Pass |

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

5. **Default selected row.** Zenity 4 has no option to pre-select a row in
   a normal list. A radio list can pre-select one, but then a double-click
   no longer opens the option. The solution: `ui_table` returns the first
   row when OK is pressed without a selection, and every list puts its most
   sensible choice first.

6. **Drawing charts in a dialog.** Zenity has no chart widget. The Gantt
   chart and memory picture are built from colored text with Pango markup
   (`<span background='...'>`) in a monospace font (`<tt>`), so a box that is
   N characters wide really shows N time units.

7. **Safe process termination.** Killing the wrong process could crash the
   desktop. The PID is checked step by step: positive number, not PID 1, not
   the simulator or its parent shell, exists, owned by the current user, not
   an essential system process. Only `kill` (SIGTERM) is used, never `kill -9`
   or `sudo`, and the user must confirm.

---

## 16. Conclusion

The OS Simulator joins Bash, Zenity, Python 3 and Linux commands into one
working application. It covers file management, process management, CPU
scheduling, memory allocation, process synchronization, system information,
memory and disk information and safe command execution. Version 2.0 split
the code into small modules with one design system, and added a live
dashboard, process and file tables, colored Gantt charts and memory
pictures, and a Settings menu. The scheduling and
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
