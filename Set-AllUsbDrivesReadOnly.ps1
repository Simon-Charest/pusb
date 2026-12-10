#Requires -RunAsAdministrator

<#
.SYNOPSIS
Set all removable USB drives to read-only
#>

$ErrorActionPreference = "Stop"
$path = "HKLM:\SYSTEM\CurrentControlSet\Control\StorageDevicePolicies"

# Create the key if it does not exist
if (-not (Test-Path $path)) {
    New-Item $path | Out-Null
}

# Set the WriteProtect value: 1 = read-only, 0 = writable
Set-ItemProperty $path -Name WriteProtect -Value 1 -Type DWord
"[  OK  ] All USB drives are now read-only."
