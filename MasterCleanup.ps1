param(
    [switch]$SafeMode
)

if ($SafeMode) {
    Write-Output "Running in SAFE MODE — system paths will be skipped."
}

# ============================
# AUTO‑ELEVATE (BULLETPROOF)
# ============================
$scriptPath = $MyInvocation.MyCommand.Path

$IsAdmin = ([Security.Principal.WindowsPrincipal] `
    [Security.Principal.WindowsIdentity]::GetCurrent()
).IsInRole([Security.Principal.WindowsBuiltInRole] "Administrator")

if (-not $IsAdmin) {
    Write-Output "Restarting script with Administrator privileges..."
    $argsList = @()
    if ($SafeMode) { $argsList += "-SafeMode" }
    $argsString = $argsList -join ' '
    Start-Process powershell -Verb RunAs -ArgumentList "-File `"$scriptPath`" $argsString"
    exit
}

# ============================
# GLOBALS
# ============================
$LogFolder = "C:\SWSetup"
$LogFile = Join-Path $LogFolder "SystemCleanup.log"

if (-not (Test-Path $LogFolder)) { New-Item -ItemType Directory -Path $LogFolder -Force | Out-Null }
if (-not (Test-Path $LogFile)) { New-Item -ItemType File -Path $LogFile -Force | Out-Null }

$global:FilesDeleted = 0
$global:BytesDeleted = 0
$global:StartTime = Get-Date

$ProtectedPaths = @(
    "C:\Windows",
    "C:\Windows\System32",
    "C:\Program Files",
    "C:\Program Files (x86)"
)

function Write-Log {
    param([string]$Message, [string]$Level = "INFO")
    $timestamp = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")
    $line = "[$timestamp] [$Level] $Message"
    Write-Output $line
    Add-Content -Path $LogFile -Value $line
}

Write-Log "=== SYSTEM CLEANUP STARTED ==="
Write-Log "Log file: $LogFile"

# ============================
# RESTORE POINT
# ============================
function New-SystemRestorePointSafe {
    Write-Log "Creating system restore point..."
    try {
        Checkpoint-Computer -Description "SystemCleanup Restore Point" -RestorePointType "MODIFY_SETTINGS"
        Write-Log "Restore point created successfully"
    }
    catch {
        Write-Log "Restore point creation failed (may be disabled or unsupported)" "ERROR"
    }
}

New-SystemRestorePointSafe

# ============================
# SSD DETECTION
# ============================
function Get-IsSSD {
    try {
        $disk = Get-Partition -DriveLetter C | Get-Disk
        return ($disk.MediaType -eq "SSD")
    }
    catch {
        Write-Log "SSD detection failed — assuming HDD" "ERROR"
        return $false
    }
}

# ============================
# DISK DEFRAG
# ============================
function Invoke-DiskDefrag {
    if (Get-IsSSD) {
        Write-Log "Drive C: is SSD — skipping defrag automatically"
        return
    }

    Write-Log "Starting Disk Defrag on C:"
    defrag.exe C: /O /U /V | Out-Null
    Write-Log "Disk Defrag Completed"
}

# ============================
# CHKDSK (ONLINE)
# ============================
function Invoke-CheckDisk {
    Write-Log "Starting CHKDSK Scan on C:"
    chkdsk.exe C: /scan | Out-Null
    Write-Log "CHKDSK Scan Completed"
}

# ============================
# SMART HEALTH REPORT
# ============================
function Invoke-SMARTReport {
    Write-Log "Collecting SMART drive health..."

    try {
        $smart = Get-WmiObject -Namespace root\wmi -Class MSStorageDriver_FailurePredictStatus

        if ($smart.PredictFailure) {
            Write-Log "SMART WARNING: Drive predicts failure!" "ERROR"
        } else {
            Write-Log "SMART Status: Healthy"
        }
    }
    catch {
        Write-Log "SMART data unavailable" "ERROR"
    }
}

# ============================
# DISK SPACE REPORTING
# ============================
function Log-DiskSpace {
    $drive = Get-PSDrive -Name C
    $freeGB = [math]::Round($drive.Free/1GB, 2)
    $usedGB = [math]::Round($drive.Used/1GB, 2)
    $totalGB = [math]::Round($drive.Maximum/1GB, 2)

    Write-Log "Disk Space — Total: $totalGB GB | Used: $usedGB GB | Free: $freeGB GB"
}

# Initial health + space
Log-DiskSpace
Invoke-SMARTReport

