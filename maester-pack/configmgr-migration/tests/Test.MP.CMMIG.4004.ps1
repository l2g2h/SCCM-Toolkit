function Test-CmMigrationUpdateRing {
    <#
    .SYNOPSIS
    A Windows update ring exists and is assigned.
    #>
    [MaesterTest(
        Id = 'MP.CMMIG.4004',
        Title = 'A Windows update ring exists and is assigned.',
        Product = 'Configuration Manager migration',
        Feature = 'Software updates',
        Area = 'Replacement coverage',
        ResourceType = 'Tenant',
        Severity = 'High',
        Service = 'Graph'
    )]
    [CmdletBinding()]
    [OutputType([bool])]
    param()

    # Verdict rule: could not run = Investigate (catch below); ran and nothing configured = Failed.
    try {
        $rings = @(Invoke-MtGraphRequest -RelativeUri 'deviceManagement/deviceConfigurations' -ApiVersion beta -QueryParameters @{ '$expand' = 'assignments' } |
                Where-Object { "$($_.'@odata.type')" -like '*windowsUpdateForBusinessConfiguration' })
        $rows = @(foreach ($ring in $rings) { [pscustomobject]@{ Name = "$($ring.displayName)"; Assignment = (Get-CmMigrationAssignment -InputObject $ring) } })
        $assigned = @($rows | Where-Object { $_.Assignment.Assigned })
        $text = ''
        if ($rows.Count -gt 0) {
            $text = "`n`n| Update ring | Assigned to |`n| --- | --- |`n" + (($rows | ForEach-Object { "| $($_.Name) | $($_.Assignment.Text) |" }) -join "`n")
        }
        if ($assigned.Count -gt 0) {
            Add-MtTestResultDetail -Result ("Well done. $($assigned.Count) of $($rows.Count) Windows update rings are assigned." + $text)
            return $true
        }
        Add-MtTestResultDetail -Result ("No Windows update ring is assigned ($($rows.Count) exist). If updates are delivered by Windows Autopatch groups instead, this is expected: this test reads update rings only. Otherwise nothing in Intune replaces the site's software update point and automatic deployment rules." + $text)
        return $false
    }
    catch {
        Add-CmMigrationCouldNotRun -ErrorRecord $_ -Hint 'The read needs DeviceManagementConfiguration.Read.All.'
        return $false
    }
}
