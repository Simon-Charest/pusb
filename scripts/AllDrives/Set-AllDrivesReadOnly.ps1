#Requires -RunAsAdministrator

<#
.SYNOPSIS
Set all drives to read-only, connected and future ones (except the Windows drive)
#>

param()

$ErrorActionPreference = "Stop"

# 1. Future USB drives using the usbstor driver, such as USB sticks
# WriteProtect value: 1 = read-only, 0 = writable
$path = "HKLM:\SYSTEM\CurrentControlSet\Control\StorageDevicePolicies"

if (-not (Test-Path $path)) {
    New-Item $path | Out-Null
}

Set-ItemProperty $path -Name WriteProtect -Value 1 -Type DWord

# 2. Future drives never seen by this PC before, including internal and UASP drives
# OfflineAll = offline and read-only, OnlineAll = Windows default
Set-StorageSetting -NewDiskPolicy OfflineAll

# 3. Drives connected now
foreach ($disk in Get-Disk | Sort-Object Number) {
    if ($disk.IsBoot -or $disk.IsSystem) {
        continue
    }

    try {
        # Take the drive offline first, so Windows is not writing to it while it is locked
        # (not supported on some removable drives, such as USB sticks)
        if (-not $disk.IsOffline) {
            try {
                Set-Disk -Number $disk.Number -IsOffline $true
            }

            catch {
                "[ WARN ] Drive $($disk.Number) ($($disk.FriendlyName)) could not be taken offline: $_"
            }
        }

        Set-Disk -Number $disk.Number -IsReadOnly $true
        "[  OK  ] Drive $($disk.Number) ($($disk.FriendlyName)) is now read-only."
    }

    catch {
        "[FAILED] Drive $($disk.Number) ($($disk.FriendlyName)): $_"
    }
}

"[  OK  ] Future drives will be read-only."
