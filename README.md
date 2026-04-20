![PowerShell](https://img.shields.io/badge/PowerShell-5.1%2B-blue)
![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)
![Last Commit](https://img.shields.io/github/last-commit/lombardokm/MasterCleanup)
![Repo Size](https://img.shields.io/github/repo-size/lombardokm/MasterCleanup)
![Version](https://img.shields.io/badge/version-1.0.0-blue)


README.md — MasterCleanup.ps1
Overview
MasterCleanup.ps1 is a fully automated, parameter‑driven Windows maintenance and cleanup engine designed for systems engineers, architects, and power users who want predictable, safe, and repeatable system hygiene.

This script performs:

Disk health checks (SMART/NVMe)

Disk cleanup (temp, cache, browser data)

Windows Update cache cleanup

DISM component store cleanup

CHKDSK online scan

HDD defragmentation (auto‑skips SSDs)

Restore point creation (Full mode)

Detailed logging and summary reporting

It is engineered for zero interaction, making it ideal for scheduled tasks, automation pipelines, and one‑click maintenance.

Features
✔ Fully Automated
No prompts, no confirmations. All behavior is controlled through parameters.

✔ Safe by Design
Auto‑elevation

Hardened folder cleanup (avoids junctions, system files)

SSD detection prevents accidental defrag

Restore point creation in Full mode

✔ Comprehensive Cleanup
Temp folders

Recycle Bin

Browser caches (Edge, Chrome, Firefox)

Windows Update cache

DISM component cleanup

✔ System Health Checks
SMART status

NVMe wear level

CHKDSK online scan

Disk space before/after

✔ Detailed Logging
All actions are logged to:

Code
C:\SWSetup\SystemCleanup.log
Usage
Run from an elevated PowerShell window or let the script auto‑elevate.

Default Behavior
If no parameters are provided:

Code
.\MasterCleanup.ps1
This is equivalent to:

Code
.\MasterCleanup.ps1 -Full
Parameters
Primary Modes
Parameter	Description
-Full	Runs all cleanup and maintenance tasks (default).
-Safe	Non‑destructive cleanup only (no DISM, no WU reset, no defrag).
-SummaryOnly	Only reports SMART and disk space.
-BrowsersOnly	Only cleans browser caches.
-WindowsUpdate	Only cleans Windows Update cache.

Optional Modifiers
Parameter	Description
-NoDefrag	Skips HDD defrag.
-NoSMART	Skips SMART/NVMe health checks.
-NoRestorePoint	Skips restore point creation.
-Aggressive	Enables DISM /resetbase and full WU datastore reset.

Examples
Full cleanup (default)
Code
.\MasterCleanup.ps1
Safe mode (no system‑level changes)
Code
.\MasterCleanup.ps1 -Safe
Browser cleanup only
Code
.\MasterCleanup.ps1 -BrowsersOnly
Windows Update cleanup only
Code
.\MasterCleanup.ps1 -WindowsUpdate
Full cleanup without defrag
Code
.\MasterCleanup.ps1 -Full -NoDefrag
Aggressive component cleanup
Code
.\MasterCleanup.ps1 -Full -Aggressive
Summary only (SMART + disk space)
Code
.\MasterCleanup.ps1 -SummaryOnly
Logging
All actions are logged to:

Code
C:\SWSetup\SystemCleanup.log
Log entries include:

Timestamp

Severity level

Action description

Errors and warnings

Summary of disk space freed

System Requirements
Windows 10 or Windows 11

PowerShell 5.1+

Administrator privileges (auto‑elevates)

System Protection enabled (for restore points)

Notes
Prefetch cleanup is intentionally excluded (modern Windows does not benefit).

SSDs are automatically detected and excluded from defrag.

NVMe wear reporting depends on hardware support.

Aggressive mode should be used sparingly (component store reset is permanent).

License
You can include your preferred license here (MIT, Apache, proprietary, etc.).
