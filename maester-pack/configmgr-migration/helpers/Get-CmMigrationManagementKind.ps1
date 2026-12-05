function Get-CmMigrationManagementKind {
    <#
    .SYNOPSIS
    Sorts Intune's managementAgent value into one of four plain kinds.

    .DESCRIPTION
    Intune records who manages a device in managementAgent. For a migration only four cases matter:
      CoManaged          Configuration Manager and Intune together (configurationManagerClientMdm, with or
                         without Exchange ActiveSync)
      TenantAttachedOnly the Configuration Manager client alone, visible in Intune through tenant attach
                         (configurationManagerClient)
      IntuneOnly         Intune alone (mdm, easMdm)
      Other              anything else (Exchange ActiveSync only, Defender-managed, unknown, ...)

    .PARAMETER ManagementAgent
    The managementAgent value of a managedDevice.

    .OUTPUTS
    CoManaged, TenantAttachedOnly, IntuneOnly or Other.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [AllowNull()][AllowEmptyString()]
        [string] $ManagementAgent
    )
    switch ("$ManagementAgent") {
        'configurationManagerClientMdm' { return 'CoManaged' }
        'configurationManagerClientMdmEas' { return 'CoManaged' }
        'configurationManagerClient' { return 'TenantAttachedOnly' }
        'mdm' { return 'IntuneOnly' }
        'easMdm' { return 'IntuneOnly' }
        default { return 'Other' }
    }
}
