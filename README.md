# psDrive: PowerShell Drive solution

A small set of PowerShell scripts to list the drives on a Windows PC and make them read-only or writable. You can change a single drive, or all USB drives at once, to protect files from accidental changes or deletion. There is nothing to install.

For use with [Exterro FTK Imager](https://www.exterro.com/digital-forensics-software/ftk-imager).

## Setup

```powershell
mkdir C:\source
cd C:\source
git clone https://github.com/Simon-Charest/psDrive.git
cd C:\source\psDrive
```

## Upgrade PowerShell (optional)
```powershell
# Install
winget install --id Microsoft.PowerShell --source winget

# Upgrade
winget upgrade --id Microsoft.PowerShell

# Start
pwsh
```

## Run

```powershell
# Run this once, if Windows blocks any of the scripts
Set-ExecutionPolicy -Scope CurrentUser RemoteSigned

# Requirement for Set-* and Restart-* scripts: PowerShell -> Run As Administrator (choose one)
Start-Process pwsh -Verb RunAs # PowerShell >= 6.0 (2018-01)
Start-Process powershell -Verb RunAs # Windows PowerShell [1.0 (2006) - 5.1 (2016)]

# In the new window
cd C:\source\psDrive\scripts

# List all drives, and whether they are read-only or writable (does not write to them)
.\Get-Drives.ps1

# For help on any script
Get-Help .\FOLDER\SCRIPT.ps1 -Full
```

### One drive at a time (`SingleDrive`)
Works on any drive, including internal ones.

```powershell
# Set a drive to read-only (except the Windows drive)
.\SingleDrive\Set-DriveReadOnly.ps1 DriveID

# Set a drive to writable
.\SingleDrive\Set-DriveWritable.ps1 DriveID

# Restart a drive remotely, similar to unplugging it and plugging it back in (except the Windows drive)
.\SingleDrive\Restart-Drive.ps1 DriveID
```

### All drives at once (`AllDrives`)
Applies to connected drives and future ones, except the Windows drive. Read-only drives are also taken offline, which FTK Imager can still read as a physical drive.

Future drives are covered when this PC has never seen them before. A drive seen before comes back as it was last time: check `Get-Drives.ps1` and run the script again if needed.

```powershell
# Set all drives to read-only
.\AllDrives\Set-AllDrivesReadOnly.ps1

# Set all drives to writable (also undoes Set-DriveReadOnly.ps1)
.\AllDrives\Set-AllDrivesWritable.ps1
```

### `SingleDrive` or `AllDrives`?
For drives connected now, `AllDrives` is mostly a loop: it runs the same Windows command as `SingleDrive` (`Set-Disk -IsReadOnly`) on every drive except the Windows drive. It also covers future drives, which `SingleDrive` does not.

| | `SingleDrive` | `AllDrives` |
|---|---|---|
| Lock or unlock connected drives (`Set-Disk -IsReadOnly`) | One drive | Every drive (the loop) |
| Take offline before locking | **No** | Yes |
| Bring back online when unlocking | **No** | Yes |
| Future USB sticks (registry: `StorageDevicePolicies`) | No | Yes |
| Future drives this PC has never seen (new disk policy) | No | Yes |
| Restart a drive | `Restart-Drive.ps1` | No |

**Warning:** `Set-DriveReadOnly.ps1` does not take the drive offline first, so Windows may still be writing to it when it gets locked, which can corrupt its file system. Close all files and programs using the drive before locking it.

## Linux (Ubuntu)

`scripts/set-usb-readonly.sh` makes every USB drive read-only as soon as it is plugged in (enclosures, docks, sticks), and stops the desktop from mounting it. Run it once, before plugging in the drives: it survives restarts. The kernel then refuses every write to them (`blockdev --setro`), including mounting, which can replay a journal or clear a "dirty" flag.

This is a software write blocker. For evidence that may go to court, prefer a hardware write blocker on the source, and use this as a second layer.

```bash
cd psDrive/scripts
chmod +x set-usb-readonly.sh

# Lock USB drives plugged in from now on (drives already plugged in: unplug them and plug them back in)
sudo ./set-usb-readonly.sh

# Check after plugging in a drive: RO 1 = read-only (its partitions are locked with it)
lsblk -o NAME,TRAN,RO,SIZE,MODEL,SERIAL

# Unlock one drive, such as a copy destination (until it is unplugged)
sudo blockdev --setrw /dev/sdX

# Undo: back to the Linux default
sudo ./set-usb-readonly.sh --undo
```

## Technologies
- [Windows PowerShell](https://learn.microsoft.com/powershell/)
- [Windows Storage module](https://learn.microsoft.com/powershell/module/storage/): `Get-Disk`, `Get-Partition`, `Get-Volume`, `Set-Disk`
- Windows Registry: `StorageDevicePolicies`
- Windows new disk policy (SAN policy): `Set-StorageSetting -NewDiskPolicy`

## Acknowledgements
- Simon Charest, Founder and CEO @ [SLCTI](https://www.slcti.ca/)
- [Microsoft](https://learn.microsoft.com/) for the PowerShell documentation
- [Claude Code](https://claude.com/claude-code) by Anthropic for help translating the project from Python to PowerShell
