function Test-CmMigrationAutoEnrollment {
    <#
    .SYNOPSIS
    Automatic MDM enrollment is switched on for some or all users.
    #>
    [MaesterTest(
        Id = 'MP.CMMIG.1002',
        Title = 'Automatic MDM enrollment is switched on.',
        Product = 'Configuration Manager migration',
        Feature = 'Enrollment',
        Area = 'Enrollment',
        ResourceType = 'Tenant',
        Severity = 'High',
        Service = 'Graph'
    )]
    [CmdletBinding()]
    [OutputType([bool])]
    param()

    # Verdict rule: could not run = Investigate (catch below); ran and nothing configured = Failed.
    try {
        # This read needs Policy.Read.All, one permission more than the rest of the pack. Without it the read fails
        # and the catch below reports the test as Investigate with the manual steps.
        $policies = @(Invoke-MtGraphRequest -RelativeUri 'policies/mobileDeviceManagementPolicies' -ApiVersion beta)
        # The tenant can list several mobility applications. Intune's is named "Microsoft Intune".
        $intune = @($policies | Where-Object { "$($_.displayName)" -eq 'Microsoft Intune' }) | Select-Object -First 1
        if (-not $intune) { $intune = @($policies | Where-Object { "$($_.displayName)" -like '*Intune*' }) | Select-Object -First 1 }
        if (-not $intune) {
            Add-MtTestResultDetail -Investigate -Result 'No Mobility (MDM) entry for Microsoft Intune was returned, so automatic enrollment could not be judged. Check Microsoft Entra admin center > Mobility (MDM and WIP).'
            return $false
        }
        $scope = "$($intune.appliesTo)"
        if ($scope -eq 'all') {
            Add-MtTestResultDetail -Result 'Well done. The MDM user scope for Microsoft Intune is **All**: every user''s Windows device enrolls automatically when it joins or registers.'
            return $true
        }
        if ($scope -eq 'selected') {
            Add-MtTestResultDetail -Result 'The MDM user scope for Microsoft Intune is **Some**: Windows devices of users in the selected groups enroll automatically. Confirm that the groups cover everyone whose device is to be co-managed.'
            return $true
        }
        Add-MtTestResultDetail -Result "The MDM user scope for Microsoft Intune is **None** (value: $scope). Windows devices do not enroll automatically, so co-management cannot enroll existing Configuration Manager clients."
        return $false
    }
    catch {
        Add-CmMigrationCouldNotRun -ErrorRecord $_ -Hint 'The read needs the permission Policy.Read.All. To check by hand: Microsoft Entra admin center > Mobility (MDM and WIP) > Microsoft Intune > MDM user scope.'
        return $false
    }
}
