#Requires -RunAsAdministrator

<#
.SYNOPSIS
Restart the USB device of a drive, similar to unplugging it and plugging it back in

.PARAMETER DeviceId
DeviceID shown by Get-UsbDrives.ps1
#>

param(
    [Parameter(Mandatory)]
    [uint32]$DeviceId
)

$ErrorActionPreference = "Stop"

$disk = Get-CimInstance Win32_DiskDrive -Filter "Index = $DeviceId"

if (-not $disk) {
    throw "Device $DeviceId was not found."
}

$parent = (Get-PnpDeviceProperty -InstanceId $disk.PNPDeviceID -KeyName DEVPKEY_Device_Parent).Data

# Never restart an internal drive or its controller
if ($parent -notlike "USB\VID_*") {
    throw "Device $DeviceId ($($disk.Model)) is not a USB drive."
}

pnputil /restart-device $parent

# 3010 = the device is still in use and Windows wants a reboot
if ($LASTEXITCODE -eq 3010) {
    throw "Device $DeviceId was not restarted: it is still in use. Close any program using it and try again."
}

if ($LASTEXITCODE -ne 0) {
    throw "Device $DeviceId was not restarted (pnputil error $LASTEXITCODE)."
}

"[  OK  ] Device $DeviceId ($($disk.Model)) was restarted."
