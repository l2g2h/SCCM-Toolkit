# Unit tests for the full site documentation (Get-SctSiteInventory, Export-SctSiteInventory).
# Made-up Contoso rows; the module's single reader, Get-SctCimData, is replaced, so no site is touched.

BeforeAll {
    Import-Module (Join-Path $PSScriptRoot '..\src\SccmToolkit\SccmToolkit.psd1') -Force
}

Describe 'Get-SctSiteInventory' {
    BeforeAll {
        Mock -ModuleName SccmToolkit Get-SctCimData {
            if ($Query -match 'FROM SMS_Package') { return @([pscustomobject]@{ Name = 'Zip tool <b>'; Version = '23'; Manufacturer = 'Contoso'; PackageID = 'CON00012'; PkgSourcePath = '\\con-fs\src\zip'; IsPredefinedPackage = $false; LastRefreshTime = [datetime]'2026-01-02'; ExtraList = @(1, 2) }) }
            if ($Query -match 'FROM SMS_Site$') { return @([pscustomobject]@{ SiteCode = 'CON'; SiteName = 'Contoso'; Type = 2; Version = '5.00.9146.1000' }) }
            if ($Query -match 'FROM SMS_Role') { throw 'Invalid class' }
            if ($Query -match 'FROM SMS_Collection') { return @([pscustomobject]@{ Name = 'B'; CollectionID = 'CON00002' }, [pscustomobject]@{ Name = 'A'; CollectionID = 'CON00001' }) }
            return @()
        }
        Mock -ModuleName SccmToolkit Get-SctFullObject { [pscustomobject]@{ CollectionRules = @() } }
        $script:Inventory = Get-SctSiteInventory -SiteCode CON -SkipApplicationDetail
    }
    It 'returns a listing for every entry of the table except applications when their detail is skipped' {
        $keys = @($script:Inventory.Listings | ForEach-Object { $_.Key })
        $keys | Should -Contain 'packages'
        $keys | Should -Contain 'security-roles'
        $keys | Should -Not -Contain 'applications'
        @($keys | Group-Object | Where-Object { $_.Count -gt 1 }).Count | Should -Be 0
        @($script:Inventory.Listings | ForEach-Object { $_.Group } | Sort-Object -Unique) | Should -Be @('Assign', 'Rebuild', 'Site', 'Updates')
    }
    It 'keeps every property in Data and the page fields in Rows, with dates and lists as text' {
        $packages = $script:Inventory.Listings | Where-Object { $_.Key -eq 'packages' }
        $packages.Status | Should -Be 'Read'
        $packages.Rows[0].Name | Should -Be 'Zip tool <b>'
        $packages.Rows[0].PSObject.Properties.Name | Should -Not -Contain 'ExtraList'
        $packages.Data[0].ExtraList | Should -Be '1; 2'
        $packages.Data[0].LastRefreshTime | Should -Be '2026-01-02T00:00:00'
    }
    It 'says Empty for a listing with no rows and NotRead, with the reason, for a class that cannot be read' {
        ($script:Inventory.Listings | Where-Object { $_.Key -eq 'scripts' }).Status | Should -Be 'Empty'
        $roles = $script:Inventory.Listings | Where-Object { $_.Key -eq 'security-roles' }
        $roles.Status | Should -Be 'NotRead'
        $roles.Note | Should -Match 'Invalid class'
    }
    It 'names a page field the site did not return instead of hiding it' {
        ($script:Inventory.Listings | Where-Object { $_.Key -eq 'sites' }).Note | Should -Match 'no property named: BuildNumber'
    }
    It 'never keeps a property whose name suggests a secret, on the page or in the data' {
        Mock -ModuleName SccmToolkit Get-SctCimData {
            if ($Query -match 'FROM SMS_DistributionPointInfo') { return @([pscustomobject]@{ ServerName = 'con-dp01'; SiteCode = 'CON'; IsPXE = $true; PXEPassword = 'hunter2'; OtherSecretKey = '' }) }
            return @()
        }
        $points = (Get-SctSiteInventory -SiteCode CON -Group Site).Listings | Where-Object { $_.Key -eq 'distribution-points' }
        $points.Rows[0].PXEPassword | Should -Be '(set, not shown)'
        $points.Data[0].OtherSecretKey | Should -Be '(not set)'
        ($points | ConvertTo-Json -Depth 5) | Should -Not -Match 'hunter2'
    }
    It 'sorts a listing by its sort field and reads only the groups asked for' {
        @(($script:Inventory.Listings | Where-Object { $_.Key -eq 'collections' }).Rows | ForEach-Object { $_.Name }) | Should -Be @('A', 'B')
        @((Get-SctSiteInventory -SiteCode CON -Group Updates).Listings | ForEach-Object { $_.Group } | Sort-Object -Unique) | Should -Be @('Updates')
    }
    It 'sends only SELECT queries' {
        Should -Invoke -ModuleName SccmToolkit Get-SctCimData -ParameterFilter { $Query -notmatch '^SELECT ' } -Times 0
    }
}

