<p align="center">
  <img src="assets/logo.png" alt="OS Simulator logo" width="140">
</p>

# 🖥️ OS Simulator

**Version 2.1 · Premium Edition** — **A GUI Operating System Simulator for Ubuntu, built with Bash, Zenity, Python 3 and standard Linux commands.**

![Bash](https://img.shields.io/badge/Bash-5.x-4EAA25?logo=gnubash&logoColor=white)
![Python](https://img.shields.io/badge/Python-3-3776AB?logo=python&logoColor=white)
![Zenity](https://img.shields.io/badge/GUI-Zenity-7E57C2)
![Ubuntu](https://img.shields.io/badge/Ubuntu-Linux-E95420?logo=ubuntu&logoColor=white)
![License](https://img.shields.io/badge/License-Academic-blue)

---

<a id="table-of-contents"></a>
## 📑 Table of Contents

1. [📖 Overview](#overview)
2. [🆕 What's new in v2.1 and v2.0](#whats-new)
3. [✨ Features](#features)
4. [🏗️ Architecture](#architecture)
5. [🔄 How Bash talks to Python](#bash-python)
6. [📂 Folder Structure](#folder-structure)
7. [🧮 Algorithms Explained](#algorithms)
8. [🛡️ Safety and Security Design](#safety)
9. [⚙️ Requirements](#requirements)
10. [🚀 Installation & Usage](#installation)
11. [📸 Screenshots](#screenshots)
12. [🧪 Testing](#testing)
13. [📊 Lab Requirements Mapping](#lab-mapping)
14. [👨‍💻 Author](#author)
15. [📄 License / Academic Note](#license)

---

<a id="overview"></a>
## 📖 Overview

**OS Simulator** is a desktop application that shows the main ideas of an
operating system through simple GUI windows. Everything is controlled from
one Bash script (`os_simulator.sh`). The windows are made with **Zenity**,
the algorithms are written in **Python 3**, and real Linux commands
(`ps`, `kill`, `free`, `df`, `ls`, ...) are used for files, processes and
system information.

| | |
|---|---|
| **Course** | CSC-203 Operating Systems |
| **Semester** | Fall 2026 |
| **University** | UIT University |
| **Lab** | Lab 14 – Open-Ended Project |
| **Version** | 2.1 (Premium Edition) |

**Lab objective:** combine Bash scripting, a Zenity GUI and Python programs
into one working OS simulator that covers file management, process
management, CPU scheduling, memory allocation, process synchronization and
system information.

> ℹ️ **Note:** the CPU scheduling, memory allocation and synchronization
> modules are **simulations**. They calculate and display results for the
> data you enter; they do **not** change the real Linux kernel scheduler or
> memory manager. File and process operations are real, but they are
> limited by the safety rules described [below](#safety).

---

<a id="whats-new"></a>
## 🆕 What's new in v2.1 and v2.0

**v2.1 – Shared Array:** Process Synchronization now shows shared memory with
**both** `multiprocessing.Value` (one shared number) **and**
`multiprocessing.Array` (many shared numbers, one slot per process), with a
sub-menu: Run Both, Value Demo, Array Demo.

| Area | New in v2.0 |
|---|---|
| 🧱 **Code structure** | The single big script is split into small modules in `lib/`. `os_simulator.sh` only starts the app and runs the main menu. |
| 🎨 **Design system** | `lib/ui.sh` holds one color palette, one set of window sizes and all dialog helpers (`ui_menu`, `ui_table`, `ui_error`, `ui_confirm`, ...). No module calls `zenity` directly. |
| 🌙 **Dark theme** | A dark look for the simulator's own windows only (system settings are not changed). Can be switched off in Settings. |
| 📊 **Live dashboard** | Above the main menu: user, host, time, uptime, CPU load, RAM and disk bars (`▓▓▓▓▓░░░░░ 52%`) and the number of processes. |
| 🧩 **Process table** | Top 50 processes by CPU in a real table (PID, User, CPU%, MEM%, Command) with a 🔍 Filter button. Terminate by **selecting** one of your own processes — no PID typing. |
| 📁 **File table** | Files are shown and picked in a table (📄/📁, Name, Size, Modified). New: **📝 Write to File** (append text) and **ℹ️ File Info** (`stat`). |
| 📈 **Colored Gantt chart** | Every process has its own color, box width = duration, IDLE in grey, times below; "📋 View Full Table" opens the text result. |
| 🧠 **Memory picture** | Every block drawn as a bar: used part in the color of each process, free part in grey. |
| ⏳ **Progress window** | A pulsating "Running <algorithm>..." window while any Python program runs. |
| ⚙️ **Settings** | Dark theme, splash screen, notifications, default Round Robin quantum, confirm before exit — saved in `config/settings.conf`, read with a safe parser (never `source` or `eval`). |
| ✅ **Default row** | In every list the first row is the default choice. |
| 🖱️ **Desktop launcher** | `./install_launcher.sh` adds OS Simulator with its logo to the applications menu. |

---

<a id="features"></a>
## ✨ Features

### 🏠 Main Menu
- Boot **splash screen** with a progress bar ("Loading kernel modules...", "Checking Python...", "Preparing workspace...", "Ready!").
- **Welcome message** with a time-based greeting (Good Morning / Afternoon / Evening) and the user name.
- Menu with **emoji icons** and a **description** for every module.
- Live **dashboard**: user, host name, time, uptime, CPU load, colored RAM and disk bars and the number of (running) processes.
- Loops until the user chooses Exit. The first row is selected by default.

### 📁 File Management
- Create File (`touch`), Display Files, Read File (`cat`), Rename File (`mv`), Copy File (`cp`), Delete File (`rm`), Create Directory (`mkdir`), Delete Directory (`rmdir`).
- **Display Files** shows a table: Type (📄 file / 📁 folder), Name, Size, Modified, plus a "📋 ls -l" button for the classic view.
- **📝 Write to File:** type text in an editable window; it is appended to the file (`>>`).
- **ℹ️ File Info:** type, size, permissions, owner, last modified time (`stat`) and number of lines.
- Works **only inside `workspace/`**.
- Files and folders are chosen from the same table; new names are validated.
- "Already exists" check before create / rename / copy.
- Confirmation before every delete; a clear error if a directory is not empty.

### 🧩 Process Management
- Summary line on top: **total, running, sleeping** processes.
- **Process Table:** top 50 processes sorted by CPU in a table (PID, User, CPU%, MEM%, Command; the `ps` command that builds the list is hidden), with a **🔍 Filter** button (command or user name) and a "📋 ps aux" button for the full list.
- Search Process by name (`pgrep -a`) and View Process ID (`pgrep`).
- CPU and Memory Usage: top 20 by CPU (`ps --sort=-%cpu`) or a `top -b -n 1` snapshot.
- 🔥 Top 5 CPU-hungry processes.
- **Terminate Process:** select one of **your own** processes in a table (no typing of PIDs). The simulator, all its parents up to PID 1 (`sim_pids`), its helper processes (parent = `$$`) and `ps` are not shown. Then the same safety checks and a confirmation before `kill` (normal SIGTERM).

### 🖥️ CPU Scheduling
- **FCFS**, **SJF (non-preemptive)**, **Priority (non-preemptive)** and **Round Robin**.
- 1–10 processes; one form per process (Arrival Time, Burst Time, and Priority when needed); Round Robin asks for the time quantum.
- Shows PID, AT, BT, (PR), CT, TAT, WT, **Average TAT** and **Average WT**.
- **Colored Gantt chart** (Pango markup): every process has its own background color, box width = duration, **IDLE** in grey, times below. "📋 View Full Table" opens the full text result.
- The text version (with a text Gantt chart) is always saved in `output/`.
- With more than 60 Gantt segments (e.g. Round Robin with a small quantum) the colored chart would not fit, so the text table opens instead.
- Round Robin's time quantum box is pre-filled with the default from ⚙️ Settings.
- A pulsating "Running ..." window is shown while the Python program runs.

### 🧠 Memory Allocation
- **First Fit**, **Best Fit**, **Worst Fit**.
- A block can hold several processes while it still has enough remaining space.
- **Colored block picture:** every block is a bar (longer bar = bigger block); the used part has the color of each process, the free part is grey; processes that did not fit are listed in red.
- "📋 View Full Table" shows the allocation table (process, size, block, status) and the remaining memory of every block.

### 🔒 Process Synchronization
- Sub-menu: **🔁 Run Both**, **🔢 Value Demo**, **📚 Array Demo**.
- **Shared memory using Value:** several Python processes increment one **shared counter** (`multiprocessing.Value`).
  - Experiment 1 **without a lock** (race condition, updates are lost).
  - Experiment 2 **with a `multiprocessing.Lock`** (always correct).
- **Shared memory using Array:** `multiprocessing.Array('i', n)` gives every process its **own slot**; each process also adds to a shared total inside the Lock.
  - Experiment 3 prints the array as a table (Index | Process | Value), the sum of the array and the expected result.
- A pulsating "Running ..." progress window while it runs.

### ℹ️ System Information
- User name, host name, date and time, architecture (`uname -m`), uptime (`uptime -p`), `uname -a` and `uptime`.

### 💾 Memory and Disk Information
- Total, used and available RAM (from `free -h`).
- Usage bars such as `[████████░░░░░░░░░░░░] 41%` for RAM and for disk `/`.
- Full `free -h`, `df -h` and the project folder size (`du -sh .`).

### ⌨️ Command Execution
- Runs **only** these fixed commands: `date`, `whoami`, `pwd`, `ls`, `uptime`, `uname -a`.
- The user chooses from a list; nothing typed by the user is ever executed.

### 📜 Activity Log
- Every operation is written with date and time to `logs/activity.log`: app start/close, successful file and process operations, algorithm runs (with their input), commands executed, saved reports.
- "📜 View Activity Log" in the main menu, with a **🗑️ Clear Log** button (asks for confirmation).

### 📊 Compare All
- **CPU Scheduling:** runs FCFS, SJF, Priority and Round Robin on the same data, shows a table of Average TAT and Average WT, marks the **best algorithm (lowest average WT)** and explains why, then shows every Gantt chart. The SJF reason says that SJF is *sure* to give the minimum average WT only when all processes arrive at the same time.
- **Memory Allocation:** runs First, Best and Worst Fit on the same input and compares allocated processes, free memory and the largest free block, then names the best method.

### 📘 Example Data
- One click runs the **lab manual example**:
  - Scheduling: `3 0 5 0 3 0 2` (priority 2, 1, 3 and quantum 2 are added for Priority / Round Robin).
  - Memory: blocks `100 500 200 300 600`, processes `212 417 112 426`.

### 💾 Save Report
- Every algorithm result window has a **💾 Save Report** button.
- Saves a copy with a timestamp, e.g. `output/fcfs_2026-12-10_22-30-15.txt`, and shows the full path.

### ❓ Help
- A short guide that explains every module and how to use it.

### ℹ️ About
- Project title, course, semester, university, student name and ID, tools used and version.

### 🚪 Exit
- Asks **"Are you sure you want to exit?"**, then shows a "Shutting down OS Simulator..." progress bar.

### ⚙️ Settings
- Saved in `config/settings.conf` as simple `KEY=value` lines (created automatically on the first start, not in git).
- 🌙 Dark theme on/off · 🚀 Splash screen on/off · 🔔 Notifications on/off · 🔄 Default Round Robin quantum · 🚪 Confirm before exit on/off.
- Select a row and press OK to change it; every change is saved at once.

### 🎨 Look and feel (Zenity only)
- One design system (`lib/ui.sh`): same palette, window sizes, logo icon and title format ("OS Simulator · Module") everywhere.
- Breadcrumb line ("🏠 Home › CPU Scheduling › FCFS") at the top of every window.
- Colored messages with Pango markup: ✅ green success, ❌ red error, ⚠️ orange confirmation, ℹ️ blue information.
- Dark theme for the simulator's own windows (can be switched off).
- Desktop notification after every success (can be switched off; skipped silently if notifications do not work).

---

<a id="architecture"></a>
## 🏗️ Architecture

```mermaid
flowchart LR
    U(["👤 User"]) --> Z["🪟 Zenity GUI<br/>menus, tables, forms, charts"]
    Z --> UI["🎨 lib/ui.sh<br/>design system + dialog helpers"]
    UI --> B["🐚 Bash modules<br/>os_simulator.sh + lib/*.sh"]
    B --> P["🐍 Python algorithms<br/>algorithms/*.py"]
    B --> L["🐧 Linux commands<br/>ps, kill, stat, free, df ..."]
    B --> C[("config/settings.conf")]
    P --> O[("output/*.txt")]
    B --> G[("logs/activity.log")]
    O --> R["🪟 Gantt chart / memory picture<br/>+ full text table"]
    L --> R
    R --> U
```

| Layer | Role |
|---|---|
| **Zenity GUI** | Shows every window: menus and tables (`--list`), inputs (`--entry`, `--forms`, editable `--text-info`), messages and charts (`--info` with Pango markup, `--error`, `--question`), results (`--text-info`), progress windows and notifications. |
| **`lib/ui.sh`** | The design system: palette, sizes, dark theme, logo, and every dialog helper. The only place that starts `zenity` (function `zen`). |
| **Bash (`os_simulator.sh` + `lib/`)** | The controller. `os_simulator.sh` does the start-up checks, splash, Help, About, Exit and the main menu loop; each module lives in its own `lib/` file. Bash validates all input, handles Cancel, applies the safety rules, calls Linux commands and Python programs, and writes the activity log. |
| **Python (`algorithms/`)** | Pure calculation: scheduling, memory allocation, synchronization and the comparisons. Reads numbers from `sys.argv` and prints a text table. |
| **Linux commands** | Do the real work for files (`touch`, `cp`, `mv`, `rm` ...), processes (`ps`, `pgrep`, `top`, `kill`) and system information (`uname`, `free`, `df`, `du` ...). |

---

<a id="bash-python"></a>
## 🔄 How Bash talks to Python

1. **Bash asks for input** with Zenity. `zenity --forms` returns all fields in one line separated by `|`, for example `0|5`.
2. **Bash validates** every value with a regular expression (whole numbers, correct range). Bad input shows a red error and goes back to the menu.
3. **Bash builds an argument list** (an array) and runs Python **directly**, without `eval` or `bash -c`, while a pulsating "Running ..." window is shown. The output is saved in `output/`:

   ```bash
   # lib/scheduling.sh - run_algorithm()
   if ui_run_python "$module" "$name" "$out_file" "algorithms/$file.py" "$@"; then
       log_action "Ran $name with input: $*"
       case "$file" in
           fcfs|sjf|priority|round_robin)  cpu_gantt_view "$name" "$out_file" "$file" ;;
           first_fit|best_fit|worst_fit)   mem_block_view "$name" "$out_file" "$file" ;;
           *) ui_result "$module" "$name" "$out_file" "$file" ;;
       esac
   else
       ui_error "$module" "$name" "$(cat "$out_file")"
   fi
   ```

4. **Python reads `sys.argv`**, checks it again and prints the result. On invalid input it prints `Error: ...` and **exits with code 1**:

   ```python
   # algorithms/fcfs.py
   def error(message):
       """Print an error message and stop with exit code 1."""
       print("Error: " + message)
       sys.exit(1)

   def main():
       procs = read_input(sys.argv[1:])
       gantt = schedule(procs)
       print_table(procs, "FCFS Scheduling")
       print_gantt(gantt)
   ```

5. **Bash checks the exit code**: `0` → Bash reads the result file and draws the colored Gantt chart or memory picture (the full text table is one click away, with a 💾 Save Report button); `1` → the `Error: ...` text is shown with `zenity --error`.

| Program | Arguments |
|---|---|
| `fcfs.py`, `sjf.py` | `n AT1 BT1 AT2 BT2 ...` |
| `priority.py` | `n AT1 BT1 PR1 AT2 BT2 PR2 ...` |
| `round_robin.py` | `quantum n AT1 BT1 AT2 BT2 ...` |
| `compare_scheduling.py` | `quantum n AT1 BT1 PR1 AT2 BT2 PR2 ...` |
| `first_fit.py`, `best_fit.py`, `worst_fit.py`, `compare_memory.py` | `nb B1 ... Bnb np P1 ... Pnp` |
| `sync_counter.py` | `number_of_processes increments_per_process [value\|array\|both]` (default `4 10000 both`) |

---

<a id="folder-structure"></a>
## 📂 Folder Structure

```
OS_Simulator/
├── os_simulator.sh              # entry point: start-up checks, splash, main menu loop
├── lib/                         # Bash modules (loaded by os_simulator.sh with "source")
│   ├── ui.sh                    # design system: palette, sizes, dark theme, dialog helpers
│   ├── log.sh                   # activity log and Save Report
│   ├── files.sh                 # File Management (workspace/ only)
│   ├── process.sh               # Process Management (table, filter, safe terminate)
│   ├── scheduling.sh            # CPU Scheduling + colored Gantt chart
│   ├── memory.sh                # Memory Allocation + colored block picture
│   ├── sync.sh                  # Process Synchronization
│   ├── sysinfo.sh               # System / Memory and Disk Info + main menu dashboard
│   ├── commands.sh              # Command Execution (fixed safe commands)
│   └── settings.sh              # ⚙️ Settings (safe key=value parser)
├── assets/
│   ├── logo.png                 # app logo (window icon, launcher icon)
│   └── logo.svg                 # the same logo as a vector image
├── config/
│   └── settings.conf            # your settings, created on the first start (not in git)
├── install_launcher.sh          # adds OS Simulator to the applications menu
├── uninstall_launcher.sh        # removes the launcher again
├── zenity.sh                    # practice task: basic Zenity dialogs
├── algorithms/                  # Python programs (input via command-line arguments)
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
├── output/                      # result files and saved reports (not in git)
├── logs/                        # activity.log, created when the app runs (not in git)
├── docs/
│   ├── Project_Report.md        # project report (17 sections from the lab manual)
│   ├── Project_Report.pdf       # the same report as a PDF
│   ├── make_pdf.sh              # builds the PDF (Python venv in .venv + weasyprint)
│   └── screenshots/             # screenshots for this README
├── CLAUDE.md                    # project rules and coding guidelines
├── README.md                    # this file
└── .gitignore                   # keeps output, logs, settings and caches out of git
```

---

<a id="algorithms"></a>
## 🧮 Algorithms Explained

### ⏱️ CPU Scheduling

**Formulas:**

| Term | Meaning | Formula |
|---|---|---|
| **AT** | Arrival Time | given |
| **BT** | Burst Time (CPU time needed) | given |
| **CT** | Completion Time | from the schedule |
| **TAT** | Turnaround Time | `TAT = CT - AT` |
| **WT** | Waiting Time | `WT = TAT - BT` |

If no process has arrived yet, the CPU is **IDLE** until the next arrival.
Ties are broken by arrival time, then by process ID.

**Lab example:** 3 processes, all arrive at time 0, burst times 5, 3, 2
(`3 0 5 0 3 0 2`). Priority uses PR = 2, 1, 3 and Round Robin uses quantum 2.

#### 1️⃣ FCFS – First Come First Serve
Processes run in the order they **arrive**. A process runs until it finishes (non-preemptive).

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

#### ⏱️ SJF – Shortest Job First (non-preemptive)
When the CPU is free, the arrived process with the **shortest burst time** runs, and it runs to the end.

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

#### ⭐ Priority Scheduling (non-preemptive)
When the CPU is free, the arrived process with the **highest priority** runs. **Lower number = higher priority** (0 is the highest).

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

#### 🔄 Round Robin
Processes wait in a **ready queue**. Each one runs for at most one **time quantum**, then goes to the back of the queue if it still needs time (preemptive). New arrivals join the queue before the process that just ran.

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

#### 📊 Comparison (Compare All, same data)

| Algorithm | Avg TAT | Avg WT |
|---|---|---|
| FCFS | 7.67 | 4.33 |
| **SJF** 🏆 | **5.67** | **2.33** |
| Priority | 7.00 | 3.67 |
| Round Robin (q = 2) | 8.33 | 5.00 |

`compare_scheduling.py` picks **SJF** as the best algorithm because it has the
lowest average waiting time: running the shortest job first lets short jobs
finish early, so fewer processes wait behind long ones.

### 🧠 Memory Allocation

Each process gets a block that still has enough **remaining space**
(`remaining = block size - already allocated`), so one block can hold more
than one process.

| Method | Rule |
|---|---|
| 🥇 **First Fit** | The **first** block (from the start) with enough remaining space. |
| 🎯 **Best Fit** | The block with the **smallest** remaining space that is still enough (least waste). |
| 📦 **Worst Fit** | The block with the **largest** remaining space (leaves a big hole for others). |

**Lab example:** blocks `100 500 200 300 600`, processes `212 417 112 426`.

| Process | Size | First Fit | Best Fit | Worst Fit |
|---|---|---|---|---|
| P1 | 212 | Block 2 (500) | Block 4 (300) | Block 5 (600) |
| P2 | 417 | Block 5 (600) | Block 2 (500) | Block 2 (500) |
| P3 | 112 | Block 2 (500) | Block 3 (200) | Block 5 (600) |
| P4 | 426 | ❌ Not Allocated | Block 5 (600) | ❌ Not Allocated |

| Method | Allocated | Free Memory | Largest Free Block |
|---|---|---|---|
| First Fit | 3 / 4 | 959 | 300 |
| **Best Fit** 🏆 | **4 / 4** | **533** | 174 |
| Worst Fit | 3 / 4 | 959 | 300 |

Real output of Best Fit:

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

`compare_memory.py` chooses the best method by: most processes allocated →
then least free memory → then the biggest free block.

### 🔒 Process Synchronization (shared memory: Value and Array)

`sync_counter.py` shows two kinds of shared memory from the
`multiprocessing` module. The third argument chooses the part:
`value`, `array` or `both` (default).

#### Shared memory using Value

`multiprocessing.Value('i', 0)` is **one** shared integer. Several processes
(`multiprocessing.Process`) add 1 to it many times.

- **Race condition:** adding 1 is really three steps — **READ, ADD, WRITE**. If two processes read the same old value at the same time, both write `old + 1`, and one increment is **lost**.
- **Lock:** with `multiprocessing.Lock`, the READ-ADD-WRITE becomes a **critical section**. Only one process can be inside it at a time, so the result is always correct.
- All processes wait for a start signal (`multiprocessing.Event`) so they really run at the same time.

#### Shared memory using Array

`multiprocessing.Array('i', n)` is **one block of shared memory with n
integers** (all 0), one slot per process. Process number `i` adds 1 to
`slots[i]` many times, and also adds 1 to a shared total inside the Lock.

- Only process `i` writes `slots[i]`, so the slots need **no lock** and nothing is lost.
- The shared total is used by **all** processes, so it is changed inside `with lock:`.
- After `join()` the array is printed as a table; **sum of the array = shared total = expected**.

| | `multiprocessing.Value` | `multiprocessing.Array` |
|---|---|---|
| Holds | one shared number | many shared numbers in one block |
| Access | `counter.value` | `slots[i]` (index) |
| In this demo | all processes change the same number → needs a Lock | each process has its own slot → no lock for the slots |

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

> The short explanation text printed after each part is left out above.
> The "without lock" number changes on every run (the Array part is always correct). With 1 process or very
> few increments it can be correct by luck, but it is never guaranteed.

---

<a id="safety"></a>
## 🛡️ Safety and Security Design

| Rule | How it is done |
|---|---|
| 📁 **Workspace only** | File Management always builds the path as `workspace/<name>`; the user only types a plain name. |
| ✍️ **Name validation** | A name must not be empty, contain `/`, `..` or `\|`, or start with `-` (`validate_name`). |
| ⚠️ **Confirmations** | "Are you sure?" before deleting a file or directory, terminating a process, clearing the log and exiting. |
| 🧍 **Own processes only** | Terminate shows only your own processes (`ps -u $(whoami)`), and the owner is checked again (`ps -o user=` must equal `whoami`). |
| 🛡️ **Protected processes** | Never PID 1, never the simulator itself or any of its parents up to PID 1 (`sim_pids`, checked in the list and in `pm_check_pid`), never essential processes: `systemd*`, `gnome-shell`, `gnome-session*`, `Xorg`, `Xwayland`, `dbus-daemon`, `dbus-broker*`, `pulseaudio`, `pipewire*`, `wireplumber`, `sshd`, `login`. |
| 🕊️ **Gentle kill** | Only `kill <pid>` (SIGTERM). Never `kill -9`. |
| 📋 **Fixed command list** | Command Execution maps each menu choice to one fixed command with a `case` statement. |
| 🚫 **No dangerous shell** | No `eval`, no `bash -c`, no `sudo` anywhere. Python is run with an argument array. |
| 🔢 **Input validation** | Numbers are checked with regular expressions and ranges in Bash, and checked again in Python. |
| ↩️ **Cancel handling** | Every dialog handles Cancel / window close and goes back to the previous menu. |
| 🔤 **Safe messages** | User text is escaped before it is put into Pango markup, so names like `a&b.txt` display correctly. |
| ⚙️ **Safe settings file** | `config/settings.conf` is never run with `source` or `eval`. It is read line by line; only the 5 known keys with valid values (`on`/`off`, quantum 1–999) are used, everything else is ignored. |

---

<a id="requirements"></a>
## ⚙️ Requirements

- Ubuntu (or another Linux with a desktop)
- `bash`
- `zenity`
- `python3`

```bash
sudo apt update
sudo apt install zenity python3
```

---

<a id="installation"></a>
## 🚀 Installation & Usage

```bash
git clone https://github.com/huzaifaakhtar7/OS_Simulator
cd OS_Simulator
chmod +x os_simulator.sh
./os_simulator.sh
```

### 🖱️ Desktop launcher (optional)

Add **OS Simulator** with its logo to the applications menu (only for your
user, no `sudo`, nothing outside your home folder):

```bash
chmod +x install_launcher.sh uninstall_launcher.sh
./install_launcher.sh      # creates ~/.local/share/applications/os-simulator.desktop
```

Then open the applications menu and search for **OS Simulator**. If you
move the project folder, run `./install_launcher.sh` again. To remove the
launcher: `./uninstall_launcher.sh` (asks for confirmation).

The Python programs can also be run alone from a terminal:

```bash
python3 algorithms/fcfs.py 3 0 5 0 3 0 2
python3 algorithms/compare_scheduling.py 2 3 0 5 2 0 3 1 0 2 3
python3 algorithms/compare_memory.py 5 100 500 200 300 600 4 212 417 112 426
python3 algorithms/sync_counter.py 4 50000
```

### 🎬 Quick Demo (with Example Data)

1. Start the app: `./os_simulator.sh`.
2. **CPU Scheduling** → **📘 Use Example Data** → **1️⃣ FCFS** → colored Gantt chart → **📋 View Full Table**.
3. **CPU Scheduling** → **📘 Use Example Data** → **📊 Compare All** → see SJF marked as best.
4. Click **💾 Save Report** → the saved file path is shown.
5. **Memory Allocation** → **📘 Use Example Data** → **🎯 Best Fit** → colored block picture; then **📊 Compare All** → Best Fit allocates 4 / 4.
6. **Process Synchronization** → **🔁 Run Both** → 4 processes, 50000 increments → Value: without lock < 200000, with lock = 200000; Array: 4 slots of 50000, sum = 200000.
7. Main menu → **📜 View Activity Log** → every step above is listed with its time.
8. **⚙️ Settings** → switch the dark theme off and on.
9. **🚪 Exit** → Yes → shutdown progress bar.

---

<a id="screenshots"></a>
## 📸 Screenshots

Real screenshots running on Ubuntu (dark theme). The **main menu** screenshot
is from **v2.1**; all other screenshots are from **v2.0**. The algorithm
windows show the lab manual **Example Data**.

> To update a screenshot, save the new image in `docs/screenshots/` with the
> same file name. To take one in Ubuntu, press the **Print Screen** key, or
> run `gnome-screenshot -w` to capture the active window.

| # | Screen | Screenshot |
|---|---|---|
| 1 | Boot splash screen | ![01-splash](docs/screenshots/01-splash.png) |
| 2 | Main menu with the live dashboard | ![02-main-menu](docs/screenshots/02-main-menu.png) |
| 3 | File Management: file table (Type, Name, Size, Modified) | ![03-file-management](docs/screenshots/03-file-management.png) |
| 4 | Process Management menu with the process summary | ![04-process-management](docs/screenshots/04-process-management.png) |
| 5 | FCFS: colored Gantt chart | ![05-fcfs-result](docs/screenshots/05-fcfs-result.png) |
| 6 | Round Robin (quantum 2): colored Gantt chart | ![06-round-robin-result](docs/screenshots/06-round-robin-result.png) |
| 7 | Compare All (CPU scheduling) | ![07-compare-scheduling](docs/screenshots/07-compare-scheduling.png) |
| 8 | First Fit: colored memory blocks | ![08-memory-allocation](docs/screenshots/08-memory-allocation.png) |
| 9 | Compare All (memory) | ![09-compare-memory](docs/screenshots/09-compare-memory.png) |
| 10 | Process Synchronization: shared memory using Array (Array Demo) | ![10-sync-counter](docs/screenshots/10-sync-counter.png) |
| 11 | System Information | ![11-system-info](docs/screenshots/11-system-info.png) |
| 12 | Memory and Disk Information | ![12-memory-disk](docs/screenshots/12-memory-disk.png) |
| 13 | Command Execution | ![13-command-execution](docs/screenshots/13-command-execution.png) |
| 14 | Activity Log | ![14-activity-log](docs/screenshots/14-activity-log.png) |
| 15 | Exit confirmation | ![15-exit](docs/screenshots/15-exit.png) |
| 16 | Settings | ![16-settings](docs/screenshots/16-settings.png) |
| 17 | Process Table (top 50 by CPU, with Filter) | ![17-process-table](docs/screenshots/17-process-table.png) |

---

<a id="testing"></a>
## 🧪 Testing

The Python programs were tested from the terminal with valid and invalid
input, and the Bash menus were tested with every option and with Cancel.

### ✔️ Module tests

| Module | Test Case | Expected Result | Status |
|---|---|---|---|
| Main Menu | Start the app | Splash, welcome, menu with status line | ✅ |
| Main Menu | Cancel → No | Menu is shown again | ✅ |
| File Management | Create `notes.txt` | ✅ "created successfully" | ✅ |
| File Management | Create `notes.txt` again | ❌ "already exists" | ✅ |
| File Management | Read a file with text | Content shown in a window | ✅ |
| File Management | Copy, then rename to an existing name | Copy ✅, rename ❌ "already exists" | ✅ |
| File Management | Delete file: No, then Yes | No → file stays, Yes → deleted | ✅ |
| File Management | Delete a non-empty directory | ❌ "is not empty" | ✅ |
| Process Management | View All / Search `bash` / PID of `bash` | Lists shown | ✅ |
| Process Management | Terminate own `sleep 500 &` | Confirmation, then terminated | ✅ |
| **v2.0** Main Menu | Dashboard | User, host, time, uptime, CPU load, RAM/disk bars, processes | ✅ |
| **v2.0** Process Management | Process Table → 🔍 Filter `bash` | Only matching rows; empty filter shows all | ✅ |
| **v2.0** Process Management | Terminate: select own `sleep 500` | Confirmation, then terminated | ✅ |
| **v2.0** File Management | Write to File, then File Info | Text appended; size, permissions, time shown | ✅ |
| **v2.0** CPU / Memory | Example data result | Colored Gantt chart / block picture, View Full Table works | ✅ |
| **v2.0** Settings | Change every setting, restart | Values kept in `config/settings.conf` | ✅ |
| CPU Scheduling | FCFS `3 0 5 0 3 0 2` | Avg TAT 7.67, Avg WT 4.33 | ✅ |
| CPU Scheduling | SJF `3 0 5 0 3 0 2` | Avg TAT 5.67, Avg WT 2.33 | ✅ |
| CPU Scheduling | Priority `3 0 5 2 0 3 1 0 2 3` | Avg TAT 7.00, Avg WT 3.67 | ✅ |
| CPU Scheduling | Round Robin q=2, same data | Avg TAT 8.33, Avg WT 5.00 | ✅ |
| CPU Scheduling | FCFS `3 2 3 4 2 10 1` (idle time) | Avg TAT 2.33, Avg WT 0.33, IDLE in Gantt | ✅ |
| CPU Scheduling | Compare All (example data) | SJF marked BEST | ✅ |
| Memory Allocation | First / Best / Worst Fit (lab example) | Results as in the table above | ✅ |
| Memory Allocation | Compare All (lab example) | Best Fit marked BEST (4 / 4) | ✅ |
| Synchronization | Run Both, 4 processes, 50000 increments | Value: without lock < 200000, with lock = 200000 | ✅ |
| Synchronization | Array Demo, 4 processes, 50000 increments | Every slot 50000, sum of array = 200000 | ✅ |
| Synchronization | Mode `xyz` / processes `abc` | `Error: ...`, exit code 1 | ✅ |
| System Information | Open the module | User, host, date, architecture, uptime | ✅ |
| Memory and Disk | Open the module | RAM/disk bars, `free -h`, `df -h`, `du -sh .` | ✅ |
| Command Execution | Run each of the 6 commands | Output shown, command name in the title | ✅ |
| Activity Log | Open after some actions | Lines with date and time | ✅ |
| Save Report | Click 💾 Save Report | File saved in `output/` with a timestamp | ✅ |
| Exit | Exit → Yes | Shutdown progress bar, app closes | ✅ |

### 🚫 Invalid input tests

| Test Case | Input | Expected Result | Status |
|---|---|---|---|
| Negative burst time | `fcfs.py 2 0 -3 0 2` | `Error: burst time of P1 must be 1 or more.` (exit 1) | ✅ |
| Zero burst time (GUI) | BT = `0` | ❌ "Burst Time ... from 1 to 999" | ✅ |
| Zero quantum | `round_robin.py 0 1 0 3` | `Error: time quantum must be 1 or more.` (exit 1) | ✅ |
| Invalid process count | `0`, `11`, `abc` | ❌ "must be a whole number from 1 to 10" | ✅ |
| Unallocatable memory | `first_fit.py 1 100 1 500` | P1 → Not Allocated | ✅ |
| Invalid file name | `../x`, `a/b`, `-rf`, empty | ❌ name error | ✅ |
| Invalid PID (direct call of `pm_check_pid`, the GUI has no PID typing) | `abc`, `0`, `999999` | ❌ PID error / "No process exists" | ✅ |
| Protected process | PID `1`, root process, `gnome-shell` | ❌ cannot be terminated | ✅ |
| Cancel | Cancel in any dialog | Back to the previous menu, no crash | ✅ |

---

<a id="lab-mapping"></a>
## 📊 Lab Requirements Mapping

Evaluation criteria from the lab manual (total **100 marks**) and where each
one is implemented.

| # | Evaluation criterion | Marks | Where it is implemented |
|---|---|:---:|---|
| 1 | GUI Design and Navigation using Zenity | 10 | `os_simulator.sh`: main `while true` menu loop, `show_splash`, `show_welcome`, `show_help`, `show_about`, `confirm_exit`, `show_shutdown`; `lib/ui.sh`: `ui_menu`, `ui_table`, `ui_success` / `ui_error` / `ui_info` / `ui_confirm`, `ui_bar`, `ui_visual`; `lib/sysinfo.sh`: `dashboard`; `lib/settings.sh`: `settings_menu`; `lib/log.sh`: `view_activity_log` |
| 2 | File Management | 10 | `lib/files.sh`: `file_management`, `fm_create_file`, `fm_display_files`, `fm_read_file`, `fm_rename_file`, `fm_copy_file`, `fm_delete_file`, `fm_create_dir`, `fm_delete_dir`, `fm_write_file`, `fm_file_info`, `fm_rows`, `pick_item`, `validate_name` |
| 3 | Process Management | 10 | `lib/process.sh`: `process_management`, `process_summary`, `pm_view_all` (table + filter), `pm_search`, `pm_view_pid`, `pm_usage`, `pm_top5`, `pm_terminate`, `pm_check_pid`, `sim_pids` |
| 4 | CPU Scheduling | 20 | `algorithms/fcfs.py`, `sjf.py`, `priority.py`, `round_robin.py`, `compare_scheduling.py`; `lib/scheduling.sh`: `cpu_scheduling`, `cpu_run`, `cpu_ask_input`, `cpu_example_menu`, `cpu_gantt_markup`, `cpu_gantt_view` |
| 5 | Memory Allocation | 15 | `algorithms/first_fit.py`, `best_fit.py`, `worst_fit.py`, `compare_memory.py`; `lib/memory.sh`: `memory_allocation`, `mem_run`, `ask_sizes`, `mem_example_menu`, `mem_block_markup`, `mem_block_view`; `ask_count` in `lib/ui.sh` |
| 6 | Process Synchronization | 15 | `algorithms/sync_counter.py` (`multiprocessing.Value`, `Array`, `Process`, `Lock`); `lib/sync.sh`: `process_sync` (sub-menu), `sync_run` |
| 7 | System Information and Memory/Disk Information | 5 | `lib/sysinfo.sh`: `system_info`, `memory_disk_info`, `make_bar`, `dashboard` |
| 8 | Bash and Python Integration | 5 | `run_algorithm` (`lib/scheduling.sh`), `ui_run_python`, `ui_result` (`lib/ui.sh`), `save_report` (`lib/log.sh`) — arguments through `sys.argv`, exit code 1 on error, results in Zenity |
| 9 | Project Report and Documentation | 5 | `README.md`, [`docs/Project_Report.md`](docs/Project_Report.md), comments in every function |
| 10 | Project Demonstration and Viva | 5 | [Quick Demo](#installation) with Example Data; Command Execution (`command_execution`) and the safety rules are shown during the demo |
| | **Total** | **100** | |

---

<a id="author"></a>
## 👨‍💻 Author

| | |
|---|---|
| **Name** | Huzaifa Akhtar |
| **GitHub** | [@huzaifaakhtar7](https://github.com/huzaifaakhtar7) |
| **Student ID** | 25SP-028-AI |
| **Collaborators** | [@ahmedxali84](https://github.com/ahmedxali84) |

---

<a id="license"></a>
## 📄 License / Academic Note

This project was made **for educational purposes** for the **CSC-203
Operating Systems lab** (Fall 2026, UIT University). It is an academic
project and is not intended for production use.

<p align="right"><a href="#table-of-contents">⬆️ Back to top</a></p>
