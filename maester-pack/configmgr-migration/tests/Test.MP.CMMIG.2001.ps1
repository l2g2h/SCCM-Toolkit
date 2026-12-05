function Test-CmMigrationManagementAgentCount {
    <#
    .SYNOPSIS
    Counts the Windows devices in Intune by who manages them. Information only.
    #>
    [MaesterTest(
        Id = 'MP.CMMIG.2001',
        Title = 'Windows devices in Intune are counted by who manages them.',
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
        $devices = @(Get-CmMigrationManagedDevice)
        # Count each of the four kinds. An information row: it always passes and shows the numbers.
        $counts = [ordered]@{ CoManaged = 0; TenantAttachedOnly = 0; IntuneOnly = 0; Other = 0 }
        foreach ($device in $devices) { $counts[(Get-CmMigrationManagementKind -ManagementAgent $device.managementAgent)]++ }

        $text = "Intune lists $($devices.Count) Windows devices.`n`n| Managed by | Devices |`n| --- | --- |`n"
        $text += "| Configuration Manager and Intune (co-managed) | $($counts.CoManaged) |`n"
        $text += "| Configuration Manager only, shown through tenant attach | $($counts.TenantAttachedOnly) |`n"
        $text += "| Intune only | $($counts.IntuneOnly) |`n"
        $text += "| Other or unknown | $($counts.Other) |`n"
        if ($counts.TenantAttachedOnly -gt 0) {
            $text += "`nDevices managed by Configuration Manager only are not enrolled in Intune. They are unmanaged once their Configuration Manager client is removed."
        }
        Add-MtTestResultDetail -Result $text
        return $true
    }
    catch {
        Add-CmMigrationCouldNotRun -ErrorRecord $_ -Hint 'The read needs DeviceManagementManagedDevices.Read.All.'
        return $false
    }
}
