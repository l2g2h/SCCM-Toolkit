function Test-CmMigrationDeviceLimit {
    <#
    .SYNOPSIS
    Shows the device limit per user. Information only.
    #>
    [MaesterTest(
        Id = 'MP.CMMIG.1004',
        Title = 'The device limit per user is shown.',
        Product = 'Configuration Manager migration',
        Feature = 'Enrollment',
        Area = 'Enrollment',
        ResourceType = 'Tenant',
        Severity = 'Info',
        Service = 'Graph'
    )]
    [CmdletBinding()]
    [OutputType([bool])]
    param()

    # Verdict rule: could not run = Investigate (catch below); ran and nothing configured = Failed.
    try {
        $limits = @(Get-CmMigrationEnrollmentConfiguration -Type 'deviceEnrollmentLimitConfiguration')
        if ($limits.Count -eq 0) {
            Add-MtTestResultDetail -SkippedBecause Custom -SkippedCustomReason 'No device limit restriction was returned.'
            return $null
        }
        $text = "Device limit restrictions (how many devices one user may enroll):`n`n| Restriction | Limit | Assigned to |`n| --- | --- | --- |`n"
        foreach ($limit in ($limits | Sort-Object priority)) {
            $who = (Get-CmMigrationAssignment -InputObject $limit).Text
            if ("$($limit.id)" -like '*DefaultLimit*' -or [int]$limit.priority -eq 0) { $who = 'everyone not covered by another restriction (default)' }
            $text += "| $($limit.displayName) | $($limit.limit) | $who |`n"
        }
        $text += "`nA user who has reached the limit cannot enroll another device. Devices enrolled by co-management count against the limit of the user who is signed in."
        Add-MtTestResultDetail -Result $text
        return $true
    }
    catch {
        Add-CmMigrationCouldNotRun -ErrorRecord $_ -Hint 'The read needs DeviceManagementServiceConfig.Read.All.'
        return $false
    }
}
