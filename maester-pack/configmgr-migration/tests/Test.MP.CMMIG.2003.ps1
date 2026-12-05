function Test-CmMigrationClientHealth {
    <#
    .SYNOPSIS
    The Configuration Manager client is healthy on co-managed devices, as Intune sees it.
    #>
    [MaesterTest(
        Id = 'MP.CMMIG.2003',
        Title = 'The Configuration Manager client is healthy on co-managed devices.',
        Product = 'Configuration Manager migration',
        Feature = 'Co-management',
        Area = 'Co-management',
        ResourceType = 'Tenant',
        Severity = 'Medium',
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
        # States as Microsoft Graph documents them. The last three mean the client is broken.
        $counts = [ordered]@{ healthy = 0; installed = 0; unknown = 0; installFailed = 0; updateFailed = 0; communicationError = 0 }
        $broken = [System.Collections.Generic.List[string]]::new()
        foreach ($device in $devices) {
            $state = 'unknown'
            if ($device.configurationManagerClientHealthState -and $device.configurationManagerClientHealthState.state) { $state = "$($device.configurationManagerClientHealthState.state)" }
            if (-not $counts.Contains($state)) { $state = 'unknown' }
            $counts[$state]++
            if ($state -in 'installFailed', 'updateFailed', 'communicationError') { $broken.Add("$($device.deviceName) ($state)") }
        }
        $text = "Configuration Manager client state on $($devices.Count) co-managed Windows devices:`n`n| State | Devices |`n| --- | --- |`n"
        foreach ($state in $counts.Keys) { $text += "| $state | $($counts[$state]) |`n" }
        if ($counts.unknown -gt 0) {
            $text += "`n""unknown"" means the client is older than version 1806, is not installed, or the device has not checked in with Intune for over 30 days."
        }
        if ($broken.Count -eq 0) {
            Add-MtTestResultDetail -Result ("Well done. No co-managed device reports a broken Configuration Manager client.`n`n" + $text)
            return $true
        }
        $shown = @($broken | Select-Object -First 20)
        $text += "`n`nDevices with a broken client (first $($shown.Count) of $($broken.Count)):`n`n" + (($shown | ForEach-Object { "- $_" }) -join "`n")
        Add-MtTestResultDetail -Investigate -Result $text
        return $false
    }
    catch {
        Add-CmMigrationCouldNotRun -ErrorRecord $_ -Hint 'The read needs DeviceManagementManagedDevices.Read.All.'
        return $false
    }
}
