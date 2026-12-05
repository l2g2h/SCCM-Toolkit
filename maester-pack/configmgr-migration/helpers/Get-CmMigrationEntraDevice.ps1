function Get-CmMigrationEntraDevice {
    <#
    .SYNOPSIS
    Returns the Windows device objects in Microsoft Entra ID, with the properties this pack's tests use.

    .DESCRIPTION
    One read of devices, filtered to Windows, through Maester's session cache. Every test in the 3xxx range
    reports on this same list. This is the directory's view: it includes devices that are not enrolled in
    Intune at all.

    Needs the Graph permission Device.Read.All.

    .OUTPUTS
    device objects: id, displayName, trustType, accountEnabled, approximateLastSignInDateTime.
    #>
    [CmdletBinding()]
    [OutputType([object[]])]
    param()
    @(Invoke-MtGraphRequest -RelativeUri 'devices' -Filter "operatingSystem eq 'Windows'" `
            -Select 'id', 'displayName', 'operatingSystem', 'trustType', 'accountEnabled', 'approximateLastSignInDateTime')
}
