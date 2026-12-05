function Test-CmMigrationWindowsConfigurationProfile {
    <#
    .SYNOPSIS
    Counts the Windows configuration profiles in Intune and how many are assigned. Information only.
    #>
    [MaesterTest(
        Id = 'MP.CMMIG.4003',
        Title = 'Windows configuration profiles in Intune are counted.',
        Product = 'Configuration Manager migration',
        Feature = 'Device configuration',
        Area = 'Replacement coverage',
        ResourceType = 'Tenant',
        Severity = 'Info',
        Service = 'Graph'
    )]
    [CmdletBinding()]
    [OutputType([bool])]
    param()

    # Verdict rule: could not run = Investigate (catch below); ran and nothing configured = Failed.
    try {
        # Two stores: the older device configuration profiles and the settings catalog. Update rings live in the
        # first store too; they have their own test (4004) and are left out here.
        $legacy = @(Invoke-MtGraphRequest -RelativeUri 'deviceManagement/deviceConfigurations' -ApiVersion beta -QueryParameters @{ '$expand' = 'assignments' } |
                Where-Object { "$($_.'@odata.type')" -like '#microsoft.graph.windows*' -and "$($_.'@odata.type')" -notlike '*windowsUpdateForBusinessConfiguration' })
        $catalog = @(Invoke-MtGraphRequest -RelativeUri 'deviceManagement/configurationPolicies' -ApiVersion beta -QueryParameters @{ '$expand' = 'assignments' } |
                Where-Object { "$($_.platforms)" -like '*windows10*' })
        $legacyAssigned = @($legacy | Where-Object { (Get-CmMigrationAssignment -InputObject $_).Assigned }).Count
        $catalogAssigned = @($catalog | Where-Object { (Get-CmMigrationAssignment -InputObject $_).Assigned }).Count
        $text = "Windows configuration in Intune:`n`n| Kind | Profiles | Assigned |`n| --- | --- | --- |`n"
        $text += "| Settings catalog policies | $($catalog.Count) | $catalogAssigned |`n"
        $text += "| Device configuration profiles (templates) | $($legacy.Count) | $legacyAssigned |`n"
        $text += "`nThese replace Configuration Manager configuration baselines and Group Policy for cloud-managed devices. Set the numbers against what the site and Active Directory deliver today."
        Add-MtTestResultDetail -Result $text
        return $true
    }
    catch {
        Add-CmMigrationCouldNotRun -ErrorRecord $_ -Hint 'The read needs DeviceManagementConfiguration.Read.All.'
        return $false
    }
}
