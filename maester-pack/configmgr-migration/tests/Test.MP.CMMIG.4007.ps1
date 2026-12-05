function Test-CmMigrationBitLocker {
    <#
    .SYNOPSIS
    BitLocker full disk encryption is configured in Intune. Runs Maester's test MT.1123.
    #>
    [MaesterTest(
        Id = 'MP.CMMIG.4007',
        Title = 'BitLocker full disk encryption is configured in Intune.',
        Product = 'Configuration Manager migration',
        Feature = 'Endpoint security',
        Area = 'Replacement coverage',
        ResourceType = 'Tenant',
        Severity = 'High',
        Service = 'None'
    )]
    [CmdletBinding()]
    [OutputType([bool])]
    param()

    # Maester already checks this. Its engine decides whether the test can run (connections, licences).
    return Invoke-CmMigrationBuiltInTest -Id 'MT.1123'
}
