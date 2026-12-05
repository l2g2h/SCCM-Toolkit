function Test-CmMigrationWorkloadCount {
    <#
    .SYNOPSIS
    Counts, for co-managed devices, which workloads Intune manages. Information only.
    #>
    [MaesterTest(
        Id = 'MP.CMMIG.2002',
        Title = 'The workloads Intune manages on co-managed devices are counted.',
        Product = 'Configuration Manager migration',
        Feature = 'Co-management',
        Area = 'Co-management',
        ResourceType = 'Tenant',
        Severity = 'Info',
        Service = 'Graph'
    )]
    [CmdletBinding()]
    [OutputType([bool])]
    param()

    # Verdict rule: could not run = Investigate (catch below); ran and nothing configured = Failed.
    try {
        $devices = @(Get-CmMigrationManagedDevice -CoManagedOnly)
        if ($devices.Count -eq 0) {
            Add-MtTestResultDetail -SkippedBecause Custom -SkippedCustomReason 'Intune lists no co-managed Windows devices.'
            return $null
        }
        # Graph property -> the name the Configuration Manager console uses for the workload.
        $workloads = @(
            @{ Property = 'compliancePolicy'; Name = 'Compliance policies' }
            @{ Property = 'deviceConfiguration'; Name = 'Device configuration' }
            @{ Property = 'resourceAccess'; Name = 'Resource access policies' }
            @{ Property = 'windowsUpdateForBusiness'; Name = 'Windows Update policies' }
            @{ Property = 'modernApps'; Name = 'Client apps' }
            @{ Property = 'inventory'; Name = 'Inventory' }
        )
        $text = "Of $($devices.Count) co-managed Windows devices, Intune manages:`n`n| Workload | Devices | Share |`n| --- | --- | --- |`n"
        foreach ($workload in $workloads) {
            $count = @($devices | Where-Object { $_.configurationManagerClientEnabledFeatures -and $_.configurationManagerClientEnabledFeatures.($workload.Property) }).Count
            $share = [math]::Round(100 * $count / $devices.Count)
            $text += "| $($workload.Name) | $count | $share% |`n"
        }
        $text += "`nA workload that Intune does not manage on a device is still done by Configuration Manager there, and stops when the client is removed."
        Add-MtTestResultDetail -Result $text
        return $true
    }
    catch {
        Add-CmMigrationCouldNotRun -ErrorRecord $_ -Hint 'The read needs DeviceManagementManagedDevices.Read.All.'
        return $false
    }
}
