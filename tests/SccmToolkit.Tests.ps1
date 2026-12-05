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
        $rows.Count | Should -Be (Get-SctCheck).Count
        $rows[0].Priority | Should -Not -BeNullOrEmpty
        ($rows | Where-Object { $_.Status -ne 'Error' }).Count | Should -Be 0
    }
}

Describe 'Test-SctClientOperatingSystem' {
    It 'counts servers, workstations and other clients' {
        Mock -ModuleName SccmToolkit Get-SctCimData {
            [pscustomobject]@{ ResourceId = 1; OperatingSystemNameandVersion = 'Microsoft Windows NT Workstation 10.0' }
            [pscustomobject]@{ ResourceId = 2; OperatingSystemNameandVersion = 'Microsoft Windows NT Workstation 10.0 (Tablet Edition)' }
            [pscustomobject]@{ ResourceId = 3; OperatingSystemNameandVersion = 'Microsoft Windows NT Server 10.0' }
            [pscustomobject]@{ ResourceId = 4; OperatingSystemNameandVersion = $null }
        }
        $r = Test-SctClientOperatingSystem -SiteCode CON
        $r.Status | Should -Be 'Info'
        $r.Data.Workstations | Should -Be 2
        $r.Data.Servers | Should -Be 1
        $r.Data.Other | Should -Be 1
        $r.Summary | Should -Match 'Servers need their own plan'
    }
    It 'reports a site with no clients' {
        Mock -ModuleName SccmToolkit Get-SctCimData { }
        (Test-SctClientOperatingSystem -SiteCode CON).Summary | Should -Match 'no client records'
    }
}

Describe 'Test-SctApplication' {
    It 'counts deployed, retired and superseded applications' {
        Mock -ModuleName SccmToolkit Get-SctCimData {
            [pscustomobject]@{ CI_ID = 1; IsDeployed = $true; IsExpired = $false; IsSuperseded = $false; NumberOfDeploymentTypes = 2 }
            [pscustomobject]@{ CI_ID = 2; IsDeployed = $false; IsExpired = $true; IsSuperseded = $false; NumberOfDeploymentTypes = 1 }
            [pscustomobject]@{ CI_ID = 3; IsDeployed = $true; IsExpired = $false; IsSuperseded = $true; NumberOfDeploymentTypes = 1 }
        }
        $r = Test-SctApplication -SiteCode CON
        $r.Data.Total | Should -Be 3
        $r.Data.Deployed | Should -Be 2
        $r.Data.Retired | Should -Be 1
        $r.Data.Superseded | Should -Be 1
        $r.Data.DeploymentTypes | Should -Be 4
    }
    It 'handles a site with no applications' {
        Mock -ModuleName SccmToolkit Get-SctCimData { }
        (Test-SctApplication -SiteCode CON).Data.Total | Should -Be 0
    }
}

Describe 'Test-SctTaskSequence' {
    It 'separates task sequences with and without a boot image' {
        Mock -ModuleName SccmToolkit Get-SctCimData {
            [pscustomobject]@{ PackageID = 'CON00001'; BootImageID = 'CON00005' }
            [pscustomobject]@{ PackageID = 'CON00002'; BootImageID = '' }
            [pscustomobject]@{ PackageID = 'CON00003'; BootImageID = $null }
        }
        $r = Test-SctTaskSequence -SiteCode CON
        $r.Data.Total | Should -Be 3
        $r.Data.WithBootImage | Should -Be 1
        $r.Data.WithoutBootImage | Should -Be 2
    }
}

Describe 'Test-SctSoftwareUpdatePoint' {
    It 'lists each update point server once' {
        Mock -ModuleName SccmToolkit Get-SctCimData {
            [pscustomobject]@{ ServerName = 'CM01.contoso.com'; RoleName = 'SMS Software Update Point'; SiteCode = 'CON' }
            [pscustomobject]@{ ServerName = 'CM01.contoso.com'; RoleName = 'SMS Software Update Point'; SiteCode = 'CON' }
            [pscustomobject]@{ ServerName = 'CM02.contoso.com'; RoleName = 'SMS Software Update Point'; SiteCode = 'CON' }
        }
        $r = Test-SctSoftwareUpdatePoint -SiteCode CON
        $r.Data.Count | Should -Be 2
        $r.Summary | Should -Match 'scan source'
    }
    It 'reports when there is none' {
        Mock -ModuleName SccmToolkit Get-SctCimData { }
        (Test-SctSoftwareUpdatePoint -SiteCode CON).Summary | Should -Match 'no software update point'
    }
}

Describe 'Test-SctSiteBackupTask' {
    It 'passes when the backup task is enabled' {
        Mock -ModuleName SccmToolkit Get-SctCimData {
            [pscustomobject]@{ ItemName = 'Rebuild Indexes'; TaskName = 'Rebuild Indexes'; Enabled = $false; DeviceName = ''; DaysOfWeek = 1 }
            [pscustomobject]@{ ItemName = 'Backup SMS Site Server'; TaskName = 'Backup SMS Site Server'; Enabled = $true; DeviceName = ''; DaysOfWeek = 127 }
        }
        (Test-SctSiteBackupTask -SiteCode CON).Status | Should -Be 'Pass'
    }
    It 'warns when the backup task is off' {
        Mock -ModuleName SccmToolkit Get-SctCimData {
            [pscustomobject]@{ ItemName = 'Backup SMS Site Server'; TaskName = 'Backup SMS Site Server'; Enabled = $false; DeviceName = ''; DaysOfWeek = 127 }
        }
        (Test-SctSiteBackupTask -SiteCode CON).Status | Should -Be 'Warning'
    }
    It 'returns Error when the task is not found' {
        Mock -ModuleName SccmToolkit Get-SctCimData { }
        (Test-SctSiteBackupTask -SiteCode CON).Status | Should -Be 'Error'
    }
}

