function Get-CmMigrationManagedDevice {
    <#
    .SYNOPSIS
    Returns the Windows devices Intune knows about, with the properties this pack's tests use.

    .DESCRIPTION
    One read of deviceManagement/managedDevices (beta, because the Configuration Manager client health state
    exists only there), filtered to Windows, through Maester's session cache. Every test in the 2xxx range
    reports on this same list.

    Needs the Graph permission DeviceManagementManagedDevices.Read.All.

    NOT VERIFIED IN A TENANT: that configurationManagerClientHealthState is filled when devices are listed
    (as opposed to read one at a time).

    .PARAMETER CoManagedOnly
    Return only devices managed by both Configuration Manager and Intune.

    .OUTPUTS
    managedDevice objects: id, deviceName, managementAgent, lastSyncDateTime,
    configurationManagerClientEnabledFeatures, configurationManagerClientHealthState.
    #>
    [CmdletBinding()]
    [OutputType([object[]])]
    param(
        [switch] $CoManagedOnly
    )
    $devices = @(Invoke-MtGraphRequest -RelativeUri 'deviceManagement/managedDevices' -ApiVersion beta `
            -Filter "operatingSystem eq 'Windows'" `
            -Select 'id', 'deviceName', 'operatingSystem', 'managementAgent', 'lastSyncDateTime', 'configurationManagerClientEnabledFeatures', 'configurationManagerClientHealthState')
    if ($CoManagedOnly) {
        $devices = @($devices | Where-Object { (Get-CmMigrationManagementKind -ManagementAgent $_.managementAgent) -eq 'CoManaged' })
    }
    @($devices)
}
