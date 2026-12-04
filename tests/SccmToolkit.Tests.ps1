# Unit tests. They never contact a site: every read is replaced with made-up Contoso data.
# Run: Invoke-Pester -Path .\tests

BeforeAll {
    Import-Module (Join-Path $PSScriptRoot '..\src\SccmToolkit\SccmToolkit.psd1') -Force
}

Describe 'Test-SctSiteVersion' {
    It 'passes for a supported version' {
        Mock -ModuleName SccmToolkit Get-SctCimData { [pscustomobject]@{ SiteCode = 'CON'; Version = '5.00.9141.1000'; BuildNumber = 9141; Type = 2 } }
        $r = Test-SctSiteVersion -SiteCode CON -AsOf ([datetime]'2026-12-04')
        $r.Status | Should -Be 'Pass'
        $r.Data.Release | Should -Be '2509'
    }
    It 'warns inside the warning window' {
        Mock -ModuleName SccmToolkit Get-SctCimData { [pscustomobject]@{ SiteCode = 'CON'; Version = '5.00.9141.1000'; BuildNumber = 9141; Type = 2 } }
        $r = Test-SctSiteVersion -SiteCode CON -AsOf ([datetime]'2027-04-01')
        $r.Status | Should -Be 'Warning'
        $r.Data.DaysLeft | Should -Be 41
    }
    It 'fails for a version past its support end date' {
        Mock -ModuleName SccmToolkit Get-SctCimData { [pscustomobject]@{ SiteCode = 'CON'; Version = '5.00.9132.1000'; BuildNumber = 9132; Type = 2 } }
        (Test-SctSiteVersion -SiteCode CON -AsOf ([datetime]'2026-12-04')).Status | Should -Be 'Fail'
    }
    It 'fails for an old build that is not in the table' {
        Mock -ModuleName SccmToolkit Get-SctCimData { [pscustomobject]@{ SiteCode = 'CON'; Version = '5.00.8968.1000'; BuildNumber = 8968; Type = 2 } }
        (Test-SctSiteVersion -SiteCode CON).Status | Should -Be 'Fail'
    }
    It 'returns Info for a build newer than the table' {
        Mock -ModuleName SccmToolkit Get-SctCimData { [pscustomobject]@{ SiteCode = 'CON'; Version = '5.00.9999.1000'; BuildNumber = 9999; Type = 2 } }
        (Test-SctSiteVersion -SiteCode CON).Status | Should -Be 'Info'
    }
    It 'returns Error when the site is not found' {
        Mock -ModuleName SccmToolkit Get-SctCimData { }
        (Test-SctSiteVersion -SiteCode CON).Status | Should -Be 'Error'
    }
}

Describe 'Test-SctCoManagement' {
    It 'reports not configured when there are no policies' {
        Mock -ModuleName SccmToolkit Get-SctCimData { }
        $r = Test-SctCoManagement -SiteCode CON
        $r.Status | Should -Be 'Info'
        $r.Summary | Should -Match 'not configured'
    }
    It 'reports production enabled and counts assigned pilot policies' {
        Mock -ModuleName SccmToolkit Get-SctCimData {
            [pscustomobject]@{ LocalizedDisplayName = 'CoMgmtSettingsProd'; IsAssigned = $true }
            [pscustomobject]@{ LocalizedDisplayName = 'CoMgmtSettingsPilotAutoEnroll'; IsAssigned = $true }
            [pscustomobject]@{ LocalizedDisplayName = 'CoMgmtSettingsPilotCP'; IsAssigned = $false }
        }
        $r = Test-SctCoManagement -SiteCode CON
        $r.Summary | Should -Match 'enabled for production'
        $r.Summary | Should -Match 'pilot policies: 1'
        $r.Data.Count | Should -Be 3
    }
}

Describe 'Test-SctClientPush' {
    It 'passes when automatic push is off and Kerberos is required' {
        Mock -ModuleName SccmToolkit Get-SctCimData {
            [pscustomobject]@{ PropertyName = 'SETTINGS'; Value = 0; Value1 = 'Inactive' }
            [pscustomobject]@{ PropertyName = 'ENABLEKERBEROSCHECK'; Value = 3; Value1 = '' }
        }
        $r = Test-SctClientPush -SiteCode CON
        $r.Status | Should -Be 'Pass'
        $r.Data.NtlmFallbackAllowed | Should -BeFalse
    }
    It 'warns when automatic push is on' {
        Mock -ModuleName SccmToolkit Get-SctCimData {
            [pscustomobject]@{ PropertyName = 'SETTINGS'; Value = 0; Value1 = 'Active' }
            [pscustomobject]@{ PropertyName = 'ENABLEKERBEROSCHECK'; Value = 3; Value1 = '' }
        }
        (Test-SctClientPush -SiteCode CON).Status | Should -Be 'Warning'
    }
    It 'warns when NTLM fallback is allowed' {
        Mock -ModuleName SccmToolkit Get-SctCimData {
            [pscustomobject]@{ PropertyName = 'SETTINGS'; Value = 0; Value1 = 'Inactive' }
            [pscustomobject]@{ PropertyName = 'ENABLEKERBEROSCHECK'; Value = 2; Value1 = '' }
        }
        $r = Test-SctClientPush -SiteCode CON
        $r.Status | Should -Be 'Warning'
        $r.Summary | Should -Match 'NTLM'
    }
    It 'returns Error when the setting is missing' {
        Mock -ModuleName SccmToolkit Get-SctCimData { }
        (Test-SctClientPush -SiteCode CON).Status | Should -Be 'Error'
    }
}

Describe 'Test-SctInactiveClient' {
    It 'passes under the limit' {
        Mock -ModuleName SccmToolkit Get-SctCimData { [pscustomobject]@{ ClientsTotal = 200; ClientsActive = 190; ClientsInactive = 10 } }
        $r = Test-SctInactiveClient -SiteCode CON
        $r.Status | Should -Be 'Pass'
        $r.Data.InactivePercent | Should -Be 5
    }
    It 'warns over the limit' {
        Mock -ModuleName SccmToolkit Get-SctCimData { [pscustomobject]@{ ClientsTotal = 200; ClientsActive = 150; ClientsInactive = 50 } }
        (Test-SctInactiveClient -SiteCode CON).Status | Should -Be 'Warning'
    }
    It 'returns Info when the site has no clients' {
        Mock -ModuleName SccmToolkit Get-SctCimData { [pscustomobject]@{ ClientsTotal = 0; ClientsActive = 0; ClientsInactive = 0 } }
        (Test-SctInactiveClient -SiteCode CON).Status | Should -Be 'Info'
    }
}

Describe 'ConvertFrom-SctCoMgmtWorkloadFlag' {
    It 'decodes combined flags' {
        $names = ConvertFrom-SctCoMgmtWorkloadFlag -Value (2 + 16 + 64)
        $names | Should -Be @('Compliance policies', 'Windows Update policies', 'Client apps')
    }
    It 'returns nothing for the base value' {
        (ConvertFrom-SctCoMgmtWorkloadFlag -Value 1).Count | Should -Be 0
    }
}

Describe 'Invoke-SctAssessment' {
    It 'returns one row per check and turns a failed read into an Error row' {
        Mock -ModuleName SccmToolkit Get-SctCimData { throw 'Access denied' }
        $rows = @(Invoke-SctAssessment -SiteCode CON)
        $rows.Count | Should -Be 4
        ($rows | Where-Object { $_.Status -ne 'Error' }).Count | Should -Be 0
    }
}
