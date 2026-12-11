#Requires -RunAsAdministrator

<#
.SYNOPSIS
Set drive to read-only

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
    throw "Refusing to set the Windows disk to read-only."
}

Set-Disk -Number $DriveId -IsReadOnly $true
"[  OK  ] Drive $DriveId is now read-only."
