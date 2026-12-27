<#
.SYNOPSIS
    Creates the lab's OU structure. Safe to run more than once.
.EXAMPLE
    .\01-New-OUStructure.ps1 -WhatIf
#>
#Requires -Modules ActiveDirectory
[CmdletBinding(SupportsShouldProcess)]
param(
    [string]$ConfigPath = (Join-Path $PSScriptRoot '../config/lab.psd1')
)
$ErrorActionPreference = 'Stop'

$config = Import-PowerShellDataFile -Path $ConfigPath
$domain = (Get-ADDomain).DistinguishedName

foreach ($path in $config.OUs) {
    # '_USERS/HR' becomes 'OU=HR,OU=_USERS,DC=mylabdomain,DC=com'
    $parts = @($path -split '/')
    [array]::Reverse($parts)
    $dn = (@($parts | ForEach-Object { "OU=$_" }) + $domain) -join ','
    $name, $parent = $dn -split ',', 2

    try {
        $null = Get-ADOrganizationalUnit -Identity $dn
        Write-Host "Exists   $path"
    }
    catch [Microsoft.ActiveDirectory.Management.ADIdentityNotFoundException] {
        if ($PSCmdlet.ShouldProcess($dn, 'Create OU')) {
            New-ADOrganizationalUnit -Name $name.Substring(3) -Path $parent -ProtectedFromAccidentalDeletion $true
            Write-Host "Created  $path"
        }
    }
}