Describe 'Export-SctSiteInventory' {
    BeforeAll {
        Mock -ModuleName SccmToolkit Get-SctCimData {
            if ($Query -match 'FROM SMS_Package') { return @([pscustomobject]@{ Name = 'Zip tool <b>'; Version = '23'; Manufacturer = 'Contoso'; PackageID = 'CON00012'; PkgSourcePath = '\\con-fs\src\zip'; IsPredefinedPackage = $false; LastRefreshTime = [datetime]'2026-01-02'; ExtraList = @(1, 2) }) }
            if ($Query -match 'FROM SMS_Role') { throw 'Invalid class' }
            return @()
        }
        $script:Out = Join-Path $TestDrive 'doc'
        $script:Result = Get-SctSiteInventory -SiteCode CON -SkipApplicationDetail | Export-SctSiteInventory -Path $script:Out
    }
    It 'writes the front page, a page per group, the whole inventory and two data files per listing' {
        ($script:Result.Files -join ',') | Should -Be 'index.html,rebuild-in-intune.html,who-gets-what.html,windows-updates.html,the-site.html,site-inventory.json,site-data.xlsx'
        foreach ($file in $script:Result.Files) { Test-Path -LiteralPath (Join-Path $script:Out $file) | Should -Be $true }
        Test-Path -LiteralPath (Join-Path $script:Out 'data\packages.csv') | Should -Be $true
        Test-Path -LiteralPath (Join-Path $script:Out 'data\packages.json') | Should -Be $true
        $script:Result.NotRead | Should -Be 1
    }
    It 'encodes text from the site on the page and keeps every property in the JSON file' {
        (Get-Content -LiteralPath (Join-Path $script:Out 'rebuild-in-intune.html') -Raw) | Should -Match 'Zip tool &lt;b&gt;'
        $data = @(Get-Content -LiteralPath (Join-Path $script:Out 'data\packages.json') -Raw | ConvertFrom-Json)
        @($data | ForEach-Object { $_ })[0].ExtraList | Should -Be '1; 2'
        (Get-Content -LiteralPath (Join-Path $script:Out 'data\packages.csv'))[0] | Should -Match '"Name","Version","Manufacturer"'
    }
    It 'writes a header-only CSV for an empty listing and says so on the page' {
        @(Get-Content -LiteralPath (Join-Path $script:Out 'data\scripts.csv')).Count | Should -Be 1
        (Get-Content -LiteralPath (Join-Path $script:Out 'rebuild-in-intune.html') -Raw) | Should -Match 'None at this site'
        (Get-Content -LiteralPath (Join-Path $script:Out 'index.html') -Raw) | Should -Match 'Could not be read'
    }
}

