# OS Simulator — Project Rules

University Operating Systems lab project on Ubuntu: a GUI-based OS Simulator
built with Bash + Zenity + Python 3 + standard Linux commands.

## Main application
- Main app: `os_simulator.sh` (Bash). GUI only through Zenity.
- The main menu loops until the user chooses Exit.
- Menu items:
  1. File Management
  2. Process Management
  3. CPU Scheduling
  4. Memory Allocation
  5. Process Synchronization
  6. System Information
  7. Memory and Disk Information
  8. Command Execution
  9. Exit (ask "Are you sure you want to exit?" before quitting)

## Python algorithms
- All Python algorithms live in `algorithms/`:
  `fcfs.py`, `sjf.py`, `priority.py`, `round_robin.py`,
  `first_fit.py`, `best_fit.py`, `worst_fit.py`, `sync_counter.py`.
- Bash passes input to Python via command-line arguments (`sys.argv`).
- Bash shows the Python output with Zenity. Long output: save it to `output/`
  and show it with `zenity --text-info`.

## CPU Scheduling output
- Show: PID, AT, BT, CT, TAT, WT, average TAT, average WT.
- Formulas: `TAT = CT - AT`, `WT = TAT - BT`.

## File Management
- Works ONLY inside the `workspace/` folder.
- Use `touch`, `cat`, `cp`, `mv`, `rm`, `mkdir`, `rmdir`.

## Safety rules
- Always ask for confirmation before deleting files/folders or killing a process.
- Never allow killing system processes or other users' processes.
- Command Execution: only a fixed list of safe commands —
  `date`, `whoami`, `pwd`, `ls`, `uptime`, `uname -a`.
- Never use `eval` or `bash -c`. Never use `sudo`.

## Input handling
- Always handle the Cancel button.
- Validate input (negative numbers, zero quantum, empty input) and show
  Zenity error messages for invalid input.

## Code style
- Keep code simple and well commented — it must be explained in a viva.

## Workflow
- After every task, explain what was done in simple Roman Urdu.
- Do not run Zenity windows; the user tests the GUI. Just give the command to test.
- Never commit passwords, tokens or personal data.
- Do not add Co-Authored-By or any AI attribution lines in commit messages.
- After finishing every module, commit with a clear message and push to GitHub.
