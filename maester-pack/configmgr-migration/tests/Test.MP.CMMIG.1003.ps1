function Test-CmMigrationEnrollmentRestriction {
    <#
    .SYNOPSIS
    Enrollment restrictions do not block Windows devices.
    #>
    [MaesterTest(
        Id = 'MP.CMMIG.1003',
        Title = 'Enrollment restrictions do not block Windows devices.',
        Product = 'Configuration Manager migration',
        Feature = 'Enrollment',
        Area = 'Enrollment',
        ResourceType = 'Tenant',
        Severity = 'High',
        Service = 'Graph'
    )]
    [CmdletBinding()]
    [OutputType([bool])]
    param()

    # Verdict rule: could not run = Investigate (catch below); ran and nothing configured = Failed.
    try {
        # Two shapes exist: the older default restriction that covers every platform in one object, and newer
        # per-platform restrictions. Both are read; a restriction blocks Windows when its platformBlocked is true.
        $blocking = [System.Collections.Generic.List[string]]::new()
        $personalBlocked = [System.Collections.Generic.List[string]]::new()
        $seen = 0
        foreach ($config in @(Get-CmMigrationEnrollmentConfiguration -Type 'deviceEnrollmentPlatformRestrictionsConfiguration')) {
            $seen++
            $windows = $config.windowsRestriction
            if ($windows -and $windows.platformBlocked) { $blocking.Add("$($config.displayName) (default, priority $($config.priority))") }
            if ($windows -and $windows.personalDeviceEnrollmentBlocked) { $personalBlocked.Add("$($config.displayName)") }
        }
        foreach ($config in @(Get-CmMigrationEnrollmentConfiguration -Type 'deviceEnrollmentPlatformRestrictionConfiguration')) {
            if ("$($config.platformType)" -ne 'windows') { continue }
            $seen++
            $restriction = $config.platformRestriction
            $assignment = Get-CmMigrationAssignment -InputObject $config
            if ($restriction -and $restriction.platformBlocked) { $blocking.Add("$($config.displayName) (assigned to: $($assignment.Text))") }
            if ($restriction -and $restriction.personalDeviceEnrollmentBlocked) { $personalBlocked.Add("$($config.displayName)") }
        }
        if ($seen -eq 0) {
            Add-MtTestResultDetail -SkippedBecause Custom -SkippedCustomReason 'No enrollment restriction that covers Windows was returned.'
            return $null
        }
        $note = ''
        if ($personalBlocked.Count -gt 0) {
            $note = "`n`nPersonally owned Windows devices are blocked by: $($personalBlocked -join ', '). Devices enrolled through co-management or by a Group Policy count as corporate, so this does not stop them."
        }
        if ($blocking.Count -eq 0) {
            Add-MtTestResultDetail -Result ("Well done. None of the $seen enrollment restrictions that cover Windows blocks the Windows platform." + $note)
            return $true
        }
        Add-MtTestResultDetail -Investigate -Result ("These enrollment restrictions block Windows (MDM) enrollment:`n`n" + (($blocking | ForEach-Object { "- $_" }) -join "`n") + "`n`nUsers they apply to cannot enroll a Windows device, so their devices cannot become co-managed." + $note)
        return $false
    }
    catch {
        Add-CmMigrationCouldNotRun -ErrorRecord $_ -Hint 'The read needs DeviceManagementServiceConfig.Read.All.'
        return $false
    }
}
