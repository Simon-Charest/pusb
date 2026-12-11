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

# List all drives, including internal ones
.\Get-Drives.ps1

# Requirement: PowerShell -> Run As Administrator (choose one)
Start-Process pwsh -Verb RunAs # PowerShell >= 6.0 (2018-01)
Start-Process powershell -Verb RunAs # Windows PowerShell [1.0 (2006) - 5.1 (2016)]

# In the new window
cd C:\source\pusb

# Set all USB drives to read-only (replug connected drives)
.\Set-AllUsbDrivesReadOnly.ps1

# Set all USB drives to writable (replug connected drives; does not undo Set-DriveReadOnly.ps1)
.\Set-AllUsbDrivesWritable.ps1

# Show whether USB drives are read-only or writable
.\Get-AllUsbDrivesStatus.ps1

# List USB drives only
.\Get-UsbDrives.ps1

# Restart a USB drive, similar to replugging it
.\Restart-UsbDrive.ps1 DeviceID

# Set any drive to read-only, including internal ones (except the Windows drive)
.\Set-DriveReadOnly.ps1 DeviceID

# Set any drive to writable, including internal ones
.\Set-DriveWritable.ps1 DeviceID

# For help on any script
Get-Help .\SCRIPT.ps1 -Full
```

## Technologies
- [Windows PowerShell](https://learn.microsoft.com/powershell/)
- [Windows Storage module](https://learn.microsoft.com/powershell/module/storage/): `Get-Disk`, `Get-Partition`, `Get-Volume`, `Set-Disk`
- Windows Registry: `StorageDevicePolicies`

## Acknowledgements
- Simon Charest, Founder and CEO @ [SLCTI](https://www.slcti.ca/)
- [Microsoft](https://learn.microsoft.com/) for the PowerShell documentation
- [Claude Code](https://claude.com/claude-code) by Anthropic for help translating the project from Python to PowerShell
