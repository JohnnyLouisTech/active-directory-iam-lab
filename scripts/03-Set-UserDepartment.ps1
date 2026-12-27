<#
.SYNOPSIS
    Joiner and mover: gives a user one department's access and removes any other department's.
.DESCRIPTION
    Old department groups are removed before the new one is added, so access does not pile up
    when someone changes jobs. Only works on accounts under _USERS.
.EXAMPLE
    .\03-Set-UserDepartment.ps1 -Identity aabrev -Department HR
.EXAMPLE
    Import-Csv ..\data\department-assignments.sample.csv | .\03-Set-UserDepartment.ps1 -WhatIf
#>
#Requires -Modules ActiveDirectory
[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory, ValueFromPipelineByPropertyName)]
    [string]$Identity,

    [Parameter(Mandatory, ValueFromPipelineByPropertyName)]
    [ValidateSet('HR', 'IT', 'Finance', 'Sales', 'Management')]
    [string]$Department,

    [string]$ConfigPath = (Join-Path $PSScriptRoot '../config/lab.psd1')
)
begin {
    $ErrorActionPreference = 'Stop'
    $config    = Import-PowerShellDataFile -Path $ConfigPath
    $usersRoot = "OU=_USERS,$((Get-ADDomain).DistinguishedName)"
}
process {
    $user = Get-ADUser -Identity $Identity -Properties MemberOf
    if ($user.DistinguishedName -notlike "*,$usersRoot") {
        throw "$Identity is not under _USERS. Admin, service and disabled accounts are out of scope."
    }

    $newGroup = $config.Departments[$Department]
    $targetOU = "OU=$Department,$usersRoot"

    if (-not $PSCmdlet.ShouldProcess($Identity, "Set department to $Department ($newGroup)")) { return }

    foreach ($groupName in $config.Departments.Values) {
        $groupDN = (Get-ADGroup -Identity $groupName).DistinguishedName
        $isMember = $user.MemberOf -contains $groupDN
        if ($groupName -ne $newGroup -and $isMember) {
            Remove-ADGroupMember -Identity $groupName -Members $user.ObjectGUID -Confirm:$false
            Write-Host "$Identity  removed from $groupName"
        }
    }

    $newGroupDN = (Get-ADGroup -Identity $newGroup).DistinguishedName
    if ($user.MemberOf -notcontains $newGroupDN) {
        Add-ADGroupMember -Identity $newGroup -Members $user.ObjectGUID
        Write-Host "$Identity  added to $newGroup"
    }

    Set-ADUser -Identity $user.ObjectGUID -Department $Department
    if ($user.DistinguishedName -notlike "*,$targetOU") {
        Move-ADObject -Identity $user.ObjectGUID -TargetPath $targetOU
        Write-Host "$Identity  moved to _USERS/$Department"
    }
}
