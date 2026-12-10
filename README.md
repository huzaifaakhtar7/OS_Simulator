# OS Simulator

A GUI-based **Operating System Simulator** built for a university Operating
Systems lab on Ubuntu. The user interface is made with **Zenity** dialogs,
the main program is written in **Bash**, and the scheduling, memory and
synchronization algorithms are written in **Python 3**. Standard Linux
commands (`ps`, `kill`, `free`, `df`, `ls`, ...) do the real work.

- **Course:** CSC-203 Operating Systems, Fall 2026, UIT University
- **Version:** 1.0
- **Student:** see the "ℹ️ About" window (set `STUDENT_NAME` and
  `STUDENT_ID` at the top of `os_simulator.sh`)

## Features (per module)

| # | Module | What it does |
|---|--------|--------------|
| 1 | **Main Menu** | Boot splash screen, time-based welcome, then a menu with icons, descriptions and a live status line (user, host, time, RAM %). Loops until the user chooses Exit. |
| 2 | **File Management** | Create, display, read, rename, copy and delete files; create and delete directories (`touch`, `ls`, `cat`, `mv`, `cp`, `rm`, `mkdir`, `rmdir`). Works **only inside `workspace/`**. Names are validated (not empty, no `/`, no `..`, no `|`, must not start with `-`). Asks for confirmation before deleting. |
| 3 | **Process Management** | A summary line on top (total / running / sleeping processes). View all processes (`ps aux`), search by name (`pgrep -a`), show PIDs (`pgrep`), CPU/memory usage (`ps --sort=-%cpu`, `top -b -n 1`), Top 5 CPU-hungry processes, terminate a process (`kill`, SIGTERM). Termination is protected: only your own processes, never PID 1, never the simulator itself, never essential system processes (systemd, gnome-shell, Xorg, ...), always with confirmation. |
| 4 | **CPU Scheduling** | FCFS, SJF (non-preemptive), Priority (non-preemptive, lower number = higher priority) and Round Robin. Shows PID, AT, BT, CT, TAT, WT, average TAT, average WT and a text Gantt chart whose boxes are proportional to the duration (with CPU idle time). **Compare All** runs all 4 algorithms on the same data and shows the best one (lowest average WT) with a reason. **Use Example Data** runs the lab manual example in one click. |
| 5 | **Memory Allocation** | First Fit, Best Fit and Worst Fit. A block can hold several processes while it has enough remaining space. Shows the allocation table and the remaining memory of every block. **Compare All** shows allocated processes, free memory and the best method. **Use Example Data** runs the lab manual example. |
| 6 | **Process Synchronization** | Several processes increment a shared counter (`multiprocessing.Value`). Run once **without** a lock (race condition, updates are lost) and once **with** a `multiprocessing.Lock` (always correct). |
| 7 | **System Information** | User, host name, date, architecture, uptime, `uname -a`, `uptime`. |
| 8 | **Memory and Disk Information** | Total / used / available RAM, usage bars like `[████████░░░░░░░░░░░░] 41%` for RAM and disk `/`, `free -h`, `df -h`, project folder size (`du -sh .`). |
| 9 | **Command Execution** | Runs only a fixed list of safe commands: `date`, `whoami`, `pwd`, `ls`, `uptime`, `uname -a`. Nothing typed by the user is ever executed. |
| 10 | **Exit** | Asks "Are you sure you want to exit?", then shows a shutdown progress bar. |
| + | **Activity Log** | Every operation (file created, process terminated, algorithm run, command run, ...) is written with date and time to `logs/activity.log`. "📜 View Activity Log" in the main menu shows it, with a **Clear Log** button (asks for confirmation). |
| + | **Help** | "❓ Help" in the main menu: a short guide for every module. |
| + | **About** | "ℹ️ About": project title, course, student name and ID, tools, version. |
| + | **Save Report** | Every algorithm result window has a **💾 Save Report** button that saves a copy like `output/fcfs_2026-12-10_22-30-15.txt`. |

**Look and feel:** only Zenity is used. Messages use Pango markup:
green ✅ success, red ❌ error, orange ⚠️ confirmation. Successes also show
a desktop notification. All windows use the same sizes.

**Safety rules:** no `eval`, no `bash -c`, no `sudo`, no `kill -9`.
Every dialog handles the **Cancel** button (it goes back to the previous
menu), and all input is validated with clear Zenity error messages.

## Screenshots

