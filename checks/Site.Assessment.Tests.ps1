# Runs the assessment against a live site as Pester tests, one test per check.
# Needs Pester 5 on the machine you run it from (not on the site server, unless you run it there).
#
#   $container = New-PesterContainer -Path .\checks\Site.Assessment.Tests.ps1 -Data @{ SiteServer = 'cm01.contoso.com' }
#   Invoke-Pester -Container $container -Output Detailed
#
# Without Pester, run the same checks with: Invoke-SctAssessment -SiteServer cm01.contoso.com

param(
    [string] $SiteServer = 'localhost',
    [string] $SiteCode
)

BeforeDiscovery {
    Import-Module (Join-Path $PSScriptRoot '..\src\SccmToolkit\SccmToolkit.psd1') -Force
    $assessmentParams = @{ SiteServer = $SiteServer }
    if ($SiteCode) { $assessmentParams['SiteCode'] = $SiteCode }
    $script:results = @(Invoke-SctAssessment @assessmentParams)
}

Describe 'Configuration Manager site assessment' {
    It '<Id> <Name>' -ForEach $script:results {
        # A check that could not run for lack of access shows as skipped, not as failed.
        if ($_.Status -eq 'Skipped') { Set-ItResult -Skipped -Because $_.Summary; return }
        $_.Status | Should -BeIn @('Pass', 'Info') -Because $_.Summary
    }
}