Describe 'The listings that fetch each object in full' {
    BeforeAll {
        Mock -ModuleName SccmToolkit Get-SctCimData {
            if ($Query -match 'FROM SMS_Collection WHERE IsBuiltIn = 0') { return @([pscustomobject]@{ Name = 'All laptops'; CollectionID = 'CON00010' }, [pscustomobject]@{ Name = 'Broken'; CollectionID = 'CON00012' }, [pscustomobject]@{ Name = 'Empty'; CollectionID = 'CON00011' }) }
            if ($Query -match 'FROM SMS_CollectionSettings') { return @([pscustomobject]@{ CollectionID = 'CON00010'; Kind = 'Settings' }) }
            if ($Query -match 'FROM SMS_TaskSequencePackage') { return @([pscustomobject]@{ Name = 'Build Windows 11'; PackageID = 'CON00020' }) }
            if ($Query -match 'FROM SMS_ClientSettingsDefault') { return @([pscustomobject]@{ Name = 'Default'; IsDefault = $true }) }
            if ($Query -match 'FROM SMS_ClientSettings$') { return @([pscustomobject]@{ Name = 'Workstations'; Priority = 1 }) }
            if ($Query -match 'FROM SMS_SCI_ClientConfig') { return @([pscustomobject]@{ SiteCode = 'CON'; ItemName = 'Client Properties'; ClientComponentName = 'Configuration Management Agent'; Props = @([pscustomobject]@{ PropertyName = 'Push Enabled'; Value = 1; Value1 = ''; Value2 = '' }, [pscustomobject]@{ PropertyName = 'Push Account Password'; Value = 0; Value1 = 'hunter2'; Value2 = '' }); PropLists = @() }) }
            if ($Query -match 'FROM SMS_SCI_SysResUse') { return @([pscustomobject]@{ SiteCode = 'CON'; RoleName = 'SMS Distribution Point'; NetworkOSPath = '\\con-dp01.contoso.example'; Props = @([pscustomobject]@{ PropertyName = 'IsPXE'; Value = 1; Value1 = ''; Value2 = '' }); PropLists = @() }) }
            if ($Query -match 'FROM SMS_SCI_SiteDefinition') { return @([pscustomobject]@{ SiteCode = 'CON'; SiteName = 'Contoso primary'; Props = @([pscustomobject]@{ PropertyName = 'IISSSLState'; Value = 224; Value1 = ''; Value2 = '' }); PropLists = @() }) }
            if ($Query -match 'FROM SMS_SCI_Component') {
                return @(
                    [pscustomobject]@{ SiteCode = 'CON'; ComponentName = 'SMS_AD_SYSTEM_DISCOVERY_AGENT'; Props = @([pscustomobject]@{ PropertyName = 'SETTINGS'; Value = 0; Value1 = 'ACTIVE'; Value2 = '' }); PropLists = @([pscustomobject]@{ PropertyListName = 'AD Containers'; Values = @('LDAP://OU=PCs,DC=contoso,DC=example', '0') }) }
                    [pscustomobject]@{ SiteCode = 'CON'; ComponentName = 'SMS_POLICY_PROVIDER'; Props = @([pscustomobject]@{ PropertyName = 'X'; Value = 1; Value1 = ''; Value2 = '' }); PropLists = @() }
                    [pscustomobject]@{ SiteCode = 'CON'; ComponentName = 'SMS_WSUS_CONFIGURATION_MANAGER'; Props = @([pscustomobject]@{ PropertyName = 'Sync Supersedence Age'; Value = 3; Value1 = ''; Value2 = '' }); PropLists = @([pscustomobject]@{ PropertyListName = 'SupportedUpdateLanguages'; Values = @('en', 'de') }) }
                )
            }
            return @()
        }
        Mock -ModuleName SccmToolkit Get-SctFullObject {
            if ($Object.PSObject.Properties['Name'] -and $Object.Name -eq 'All laptops') {
                return [pscustomobject]@{ CollectionRules = @(
                        [pscustomobject]@{ RuleClass = 'SMS_CollectionRuleQuery'; RuleName = 'Laptops'; QueryExpression = 'select * from SMS_R_System where IsLaptop = 1' }
                        [pscustomobject]@{ RuleClass = 'SMS_CollectionRuleDirect'; RuleName = 'CON-PC-001'; ResourceID = 16777220 }
                        [pscustomobject]@{ RuleClass = 'SMS_CollectionRuleIncludeCollection'; RuleName = 'Pilot'; IncludeCollectionID = 'CON00002' }
                        [pscustomobject]@{ RuleClass = 'SMS_CollectionRuleExcludeCollection'; RuleName = 'Not servers'; ExcludeCollectionID = 'CON00003' }) }
            }
            if ($Object.PSObject.Properties['Name'] -and $Object.Name -eq 'Broken') { throw 'Access denied' }
            if ($Object.PSObject.Properties['Name'] -and $Object.Name -eq 'Empty') { return [pscustomobject]@{ CollectionRules = @() } }
            if ($Object.PSObject.Properties['PackageID']) { return [pscustomobject]@{ Sequence = '<sequence version="3.10"><group name="Install"><step type="SMS_TaskSequence_ApplyOperatingSystemAction" name="Apply OS"><action>OSDApplyOS.exe /image:CON00030</action></step><group name="Drivers" disable="true"><step type="SMS_TaskSequence_RunCommandLineAction" name="Run"><action>cmd /c echo</action></step></group></group><step type="SMS_TaskSequence_RebootAction" name="Last"><action>smsboot.exe</action></step></sequence>' } }
            if ($Object.PSObject.Properties['Priority']) { return [pscustomobject]@{ AgentConfigurations = @([pscustomobject]@{ RuleClass = 'SMS_SoftwareUpdatesClientConfig'; AgentID = 9; Enabled = $true; ScanSchedule = '0001'; Unset = $null }) } }
            if ($Object.PSObject.Properties['IsDefault']) { return [pscustomobject]@{ AgentConfigurations = @([pscustomobject]@{ RuleClass = 'SMS_ClientAgentConfig'; AgentID = 1; PolicyRequestAssignmentTimeout = 60 }) } }
            return [pscustomobject]@{ ServiceWindows = @([pscustomobject]@{ Name = 'Sunday night'; Description = ''; IsEnabled = $true; ServiceWindowType = 1; Duration = 240; StartTime = '20260104020000.000000+***'; RecurrenceType = 3 }) }
        }
        $script:Detail = Get-SctSiteInventory -SiteCode CON -SkipApplicationDetail
        $script:Rows = { param($key) @(($script:Detail.Listings | Where-Object { $_.Key -eq $key }).Rows) }
    }
    It 'lists every membership rule by kind, says when a collection has none, and reports one that cannot be read without stopping' {
        $rules = @(& $script:Rows 'collection-rules')
        @($rules | Where-Object { $_.Collection -eq 'All laptops' } | ForEach-Object { $_.RuleType }) | Should -Be @('Query', 'Direct member', 'Include collection', 'Exclude collection')
        ($rules | Where-Object { $_.RuleType -eq 'Query' }).Definition | Should -Match 'IsLaptop = 1'
        ($rules | Where-Object { $_.RuleType -eq 'Exclude collection' }).Definition | Should -Be 'CON00003'
        ($rules | Where-Object { $_.Collection -eq 'Empty' }).RuleType | Should -Be '(no rules)'
        ($rules | Where-Object { $_.Collection -eq 'Broken' }).Definition | Should -Match 'Access denied'
    }
    It 'lists maintenance windows with their length and recurrence' {
        $windows = @(& $script:Rows 'maintenance-windows')
        $windows.Count | Should -Be 1
        $windows[0].Name | Should -Be 'Sunday night'
        $windows[0].DurationMinutes | Should -Be 240
    }
    It 'lists task sequence groups and steps in order, with the group each sits in' {
        $steps = @(& $script:Rows 'task-sequence-steps')
        @($steps | ForEach-Object { "$($_.Order) $($_.Kind) $($_.Name)" }) | Should -Be @('1 Group Install', '2 Step Apply OS', '3 Group Drivers', '4 Step Run', '5 Step Last')
        ($steps | Where-Object { $_.Name -eq 'Run' }).Group | Should -Be 'Install > Drivers'
        ($steps | Where-Object { $_.Name -eq 'Drivers' }).Disabled | Should -Be $true
        ($steps | Where-Object { $_.Name -eq 'Apply OS' }).Action | Should -Match 'OSDApplyOS'
    }
    It 'lists each value of a custom client settings object and leaves unset ones out' {
        $values = @(& $script:Rows 'client-setting-values')
        @($values | ForEach-Object { "$($_.ClientSettings): $($_.Setting)" }) | Should -Be @('Default Client Settings: PolicyRequestAssignmentTimeout', 'Workstations: Enabled', 'Workstations: ScanSchedule')
        $values[1].Agent | Should -Be 'SoftwareUpdatesClientConfig'
    }
    It 'lists the settings of discovery methods only' {
        $settings = @(& $script:Rows 'discovery-settings')
        @($settings | ForEach-Object { $_.Method } | Sort-Object -Unique) | Should -Be @('SMS_AD_SYSTEM_DISCOVERY_AGENT')
        ($settings | Where-Object { $_.Setting -eq 'AD Containers' }).Value1 | Should -Match '^LDAP://OU=PCs'
    }
    It 'leaves the four slow listings out with -SkipObjectDetail but keeps discovery, which needs no second read' {
        $keys = @((Get-SctSiteInventory -SiteCode CON -SkipApplicationDetail -SkipObjectDetail).Listings | ForEach-Object { $_.Key })
        foreach ($key in 'collection-rules', 'maintenance-windows', 'task-sequence-steps', 'client-setting-values') { $keys | Should -Not -Contain $key }
        $keys | Should -Contain 'discovery-settings'
    }
    It 'lists site settings, role settings, client components and update point settings as the site stores them' {
        (@(& $script:Rows 'site-definition'))[0].Setting | Should -Be 'IISSSLState'
        (@(& $script:Rows 'site-system-role-settings'))[0].Item | Should -Be 'SMS Distribution Point on con-dp01.contoso.example'
        $update = @(& $script:Rows 'update-point-settings')
        @($update | ForEach-Object { $_.Item } | Sort-Object -Unique) | Should -Be @('SMS_WSUS_CONFIGURATION_MANAGER')
        ($update | Where-Object { $_.Setting -eq 'SupportedUpdateLanguages' }).Value1 | Should -Be 'en; de'
    }
    It 'gives no row and no error for a default client settings object without values (as a live 2603 site has it)' {
        Mock -ModuleName SccmToolkit Get-SctCimData {
            if ($Query -match 'FROM SMS_ClientSettingsDefault') { return @([pscustomobject]@{ Name = 'Default Settings'; SettingsID = 0; Type = 0 }) }
            if ($Query -match 'FROM SMS_ClientSettings$') { return @([pscustomobject]@{ Name = 'Broken custom'; Priority = 2 }) }
            return @()
        }
        Mock -ModuleName SccmToolkit Get-SctFullObject { $Object }
        $listing = (Get-SctSiteInventory -SiteCode CON -Group Assign -SkipApplicationDetail).Listings | Where-Object { $_.Key -eq 'client-setting-values' }
        @($listing.Rows | Where-Object { $_.ClientSettings -eq 'Default Client Settings' }).Count | Should -Be 0
        # A custom object without the property is unexpected and is still reported.
        $broken = @($listing.Rows | Where-Object { $_.ClientSettings -eq 'Broken custom' })
        $broken.Count | Should -Be 1
        $broken[0].Agent | Should -Be '(could not be read)'
    }
    It 'never shows the value of a setting whose name suggests a secret' {
        $client = @(& $script:Rows 'client-component-settings')
        ($client | Where-Object { $_.Setting -eq 'Push Enabled' }).Value | Should -Be 1
        ($client | Where-Object { $_.Setting -eq 'Push Account Password' }).Value1 | Should -Be '(not shown)'
        (($script:Detail.Listings | Where-Object { $_.Key -eq 'client-component-settings' }).Data | ConvertTo-Json -Depth 4) | Should -Not -Match 'hunter2'
    }
    It 'asks the site for only three fields of the app registrations, so that no secret is read' {
        $query = & (Get-Module SccmToolkit) { ($script:SctInventoryTable | Where-Object { $_.Key -eq 'cloud-apps' }).Query }
        $query | Should -Be 'SELECT ID, IsClientApp, SecretKeyExpiry FROM SMS_AAD_Application_Ex'
    }
    It 'writes the raw data as one Excel workbook with a contents sheet and a sheet per listing' {
        $out = Join-Path $TestDrive 'workbook'
        $result = $script:Detail | Export-SctSiteInventory -Path $out
        $result.Files | Should -Contain 'site-data.xlsx'
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        $zip = [System.IO.Compression.ZipFile]::OpenRead((Join-Path $out 'site-data.xlsx'))
        try {
            $read = { param($name) $reader = New-Object System.IO.StreamReader(($zip.Entries | Where-Object { $_.FullName -eq $name }).Open()); try { $reader.ReadToEnd() } finally { $reader.Dispose() } }
            $book = [xml](& $read 'xl/workbook.xml')
            $sheetNames = @($book.workbook.sheets.sheet | ForEach-Object { $_.name })
            $sheetNames[0] | Should -Be 'Contents'
            $sheetNames.Count | Should -Be (@($script:Detail.Listings).Count + 1)
            @($sheetNames | Where-Object { $_.Length -gt 31 }).Count | Should -Be 0
            @($sheetNames | Sort-Object -Unique).Count | Should -Be $sheetNames.Count
            $index = [array]::IndexOf($sheetNames, 'client-component-settings') + 1
            $sheet = & $read "xl/worksheets/sheet$index.xml"
            { [xml]$sheet } | Should -Not -Throw
            $sheet | Should -Match 'Push Enabled'
            $sheet | Should -Not -Match 'hunter2'
            (Join-Path $out 'index.html') | Should -FileContentMatch 'site-data.xlsx'
        }
        finally { $zip.Dispose() }
    }
}
