#Requires -RunAsAdministrator

<#
.SYNOPSIS
Set drive to writable

.PARAMETER DeviceId
DeviceID shown by Get-Drives.ps1
#>

param(
    [Parameter(Mandatory)]
    [uint32]$DeviceId
)

$ErrorActionPreference = "Stop"

Set-Disk -Number $DeviceId -IsReadOnly $false
"[  OK  ] Device $DeviceId is now writable."
