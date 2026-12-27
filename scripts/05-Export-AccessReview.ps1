<#
.SYNOPSIS
    Access review: lists who is in each lab group and flags what needs a decision.
.DESCRIPTION
    Read-only. Flags disabled accounts that still have access, members outside the matching
    department OU, department users missing their group, and everyone in GG_IAM_Admins.
.EXAMPLE
    .\05-Export-AccessReview.ps1 -OutputPath .\access-review.csv
#>
#Requires -Modules ActiveDirectory
[CmdletBinding()]
param(
    [string]$OutputPath = '.\access-review.csv',
    [string]$ConfigPath = (Join-Path $PSScriptRoot '../config/lab.psd1')
)
$ErrorActionPreference = 'Stop'

$config    = Import-PowerShellDataFile -Path $ConfigPath
$usersRoot = "OU=_USERS,$((Get-ADDomain).DistinguishedName)"

function New-ReviewRow($Group, $User, $Finding) {
    [pscustomobject]@{
        Group     = $Group
        User      = $User.SamAccountName
        Enabled   = $User.Enabled
        LastLogon = $User.LastLogonDate
        OU        = ($User.DistinguishedName -split ',', 2)[1]
        Finding   = $Finding
    }
}

$rows = foreach ($group in $config.Groups.Name) {
    $department = $config.Departments.Keys | Where-Object { $config.Departments[$_] -eq $group }

    $members = @(Get-ADGroupMember -Identity $group -Recursive |
        Where-Object objectClass -eq 'user' |
        ForEach-Object { Get-ADUser -Identity $_.SamAccountName -Properties LastLogonDate })

    foreach ($user in $members) {
        $finding = if (-not $user.Enabled) { 'Disabled account still has access' }
        elseif (-not $department) { 'Privileged group: confirm still needed' }
        elseif ($user.DistinguishedName -notlike "*,OU=$department,$usersRoot") { "Not in the $department OU" }
        else { '' }
        New-ReviewRow $group $user $finding
    }

    if ($department) {
        Get-ADUser -Filter * -SearchBase "OU=$department,$usersRoot" -Properties LastLogonDate |
            Where-Object { $_.Enabled -and $_.SamAccountName -notin $members.SamAccountName } |
            ForEach-Object { New-ReviewRow $group $_ "In the $department OU but missing the group" }
    }
}

$rows | Export-Csv -Path $OutputPath -NoTypeInformation
$flagged = @($rows | Where-Object Finding).Count
Write-Host "$(@($rows).Count) row(s) written to $OutputPath, $flagged need a decision"
