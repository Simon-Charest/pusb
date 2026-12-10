<#
.SYNOPSIS
List drives
#>

param()

function Test-VolumeReadOnly {
    param([char]$DriveLetter)

    $directory = "${DriveLetter}:\.__writetest__$(New-Guid)"

    try {
        New-Item $directory -ItemType Directory -ErrorAction Stop | Out-Null
        Remove-Item $directory -ErrorAction Stop
        return $false
    }

    # Any filesystem-level failure = treat as read-only
    catch {
        return $true
    }
}

foreach ($disk in Get-Disk | Sort-Object Number) {
    $volumes = @(Get-Partition -DiskNumber $disk.Number -ErrorAction SilentlyContinue |
        Where-Object DriveLetter | Get-Volume)

    if ($volumes) {
        $totalSize = ($volumes | Measure-Object Size -Sum).Sum
        $totalUsed = $totalSize - ($volumes | Measure-Object SizeRemaining -Sum).Sum
    }

    # Fallback for partitionless / unformatted disks
    else {
        $totalSize = $disk.Size
        $totalUsed = 0
    }

    if ($totalSize -eq 0) {
        continue
    }

    # Display
    $usedGb = [math]::Round($totalUsed / 1GB, 2)
    $totalGb = [math]::Round($totalSize / 1GB, 2)
    $usedPercentage = [math]::Round($totalUsed / $totalSize * 100, 2)

    "DeviceID: $($disk.Number)"
    "Model: $($disk.FriendlyName)"
    "InterfaceType: $($disk.BusType)"
    "Size (Used / Total): $usedGb / $totalGb GB ($usedPercentage%)"

    if (-not $volumes) {
        "- Partitions: None (Unformatted / Offline)"
    }

    foreach ($volume in $volumes) {
        "- Drive Letter: $($volume.DriveLetter):"
        "- File System: $($volume.FileSystem)"
        "- Volume Name: $($volume.FileSystemLabel)"
        "- Read-only: $(if (Test-VolumeReadOnly $volume.DriveLetter) { "Yes" } else { "No" })"
    }

    "-----"
}
