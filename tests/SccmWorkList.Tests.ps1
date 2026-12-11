# Tests for the migration work lists. They are built from an inventory object, so no site and no mock is needed.
BeforeAll {
    Import-Module (Join-Path (Split-Path -Parent $PSScriptRoot) 'src/SccmToolkit/SccmToolkit.psd1') -Force
    function script:New-Listing {
        param([string] $Key, [object[]] $Data, [string] $Status = 'Read', [string] $Note = '')
        [pscustomobject]@{ Key = $Key; Group = 'Rebuild'; GroupTitle = 'x'; Title = $Key; Why = ''; Status = $Status; Note = $Note; Columns = @(); Rows = $Data; Data = $Data }
    }
    $script:Listings = @(
        (New-Listing 'applications' @(
            [pscustomobject]@{ Application = 'Contoso Reader'; Version = '5'; Deployed = $true; Retired = $false; Superseded = $false; DeploymentType = 'MSI'; Technology = 'MSI'; InstallCommand = 'msiexec /i reader.msi /qn'; UninstallCommand = ''; Detection = 'Product code'; RunsAs = 'System'; ContentSource = '\\con-fs\src\reader' }
            [pscustomobject]@{ Application = 'Old Viewer'; Version = '1'; Deployed = $false; Retired = $true; Superseded = $false; DeploymentType = 'Script'; Technology = 'Script'; InstallCommand = 'setup.exe'; UninstallCommand = ''; Detection = ''; RunsAs = 'System'; ContentSource = '' }
            [pscustomobject]@{ Application = 'Virtual Tool'; Version = '2'; Deployed = $true; Retired = $false; Superseded = $false; DeploymentType = 'App-V 5'; Technology = 'AppV5X'; InstallCommand = ''; UninstallCommand = ''; Detection = ''; RunsAs = ''; ContentSource = '' }
        ))
        (New-Listing 'packages' @([pscustomobject]@{ Name = 'Zip tool'; Version = '23'; PackageID = 'CON00012'; PkgSourcePath = '\\con-fs\src\zip'; IsPredefinedPackage = $false }, [pscustomobject]@{ Name = 'Configuration Manager Client Package'; PackageID = 'CON00001'; IsPredefinedPackage = $true }))
        (New-Listing 'programs' @([pscustomobject]@{ PackageID = 'CON00012'; ProgramName = 'Install'; CommandLine = 'setup.exe /S' }))
        (New-Listing 'deployments' @(
            [pscustomobject]@{ SoftwareName = 'Contoso Reader'; CollectionName = 'All laptops'; CollectionID = 'CON00010'; NumberTargeted = 400; NumberSuccess = 380 }
            [pscustomobject]@{ SoftwareName = 'Build Windows 11'; CollectionName = 'Build targets'; CollectionID = 'CON00011'; NumberTargeted = 5; NumberSuccess = 0 }
        ))
        (New-Listing 'collections' @(
            [pscustomobject]@{ Name = 'All laptops'; CollectionID = 'CON00010'; CollectionType = 2; MemberCount = 412; IsBuiltIn = $false }
            [pscustomobject]@{ Name = 'Build targets'; CollectionID = 'CON00011'; CollectionType = 2; MemberCount = 5; IsBuiltIn = $false }
            [pscustomobject]@{ Name = 'Nothing uses me'; CollectionID = 'CON00013'; CollectionType = 2; MemberCount = 9; IsBuiltIn = $false }
        ))
        (New-Listing 'collection-rules' @(
            [pscustomobject]@{ CollectionID = 'CON00010'; RuleType = 'Query'; RuleName = 'Laptops'; Definition = 'select * from SMS_R_System' }
            [pscustomobject]@{ CollectionID = 'CON00011'; RuleType = 'Direct'; RuleName = 'PC1'; Definition = 'ResourceID 1' }
            [pscustomobject]@{ CollectionID = 'CON00011'; RuleType = 'Exclude'; RuleName = 'Servers'; Definition = 'CON00099' }
        ))
        (New-Listing 'maintenance-windows' @())
        (New-Listing 'baselines' @([pscustomobject]@{ LocalizedDisplayName = 'BitLocker on'; IsAssigned = $true; AssignedCount = 2; DateLastModified = '2026-01-01' }))
        (New-Listing 'antimalware' @() 'NotRead' 'Invalid class')
        (New-Listing 'task-sequences' @([pscustomobject]@{ Name = 'Build Windows 11'; PackageID = 'CON00020' }, [pscustomobject]@{ Name = 'Fix printers'; PackageID = 'CON00021' }))
        (New-Listing 'task-sequence-steps' @(
            [pscustomobject]@{ TaskSequence = 'Build Windows 11'; Kind = 'Group'; Type = ''; Disabled = $false }
            [pscustomobject]@{ TaskSequence = 'Build Windows 11'; Kind = 'Step'; Type = 'SMS_TaskSequence_ApplyOperatingSystemAction'; Disabled = $false }
            [pscustomobject]@{ TaskSequence = 'Build Windows 11'; Kind = 'Step'; Type = 'SMS_TaskSequence_InstallApplicationAction'; Disabled = $true }
            [pscustomobject]@{ TaskSequence = 'Fix printers'; Kind = 'Step'; Type = 'SMS_TaskSequence_RunCommandLineAction'; Disabled = $false }
        ))
    )
    $script:Inventory = [pscustomobject]@{ Tool = 'SccmToolkit'; Version = 'test'; SiteCode = 'CON'; ReadAt = '2026-12-11 09:00'; Listings = $script:Listings }
    $script:Work = $script:Inventory | Get-SctMigrationWorkList
    $script:List = { param($key) $script:Work.Lists | Where-Object { $_.Key -eq $key } }
}

