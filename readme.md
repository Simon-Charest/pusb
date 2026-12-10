# PowerShell USB (PUSB)

A small set of PowerShell scripts to list the drives on a Windows PC and make them read-only or writable. You can change a single drive, or all USB drives at once, to protect files from accidental changes or deletion. There is nothing to install.

For use with [Exterro FTK Imager](https://www.exterro.com/digital-forensics-software/ftk-imager).

## Setup

```powershell
mkdir C:\source
cd C:\source
git clone https://github.com/Simon-Charest/pusb.git
cd C:\source\pusb
```

## Run

```powershell
# Run this once, if Windows blocks any of the scripts
Set-ExecutionPolicy -Scope CurrentUser RemoteSigned

# List all drives, including internal ones
.\Get-Drives.ps1

# Requirement: Windows PowerShell -> Run As Administrator
Start-Process powershell -Verb RunAs

# Set any drive to read-only, including internal ones (except the Windows drive)
.\Set-DriveReadOnly.ps1 DeviceID

# Set any drive to writable, including internal ones
.\Set-DriveWritable.ps1 DeviceID

# Set all USB drives to read-only (replug connected drives)
.\Set-AllUsbDrivesReadOnly.ps1

# Set all USB drives to writable (replug connected drives; does not undo Set-DriveReadOnly.ps1)
.\Set-AllUsbDrivesWritable.ps1

# For help on any script
Get-Help .\SCRIPT.ps1 -Full
```

## Technologies
- [Windows PowerShell 5.1](https://learn.microsoft.com/powershell/)
- [Windows Storage module](https://learn.microsoft.com/powershell/module/storage/): `Get-Disk`, `Get-Partition`, `Get-Volume`, `Set-Disk`
- Windows Registry: `StorageDevicePolicies`

## Acknowledgements
- Simon Charest, Founder and CEO @ [SLCTI](https://www.slcti.ca/)
- [Microsoft](https://learn.microsoft.com/) for the PowerShell documentation
- [Claude Code](https://claude.com/claude-code) by Anthropic for help translating the project from Python to PowerShell
