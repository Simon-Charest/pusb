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

---

## Linux (Ubuntu)

`scripts/set-usb-readonly.sh` makes every USB drive read-only as soon as it is plugged in (enclosures, docks, sticks), and stops the desktop from mounting it. Run it once, before plugging in the drives: it survives restarts. The kernel then refuses every write to them (`blockdev --setro`), including mounting, which can replay a journal or clear a "dirty" flag.

This is a software write blocker. For evidence that may go to court, prefer a hardware write blocker on the source, and use this as a second layer.

### Setup (once)

```bash
cd ~/source/psDrive/scripts
chmod +x set-usb-readonly.sh

# ewfacquire (E01 images) and tmux (keeps the acquisition running if SSH drops)
sudo apt install ewf-tools tmux
```

**First time only:** test the lock with a scratch drive you do not care about, never with evidence. After step 1, plug it in, then:

```bash
# Must FAIL with "Operation not permitted" or "read-only" (if it succeeds, it overwrites one sector)
sudo dd if=/dev/zero of=/dev/sdX bs=512 count=1 seek=2048 oflag=direct

# Must fail too (or fall back to read-only)
sudo mount /dev/sdX1 /mnt
```

### 1. Lock USB drives

```bash
# USB drives plugged in from now on are read-only and not mounted automatically.
# Drives already plugged in are not changed: unplug them and plug them back in.
sudo ./set-usb-readonly.sh
```

### 2. Plug in the source drive and check it

Only checks: nothing here writes to the evidence.

```bash
# Find the source (sdX below): it must show RO 1 = read-only (its partitions are locked with it)
lsblk -o NAME,TRAN,RO,SIZE,MODEL,SERIAL

# Must print 1
sudo blockdev --getro /dev/sdX
```

### 3. Plug in the destination drive and unlock it

It arrives locked like any USB drive (sdY below: check with `lsblk` that it is NOT the source).

```bash
sudo blockdev --setrw /dev/sdY
sudo mkdir -p /mnt/dest
sudo mount /dev/sdY1 /mnt/dest
sudo mkdir -p /mnt/dest/case01
```

If the destination is an internal disk instead, skip this step and use a folder on it, such as `~/cases/case01`, in the next steps.

### 4. Acquire

```bash
# An acquisition takes hours. Over SSH, a dropped connection would kill it, so run it inside tmux
tmux new -s acquire

args=(
  -u                                              # unattended: no prompts
  -t /mnt/dest/case01/ev01                        # output path, no extension (.E01, .E02, ...)
  -C "case01"                                     # case number
  -E "EV01"                                       # evidence number
  -e "Your Name"                                  # examiner
  -D "BRAND MODEL SIZE, serial XXXX"              # description
  -N "USB enclosure, udev read-only rule active"  # notes
  -f encase6                                      # E01 version (FTK Imager reads it)
  -c deflate:fast                                 # compression: good speed/size balance
  -d sha256                                       # add SHA-256 (MD5 is always computed)
  -m fixed                                        # media type: fixed disk
  -M physical                                     # whole physical disk, not a partition
  -S 4GiB                                         # size of each .E0x segment
  -l /mnt/dest/case01/ev01.log                    # log: hashes and read errors
  /dev/sdX                                        # source drive (must show RO 1 in lsblk)
)
sudo ewfacquire "${args[@]}"

# To leave tmux with the acquisition still running: Ctrl+B, then D
# To come back: tmux attach -t acquire
```

### 5. Verify

```bash
# The image matches the hashes stored inside it
sudo ewfverify -d sha256 /mnt/dest/case01/ev01.E01

# The source did not change: must match the SHA-256 in ev01.log
sudo sha256sum /dev/sdX

# Show the case details and hashes stored in the image
ewfinfo /mnt/dest/case01/ev01.E01
```

### 6. Unmount the destination and unplug both drives

```bash
sync
sudo umount /mnt/dest
```

### 7. Unlock USB drives (optional)

Only if USB drives should behave normally again. Drives still plugged in stay as they are until unplugged.

```bash
sudo ./set-usb-readonly.sh --undo
```

---

## Technologies
- [Windows PowerShell](https://learn.microsoft.com/powershell/)
- [Windows Storage module](https://learn.microsoft.com/powershell/module/storage/): `Get-Disk`, `Get-Partition`, `Get-Volume`, `Set-Disk`
- Windows Registry: `StorageDevicePolicies`
- Windows new disk policy (SAN policy): `Set-StorageSetting -NewDiskPolicy`

## Acknowledgements
- Simon Charest, Founder and CEO @ [SLCTI](https://www.slcti.ca/)
- [Microsoft](https://learn.microsoft.com/) for the PowerShell documentation
- [Claude Code](https://claude.com/claude-code) by Anthropic for help translating the project from Python to PowerShell
