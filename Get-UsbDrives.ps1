<#
.SYNOPSIS
List USB drives and their parent USB device
#>

param()

foreach ($disk in Get-CimInstance Win32_DiskDrive | Sort-Object Index) {
    $parent = (Get-PnpDeviceProperty -InstanceId $disk.PNPDeviceID -KeyName DEVPKEY_Device_Parent).Data

    # InterfaceType is not reliable: some USB enclosures are reported as SCSI
    if ($parent -notlike "USB\VID_*") {
        continue
    }

    "DeviceID: $($disk.Index)"
    "Model: $($disk.Model)"
    "Parent: $parent"
    "-----"
}
