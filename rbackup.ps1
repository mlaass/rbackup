# rbackup.ps1 — PowerShell port of rbackup

# 1. Load the configuration file
$ConfFile = Join-Path $HOME ".rbackup_conf.ps1"
if (Test-Path $ConfFile) {
    . $ConfFile
} else {
    Write-Error "Configuration file $ConfFile not found."
    Write-Error 'Please create it and define $RCLONE_DEST (e.g., $RCLONE_DEST = "gdrive:backups").'
    exit 1
}

# Ensure the destination variable is set
if (-not $RCLONE_DEST) {
    Write-Error "`$RCLONE_DEST is not set in $ConfFile."
    exit 1
}

# 2. Parse subcommand and flags
$Subcmd = ""
$IncludeHidden = $false
$Timeless = $false
$FilterArgs = @()
$ShowHelp = $false

for ($i = 0; $i -lt $args.Count; $i++) {
    switch ($args[$i]) {
        "time"       { $Subcmd = "time" }
        "--all"      { $IncludeHidden = $true }
        "--timeless" { $Timeless = $true }
        { $_ -match '^--include=(.+)$' } {
            $FilterArgs += "--include"
            $FilterArgs += $Matches[1]
        }
        "--include" {
            $i++
            $FilterArgs += "--include"
            $FilterArgs += $args[$i]
        }
        { $_ -match '^--exclude=(.+)$' } {
            $FilterArgs += "--exclude"
            $FilterArgs += $Matches[1]
        }
        "--exclude" {
            $i++
            $FilterArgs += "--exclude"
            $FilterArgs += $args[$i]
        }
        { $_ -eq "--help" -or $_ -eq "-h" } {
            $ShowHelp = $true
        }
    }
}

if ($ShowHelp) {
    @"
Usage: rbackup [SUBCOMMAND] [OPTIONS]

Back up the current directory to the rclone remote configured in ~/.rbackup_conf.ps1.

Subcommands:
  (none)      Date-stamped backup: <YYYY-mm-dd>_<path>
  time        Datetime-stamped backup: <YYYY-mm-dd_HH-MM>_<path>

Options:
  --timeless            No date/time prefix -- always writes to the same folder
  --all                 Include hidden files and directories (e.g. .git, .env)
  --include=GLOB        Only include files matching GLOB (repeatable)
  --exclude=GLOB        Exclude files matching GLOB (repeatable)
  -h, --help            Show this help message

Examples:
  rbackup
  rbackup time
  rbackup --timeless
  rbackup --exclude="*.log" --exclude="build/**"
  rbackup time --all --include="*.py"
"@
    exit 0
}

# 3. Get the current directory
$CurrentDir = (Get-Location).Path

# 4. Flatten the OS path
#    C:\Users\moritz\project -> C_Users_moritz_project
$FlattenedPath = $CurrentDir -replace '^[A-Za-z]:\\', { $_.Value[0] + '_' } -replace '[\\/]', '_'

# 5. Construct the final destination path
if ($Timeless) {
    $FinalDest = "$RCLONE_DEST/$FlattenedPath"
} elseif ($Subcmd -eq "time") {
    $DateStr = Get-Date -Format "yyyy-MM-dd_HH-mm"
    $FinalDest = "$RCLONE_DEST/${DateStr}_${FlattenedPath}"
} else {
    $DateStr = Get-Date -Format "yyyy-MM-dd"
    $FinalDest = "$RCLONE_DEST/${DateStr}_${FlattenedPath}"
}

# 6. Run the rclone command
Write-Host "Backing up: $CurrentDir"
Write-Host "Destination: $FinalDest"
Write-Host "------------------------------------------------"

$RcloneArgs = @("-P", "-v")
if (-not $IncludeHidden) {
    $RcloneArgs += "--exclude"
    $RcloneArgs += ".*"
    $RcloneArgs += "--exclude"
    $RcloneArgs += ".*/**"
}
$RcloneArgs += $FilterArgs

& rclone copy $CurrentDir $FinalDest @RcloneArgs

Write-Host "------------------------------------------------"
Write-Host "Backup complete!"
