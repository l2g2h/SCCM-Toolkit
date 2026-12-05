function Test-CmMigrationWindowsCompliancePolicy {
    <#
    .SYNOPSIS
    A Windows compliance policy exists and is assigned.
    #>
    [MaesterTest(
        Id = 'MP.CMMIG.4002',
        Title = 'A Windows compliance policy exists and is assigned.',
        Product = 'Configuration Manager migration',
        Feature = 'Compliance',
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
        $policies = @(Invoke-MtGraphRequest -RelativeUri 'deviceManagement/deviceCompliancePolicies' -ApiVersion beta -QueryParameters @{ '$expand' = 'assignments' })
        $windows = @($policies | Where-Object { "$($_.'@odata.type')" -like '*windows10CompliancePolicy' })
        $rows = @(foreach ($policy in $windows) { [pscustomobject]@{ Name = "$($policy.displayName)"; Assignment = (Get-CmMigrationAssignment -InputObject $policy) } })
        $assigned = @($rows | Where-Object { $_.Assignment.Assigned })
        $text = ''
        if ($rows.Count -gt 0) {
            $text = "`n`n| Windows compliance policy | Assigned to |`n| --- | --- |`n" + (($rows | ForEach-Object { "| $($_.Name) | $($_.Assignment.Text) |" }) -join "`n")
        }
        if ($assigned.Count -gt 0) {
            Add-MtTestResultDetail -Result ("Well done. $($assigned.Count) of $($rows.Count) Windows compliance policies are assigned." + $text)
            return $true
        }
        Add-MtTestResultDetail -Result ("No Windows compliance policy is assigned ($($rows.Count) exist). The Compliance policies workload has nothing to hand over to: once it is switched, devices are judged by no policy at all." + $text)
        return $false
    }
    catch {
        Add-CmMigrationCouldNotRun -ErrorRecord $_ -Hint 'The read needs DeviceManagementConfiguration.Read.All.'
        return $false
    }
}
