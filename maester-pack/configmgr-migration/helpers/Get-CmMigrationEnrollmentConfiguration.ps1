function Get-CmMigrationEnrollmentConfiguration {
    <#
    .SYNOPSIS
    Returns Intune's device enrollment configurations, with their assignments.

    .DESCRIPTION
    One read of deviceManagement/deviceEnrollmentConfigurations (beta), through Maester's session cache. This
    one list holds the platform restrictions, the device limit, the Enrollment Status Page and the
    co-management settings; each is told apart by its @odata.type. All 1xxx tests use it.

    Needs the Graph permission DeviceManagementServiceConfig.Read.All.

    .PARAMETER Type
    Return only configurations whose @odata.type ends with this name, for example
    windows10EnrollmentCompletionPageConfiguration.

    .OUTPUTS
    deviceEnrollmentConfiguration objects.
    #>
    [CmdletBinding()]
    [OutputType([object[]])]
    param(
        [string] $Type
    )
    $all = @(Invoke-MtGraphRequest -RelativeUri 'deviceManagement/deviceEnrollmentConfigurations' -ApiVersion beta -QueryParameters @{ '$expand' = 'assignments' })
    if ($Type) { $all = @($all | Where-Object { "$($_.'@odata.type')" -like "*$Type" }) }
    @($all)
}
