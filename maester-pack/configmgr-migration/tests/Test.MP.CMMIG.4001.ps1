function Test-CmMigrationNoPolicyNotCompliant {
    <#
    .SYNOPSIS
    Devices with no compliance policy are marked not compliant. Runs Maester's test MT.1054.
    #>
    [MaesterTest(
        Id = 'MP.CMMIG.4001',
        Title = 'Devices with no compliance policy are marked not compliant.',
        Product = 'Configuration Manager migration',
        Feature = 'Compliance',
        Area = 'Replacement coverage',
        ResourceType = 'Tenant',
        Severity = 'High',
        Service = 'None'
    )]
    [CmdletBinding()]
    [OutputType([bool])]
    param()

    # Maester already checks this. Its engine decides whether the test can run (connections, licences).
    return Invoke-CmMigrationBuiltInTest -Id 'MT.1054'
}
