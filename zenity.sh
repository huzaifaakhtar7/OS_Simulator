#!/bin/bash
# zenity.sh - Practice task from the lab manual.
# Shows 4 basic Zenity dialogs: info, entry, list and question (Yes/No).
# Zenity exit codes: 0 = OK/Yes, 1 = Cancel/No, 5 = timeout, -1 = error.

# ---------- 1. Info dialog ----------
zenity --info --title="OS Simulator" --text="Welcome to OS Simulator"

# ---------- 2. Entry dialog (student name) ----------
# "if ! name=$(...)" checks zenity's exit code directly:
# non-zero (Cancel pressed) -> the "if" block runs.
if ! name=$(zenity --entry --title="Student Name" --text="Enter your name:"); then
    zenity --error --text="You pressed Cancel. Exiting."
    exit 1
fi

# Empty input check (-z means "string is empty")
if [ -z "$name" ]; then
    zenity --error --text="Name cannot be empty."
    exit 1
fi

# ---------- 3. List dialog (three options) ----------
# Same direct exit code check as above: Cancel -> the "if" block runs.
if ! choice=$(zenity --list --title="Options" --text="Hello $name, choose an option:" \
    --column="No." --column="Option" \
    1 "File Management" \
    2 "Process Management" \
    3 "CPU Scheduling" \
    --height=250 --width=350); then
    zenity --error --text="You pressed Cancel. Exiting."
    exit 1
fi

# If user pressed OK without selecting a row, choice is empty
if [ -z "$choice" ]; then
    zenity --error --text="No option selected."
    exit 1
fi

zenity --info --text="You selected option: $choice"

# ---------- 4. Question dialog (Yes/No) ----------
# Yes returns 0, No returns 1, so we can use it directly inside "if".
if zenity --question --title="Confirm" --text="Do you want to continue?"; then
    zenity --info --text="You chose Yes. Goodbye, $name!"
else
    zenity --info --text="You chose No. Goodbye, $name!"
fi

exit 0
