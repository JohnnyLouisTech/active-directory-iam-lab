<#
.SYNOPSIS
    Leaver: disables an account, removes its group access and moves it to _DISABLED_USERS.
.DESCRIPTION
    The account is kept, not deleted. Removed groups are written to a CSV first, so there is a
    record and the change can be undone.
.EXAMPLE
    .\04-Disable-Leaver.ps1 -Identity aabrev -Reference TICKET-101
#>
#Requires -Modules ActiveDirectory
[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory)][string]$Identity,
    [Parameter(Mandatory)][string]$Reference,
    [string]$LogPath = (Join-Path $PSScriptRoot '../logs/leavers.csv')
)
$ErrorActionPreference = 'Stop'

$domain = (Get-ADDomain).DistinguishedName
$user   = Get-ADUser -Identity $Identity -Properties MemberOf
if ($user.DistinguishedName -notlike "*,OU=_USERS,$domain") {
    throw "$Identity is not under _USERS. Admin, service and disabled accounts are out of scope."
}

if ($PSCmdlet.ShouldProcess($Identity, 'Disable, remove group access and move to _DISABLED_USERS')) {
    Disable-ADAccount -Identity $user.ObjectGUID

    $null = New-Item -ItemType Directory -Path (Split-Path $LogPath) -Force
    [pscustomobject]@{
        Date      = Get-Date -Format 's'
        User      = $user.SamAccountName
        Reference = $Reference
        FromOU    = ($user.DistinguishedName -split ',', 2)[1]
        Groups    = $user.MemberOf -join ';'
    } | Export-Csv -Path $LogPath -Append -NoTypeInformation

    # MemberOf does not list the primary group (Domain Users), so that one stays.
    foreach ($groupDN in $user.MemberOf) {
        Remove-ADGroupMember -Identity $groupDN -Members $user.ObjectGUID -Confirm:$false
    }

    Set-ADUser -Identity $user.ObjectGUID -Description "Disabled $(Get-Date -Format 'yyyy-MM-dd') - $Reference"
    Move-ADObject -Identity $user.ObjectGUID -TargetPath "OU=_DISABLED_USERS,$domain"
    Write-Host "$Identity  disabled, $(@($user.MemberOf).Count) group(s) removed, moved to _DISABLED_USERS"
}
