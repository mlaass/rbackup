# install.ps1 — Install rbackup for the current user on Windows 10

$ErrorActionPreference = "Stop"

$InstallDir = Join-Path $HOME ".rbackup"
$ScriptSrc = Join-Path $PSScriptRoot "rbackup.ps1"
$ScriptDest = Join-Path $InstallDir "rbackup.ps1"
$ConfFile = Join-Path $HOME ".rbackup_conf.ps1"
$ShimDest = Join-Path $InstallDir "rbackup.cmd"

# 1. Create install directory
if (-not (Test-Path $InstallDir)) {
    New-Item -ItemType Directory -Path $InstallDir | Out-Null
    Write-Host "Created $InstallDir"
}

# 2. Copy script
Copy-Item -Path $ScriptSrc -Destination $ScriptDest -Force
Write-Host "Installed rbackup.ps1 -> $ScriptDest"

# 3. Create a cmd shim so "rbackup" works from cmd and powershell
@"
@echo off
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0rbackup.ps1" %*
"@ | Set-Content -Path $ShimDest -Encoding ASCII
Write-Host "Created shim -> $ShimDest"

# 4. Add to user PATH if not already there
$UserPath = [Environment]::GetEnvironmentVariable("Path", "User")
if ($UserPath -notlike "*$InstallDir*") {
    [Environment]::SetEnvironmentVariable("Path", "$UserPath;$InstallDir", "User")
    Write-Host "Added $InstallDir to user PATH (restart your terminal to pick it up)"
} else {
    Write-Host "$InstallDir is already on PATH"
}

# 5. Create config template if it doesn't exist
if (-not (Test-Path $ConfFile)) {
    @'
# rbackup configuration
# Set your rclone remote destination here.
# Run "rclone listremotes" to see available remotes.
$RCLONE_DEST = "gdrive:backups"
'@ | Set-Content -Path $ConfFile -Encoding UTF8
    Write-Host "Created config template -> $ConfFile"
    Write-Host "  ** Edit $ConfFile to set your rclone destination **"
} else {
    Write-Host "Config already exists at $ConfFile"
}

# 6. Check for rclone
if (-not (Get-Command rclone -ErrorAction SilentlyContinue)) {
    Write-Host ""
    Write-Host "WARNING: rclone is not installed or not on PATH."
    Write-Host "  Install it from https://rclone.org/downloads/"
    Write-Host "  or run: winget install Rclone.Rclone"
}

Write-Host ""
Write-Host "Done! Restart your terminal, then run: rbackup --help"
