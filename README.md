# RBackup Path Backup

A lightweight command-line utility to back up any directory to any remote storage supported by `rclone` (Google Drive, S3, Backblaze B2, SFTP, and more).

When run, the script creates a timestamped folder on your remote, flattening the local OS path so you always know exactly where the backup came from.

For example, backing up `/home/user/projects/website` on March 17, 2026, will create:
`gdrive:rbackups/2026-03-17_home_user_projects_website/`

On Windows, backing up `C:\Users\moritz\projects\website` creates:
`gdrive:rbackups/2026-03-17_C_Users_moritz_projects_website/`

With `rbackup time`, the folder includes the hour and minute:
`gdrive:rbackups/2026-03-17_14-05_home_user_projects_website/`

> **Note:** The examples below use Google Drive as the remote (`gdrive`), but any rclone-supported remote works — just substitute the remote name and adjust the destination path accordingly.

## Prerequisites

You need to have `rclone` installed on your system.
* **macOS:** `brew install rclone`
* **Linux:** `sudo apt install rclone` (or use your package manager)
* **Windows:** `winget install Rclone.Rclone`

## Step 1: Configure an rclone Remote

Before using the script, you need to configure at least one rclone remote. The example below uses Google Drive, but the process is similar for any provider — run `rclone config` and follow the prompts for your chosen storage type.

1. Open your terminal and run:
   ```bash
   rclone config
   ```
2. Type `n` to create a **New remote**.
3. Name the remote (e.g. **`gdrive`** for Google Drive). This name is what you'll use in `.rbackup_conf`.
4. For the storage type, select your provider from the list. For Google Drive, type the corresponding number or simply type `drive`.
5. Leave **Client ID** and **Client Secret** blank by just pressing `Enter` for both.
6. For **Scope**, choose `1` (Full access to all files).
7. Leave **Service Account Credentials** blank (`Enter`).
8. For **Edit advanced config**, type `n`.
9. For **Use auto config**, type `y`. This will open your web browser. Log in to your Google account and grant rclone permission to access your Drive.
10. For **Configure this as a Shared Drive**, type `n` (unless you are specifically backing up to a Team/Shared Drive).
11. Type `y` to confirm the configuration, then `q` to quit.

## Step 2: Set Up the Configuration Dotfile

The script looks for a configuration file in your home directory to know where to send the backups.

### Linux / macOS (bash)

1. Create a file named `.rbackup_conf` in your home folder:
   ```bash
   nano ~/.rbackup_conf
   ```
2. Add the following line, using the name of your rclone remote and the desired root folder:
   ```bash
   RCLONE_DEST="gdrive:rbackups"
   ```
   Replace `gdrive` with your remote's name and `rbackups` with your preferred destination folder.
3. Save and exit.

### Windows (PowerShell)

The Windows installer creates this file for you automatically. If you need to edit it:
```powershell
notepad "$HOME\.rbackup_conf.ps1"
```
It should contain:
```powershell
$RCLONE_DEST = "gdrive:rbackups"
```

## Step 3: Install the Script

### Linux / macOS

1. Make the script executable:
   ```bash
   chmod +x rbackup
   ```
2. Copy it to a directory in your PATH (requires sudo):
   ```bash
   sudo cp rbackup /usr/local/bin/
   ```

### Windows

Run the PowerShell installer from the repo directory:
```powershell
.\install_win.ps1
```

This will:
- Install `rbackup.ps1` to `~/.rbackup/`
- Create a `rbackup.cmd` shim so the command works from both PowerShell and CMD
- Add `~/.rbackup/` to your user PATH
- Create a config template at `~/.rbackup_conf.ps1`

Restart your terminal after installing.

## Usage

Simply navigate to any directory you want to back up and run the command:

```bash
cd /path/to/my/important/folder
rbackup
```

The script will output its progress in the terminal and let you know when the backup is complete.

### Timed backup

To include the current hour and minute in the destination folder name, use the `time` subcommand:

```bash
rbackup time
```

This is useful when you want multiple distinct backups of the same directory within a single day.

### Timeless backup

To back up without any date or time prefix — always writing to the same destination folder — use the `--timeless` flag:

```bash
rbackup --timeless
```

This creates: `gdrive:rbackups/home_user_projects_website/`

Re-running it will sync only changed or new files into that same folder, making it useful as a persistent "latest snapshot".

### Filtering with --include and --exclude

You can pass glob patterns to narrow what gets backed up. Both flags can be used multiple times and accept any glob pattern supported by rclone:

```bash
rbackup --include="*.py" --include="*.md"
rbackup --exclude="*.log" --exclude="build/**"
rbackup time --include="src/**" --exclude="*.tmp"
```

User-provided filters are applied **after** the default hidden-file exclusion. If you need to include hidden files alongside custom filters, combine with `--all`:

```bash
rbackup --all --include="*.py"
```

### Hidden files and directories

By default, hidden files and directories (those starting with `.`, e.g. `.git`, `.env`) are **excluded** from the backup. To include them, pass the `--all` flag:

```bash
rbackup --all
rbackup time --all
```

### How it handles duplicates
Because `rclone copy` is used, running the script multiple times on the same day in the same folder is completely safe. It will only upload files that have changed or been added since the last run that day.
