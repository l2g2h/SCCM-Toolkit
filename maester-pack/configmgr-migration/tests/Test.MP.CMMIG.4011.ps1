function Test-CmMigrationDeviceCleanupRule {
    <#
    .SYNOPSIS
    The Intune device clean-up rule is configured. Runs Maester's test MT.1053.
    #>
    [MaesterTest(
        Id = 'MP.CMMIG.4011',
        Title = 'The Intune device clean-up rule is configured.',
        Product = 'Configuration Manager migration',
        Feature = 'Tenant administration',
        Area = 'Replacement coverage',
        ResourceType = 'Tenant',
        Severity = 'Low',
        Service = 'None'
    )]
    [CmdletBinding()]
    [OutputType([bool])]
    param()

    # Maester already checks this. Its engine decides whether the test can run (connections, licences).
    return Invoke-CmMigrationBuiltInTest -Id 'MT.1053'
}
