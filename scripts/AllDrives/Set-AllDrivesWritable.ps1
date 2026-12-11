#Requires -RunAsAdministrator

<#
.SYNOPSIS
Set all drives to writable, connected and future ones (except the Windows drive)
#>

param()

$ErrorActionPreference = "Stop"

# 1. Future USB drives using the usbstor driver, such as USB sticks
# WriteProtect value: 1 = read-only, 0 = writable
$path = "HKLM:\SYSTEM\CurrentControlSet\Control\StorageDevicePolicies"

if (-not (Test-Path $path)) {
    New-Item $path | Out-Null
}

Set-ItemProperty $path -Name WriteProtect -Value 0 -Type DWord

# 2. Future drives never seen by this PC before, including internal and UASP drives
# OfflineAll = offline and read-only, OnlineAll = Windows default
Set-StorageSetting -NewDiskPolicy OnlineAll

# 3. Drives connected now
foreach ($disk in Get-Disk | Sort-Object Number) {
    if ($disk.IsBoot -or $disk.IsSystem) {
        continue
    }

    try {
        Set-Disk -Number $disk.Number -IsReadOnly $false

        if ($disk.IsOffline) {
            Set-Disk -Number $disk.Number -IsOffline $false
        }

        "[  OK  ] Drive $($disk.Number) ($($disk.FriendlyName)) is now writable."
    }

    catch {
        "[FAILED] Drive $($disk.Number) ($($disk.FriendlyName)): $_"
    }
}

"[  OK  ] Future drives will be writable."