Describe 'Get-SctMigrationWorkList' {
    It 'returns the four lists, each with an empty Keep column for the customer to fill in' {
        @($script:Work.Lists | ForEach-Object { $_.Key }) | Should -Be @('apps', 'collections', 'policies', 'task-sequences')
        foreach ($list in $script:Work.Lists) {
            @($list.Columns | Where-Object { $_ -like 'Keep?*' }).Count | Should -Be 1
            $keep = @($list.Columns | Where-Object { $_ -like 'Keep?*' })[0]
            @($list.Rows | Where-Object { $_.$keep -ne '' }).Count | Should -Be 0
        }
    }
    It 'routes applications by use and technology, and leaves built-in packages out' {
        $apps = (& $script:List 'apps').Rows
        @($apps | ForEach-Object { $_.Name }) | Should -Not -Contain 'Configuration Manager Client Package'
        $reader = $apps | Where-Object { $_.Name -eq 'Contoso Reader' }
        $reader.'Suggested route' | Should -Match 'Enterprise App catalog'
        $reader.'Reported success' | Should -Be 380
        $reader.'Deployed to' | Should -Be 'All laptops'
        ($apps | Where-Object { $_.Name -eq 'Old Viewer' }).'Suggested route' | Should -Match '^Likely retire'
        ($apps | Where-Object { $_.Name -eq 'Virtual Tool' }).'Suggested route' | Should -Match 'no App-V app type'
        $zip = $apps | Where-Object { $_.Name -eq 'Zip tool' }
        $zip.'In use' | Should -Be 'Not deployed'
        $zip.'Install command' | Should -Be 'Install: setup.exe /S'
    }
    It 'lists only collections something depends on, and suggests a route by their rules' {
        $collections = (& $script:List 'collections').Rows
        @($collections | ForEach-Object { $_.Collection }) | Should -Be @('All laptops', 'Build targets')
        ($collections | Where-Object { $_.Collection -eq 'All laptops' }).'Suggested route' | Should -Match 'dynamic Entra group'
        $build = $collections | Where-Object { $_.Collection -eq 'Build targets' }
        $build.'Suggested route' | Should -Match '^Collection synchronization'
        $build.Rules | Should -Be '1 Direct, 1 Exclude'
    }
    It 'names the kind of Intune policy per object and says which listings were missing or unread' {
        $policies = & $script:List 'policies'
        $policies.Rows[0].Kind | Should -Be 'Configuration baseline'
        $policies.Rows[0].'In use' | Should -Be 'Deployed (2)'
        $policies.Note | Should -Match "'antimalware' could not be read from the site: Invalid class"
        $policies.Note | Should -Match "'client-settings' is not in this inventory"
    }
    It 'tells a Windows build from another task sequence and counts its steps without the groups' {
        $sequences = (& $script:List 'task-sequences').Rows
        $build = $sequences | Where-Object { $_.'Task sequence' -eq 'Build Windows 11' }
        $build.Steps | Should -Be 2
        $build.'Application and package steps' | Should -Be 1
        $build.'Disabled steps' | Should -Be 1
        $build.'Suggested route' | Should -Match '^Builds or upgrades Windows: Windows Autopilot'
        ($sequences | Where-Object { $_.'Task sequence' -eq 'Fix printers' }).'Suggested route' | Should -Match '^Not deployed\. IT to confirm'
    }
    It 'never suggests retiring something when the deployments could not be read' {
        $unread = @($script:Listings | Where-Object { $_.Key -ne 'deployments' }) + @(New-Listing 'deployments' @() 'NotRead' 'Access denied')
        $work = [pscustomobject]@{ Tool = 'SccmToolkit'; Version = 'test'; SiteCode = 'CON'; ReadAt = ''; Listings = $unread } | Get-SctMigrationWorkList
        $zip = ($work.Lists | Where-Object { $_.Key -eq 'apps' }).Rows | Where-Object { $_.Name -eq 'Zip tool' }
        $zip.'In use' | Should -Be 'Unknown'
        $zip.'Suggested route' | Should -Not -Match 'Likely retire'
        @(($work.Lists | Where-Object { $_.Key -eq 'collections' }).Rows).Count | Should -Be 3
        (($work.Lists | Where-Object { $_.Key -eq 'task-sequences' }).Rows | Where-Object { $_.'Task sequence' -eq 'Fix printers' }).'In use' | Should -Be 'Unknown'
    }
}

Describe 'Export-SctMigrationWorkList' {
    It 'writes the page, a CSV per list and the workbook, keeping long columns off the page' {
        $out = Join-Path $TestDrive 'work-lists'
        $result = $script:Work | Export-SctMigrationWorkList -Path $out
        $result.Files | Should -Be @('work-lists.html', 'apps.csv', 'collections.csv', 'policies.csv', 'task-sequences.csv', 'work-lists.xlsx')
        $result.Rows.apps | Should -Be 4
        $page = Get-Content -LiteralPath (Join-Path $out 'work-lists.html') -Raw
        $page | Should -Match 'Contoso Reader'
        $page | Should -Not -Match 'msiexec /i reader\.msi'
        $page | Should -Match 'Incomplete:'
        (Import-Csv -LiteralPath (Join-Path $out 'apps.csv') | Where-Object { $_.Name -eq 'Contoso Reader' }).'Install command' | Should -Be 'msiexec /i reader.msi /qn'
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        $zip = [System.IO.Compression.ZipFile]::OpenRead((Join-Path $out 'work-lists.xlsx'))
        try { @($zip.Entries | Where-Object { $_.FullName -like 'xl/worksheets/sheet*.xml' }).Count | Should -Be 4 } finally { $zip.Dispose() }
    }
}
