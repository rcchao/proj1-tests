# COMP30023 Project 1 Test Cases

Test cases and runner scripts for the MLFQ process scheduler.

## Setup

Clone this repo, then copy everything into your project root:

```bash
cp -r cases/ test_task*.sh run_all.sh /path/to/your/project/
```

## Usage

Make sure your project builds a `./schedule` binary first (the scripts compile with `cc -g -fsanitize=address -o schedule_asan main.c process.c queue.c scheduler.c` for leak checking, so adjust the source file list in the scripts if yours differ).

Run all tasks:

```bash
bash run_all.sh
```

Or run individually:

```bash
bash test_task1.sh   # Task 1: Single-level RR
bash test_task2.sh   # Task 2: MLFQ (no I/O)
bash test_task3.sh   # Task 3: MLFQ with I/O
bash test_task4.sh   # Task 4: Priority boost
```

## Notes

- Scripts expect `./schedule` to already be built in your project root.
- ASan leak detection requires your source files to match the `cc` command in each script -- edit the build line if your filenames differ.
- Each script prints a summary of passed/failed/leaked tests at the end.
