<#
.SYNOPSIS
List drives and whether they are read-only or writable, without writing to them
#>

param()

# All drives setting, changed by Set-AllDrivesReadOnly.ps1 / Set-AllDrivesWritable.ps1
# WriteProtect value: 1 = read-only, 0 or missing = writable (future USB sticks)
$path = "HKLM:\SYSTEM\CurrentControlSet\Control\StorageDevicePolicies"
$isUsbReadOnly = (Get-ItemProperty $path -ErrorAction SilentlyContinue).WriteProtect -eq 1

# OfflineAll = offline and read-only (future drives never seen by this PC before)
$isNewDiskReadOnly = (Get-StorageSetting).NewDiskPolicy -eq "OfflineAll"

$isPolicyReadOnly = $isUsbReadOnly -and $isNewDiskReadOnly
$setting = if ($isPolicyReadOnly) { "Read-only" } elseif ($isUsbReadOnly -or $isNewDiskReadOnly) { "Partly read-only" } else { "Writable" }
"All drives setting: $setting (applies to future drives)"
"-----"

foreach ($disk in Get-Disk | Sort-Object Number) {
    $volumes = @(Get-Partition -DiskNumber $disk.Number -ErrorAction SilentlyContinue |
        Where-Object DriveLetter | Get-Volume)

    if ($volumes) {
        $totalSize = ($volumes | Measure-Object Size -Sum).Sum
        $totalUsed = $totalSize - ($volumes | Measure-Object SizeRemaining -Sum).Sum
    }

    # Fallback for partitionless / unformatted / damaged disks
    else {
        $totalSize = $disk.Size
        $totalUsed = 0
    }

    # Display
    $usedGb = [math]::Round($totalUsed / 1GB, 2)
    $totalGb = [math]::Round($totalSize / 1GB, 2)
    $usedPercentage = if ($totalSize) { [math]::Round($totalUsed / $totalSize * 100, 2) } else { 0 }

    "DriveID: $($disk.Number)"
    "Model: $($disk.FriendlyName)"
    "InterfaceType: $($disk.BusType)"
    "Size (Used / Total): $usedGb / $totalGb GB ($usedPercentage%)"
    "Read-only: $(if ($disk.IsReadOnly) { "Yes" } else { "No" })"
    "Offline: $(if ($disk.IsOffline) { "Yes" } else { "No" })"

    if ($isPolicyReadOnly -and -not $disk.IsReadOnly -and -not ($disk.IsBoot -or $disk.IsSystem)) {
        "Note: Connected before the setting: run Set-AllDrivesReadOnly.ps1 again to make it read-only"
    }

    if (-not $volumes) {
        "- Drive Letters: None (Unformatted / Offline / Damaged)"
    }

    foreach ($volume in $volumes) {
        "- Drive Letter: $($volume.DriveLetter):"
        "- File System: $($volume.FileSystem)"
        "- Volume Name: $($volume.FileSystemLabel)"
    }

    "-----"
}
