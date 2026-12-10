#Requires -RunAsAdministrator

<#
.SYNOPSIS
Set drive to read-only

.PARAMETER DeviceId
DeviceID shown by Get-Drives.ps1
#>

param(
    [Parameter(Mandatory)]
    [uint32]$DeviceId
)

$ErrorActionPreference = "Stop"

$disk = Get-Disk -Number $DeviceId

if ($disk.IsBoot -or $disk.IsSystem) {
    throw "Refusing to set the Windows disk to read-only."
}

Set-Disk -Number $DeviceId -IsReadOnly $true
"[  OK  ] Device $DeviceId is now read-only."
