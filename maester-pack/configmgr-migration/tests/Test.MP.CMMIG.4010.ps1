function Test-CmMigrationAutopilotProfile {
    <#
    .SYNOPSIS
    A Windows Autopilot deployment profile exists and is assigned.
    #>
    [MaesterTest(
        Id = 'MP.CMMIG.4010',
        Title = 'A Windows Autopilot deployment profile exists and is assigned.',
        Product = 'Configuration Manager migration',
        Feature = 'Provisioning',
        Area = 'Replacement coverage',
        ResourceType = 'Tenant',
        Severity = 'Medium',
        Service = 'Graph'
    )]
    [CmdletBinding()]
    [OutputType([bool])]
    param()

    # Verdict rule: could not run = Investigate (catch below); ran and nothing configured = Failed.
    try {
        $profiles = @(Invoke-MtGraphRequest -RelativeUri 'deviceManagement/windowsAutopilotDeploymentProfiles' -ApiVersion beta -QueryParameters @{ '$expand' = 'assignments' })
        $rows = @(foreach ($profile in $profiles) { [pscustomobject]@{ Name = "$($profile.displayName)"; Assignment = (Get-CmMigrationAssignment -InputObject $profile) } })
        $assigned = @($rows | Where-Object { $_.Assignment.Assigned })
        $text = ''
        if ($rows.Count -gt 0) {
            $text = "`n`n| Autopilot deployment profile | Assigned to |`n| --- | --- |`n" + (($rows | ForEach-Object { "| $($_.Name) | $($_.Assignment.Text) |" }) -join "`n")
        }
        if ($assigned.Count -gt 0) {
            Add-MtTestResultDetail -Result ("Well done. $($assigned.Count) of $($rows.Count) Windows Autopilot deployment profiles are assigned." + $text)
            return $true
        }
        Add-MtTestResultDetail -Result ("No Windows Autopilot deployment profile is assigned ($($rows.Count) exist). Nothing in Intune replaces the site's operating system deployment task sequences for new or reset devices. Windows Autopilot device preparation policies are a newer alternative and are not read by this test." + $text)
        return $false
    }
    catch {
        Add-CmMigrationCouldNotRun -ErrorRecord $_ -Hint 'The read needs DeviceManagementServiceConfig.Read.All.'
        return $false
    }
}
