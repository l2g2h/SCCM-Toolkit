function Test-CmMigrationEnrollmentStatusPage {
    <#
    .SYNOPSIS
    An Enrollment Status Page shows progress during Windows setup.
    #>
    [MaesterTest(
        Id = 'MP.CMMIG.1005',
        Title = 'An Enrollment Status Page is configured for Windows.',
        Product = 'Configuration Manager migration',
        Feature = 'Enrollment',
        Area = 'Enrollment',
        ResourceType = 'Tenant',
        Severity = 'Low',
        Service = 'Graph'
    )]
    [CmdletBinding()]
    [OutputType([bool])]
    param()

    # Verdict rule: could not run = Investigate (catch below); ran and nothing configured = Failed.
    try {
        $pages = @(Get-CmMigrationEnrollmentConfiguration -Type 'windows10EnrollmentCompletionPageConfiguration')
        $showing = @($pages | Where-Object { $_.showInstallationProgress })
        if ($showing.Count -gt 0) {
            $text = "$($showing.Count) Enrollment Status Page profile(s) show app and profile progress:`n`n| Profile | Assigned to |`n| --- | --- |`n"
            foreach ($page in $showing) {
                $who = (Get-CmMigrationAssignment -InputObject $page).Text
                if ([int]$page.priority -eq 0) { $who = 'everyone not covered by another profile (default)' }
                $text += "| $($page.displayName) | $who |`n"
            }
            Add-MtTestResultDetail -Result ("Well done. " + $text)
            return $true
        }
        # The test ran and found nothing configured: Failed.
        Add-MtTestResultDetail -Result "No Enrollment Status Page profile shows app and profile progress ($($pages.Count) profile(s) found). Without it, a newly provisioned device reaches the desktop before its apps and policies are in place."
        return $false
    }
    catch {
        Add-CmMigrationCouldNotRun -ErrorRecord $_ -Hint 'The read needs DeviceManagementServiceConfig.Read.All.'
        return $false
    }
}
