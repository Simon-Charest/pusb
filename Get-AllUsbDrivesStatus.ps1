<#
.SYNOPSIS
Show whether USB drives are read-only or writable
#>

param()

# WriteProtect value: 1 = read-only, 0 or missing = writable
$path = "HKLM:\SYSTEM\CurrentControlSet\Control\StorageDevicePolicies"
$isPolicyReadOnly = (Get-ItemProperty $path -ErrorAction SilentlyContinue).WriteProtect -eq 1
"Newly connected USB drives: $(if ($isPolicyReadOnly) { "Read-only" } else { "Writable" })"
"-----"

$disks = @(Get-Disk | Where-Object BusType -eq "USB" | Sort-Object Number)

if (-not $disks) {
    "No USB drives connected."
}

foreach ($disk in $disks) {
    "DeviceID: $($disk.Number)"
    "Model: $($disk.FriendlyName)"
    "Status: $(if ($disk.IsReadOnly) { "Read-only" } else { "Writable" })"

    # The policy only applies to drives connected after it was set
    if ($isPolicyReadOnly -and -not $disk.IsReadOnly) {
        "Note: Replug the drive to make it read-only"
    }

    "-----"
}
