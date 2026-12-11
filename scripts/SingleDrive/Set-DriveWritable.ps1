#Requires -RunAsAdministrator

<#
.SYNOPSIS
Set drive to writable

.PARAMETER DriveId
DriveID shown by Get-Drives.ps1
#>

param(
    [Parameter(Mandatory)]
    [uint32]$DriveId
)

$ErrorActionPreference = "Stop"

Set-Disk -Number $DriveId -IsReadOnly $false
"[  OK  ] Drive $DriveId is now writable."