# ============================
# CORE CLEANUP FUNCTION
# ============================
function Clear-Folder {
    param([string]$Path)

    foreach ($protected in $ProtectedPaths) {
        if ($SafeMode -and ($Path -like "$protected*")) {
            Write-Log "SAFE MODE — Skipping protected path: $Path"
            return
        }
    }

    if (-not (Test-Path $Path)) {
        Write-Log "Path not found: $Path" "ERROR"
        return
    }

    Write-Log "Cleaning: $Path"

    try {
        $items = Get-ChildItem -Path $Path -Recurse -Force -ErrorAction SilentlyContinue
        foreach ($item in $items) {
            try {
                $size = 0
                if (-not $item.PSIsContainer) {
                    $size = $item.Length
                }

                Remove-Item -Path $item.FullName -Force -Recurse -ErrorAction SilentlyContinue

                $global:FilesDeleted++
                $global:BytesDeleted += $size
            }
            catch {
                Write-Log "Failed to delete: $($item.FullName)" "ERROR"
            }
        }
    }
    catch {
        Write-Log "Failed to enumerate: $Path" "ERROR"
    }

    Write-Log "Completed: $Path"
}

# ============================
# TEMP / PREFETCH
# ============================
Clear-Folder "C:\Windows\Temp"
Clear-Folder $env:TEMP
Clear-Folder "C:\Windows\Prefetch"

# ============================
# RECYCLE BIN
# ============================
function Clear-RecycleBinSafe {
    Write-Log "Emptying Recycle Bin on all drives..."
    try {
        Clear-RecycleBin -Force -ErrorAction SilentlyContinue
        Write-Log "Recycle Bin emptied successfully"
    }
    catch {
        Write-Log "Recycle Bin cleanup failed" "ERROR"
    }
}

Clear-RecycleBinSafe

# ============================
# BROWSER CACHE CLEANUP
# ============================
function Clear-EdgeCache {
    $paths = @(
        "$env:LOCALAPPDATA\Microsoft\Edge\User Data\Default\Cache",
        "$env:LOCALAPPDATA\Microsoft\Edge\User Data\Default\Code Cache",
        "$env:LOCALAPPDATA\Microsoft\Edge\User Data\Default\GPUCache"
    )

    Write-Log "Cleaning Microsoft Edge cache..."
    foreach ($p in $paths) { Clear-Folder $p }
}

function Clear-ChromeCache {
    $paths = @(
        "$env:LOCALAPPDATA\Google\Chrome\User Data\Default\Cache",
        "$env:LOCALAPPDATA\Google\Chrome\User Data\Default\Code Cache",
        "$env:LOCALAPPDATA\Google\Chrome\User Data\Default\GPUCache"
    )

    Write-Log "Cleaning Google Chrome cache..."
    foreach ($p in $paths) { Clear-Folder $p }
}

function Clear-FirefoxCache {
    $ffBase = "$env:APPDATA\Mozilla\Firefox\Profiles"
    if (Test-Path $ffBase) {
        $profiles = Get-ChildItem $ffBase -Directory
        foreach ($profile in $profiles) {
            $cachePath = Join-Path $profile.FullName "cache2"
            Write-Log "Cleaning Firefox cache: $cachePath"
            Clear-Folder $cachePath
        }
    }
    else {
        Write-Log "Firefox profile directory not found — skipping" "INFO"
    }
}

Clear-EdgeCache
Clear-ChromeCache
Clear-FirefoxCache

# ============================
# WINDOWS UPDATE CLEANUP
# ============================
function Invoke-WindowsUpdateCleanup {
    Write-Log "Cleaning Windows Update cache..."

    try {
        Stop-Service wuauserv -Force -ErrorAction SilentlyContinue
        Stop-Service bits -Force -ErrorAction SilentlyContinue

        Clear-Folder "C:\Windows\SoftwareDistribution\Download"

        Start-Service wuauserv -ErrorAction SilentlyContinue
        Start-Service bits -ErrorAction SilentlyContinue

        Write-Log "Windows Update cleanup completed"
    }
    catch {
        Write-Log "Windows Update cleanup failed" "ERROR"
    }
}

Invoke-WindowsUpdateCleanup

# ============================
# DISM COMPONENT CLEANUP
# ============================
function Invoke-DISMComponentCleanup {
    Write-Log "Running DISM component cleanup..."
    try {
        DISM.exe /Online /Cleanup-Image /StartComponentCleanup /Quiet | Out-Null
        Write-Log "DISM component cleanup completed"
    }
    catch {
        Write-Log "DISM cleanup failed" "ERROR"
    }
}

Invoke-DISMComponentCleanup

# Optional: Defrag + CHKDSK
Invoke-CheckDisk
Invoke-DiskDefrag

# ============================
# FINAL HEALTH + DISK REPORT
# ============================
Invoke-SMARTReport
Log-DiskSpace

# ============================
# SUMMARY
# ============================
function Show-CleanupSummary {
    $end = Get-Date
    $duration = ($end - $global:StartTime).ToString()

    $gbFreed = [math]::Round(($global:BytesDeleted / 1GB), 2)

    Write-Log "===== CLEANUP SUMMARY ====="
    Write-Log "Files Deleted: $($global:FilesDeleted)"
    Write-Log "Space Reclaimed: $gbFreed GB"
    Write-Log "Time Taken: $duration"
    Write-Log "==========================="
}

Show-CleanupSummary

# ============================
# FINALIZE
# ============================
Write-Log "=== SYSTEM CLEANUP COMPLETED ==="
