function Test-CmMigrationJoinTypeCount {
    <#
    .SYNOPSIS
    Counts Windows device objects in Microsoft Entra ID by join type. Information only.
    #>
    [MaesterTest(
        Id = 'MP.CMMIG.3001',
        Title = 'Windows devices in Microsoft Entra ID are counted by join type.',
        Product = 'Configuration Manager migration',
        Feature = 'Join state',
        Area = 'Identity',
        ResourceType = 'Tenant',
        Severity = 'Info',
        Service = 'Graph'
    )]
    [CmdletBinding()]
    [OutputType([bool])]
    param()

    # Verdict rule: could not run = Investigate (catch below); ran and nothing configured = Failed.
    try {
        $devices = @(Get-CmMigrationEntraDevice)
        # trustType as Microsoft Graph returns it -> the name used in the Entra admin center.
        $counts = [ordered]@{ AzureAd = 0; ServerAd = 0; Workplace = 0; Other = 0 }
        foreach ($device in $devices) {
            $type = "$($device.trustType)"
            if (-not $counts.Contains($type)) { $type = 'Other' }
            $counts[$type]++
        }
        $text = "Microsoft Entra ID holds $($devices.Count) Windows device objects.`n`n| Join type | Devices |`n| --- | --- |`n"
        $text += "| Microsoft Entra joined | $($counts.AzureAd) |`n"
        $text += "| Microsoft Entra hybrid joined | $($counts.ServerAd) |`n"
        $text += "| Microsoft Entra registered | $($counts.Workplace) |`n"
        $text += "| Other or not set | $($counts.Other) |`n"
        if ($counts.ServerAd -gt 0) {
            $text += "`nHybrid joined devices still depend on on-premises Active Directory. Moving off it means provisioning them again as Microsoft Entra joined; a hybrid joined device cannot be converted in place."
        }
        Add-MtTestResultDetail -Result $text
        return $true
    }
    catch {
        Add-CmMigrationCouldNotRun -ErrorRecord $_ -Hint 'The read needs Device.Read.All or Directory.Read.All.'
        return $false
    }
}
