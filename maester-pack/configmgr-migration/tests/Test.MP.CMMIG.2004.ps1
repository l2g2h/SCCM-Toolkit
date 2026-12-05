function Test-CmMigrationDeviceSync {
    <#
    .SYNOPSIS
    Co-managed devices have synced with Intune recently.
    #>
    [MaesterTest(
        Id = 'MP.CMMIG.2004',
        Title = 'Co-managed devices have synced with Intune recently.',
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
        $days = Get-CmMigrationLimit -Name SyncDays
        $cutoff = [datetime]::UtcNow.AddDays(-$days)
        $late = [System.Collections.Generic.List[object]]::new()
        foreach ($device in $devices) {
            # A device with no sync date at all counts as late.
            $last = [datetime]::MinValue
            if ($device.lastSyncDateTime) { $last = ([datetimeoffset]$device.lastSyncDateTime).UtcDateTime }
            if ($last -lt $cutoff) { $late.Add([pscustomobject]@{ Name = "$($device.deviceName)"; Last = $last }) }
        }
        if ($late.Count -eq 0) {
            Add-MtTestResultDetail -Result "Well done. All $($devices.Count) co-managed Windows devices have synced with Intune in the last $days days."
            return $true
        }
        $shown = @($late | Sort-Object Last | Select-Object -First 20)
        $text = "$($late.Count) of $($devices.Count) co-managed Windows devices have not synced with Intune in the last $days days. First $($shown.Count), oldest first:`n`n| Device | Last sync (UTC) |`n| --- | --- |`n"
        foreach ($row in $shown) {
            $when = 'never'
            if ($row.Last -gt [datetime]::MinValue) { $when = $row.Last.ToString('yyyy-MM-dd') }
            $text += "| $($row.Name) | $when |`n"
        }
        $text += "`nA device that does not reach Intune gets no Intune policy, however the workloads are set."
        Add-MtTestResultDetail -Investigate -Result $text
        return $false
    }
    catch {
        Add-CmMigrationCouldNotRun -ErrorRecord $_ -Hint 'The read needs DeviceManagementManagedDevices.Read.All.'
        return $false
    }
}
