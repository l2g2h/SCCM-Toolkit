function Test-CmMigrationAttackSurfaceReduction {
    <#
    .SYNOPSIS
    Attack surface reduction rules are configured in Intune. Runs Maester's test MT.1178.
    #>
    [MaesterTest(
        Id = 'MP.CMMIG.4009',
        Title = 'Attack surface reduction rules are configured in Intune.',
        Product = 'Configuration Manager migration',
        Feature = 'Endpoint security',
        Area = 'Replacement coverage',
        ResourceType = 'Tenant',
        Severity = 'Medium',
        Service = 'None'
    )]
    [CmdletBinding()]
    [OutputType([bool])]
    param()

    # Maester already checks this. Its engine decides whether the test can run (connections, licences).
    return Invoke-CmMigrationBuiltInTest -Id 'MT.1178'
}
