# Benchmark Methodology

All measurements are collected directly from the running Linux system without estimation or synthetic extrapolation:

- **RSS (Resident Set Size)** and **CPU%**: Collected via `ps -p <pid> -o %cpu=,rss=` summed across all PIDs matching the application's process tree (`pgrep -f`).
- **PSS (Proportional Set Size)**: Collected from `/proc/<pid>/smaps_rollup` (`Pss:` field) to accurately account for shared libraries across multi-process apps (e.g., Chrome, Electron/Antigravity, ChatGPT Desktop).
- **Process Count**: Total active processes in the application's process tree.
- **System Memory**: Collected via `free -m` (`total`, `used`, `available`, `swap used`).