Describe 'Result rows' {
    It 'carry the priority and data source from the check table' {
        Mock -ModuleName SccmToolkit Get-SctCimData { [pscustomobject]@{ ClientsTotal = 10; ClientsActive = 10; ClientsInactive = 0 } }
        $r = Test-SctInactiveClient -SiteCode CON
        $r.Priority | Should -Be 'Medium'
        $r.DataSource | Should -Be 'Documented'
    }
    It 'every check in the table names a command the module exports' {
        foreach ($check in Get-SctCheck) {
            Get-Command -Module SccmToolkit -Name $check.Command -ErrorAction SilentlyContinue | Should -Not -BeNullOrEmpty
            $check.Priority | Should -BeIn @('High', 'Medium', 'Low')
        }
    }
}

Describe 'Test-SctClientPushAccount' {
    It 'passes when no account is configured' {
        Mock -ModuleName SccmToolkit Get-SctCimData { [pscustomobject]@{ PropertyListName = 'Reserved2'; Values = @() } }
        (Test-SctClientPushAccount -SiteCode CON).Status | Should -Be 'Pass'
    }
    It 'warns and lists each account once' {
        Mock -ModuleName SccmToolkit Get-SctCimData {
            [pscustomobject]@{ PropertyListName = 'Reserved2'; Values = @('CONTOSO\svc-push', 'CONTOSO\svc-push2') }
            [pscustomobject]@{ PropertyListName = 'Reserved2'; Values = @('CONTOSO\svc-push') }
        }
        $r = Test-SctClientPushAccount -SiteCode CON
        $r.Status | Should -Be 'Warning'
        $r.Data.Count | Should -Be 2
        $r.DataSource | Should -Be 'Undocumented'
    }
}

Describe 'Test-SctNetworkAccessAccount' {
    It 'passes when the list is empty' {
        Mock -ModuleName SccmToolkit Get-SctCimData {
            [pscustomobject]@{ ClientComponentName = 'Software Distribution'; PropLists = @([pscustomobject]@{ PropertyListName = 'Network Access User Names'; Values = @() }) }
        }
        (Test-SctNetworkAccessAccount -SiteCode CON).Status | Should -Be 'Pass'
    }
    It 'warns when an account is configured' {
        Mock -ModuleName SccmToolkit Get-SctCimData {
            [pscustomobject]@{ ClientComponentName = 'Software Distribution'; PropLists = @(
                    [pscustomobject]@{ PropertyListName = 'Other'; Values = @('x') }
                    [pscustomobject]@{ PropertyListName = 'Network Access User Names'; Values = @('CONTOSO\svc-naa') }) }
        }
        $r = Test-SctNetworkAccessAccount -SiteCode CON
        $r.Status | Should -Be 'Warning'
        $r.Data.Count | Should -Be 1
    }
    It 'returns Error when the component is missing' {
        Mock -ModuleName SccmToolkit Get-SctCimData { }
        (Test-SctNetworkAccessAccount -SiteCode CON).Status | Should -Be 'Error'
    }
}

Describe 'Test-SctDiscoveryMethod' {
    It 'lists enabled and disabled methods' {
        Mock -ModuleName SccmToolkit Get-SctCimData {
            [pscustomobject]@{ ComponentName = 'SMS_AD_SYSTEM_DISCOVERY_AGENT'; Props = @([pscustomobject]@{ PropertyName = 'SETTINGS'; Value = 0; Value1 = 'ACTIVE' }) }
            [pscustomobject]@{ ComponentName = 'SMS_AD_USER_DISCOVERY_AGENT'; Props = @([pscustomobject]@{ PropertyName = 'SETTINGS'; Value = 0; Value1 = 'INACTIVE' }) }
            [pscustomobject]@{ ComponentName = 'SMS_SOMETHING_ELSE_DISCOVERY'; Props = @() }
        }
        $r = Test-SctDiscoveryMethod -SiteCode CON
        $r.Status | Should -Be 'Info'
        $r.Data.Count | Should -Be 2
        $r.Summary | Should -Match 'Active Directory System Discovery'
        $r.Summary | Should -Not -Match 'User Discovery'
    }
    It 'says so when nothing is enabled' {
        Mock -ModuleName SccmToolkit Get-SctCimData {
            [pscustomobject]@{ ComponentName = 'SMS_NETWORK_DISCOVERY'; Props = @([pscustomobject]@{ PropertyName = 'SETTINGS'; Value = 0; Value1 = 'INACTIVE' }) }
        }
        (Test-SctDiscoveryMethod -SiteCode CON).Summary | Should -Match 'No Active Directory or network discovery'
    }
    It 'returns Error when no discovery component is returned' {
        Mock -ModuleName SccmToolkit Get-SctCimData { }
        (Test-SctDiscoveryMethod -SiteCode CON).Status | Should -Be 'Error'
    }
}
