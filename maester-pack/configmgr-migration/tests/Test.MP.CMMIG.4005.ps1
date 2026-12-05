function Test-CmMigrationFeatureUpdateBuild {
    <#
    .SYNOPSIS
    Feature update policies do not reference builds that are out of support. Runs Maester's test MT.1102.
    #>
    [MaesterTest(
        Id = 'MP.CMMIG.4005',
        Title = 'Feature update policies do not reference builds that are out of support.',
        Product = 'Configuration Manager migration',
        Feature = 'Software updates',
        Area = 'Replacement coverage',
        ResourceType = 'Tenant',
        Severity = 'Medium',
        Service = 'None'
    )]
    [CmdletBinding()]
    [OutputType([bool])]
    param()

    # Maester already checks this. Its engine decides whether the test can run (connections, licences).
    return Invoke-CmMigrationBuiltInTest -Id 'MT.1102'
}
