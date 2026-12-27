<#
.SYNOPSIS
    Creates the global security groups in _GROUPS/Security_Groups. Safe to run more than once.
.EXAMPLE
    .\02-New-SecurityGroups.ps1 -WhatIf
#>
#Requires -Modules ActiveDirectory
[CmdletBinding(SupportsShouldProcess)]
param(
    [string]$ConfigPath = (Join-Path $PSScriptRoot '../config/lab.psd1')
)
$ErrorActionPreference = 'Stop'

$config = Import-PowerShellDataFile -Path $ConfigPath
$target = "OU=Security_Groups,OU=_GROUPS,$((Get-ADDomain).DistinguishedName)"

foreach ($group in $config.Groups) {
    try {
        $null = Get-ADGroup -Identity $group.Name
        Write-Host "Exists   $($group.Name)"
    }
    catch [Microsoft.ActiveDirectory.Management.ADIdentityNotFoundException] {
        if ($PSCmdlet.ShouldProcess($group.Name, 'Create global security group')) {
            New-ADGroup -Name $group.Name -SamAccountName $group.Name -GroupScope Global `
                -GroupCategory Security -Description $group.Description -Path $target
            Write-Host "Created  $($group.Name)"
        }
    }
}
