function Test-CmMigrationLaps {
    <#
    .SYNOPSIS
    Windows LAPS is configured in Intune. Runs Maester's test MT.1177.
    #>
    [MaesterTest(
        Id = 'MP.CMMIG.4008',
        Title = 'Windows LAPS is configured in Intune.',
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
    return Invoke-CmMigrationBuiltInTest -Id 'MT.1177'
}
