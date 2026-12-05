function Test-CmMigrationStaleDevice {
    <#
    .SYNOPSIS
    Enabled Windows device objects in Microsoft Entra ID have signed in recently.
    #>
    [MaesterTest(
        Id = 'MP.CMMIG.3002',
        Title = 'Enabled Windows device objects in Microsoft Entra ID are not stale.',
        Product = 'Configuration Manager migration',
        Feature = 'Join state',
        Area = 'Identity',
        ResourceType = 'Tenant',
        Severity = 'Low',
        Service = 'Graph'
    )]
    [CmdletBinding()]
    [OutputType([bool])]
    param()

    # Verdict rule: could not run = Investigate (catch below); ran and nothing configured = Failed.
    try {
        $devices = @(Get-CmMigrationEntraDevice | Where-Object { $_.accountEnabled })
        if ($devices.Count -eq 0) {
            Add-MtTestResultDetail -SkippedBecause Custom -SkippedCustomReason 'Microsoft Entra ID holds no enabled Windows device objects.'
            return $null
        }
        $days = Get-CmMigrationLimit -Name StaleDays
        $cutoff = [datetime]::UtcNow.AddDays(-$days)
        $stale = 0; $never = 0
        $byType = [ordered]@{ AzureAd = 0; ServerAd = 0; Workplace = 0; Other = 0 }
        foreach ($device in $devices) {
            $isStale = $false
            if (-not $device.approximateLastSignInDateTime) { $never++; $isStale = $true }
            elseif (([datetimeoffset]$device.approximateLastSignInDateTime).UtcDateTime -lt $cutoff) { $isStale = $true }
            if ($isStale) {
                $stale++
                $type = "$($device.trustType)"
                if (-not $byType.Contains($type)) { $type = 'Other' }
                $byType[$type]++
            }
        }
        if ($stale -eq 0) {
            Add-MtTestResultDetail -Result "Well done. All $($devices.Count) enabled Windows device objects have signed in during the last $days days."
            return $true
        }
        $text = "$stale of $($devices.Count) enabled Windows device objects have not signed in during the last $days days ($never of them have no sign-in date at all).`n`n| Join type | Stale devices |`n| --- | --- |`n"
        $text += "| Microsoft Entra joined | $($byType.AzureAd) |`n| Microsoft Entra hybrid joined | $($byType.ServerAd) |`n| Microsoft Entra registered | $($byType.Workplace) |`n| Other or not set | $($byType.Other) |`n"
        $text += "`nStale objects inflate every device count used to plan the migration, and stale hybrid joined objects usually belong to computers that no longer exist."
        Add-MtTestResultDetail -Investigate -Result $text
        return $false
    }
    catch {
        Add-CmMigrationCouldNotRun -ErrorRecord $_ -Hint 'The read needs Device.Read.All or Directory.Read.All.'
        return $false
    }
}
