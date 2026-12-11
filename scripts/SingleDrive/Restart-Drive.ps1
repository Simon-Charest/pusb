#Requires -RunAsAdministrator

<#
.SYNOPSIS
Restart a drive, similar to unplugging it and plugging it back in (except the Windows drive)

.PARAMETER DriveId
DriveID shown by Get-Drives.ps1
#>

param(
    [Parameter(Mandatory)]
    [uint32]$DriveId
)

$ErrorActionPreference = "Stop"

$disk = Get-Disk -Number $DriveId

if ($disk.IsBoot -or $disk.IsSystem) {
    throw "Refusing to restart the Windows drive."
}

$pnpId = (Get-CimInstance Win32_DiskDrive -Filter "Index = $DriveId").PNPDeviceID
$parent = (Get-PnpDeviceProperty -InstanceId $pnpId -KeyName DEVPKEY_Device_Parent).Data

# USB drive: restart its USB device, closest to a replug (also applies the setting for USB sticks)
# Other drive: restart only the drive, never its controller, which may also hold the Windows drive
$device = if ($parent -like "USB\VID_*") { $parent } else { $pnpId }

pnputil /restart-device $device

# 3010 = the drive is still in use and Windows wants a reboot
if ($LASTEXITCODE -eq 3010) {
    throw "Drive $DriveId was not restarted: it is still in use. Close any program using it and try again."
}

if ($LASTEXITCODE -ne 0) {
    throw "Drive $DriveId was not restarted (pnputil error $LASTEXITCODE)."
}

"[  OK  ] Drive $DriveId ($($disk.FriendlyName)) was restarted."
