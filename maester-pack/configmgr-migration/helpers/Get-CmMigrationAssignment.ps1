function Get-CmMigrationAssignment {
    <#
    .SYNOPSIS
    Says whether an Intune object is assigned to anyone, and to whom in plain words.

    .DESCRIPTION
    The pack's rule, decided by the maintainer: an object counts as ASSIGNED when it has at least one include
    assignment, that is to All users, All devices, or a group. An object whose only assignments are exclusion
    groups is not assigned.

    The four kinds are the ones Intune itself uses (the @odata.type of each assignment's target).

    .PARAMETER InputObject
    An Intune object read with its assignments expanded ($expand=assignments).

    .OUTPUTS
    One object: Assigned (true or false), AllUsers, AllDevices, Groups (count), Exclusions (count) and Text
    (for example "All devices, 2 groups").
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [AllowNull()] $InputObject
    )
    $allUsers = $false; $allDevices = $false; $groups = 0; $exclusions = 0
    $assignments = @()
    if ($InputObject -and $InputObject.assignments) { $assignments = @($InputObject.assignments) }
    foreach ($assignment in $assignments) {
        $type = ''
        if ($assignment.target) { $type = "$($assignment.target.'@odata.type')" }
        # if / elseif, not switch: "exclusionGroupAssignmentTarget" also ends in "groupAssignmentTarget", and a
        # switch would count an exclusion as a group as well.
        if ($type -like '*allLicensedUsersAssignmentTarget') { $allUsers = $true }
        elseif ($type -like '*allDevicesAssignmentTarget') { $allDevices = $true }
        elseif ($type -like '*exclusionGroupAssignmentTarget') { $exclusions++ }
        elseif ($type -like '*groupAssignmentTarget') { $groups++ }
    }
    $parts = @()
    if ($allUsers) { $parts += 'All users' }
    if ($allDevices) { $parts += 'All devices' }
    if ($groups -gt 0) { $parts += "$groups group(s)" }
    $text = 'not assigned'
    if ($parts.Count -gt 0) { $text = $parts -join ', ' }
    [pscustomobject]@{
        Assigned   = ($allUsers -or $allDevices -or $groups -gt 0)
        AllUsers   = $allUsers
        AllDevices = $allDevices
        Groups     = $groups
        Exclusions = $exclusions
        Text       = $text
    }
}
