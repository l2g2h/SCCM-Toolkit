function Get-CmMigrationLimit {
    <#
    .SYNOPSIS
    Returns one of the pack's limits, so every limit is set in exactly one place.

    .DESCRIPTION
    SyncDays:  a co-managed device that has not synced with Intune for more than this many days is reported.
    StaleDays: an enabled Windows device object in Microsoft Entra ID with no sign-in for more than this many
               days is reported as stale.
    Both are this pack's defaults, not Microsoft limits. To change one, change the number here.

    .PARAMETER Name
    SyncDays or StaleDays.

    .OUTPUTS
    The limit, in days.
    #>
    [CmdletBinding()]
    [OutputType([int])]
    param(
        [Parameter(Mandatory)]
        [ValidateSet('SyncDays', 'StaleDays')]
        [string] $Name
    )
    $limits = @{ SyncDays = 21; StaleDays = 90 }
    return [int]$limits[$Name]
}