> Add screenshots of the running app here (save them in a `screenshots/`
> folder), for example:
>
> - `screenshots/01_splash.png` – boot splash screen
> - `screenshots/02_main_menu.png` – main menu with status line
> - `screenshots/03_file_management.png` – File Management
> - `screenshots/04_process_management.png` – Process Management summary
> - `screenshots/05_fcfs_result.png` – FCFS result with Gantt chart
> - `screenshots/06_compare_all.png` – CPU Compare All
> - `screenshots/07_memory_compare.png` – Memory Compare All
> - `screenshots/08_sync.png` – race condition vs Lock
> - `screenshots/09_memory_disk.png` – RAM and disk usage bars
> - `screenshots/10_activity_log.png` – Activity Log
>
> Markdown to show one: `![Main menu](screenshots/02_main_menu.png)`

## Folder structure

```
OS_Simulator/
├── os_simulator.sh        # main application (Bash + Zenity), all modules
├── zenity.sh              # practice task: basic Zenity dialogs
├── algorithms/            # Python algorithms (input via command-line arguments)
│   ├── fcfs.py            # First Come First Serve
│   ├── sjf.py             # Shortest Job First (non-preemptive)
│   ├── priority.py        # Priority scheduling (non-preemptive)
│   ├── round_robin.py     # Round Robin
│   ├── first_fit.py       # First Fit memory allocation
│   ├── best_fit.py        # Best Fit memory allocation
│   ├── worst_fit.py       # Worst Fit memory allocation
│   ├── sync_counter.py    # shared counter: race condition and Lock
│   ├── compare_scheduling.py  # runs all 4 schedulers on the same data
│   └── compare_memory.py      # runs all 3 memory methods on the same data
├── workspace/             # the ONLY folder File Management can change
├── output/                # result files and saved reports, not stored in git
├── logs/                  # activity.log (created when the app runs), not stored in git
└── README.md
```

## Requirements

- Ubuntu / Linux
- `bash`, `zenity`, `python3` (install with `sudo apt install zenity python3`)

## How to run

Open a terminal and run:

```bash
cd ~/Documents/OS_Simulator
chmod +x os_simulator.sh
./os_simulator.sh
```

The script first moves into its own folder (`cd "$(dirname "$0")"`), so it
also works when it is started from another folder.

**Quick demo for the viva:** CPU Scheduling → 📘 Use Example Data →
📊 Compare All → 💾 Save Report, then main menu → 📜 View Activity Log.

The Python programs can also be run alone from the terminal, for example:

```bash
python3 algorithms/fcfs.py 3 0 5 0 3 0 2
python3 algorithms/round_robin.py 2 3 0 5 0 3 0 2
python3 algorithms/priority.py 3 0 5 2 0 3 1 0 2 3
python3 algorithms/first_fit.py 5 100 500 200 300 600 4 212 417 112 426
python3 algorithms/sync_counter.py 4 50000
python3 algorithms/compare_scheduling.py 2 3 0 5 2 0 3 1 0 2 3
python3 algorithms/compare_memory.py 5 100 500 200 300 600 4 212 417 112 426
```

## How Bash passes data to Python

1. Bash asks for the input with Zenity (`--entry` for one value, `--forms`
   for several values). `zenity --forms` returns all values in one line
   separated by `|`, for example `0|5`.
2. Bash splits the line with `IFS='|' read ...` and validates every value
   with a regular expression (whole numbers, correct range). Invalid input
   shows a `zenity --error` and goes back to the menu.
3. Bash collects the values in an array and runs Python **directly** with
   them as command-line arguments (no `eval`, no `bash -c`):
   ```bash
   python3 "algorithms/$file.py" "${args[@]}" > "output/${file}_result.txt" 2>&1
   ```
4. Python reads the values from `sys.argv`, validates them again, and prints
   the result table. On invalid input it prints `Error: ...` and exits with
   code `1`.
5. Bash checks the exit code: `0` → shows the result file with
   `zenity --text-info`; `1` → shows the error message with `zenity --error`.

Argument formats:

| Program | Arguments |
|---------|-----------|
| `fcfs.py`, `sjf.py` | `n AT1 BT1 AT2 BT2 ...` |
| `priority.py` | `n AT1 BT1 PR1 AT2 BT2 PR2 ...` |
| `round_robin.py` | `quantum n AT1 BT1 AT2 BT2 ...` |
| `first_fit.py`, `best_fit.py`, `worst_fit.py` | `nb B1 ... Bnb np P1 ... Pnp` |
| `compare_scheduling.py` | `quantum n AT1 BT1 PR1 AT2 BT2 PR2 ...` |
| `compare_memory.py` | same as the memory algorithms |
| `sync_counter.py` | `number_of_processes increments_per_process` (default `4 10000`) |

Formulas used in CPU scheduling: `TAT = CT - AT`, `WT = TAT - BT`.
