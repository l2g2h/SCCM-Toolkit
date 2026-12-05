function Test-CmMigrationMdmAuthority {
    <#
    .SYNOPSIS
    The MDM authority is set to Intune. Runs Maester's test MT.1105.
    #>
    [MaesterTest(
        Id = 'MP.CMMIG.1001',
        Title = 'The MDM authority is set to Intune.',
        Product = 'Configuration Manager migration',
        Feature = 'Enrollment',
        Area = 'Enrollment',
        ResourceType = 'Tenant',
        Severity = 'High',
        Service = 'None'
    )]
    [CmdletBinding()]
    [OutputType([bool])]
    param()

    # Maester already checks this. Its engine decides whether the test can run (connections, licences).
    return Invoke-CmMigrationBuiltInTest -Id 'MT.1105'
}
