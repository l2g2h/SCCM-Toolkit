function Test-CmMigrationWin32App {
    <#
    .SYNOPSIS
    Win32 apps exist in Intune and some are assigned.
    #>
    [MaesterTest(
        Id = 'MP.CMMIG.4006',
        Title = 'Win32 apps exist in Intune and are assigned.',
        Product = 'Configuration Manager migration',
        Feature = 'Apps',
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
        $apps = @(Invoke-MtGraphRequest -RelativeUri 'deviceAppManagement/mobileApps' -ApiVersion beta -Filter "isof('microsoft.graph.win32LobApp')" -Select 'id', 'displayName', 'isAssigned')
        $assigned = @($apps | Where-Object { $_.isAssigned }).Count
        $text = "Intune holds $($apps.Count) Win32 apps, $assigned of them assigned."
        if ($assigned -gt 0) {
            Add-MtTestResultDetail -Result ("Well done. " + $text + " Set this against the applications and packages the site deploys (on-premises checks SCT.REPL.001 and SCT.REPL.010).")
            return $true
        }
        Add-MtTestResultDetail -Result ($text + " Nothing in Intune replaces the applications and packages the site deploys. Apps may be delivered another way (Microsoft Store, line-of-business installers, Microsoft 365 Apps); this test reads Win32 apps only.")
        return $false
    }
    catch {
        Add-CmMigrationCouldNotRun -ErrorRecord $_ -Hint 'The read needs DeviceManagementApps.Read.All.'
        return $false
    }
}
