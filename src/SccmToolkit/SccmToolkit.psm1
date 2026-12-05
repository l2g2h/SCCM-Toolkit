# SccmToolkit - read-only assessment checks for a Configuration Manager site.
# MIT License. See LICENSE in the repository root.
# Works in Windows PowerShell 5.1 and PowerShell 7. Reads the SMS Provider over CIM. Changes nothing.

Set-StrictMode -Version 2.0

# Source: https://learn.microsoft.com/intune/configmgr/core/servers/manage/updates#baseline-and-update-versions
# Read 2026-12-04. Add a row when Microsoft publishes a new version.
$script:SctSupportTable = @(
    [pscustomobject]@{ Build = 9152; Version = '2609'; SupportEnd = [datetime]'2028-03-28' }
    [pscustomobject]@{ Build = 9146; Version = '2603'; SupportEnd = [datetime]'2027-11-05' }
    [pscustomobject]@{ Build = 9141; Version = '2509'; SupportEnd = [datetime]'2027-05-12' }
    [pscustomobject]@{ Build = 9135; Version = '2503'; SupportEnd = [datetime]'2026-09-30' }
    [pscustomobject]@{ Build = 9132; Version = '2409'; SupportEnd = [datetime]'2026-06-04' }
    [pscustomobject]@{ Build = 9128; Version = '2403'; SupportEnd = [datetime]'2025-10-22' }
    [pscustomobject]@{ Build = 9122; Version = '2309'; SupportEnd = [datetime]'2025-04-09' }
    [pscustomobject]@{ Build = 9106; Version = '2303'; SupportEnd = [datetime]'2024-10-10' }
    [pscustomobject]@{ Build = 9096; Version = '2211'; SupportEnd = [datetime]'2024-06-05' }
    [pscustomobject]@{ Build = 9088; Version = '2207'; SupportEnd = [datetime]'2024-02-12' }
)

# Every check, in run order. Priority follows the project's check list:
# High = Microsoft documents it as blocking a cutover, or it is a known attack path; Medium = needs a
# replacement or cleanup decision; Low = context. DataSource says whether Microsoft documents what the check
# reads. 'Undocumented' checks need confirming against a live site.
$script:SctCheckTable = @(
    [pscustomobject]@{ Id = 'SCT.SITE.001'; Command = 'Test-SctSiteVersion'; Priority = 'Medium'; DataSource = 'Documented' }
    [pscustomobject]@{ Id = 'SCT.SITE.002'; Command = 'Test-SctSiteBackupTask'; Priority = 'High'; DataSource = 'Documented' }
    [pscustomobject]@{ Id = 'SCT.COMGMT.001'; Command = 'Test-SctCoManagement'; Priority = 'High'; DataSource = 'Undocumented' }
    [pscustomobject]@{ Id = 'SCT.COMGMT.002'; Command = 'Test-SctCoMgmtWorkload'; Priority = 'High'; DataSource = 'Undocumented' }
    [pscustomobject]@{ Id = 'SCT.COMGMT.005'; Command = 'Test-SctCoManagedDevice'; Priority = 'High'; DataSource = 'Undocumented' }
    [pscustomobject]@{ Id = 'SCT.JOIN.001'; Command = 'Test-SctDeviceJoinState'; Priority = 'High'; DataSource = 'Undocumented' }
    [pscustomobject]@{ Id = 'SCT.CLOUD.001'; Command = 'Test-SctCloudManagementGateway'; Priority = 'High'; DataSource = 'Undocumented' }
    [pscustomobject]@{ Id = 'SCT.CLIENT.001'; Command = 'Test-SctClientPush'; Priority = 'High'; DataSource = 'Undocumented' }
    [pscustomobject]@{ Id = 'SCT.CLIENT.003'; Command = 'Test-SctClientPushAccount'; Priority = 'High'; DataSource = 'Undocumented' }
    [pscustomobject]@{ Id = 'SCT.ACCT.001'; Command = 'Test-SctNetworkAccessAccount'; Priority = 'High'; DataSource = 'Undocumented' }
    [pscustomobject]@{ Id = 'SCT.DISC.001'; Command = 'Test-SctDiscoveryMethod'; Priority = 'High'; DataSource = 'Undocumented' }
    [pscustomobject]@{ Id = 'SCT.CLIENT.002'; Command = 'Test-SctInactiveClient'; Priority = 'Medium'; DataSource = 'Documented' }
    [pscustomobject]@{ Id = 'SCT.CLIENT.006'; Command = 'Test-SctClientOperatingSystem'; Priority = 'High'; DataSource = 'Documented' }
    [pscustomobject]@{ Id = 'SCT.SUP.001'; Command = 'Test-SctSoftwareUpdatePoint'; Priority = 'High'; DataSource = 'Documented' }
    [pscustomobject]@{ Id = 'SCT.REPL.001'; Command = 'Test-SctApplication'; Priority = 'High'; DataSource = 'Documented' }
    [pscustomobject]@{ Id = 'SCT.REPL.003'; Command = 'Test-SctTaskSequence'; Priority = 'High'; DataSource = 'Documented' }
    [pscustomobject]@{ Id = 'SCT.OPS.001'; Command = 'Test-SctComponentStatus'; Priority = 'Medium'; DataSource = 'Documented' }
    [pscustomobject]@{ Id = 'SCT.OPS.002'; Command = 'Test-SctSiteSystemStatus'; Priority = 'Medium'; DataSource = 'Documented' }
    [pscustomobject]@{ Id = 'SCT.OPS.003'; Command = 'Test-SctUpdateSync'; Priority = 'Medium'; DataSource = 'Documented' }
    [pscustomobject]@{ Id = 'SCT.OPS.004'; Command = 'Test-SctBoundaryWithoutGroup'; Priority = 'Low'; DataSource = 'Documented' }
    [pscustomobject]@{ Id = 'SCT.SEC.001'; Command = 'Test-SctPxePassword'; Priority = 'Medium'; DataSource = 'Undocumented' }
    [pscustomobject]@{ Id = 'SCT.SEC.002'; Command = 'Test-SctBootImageCommandSupport'; Priority = 'Medium'; DataSource = 'Documented' }
    [pscustomobject]@{ Id = 'SCT.SEC.003'; Command = 'Test-SctAdministrator'; Priority = 'Medium'; DataSource = 'Documented' }
    [pscustomobject]@{ Id = 'SCT.SEC.004'; Command = 'Test-SctForest'; Priority = 'Medium'; DataSource = 'Undocumented' }
)

function Get-SctCimData {
    <#
    .SYNOPSIS
    The single place where the module reads from a site. Unit tests replace this function.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string] $Query,
        [string] $SiteCode,
        [string] $SiteServer = 'localhost',
        [string] $Namespace,
        $CimSession
    )
    if (-not $Namespace) {
        if (-not $SiteCode) { throw 'SiteCode is required when no Namespace is given.' }
        $Namespace = 'root\sms\site_{0}' -f $SiteCode
    }
    $cimParams = @{ Namespace = $Namespace; Query = $Query; ErrorAction = 'Stop' }
    if ($CimSession) {
        $cimParams['CimSession'] = $CimSession
    }
    elseif ($SiteServer -and $SiteServer -notin @('localhost', '.', $env:COMPUTERNAME)) {
        $cimParams['ComputerName'] = $SiteServer
    }
    Get-CimInstance @cimParams
}

function New-SctResult {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string] $Id,
        [Parameter(Mandatory = $true)][string] $Name,
        [Parameter(Mandatory = $true)][string] $Area,
        [Parameter(Mandatory = $true)][ValidateSet('Pass', 'Warning', 'Fail', 'Info', 'Error')][string] $Status,
        [Parameter(Mandatory = $true)][string] $Summary,
        [string] $SiteCode,
        [string] $Source,
        $Data
    )
    $meta = $script:SctCheckTable | Where-Object { $_.Id -eq $Id } | Select-Object -First 1
    $priority = $null; $dataSource = $null
    if ($meta) { $priority = $meta.Priority; $dataSource = $meta.DataSource }
    [pscustomobject]@{
        PSTypeName = 'SccmToolkit.Result'
        Id         = $Id
        Name       = $Name
        Area       = $Area
        Priority   = $priority
        Status     = $Status
        Summary    = $Summary
        SiteCode   = $SiteCode
        Source     = $Source
        DataSource = $dataSource
        Data       = $Data
        CheckedAt  = (Get-Date)
    }
}

function Get-SctSupportTable {
    <#
    .SYNOPSIS
    Returns the Configuration Manager version and support end date table the module uses.
    #>
    [CmdletBinding()]
    param()
    $script:SctSupportTable
}

function Get-SctSiteCode {
    <#
    .SYNOPSIS
    Finds the site code served by the SMS Provider on a server.
    #>
    [CmdletBinding()]
    param(
        [string] $SiteServer = 'localhost',
        $CimSession
    )
    $rows = @(Get-SctCimData -Namespace 'root\sms' -SiteServer $SiteServer -CimSession $CimSession `
            -Query 'SELECT SiteCode, ProviderForLocalSite FROM SMS_ProviderLocation')
    $local = @($rows | Where-Object { $_.ProviderForLocalSite })
    if ($local.Count -gt 0) { return [string]$local[0].SiteCode }
    if ($rows.Count -gt 0) { return [string]$rows[0].SiteCode }
    throw "No SMS Provider found on '$SiteServer'."
}

function ConvertFrom-SctCoMgmtWorkloadFlag {
    <#
    .SYNOPSIS
    Turns a co-management workload number into the list of workloads it stands for.
    .NOTES
    Flag values as listed in https://learn.microsoft.com/troubleshoot/mem/intune/comanage-configmgr/troubleshoot-co-management-workloads (to confirm against a live site)
    #>
    [CmdletBinding()]
    param([Parameter(Mandatory = $true)][int] $Value)
    $map = @(
        @{ Flag = 2; Name = 'Compliance policies' }
        @{ Flag = 4; Name = 'Resource access policies' }
        @{ Flag = 8; Name = 'Device configuration' }
        @{ Flag = 16; Name = 'Windows Update policies' }
        @{ Flag = 32; Name = 'Endpoint Protection' }
        @{ Flag = 64; Name = 'Client apps' }
        @{ Flag = 128; Name = 'Office Click-to-Run apps' }
    )
    $names = @()
    foreach ($entry in $map) {
        if (($Value -band $entry.Flag) -eq $entry.Flag) { $names += $entry.Name }
    }
    , $names
}

function Test-SctSiteVersion {
    <#
    .SYNOPSIS
    Reads the site version and reports whether Microsoft still supports it.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string] $SiteCode,
        [string] $SiteServer = 'localhost',
        $CimSession,
        [int] $WarnDays = 90,
        [datetime] $AsOf = (Get-Date)
    )
    $id = 'SCT.SITE.001'; $name = 'Site version is in support'; $area = 'Site'
    $source = 'https://learn.microsoft.com/intune/configmgr/core/servers/manage/updates#baseline-and-update-versions'
    $site = @(Get-SctCimData -SiteCode $SiteCode -SiteServer $SiteServer -CimSession $CimSession `
            -Query ("SELECT SiteCode, Version, BuildNumber, Type FROM SMS_Site WHERE SiteCode='{0}'" -f $SiteCode)) | Select-Object -First 1
    if (-not $site) {
        return New-SctResult -Id $id -Name $name -Area $area -Status Error -SiteCode $SiteCode -Source $source `
            -Summary "Site '$SiteCode' was not returned by the SMS Provider."
    }
    $build = [int]$site.BuildNumber
    $table = Get-SctSupportTable
    $row = $table | Where-Object { $_.Build -eq $build } | Select-Object -First 1
    $data = [pscustomobject]@{ Version = [string]$site.Version; Build = $build; Release = $null; SupportEnd = $null; DaysLeft = $null }
    if (-not $row) {
        $newest = ($table | Measure-Object -Property Build -Maximum).Maximum
        if ($build -gt $newest) {
            return New-SctResult -Id $id -Name $name -Area $area -Status Info -SiteCode $SiteCode -Source $source -Data $data `
                -Summary "Build $build is newer than this module's support table. Update the table."
        }
        return New-SctResult -Id $id -Name $name -Area $area -Status Fail -SiteCode $SiteCode -Source $source -Data $data `
            -Summary "Build $build is not in Microsoft's list of supported versions."
    }
    $daysLeft = [int][math]::Floor(($row.SupportEnd - $AsOf.Date).TotalDays)
    $data.Release = $row.Version; $data.SupportEnd = $row.SupportEnd; $data.DaysLeft = $daysLeft
    $endText = $row.SupportEnd.ToString('yyyy-MM-dd')
    if ($daysLeft -lt 0) {
        $status = 'Fail'; $summary = "Version $($row.Version) went out of support on $endText."
    }
    elseif ($daysLeft -le $WarnDays) {
        $status = 'Warning'; $summary = "Version $($row.Version) leaves support on $endText ($daysLeft days)."
    }
    else {
        $status = 'Pass'; $summary = "Version $($row.Version) is supported until $endText."
    }
    New-SctResult -Id $id -Name $name -Area $area -Status $status -SiteCode $SiteCode -Source $source -Data $data -Summary $summary
}

function Test-SctCoManagement {
    <#
    .SYNOPSIS
    Reports whether co-management is configured at the site.
    .NOTES
    Reads the co-management configuration policies. Workload slider positions are not read yet.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string] $SiteCode,
        [string] $SiteServer = 'localhost',
        $CimSession
    )
    $id = 'SCT.COMGMT.001'; $name = 'Co-management is configured'; $area = 'Co-management'
    $source = 'https://learn.microsoft.com/intune/configmgr/comanage/how-to-enable'
    $policies = @(Get-SctCimData -SiteCode $SiteCode -SiteServer $SiteServer -CimSession $CimSession `
            -Query "SELECT LocalizedDisplayName, IsAssigned FROM SMS_ConfigurationPolicy WHERE LocalizedDisplayName LIKE 'CoMgmtSettings%'")
    $data = @($policies | ForEach-Object {
            [pscustomobject]@{ Policy = [string]$_.LocalizedDisplayName; IsAssigned = [bool]$_.IsAssigned }
        })
    $prod = $data | Where-Object { $_.Policy -eq 'CoMgmtSettingsProd' } | Select-Object -First 1
    if ($data.Count -eq 0) {
        return New-SctResult -Id $id -Name $name -Area $area -Status Info -SiteCode $SiteCode -Source $source -Data $data `
            -Summary 'Co-management is not configured at this site.'
    }
    $pilotCount = @($data | Where-Object { $_.Policy -ne 'CoMgmtSettingsProd' -and $_.IsAssigned }).Count
    if ($prod -and $prod.IsAssigned) {
        $summary = "Co-management is enabled for production. Assigned pilot policies: $pilotCount."
    }
    else {
        $summary = "Co-management policies exist but production is not assigned. Assigned pilot policies: $pilotCount."
    }
    New-SctResult -Id $id -Name $name -Area $area -Status Info -SiteCode $SiteCode -Source $source -Data $data -Summary $summary
}

function Test-SctClientPush {
    <#
    .SYNOPSIS
    Reports whether automatic site-wide client push is on and whether it may fall back to NTLM.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string] $SiteCode,
        [string] $SiteServer = 'localhost',
        $CimSession
    )
    $id = 'SCT.CLIENT.001'; $name = 'Automatic client push is off'; $area = 'Client deployment'
    $source = 'https://learn.microsoft.com/intune/configmgr/core/clients/deploy/deploy-clients-to-windows-computers#client-push-installation'
    $props = @(Get-SctCimData -SiteCode $SiteCode -SiteServer $SiteServer -CimSession $CimSession `
            -Query ("SELECT PropertyName, Value, Value1 FROM SMS_SCI_SCProperty WHERE SiteCode='{0}' AND ItemType='SMS_DISCOVERY_DATA_MANAGER'" -f $SiteCode))
    $settings = $props | Where-Object { $_.PropertyName -eq 'SETTINGS' } | Select-Object -First 1
    $kerberos = $props | Where-Object { $_.PropertyName -eq 'ENABLEKERBEROSCHECK' } | Select-Object -First 1
    if (-not $settings) {
        return New-SctResult -Id $id -Name $name -Area $area -Status Error -SiteCode $SiteCode -Source $source `
            -Summary 'The client push setting was not found in the site control data.'
    }
    $autoPush = ([string]$settings.Value1 -eq 'Active')
    $ntlmFallback = $null
    if ($kerberos) { $ntlmFallback = ([int]$kerberos.Value -ne 3) }
    $data = [pscustomobject]@{ AutomaticClientPush = $autoPush; NtlmFallbackAllowed = $ntlmFallback }
    if ($autoPush) {
        $status = 'Warning'; $summary = 'Automatic site-wide client push is on. It reinstalls removed clients and must be off before a cutover.'
    }
    else {
        $status = 'Pass'; $summary = 'Automatic site-wide client push is off.'
    }
    if ($ntlmFallback) {
        $status = 'Warning'; $summary = $summary + ' Client push may fall back to NTLM.'
    }
    New-SctResult -Id $id -Name $name -Area $area -Status $status -SiteCode $SiteCode -Source $source -Data $data -Summary $summary
}

function Test-SctInactiveClient {
    <#
    .SYNOPSIS
    Reports the share of clients in All Systems that the site counts as inactive.
    .NOTES
    The limit is this toolkit's convention, not a Microsoft limit. Change it with -MaxInactivePercent.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string] $SiteCode,
        [string] $SiteServer = 'localhost',
        $CimSession,
        [double] $MaxInactivePercent = 10,
        [string] $CollectionId = 'SMS00001'
    )
    $id = 'SCT.CLIENT.002'; $name = 'Inactive clients are within the limit'; $area = 'Client health'
    $source = 'https://learn.microsoft.com/intune/configmgr/develop/reference/core/clients/status/sms_ch_summarycurrent-server-wmi-class'
    $row = @(Get-SctCimData -SiteCode $SiteCode -SiteServer $SiteServer -CimSession $CimSession `
            -Query ("SELECT ClientsTotal, ClientsActive, ClientsInactive FROM SMS_CH_SummaryCurrent WHERE CollectionID='{0}'" -f $CollectionId)) | Select-Object -First 1
    if (-not $row) {
        return New-SctResult -Id $id -Name $name -Area $area -Status Error -SiteCode $SiteCode -Source $source `
            -Summary "No client summary was returned for collection $CollectionId."
    }
    $total = [int]$row.ClientsTotal; $inactive = [int]$row.ClientsInactive
    if ($total -eq 0) {
        return New-SctResult -Id $id -Name $name -Area $area -Status Info -SiteCode $SiteCode -Source $source `
            -Data ([pscustomobject]@{ Total = 0; Inactive = 0; InactivePercent = 0 }) -Summary 'The site reports no clients.'
    }
    $percent = [math]::Round(100 * $inactive / $total, 1)
    $data = [pscustomobject]@{ Total = $total; Inactive = $inactive; InactivePercent = $percent }
    if ($percent -gt $MaxInactivePercent) { $status = 'Warning' } else { $status = 'Pass' }
    New-SctResult -Id $id -Name $name -Area $area -Status $status -SiteCode $SiteCode -Source $source -Data $data `
        -Summary "$inactive of $total clients are inactive ($percent%). Limit: $MaxInactivePercent%."
}

function Test-SctClientOperatingSystem {
    <#
    .SYNOPSIS
    Counts clients by server and workstation operating systems.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string] $SiteCode,
        [string] $SiteServer = 'localhost',
        $CimSession
    )
    $id = 'SCT.CLIENT.006'; $name = 'Servers and workstations among clients'; $area = 'Client deployment'
    $source = 'https://learn.microsoft.com/azure/azure-arc/servers/modernize-server-management'
    $rows = @(Get-SctCimData -SiteCode $SiteCode -SiteServer $SiteServer -CimSession $CimSession `
            -Query 'SELECT ResourceId, OperatingSystemNameandVersion FROM SMS_R_System WHERE Client = 1')
    $total = $rows.Count
    $servers = @($rows | Where-Object { [string]$_.OperatingSystemNameandVersion -match 'Server' }).Count
    $workstations = @($rows | Where-Object { [string]$_.OperatingSystemNameandVersion -match 'Workstation' }).Count
    $data = [pscustomobject]@{ Total = $total; Workstations = $workstations; Servers = $servers; Other = ($total - $servers - $workstations) }
    if ($total -eq 0) {
        return New-SctResult -Id $id -Name $name -Area $area -Status Info -SiteCode $SiteCode -Source $source -Data $data `
            -Summary 'The site has no client records.'
    }
    $summary = "$total clients: $workstations workstations, $servers servers, $($data.Other) other."
    if ($servers -gt 0) { $summary = $summary + ' Servers need their own plan; Intune does not manage Windows Server in production.' }
    New-SctResult -Id $id -Name $name -Area $area -Status Info -SiteCode $SiteCode -Source $source -Data $data -Summary $summary
}

function Test-SctApplication {
    <#
    .SYNOPSIS
    Counts applications, and how many are deployed, retired or superseded.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string] $SiteCode,
        [string] $SiteServer = 'localhost',
        $CimSession
    )
    $id = 'SCT.REPL.001'; $name = 'Applications to replace'; $area = 'Content to replace'
    $source = 'https://learn.microsoft.com/intune/app-management/deployment/win32'
    $rows = @(Get-SctCimData -SiteCode $SiteCode -SiteServer $SiteServer -CimSession $CimSession `
            -Query 'SELECT CI_ID, IsDeployed, IsExpired, IsSuperseded, NumberOfDeploymentTypes FROM SMS_Application WHERE IsLatest = 1')
    $deploymentTypes = 0
    foreach ($row in $rows) { $deploymentTypes += [int]$row.NumberOfDeploymentTypes }
    $data = [pscustomobject]@{
        Total           = $rows.Count
        Deployed        = @($rows | Where-Object { $_.IsDeployed }).Count
        Retired         = @($rows | Where-Object { $_.IsExpired }).Count
        Superseded      = @($rows | Where-Object { $_.IsSuperseded }).Count
        DeploymentTypes = $deploymentTypes
    }
    New-SctResult -Id $id -Name $name -Area $area -Status Info -SiteCode $SiteCode -Source $source -Data $data `
        -Summary "$($data.Total) applications with $deploymentTypes deployment types: $($data.Deployed) deployed, $($data.Retired) retired, $($data.Superseded) superseded."
}

function Test-SctTaskSequence {
    <#
    .SYNOPSIS
    Counts task sequences, and how many deploy an operating system.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string] $SiteCode,
        [string] $SiteServer = 'localhost',
        $CimSession
    )
    $id = 'SCT.REPL.003'; $name = 'Task sequences to replace'; $area = 'Content to replace'
    $source = 'https://learn.microsoft.com/autopilot/tutorial/autopilot-scenarios'
    $rows = @(Get-SctCimData -SiteCode $SiteCode -SiteServer $SiteServer -CimSession $CimSession `
            -Query 'SELECT PackageID, BootImageID FROM SMS_TaskSequencePackage')
    $withBootImage = @($rows | Where-Object { [string]$_.BootImageID }).Count
    $data = [pscustomobject]@{ Total = $rows.Count; WithBootImage = $withBootImage; WithoutBootImage = ($rows.Count - $withBootImage) }
    $summary = "$($data.Total) task sequences: $withBootImage use a boot image (operating system deployment), $($data.WithoutBootImage) do not."
    if ($data.Total -gt 0) { $summary = $summary + ' Task sequences have no direct Intune equivalent.' }
    New-SctResult -Id $id -Name $name -Area $area -Status Info -SiteCode $SiteCode -Source $source -Data $data -Summary $summary
}

function Test-SctSoftwareUpdatePoint {
    <#
    .SYNOPSIS
    Reports whether the site has software update points.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string] $SiteCode,
        [string] $SiteServer = 'localhost',
        $CimSession
    )
    $id = 'SCT.SUP.001'; $name = 'Software update points in use'; $area = 'Software updates'
    $source = 'https://learn.microsoft.com/intune/configmgr/sum/deploy-use/integrate-windows-update-client-policies'
    $rows = @(Get-SctCimData -SiteCode $SiteCode -SiteServer $SiteServer -CimSession $CimSession `
            -Query "SELECT ServerName, RoleName, SiteCode FROM SMS_SystemResourceList WHERE RoleName='SMS Software Update Point'")
    $servers = @($rows | ForEach-Object { [string]$_.ServerName } | Sort-Object -Unique)
    $data = [pscustomobject]@{ Count = $servers.Count; Servers = $servers }
    if ($servers.Count -eq 0) {
        return New-SctResult -Id $id -Name $name -Area $area -Status Info -SiteCode $SiteCode -Source $source -Data $data `
            -Summary 'The site has no software update point.'
    }
    New-SctResult -Id $id -Name $name -Area $area -Status Info -SiteCode $SiteCode -Source $source -Data $data `
        -Summary "$($servers.Count) software update point(s). Devices that scan against WSUS need their scan source settings cleaned up before the site is removed."
}

function Test-SctSiteBackupTask {
    <#
    .SYNOPSIS
    Reports whether the built-in site backup maintenance task is enabled.
    .NOTES
    An enabled task does not prove that the last backup succeeded.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string] $SiteCode,
        [string] $SiteServer = 'localhost',
        $CimSession
    )
    $id = 'SCT.SITE.002'; $name = 'Site backup task is enabled'; $area = 'Site'
    $source = 'https://learn.microsoft.com/intune/configmgr/core/servers/manage/backup-and-recovery'
    $tasks = @(Get-SctCimData -SiteCode $SiteCode -SiteServer $SiteServer -CimSession $CimSession `
            -Query ("SELECT ItemName, TaskName, Enabled, DeviceName, DaysOfWeek FROM SMS_SCI_SQLTask WHERE SiteCode='{0}'" -f $SiteCode))
    $task = $tasks | Where-Object { $_.TaskName -eq 'Backup SMS Site Server' -or $_.ItemName -eq 'Backup SMS Site Server' } | Select-Object -First 1
    if (-not $task) {
        return New-SctResult -Id $id -Name $name -Area $area -Status Error -SiteCode $SiteCode -Source $source `
            -Summary 'The site backup task was not found in the site control data.'
    }
    $enabled = [bool]$task.Enabled
    $data = [pscustomobject]@{ Enabled = $enabled; DaysOfWeek = $task.DaysOfWeek }
    if ($enabled) {
        $status = 'Pass'; $summary = 'The site backup task is enabled. This does not prove the last backup succeeded.'
    }
    else {
        $status = 'Warning'; $summary = 'The site backup task is off. Confirm that another backup of the site database exists.'
    }
    New-SctResult -Id $id -Name $name -Area $area -Status $status -SiteCode $SiteCode -Source $source -Data $data -Summary $summary
}

function Test-SctClientPushAccount {
    <#
    .SYNOPSIS
    Lists the client push installation accounts configured at the site.
    .NOTES
    Data source is not documented by Microsoft; confirm against a live site.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string] $SiteCode,
        [string] $SiteServer = 'localhost',
        $CimSession
    )
    $id = 'SCT.CLIENT.003'; $name = 'Client push installation accounts'; $area = 'Client deployment'
    $source = 'https://learn.microsoft.com/intune/configmgr/core/clients/deploy/deploy-clients-to-windows-computers#client-push-installation'
    $lists = @(Get-SctCimData -SiteCode $SiteCode -SiteServer $SiteServer -CimSession $CimSession `
            -Query "SELECT PropertyListName, Values FROM SMS_SCI_SCPropertyList WHERE PropertyListName='Reserved2'")
    $accounts = @($lists | ForEach-Object { $_.Values } | Where-Object { $_ } | ForEach-Object { [string]$_ } | Sort-Object -Unique)
    $data = [pscustomobject]@{ Count = $accounts.Count; Accounts = $accounts }
    if ($accounts.Count -eq 0) {
        return New-SctResult -Id $id -Name $name -Area $area -Status Pass -SiteCode $SiteCode -Source $source -Data $data `
            -Summary 'No client push installation accounts are configured.'
    }
    New-SctResult -Id $id -Name $name -Area $area -Status Warning -SiteCode $SiteCode -Source $source -Data $data `
        -Summary "$($accounts.Count) client push installation account(s). They hold local administrator rights on clients and must be removed at decommission."
}

function Test-SctNetworkAccessAccount {
    <#
    .SYNOPSIS
    Reports whether network access accounts are configured at the site.
    .NOTES
    Data source is not documented by Microsoft; confirm against a live site.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string] $SiteCode,
        [string] $SiteServer = 'localhost',
        $CimSession
    )
    $id = 'SCT.ACCT.001'; $name = 'Network access accounts'; $area = 'Accounts'
    $source = 'https://learn.microsoft.com/intune/configmgr/core/plan-design/hierarchy/accounts#network-access-account'
    $components = @(Get-SctCimData -SiteCode $SiteCode -SiteServer $SiteServer -CimSession $CimSession `
            -Query ("SELECT * FROM SMS_SCI_ClientComp WHERE SiteCode='{0}' AND ClientComponentName='Software Distribution'" -f $SiteCode))
    if ($components.Count -eq 0) {
        return New-SctResult -Id $id -Name $name -Area $area -Status Error -SiteCode $SiteCode -Source $source `
            -Summary 'The software distribution client component was not found in the site control data.'
    }
    $accounts = @($components | ForEach-Object { $_.PropLists } |
            Where-Object { $_ -and $_.PropertyListName -eq 'Network Access User Names' } |
            ForEach-Object { $_.Values } | Where-Object { $_ } | ForEach-Object { [string]$_ } | Sort-Object -Unique)
    $data = [pscustomobject]@{ Count = $accounts.Count; Accounts = $accounts }
    if ($accounts.Count -eq 0) {
        return New-SctResult -Id $id -Name $name -Area $area -Status Pass -SiteCode $SiteCode -Source $source -Data $data `
            -Summary 'No network access account is configured.'
    }
    New-SctResult -Id $id -Name $name -Area $area -Status Warning -SiteCode $SiteCode -Source $source -Data $data `
        -Summary "$($accounts.Count) network access account(s) configured. Keep their rights minimal and retire them at decommission."
}

function Test-SctDiscoveryMethod {
    <#
    .SYNOPSIS
    Lists which Active Directory and network discovery methods are enabled.
    .NOTES
    Heartbeat Discovery is not covered. The setting names are not documented by Microsoft; confirm against a live site.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string] $SiteCode,
        [string] $SiteServer = 'localhost',
        $CimSession
    )
    $id = 'SCT.DISC.001'; $name = 'Discovery methods that are enabled'; $area = 'Discovery'
    $source = 'https://learn.microsoft.com/intune/configmgr/core/servers/deploy/configure/run-discovery'
    $known = @(
        @{ Component = 'SMS_AD_SYSTEM_DISCOVERY_AGENT'; Method = 'Active Directory System Discovery' }
        @{ Component = 'SMS_AD_USER_DISCOVERY_AGENT'; Method = 'Active Directory User Discovery' }
        @{ Component = 'SMS_AD_SECURITY_GROUP_DISCOVERY_AGENT'; Method = 'Active Directory Group Discovery' }
        @{ Component = 'SMS_AD_FOREST_DISCOVERY_MANAGER'; Method = 'Active Directory Forest Discovery' }
        @{ Component = 'SMS_NETWORK_DISCOVERY'; Method = 'Network Discovery' }
    )
    $components = @(Get-SctCimData -SiteCode $SiteCode -SiteServer $SiteServer -CimSession $CimSession `
            -Query ("SELECT * FROM SMS_SCI_Component WHERE SiteCode='{0}' AND ComponentName LIKE '%DISCOVERY%'" -f $SiteCode))
    $data = @()
    foreach ($entry in $known) {
        $component = $components | Where-Object { $_.ComponentName -eq $entry.Component } | Select-Object -First 1
        if (-not $component) { continue }
        $setting = @($component.Props) | Where-Object { $_ -and $_.PropertyName -eq 'SETTINGS' } | Select-Object -First 1
        $enabled = $false
        if ($setting) { $enabled = ([string]$setting.Value1 -eq 'ACTIVE') }
        $data += [pscustomobject]@{ Method = $entry.Method; Enabled = $enabled }
    }
    if ($data.Count -eq 0) {
        return New-SctResult -Id $id -Name $name -Area $area -Status Error -SiteCode $SiteCode -Source $source `
            -Summary 'No discovery components were found in the site control data.'
    }
    $enabledNames = @($data | Where-Object { $_.Enabled } | ForEach-Object { $_.Method })
    if ($enabledNames.Count -eq 0) {
        $summary = 'No Active Directory or network discovery method is enabled.'
    }
    else {
        $summary = "Enabled: $($enabledNames -join ', '). Discovery must be turned off before the site is decommissioned."
    }
    New-SctResult -Id $id -Name $name -Area $area -Status Info -SiteCode $SiteCode -Source $source -Data $data -Summary $summary
}

function Get-SctPolicyXml {
    <#
    .SYNOPSIS
    Returns the definition XML of one configuration policy, or nothing if it does not exist. Unit tests replace this.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string] $Name,
        [Parameter(Mandatory = $true)][string] $SiteCode,
        [string] $SiteServer = 'localhost',
        $CimSession
    )
    $policy = @(Get-SctCimData -SiteCode $SiteCode -SiteServer $SiteServer -CimSession $CimSession `
            -Query ("SELECT * FROM SMS_ConfigurationPolicy WHERE LocalizedDisplayName='{0}'" -f $Name)) | Select-Object -First 1
    if (-not $policy) { return }
    # The definition is a lazy property: it is only filled when the single object is fetched again.
    $full = $policy | Get-CimInstance -ErrorAction Stop
    [string]$full.SDMPackageXML
}

function Test-SctCoMgmtWorkload {
    <#
    .SYNOPSIS
    Reads which co-management workloads are switched to Intune for production.
    .NOTES
    The policy layout is not documented by Microsoft. The check returns every rule it found so the layout can be
    confirmed against a live site.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string] $SiteCode,
        [string] $SiteServer = 'localhost',
        $CimSession
    )
    $id = 'SCT.COMGMT.002'; $name = 'Co-management workloads on Intune'; $area = 'Co-management'
    $source = 'https://learn.microsoft.com/intune/configmgr/comanage/how-to-switch-workloads'
    $xml = Get-SctPolicyXml -Name 'CoMgmtSettingsProd' -SiteCode $SiteCode -SiteServer $SiteServer -CimSession $CimSession
    if (-not $xml) {
        return New-SctResult -Id $id -Name $name -Area $area -Status Info -SiteCode $SiteCode -Source $source `
            -Summary 'No production co-management policy exists, so no workloads are switched.'
    }
    $document = New-Object System.Xml.XmlDocument
    $document.LoadXml($xml)
    $rules = @()
    foreach ($rule in $document.SelectNodes("//*[local-name()='Rule']")) {
        $nameNode = $rule.SelectSingleNode(".//*[local-name()='DisplayName']")
        $valueNode = $rule.SelectSingleNode(".//*[local-name()='ConstantValue']")
        $resourceId = ''; $value = $null
        if ($nameNode) { $resourceId = $nameNode.GetAttribute('ResourceId') }
        if ($valueNode) { $value = $valueNode.GetAttribute('Value') }
        $rules += [pscustomobject]@{ ResourceId = $resourceId; Value = $value }
    }
    $workloadRule = $rules | Where-Object { $_.ResourceId -match 'Workload' } | Select-Object -First 1
    if (-not $workloadRule -and $rules.Count -ge 3) { $workloadRule = $rules[2] }
    $number = 0
    if (-not $workloadRule -or -not [int]::TryParse([string]$workloadRule.Value, [ref]$number)) {
        return New-SctResult -Id $id -Name $name -Area $area -Status Error -SiteCode $SiteCode -Source $source `
            -Data ([pscustomobject]@{ Rules = $rules }) -Summary 'The policy exists but its workload value could not be read. The policy layout differs from what this check expects.'
    }
    $onIntune = ConvertFrom-SctCoMgmtWorkloadFlag -Value $number
    $data = [pscustomobject]@{ WorkloadValue = $number; OnIntune = $onIntune; Rules = $rules }
    if ($onIntune.Count -eq 7) {
        $status = 'Pass'; $summary = 'All seven workloads are switched to Intune for production.'
    }
    elseif ($onIntune.Count -eq 0) {
        $status = 'Info'; $summary = 'No workload is switched to Intune for production.'
    }
    else {
        $status = 'Info'; $summary = "$($onIntune.Count) of 7 workloads are on Intune for production: $($onIntune -join ', ')."
    }
    New-SctResult -Id $id -Name $name -Area $area -Status $status -SiteCode $SiteCode -Source $source -Data $data -Summary $summary
}

function Get-SctCoManagementState {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string] $SiteCode,
        [string] $SiteServer = 'localhost',
        $CimSession
    )
    Get-SctCimData -SiteCode $SiteCode -SiteServer $SiteServer -CimSession $CimSession `
        -Query 'SELECT ResourceID, ComgmtPolicyPresent, MDMEnrolled, HybridAADJoined, AADJoined FROM SMS_Client_ComanagementState'
}

function Test-SctCoManagedDevice {
    <#
    .SYNOPSIS
    Counts clients that report a co-management state and how many of them are enrolled in Intune.
    .NOTES
    Data source is not documented by Microsoft; confirm against a live site.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string] $SiteCode,
        [string] $SiteServer = 'localhost',
        $CimSession
    )
    $id = 'SCT.COMGMT.005'; $name = 'Clients enrolled in Intune'; $area = 'Co-management'
    $source = 'https://learn.microsoft.com/intune/configmgr/comanage/how-to-monitor'
    $rows = @(Get-SctCoManagementState -SiteCode $SiteCode -SiteServer $SiteServer -CimSession $CimSession)
    $enrolled = @($rows | Where-Object { $_.MDMEnrolled }).Count
    $data = [pscustomobject]@{
        Reporting     = $rows.Count
        Enrolled      = $enrolled
        NotEnrolled   = ($rows.Count - $enrolled)
        PolicyPresent = @($rows | Where-Object { $_.ComgmtPolicyPresent }).Count
    }
    if ($rows.Count -eq 0) {
        return New-SctResult -Id $id -Name $name -Area $area -Status Info -SiteCode $SiteCode -Source $source -Data $data `
            -Summary 'No client reports a co-management state.'
    }
    $summary = "$($rows.Count) clients report a co-management state: $enrolled enrolled in Intune, $($data.NotEnrolled) not."
    if ($data.NotEnrolled -gt 0) { $summary = $summary + ' A client that is not enrolled is unmanaged once its Configuration Manager client is removed.' }
    New-SctResult -Id $id -Name $name -Area $area -Status Info -SiteCode $SiteCode -Source $source -Data $data -Summary $summary
}

function Test-SctDeviceJoinState {
    <#
    .SYNOPSIS
    Counts clients by join state: hybrid joined, Microsoft Entra joined, or neither.
    .NOTES
    Covers only clients that report a co-management state. Data source is not documented by Microsoft.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string] $SiteCode,
        [string] $SiteServer = 'localhost',
        $CimSession
    )
    $id = 'SCT.JOIN.001'; $name = 'Device join state'; $area = 'Identity'
    $source = 'https://learn.microsoft.com/intune/solutions/cloud-native-endpoints/entra-join-types'
    $rows = @(Get-SctCoManagementState -SiteCode $SiteCode -SiteServer $SiteServer -CimSession $CimSession)
    $hybrid = @($rows | Where-Object { $_.HybridAADJoined }).Count
    $entra = @($rows | Where-Object { $_.AADJoined -and -not $_.HybridAADJoined }).Count
    $data = [pscustomobject]@{ Reporting = $rows.Count; HybridJoined = $hybrid; EntraJoined = $entra; Neither = ($rows.Count - $hybrid - $entra) }
    if ($rows.Count -eq 0) {
        return New-SctResult -Id $id -Name $name -Area $area -Status Info -SiteCode $SiteCode -Source $source -Data $data `
            -Summary 'No client reports a join state.'
    }
    New-SctResult -Id $id -Name $name -Area $area -Status Info -SiteCode $SiteCode -Source $source -Data $data `
        -Summary "$($rows.Count) clients report a join state: $hybrid hybrid joined, $entra Microsoft Entra joined, $($data.Neither) neither."
}

function Test-SctCloudManagementGateway {
    <#
    .SYNOPSIS
    Reports whether the site has cloud management gateway connection points.
    .NOTES
    Shows that a cloud management gateway is set up, not whether it is healthy.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string] $SiteCode,
        [string] $SiteServer = 'localhost',
        $CimSession
    )
    $id = 'SCT.CLOUD.001'; $name = 'Cloud management gateway in use'; $area = 'Cloud attach'
    $source = 'https://learn.microsoft.com/intune/configmgr/core/clients/manage/cmg/modify-cloud-management-gateway#delete-the-service'
    $rows = @(Get-SctCimData -SiteCode $SiteCode -SiteServer $SiteServer -CimSession $CimSession `
            -Query "SELECT ServerName, RoleName, SiteCode FROM SMS_SystemResourceList WHERE RoleName='SMS Cloud Proxy Connector'")
    $servers = @($rows | ForEach-Object { [string]$_.ServerName } | Sort-Object -Unique)
    $data = [pscustomobject]@{ ConnectionPoints = $servers.Count; Servers = $servers }
    if ($servers.Count -eq 0) {
        return New-SctResult -Id $id -Name $name -Area $area -Status Info -SiteCode $SiteCode -Source $source -Data $data `
            -Summary 'The site has no cloud management gateway connection point.'
    }
    New-SctResult -Id $id -Name $name -Area $area -Status Info -SiteCode $SiteCode -Source $source -Data $data `
        -Summary "$($servers.Count) cloud management gateway connection point(s). Internet-only clients must be handled before the gateway is deleted, and it must be deleted from the console."
}

function Test-SctPxePassword {
    <#
    .SYNOPSIS
    Reports distribution points that answer PXE requests without a password.
    .NOTES
    The property names are not documented by Microsoft; confirm against a live site. The check cannot judge
    how strong a password is.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string] $SiteCode,
        [string] $SiteServer = 'localhost',
        $CimSession
    )
    $id = 'SCT.SEC.001'; $name = 'PXE distribution points have a password'; $area = 'Security'
    $source = 'https://learn.microsoft.com/intune/configmgr/osd/deploy-use/use-pxe-to-deploy-windows-over-the-network'
    $roles = @(Get-SctCimData -SiteCode $SiteCode -SiteServer $SiteServer -CimSession $CimSession `
            -Query ("SELECT * FROM SMS_SCI_SysResUse WHERE SiteCode='{0}' AND RoleName='SMS Distribution Point'" -f $SiteCode))
    $pxe = 0; $withoutPassword = 0; $unknownComputers = 0
    foreach ($role in $roles) {
        $props = @($role.Props) | Where-Object { $_ }
        $isPxe = $props | Where-Object { $_.PropertyName -eq 'IsPXE' } | Select-Object -First 1
        if (-not $isPxe -or [int]$isPxe.Value -ne 1) { continue }
        $pxe++
        $password = $props | Where-Object { $_.PropertyName -eq 'PXEPassword' } | Select-Object -First 1
        if (-not $password -or -not [string]$password.Value1) { $withoutPassword++ }
        $unknown = $props | Where-Object { $_.PropertyName -eq 'SupportUnknownMachines' } | Select-Object -First 1
        if ($unknown -and [int]$unknown.Value -eq 1) { $unknownComputers++ }
    }
    $data = [pscustomobject]@{ DistributionPoints = $roles.Count; PxeEnabled = $pxe; WithoutPassword = $withoutPassword; UnknownComputerSupport = $unknownComputers }
    if ($pxe -eq 0) {
        return New-SctResult -Id $id -Name $name -Area $area -Status Pass -SiteCode $SiteCode -Source $source -Data $data `
            -Summary "No distribution point has PXE enabled ($($roles.Count) distribution points)."
    }
    if ($withoutPassword -gt 0) {
        return New-SctResult -Id $id -Name $name -Area $area -Status Warning -SiteCode $SiteCode -Source $source -Data $data `
            -Summary "$withoutPassword of $pxe PXE-enabled distribution points have no PXE password. $unknownComputers accept unknown computers."
    }
    New-SctResult -Id $id -Name $name -Area $area -Status Pass -SiteCode $SiteCode -Source $source -Data $data `
        -Summary "All $pxe PXE-enabled distribution points have a PXE password. $unknownComputers accept unknown computers."
}

function Test-SctBootImageCommandSupport {
    <#
    .SYNOPSIS
    Reports boot images that have command support (the F8 command prompt) enabled.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string] $SiteCode,
        [string] $SiteServer = 'localhost',
        $CimSession
    )
    $id = 'SCT.SEC.002'; $name = 'Boot images have command support off'; $area = 'Security'
    $source = 'https://learn.microsoft.com/intune/configmgr/osd/get-started/manage-boot-images'
    $images = @(Get-SctCimData -SiteCode $SiteCode -SiteServer $SiteServer -CimSession $CimSession `
            -Query 'SELECT PackageID, EnableLabShell FROM SMS_BootImagePackage')
    $enabled = @($images | Where-Object { $_.EnableLabShell }).Count
    $data = [pscustomobject]@{ BootImages = $images.Count; CommandSupportEnabled = $enabled }
    if ($enabled -gt 0) {
        return New-SctResult -Id $id -Name $name -Area $area -Status Warning -SiteCode $SiteCode -Source $source -Data $data `
            -Summary "$enabled of $($images.Count) boot images have command support enabled. It gives anyone at the keyboard a system command prompt during deployment."
    }
    New-SctResult -Id $id -Name $name -Area $area -Status Pass -SiteCode $SiteCode -Source $source -Data $data `
        -Summary "None of the $($images.Count) boot images has command support enabled."
}

function Test-SctAdministrator {
    <#
    .SYNOPSIS
    Counts administrative users and, where the role names are returned, Full Administrators.
    .NOTES
    The limit for Full Administrators is this toolkit's convention. Change it with -MaxFullAdministrators.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string] $SiteCode,
        [string] $SiteServer = 'localhost',
        $CimSession,
        [int] $MaxFullAdministrators = 5
    )
    $id = 'SCT.SEC.003'; $name = 'Administrative users'; $area = 'Security'
    $source = 'https://learn.microsoft.com/intune/configmgr/core/understand/fundamentals-of-role-based-administration'
    $admins = @(Get-SctCimData -SiteCode $SiteCode -SiteServer $SiteServer -CimSession $CimSession `
            -Query 'SELECT LogonName, IsGroup, RoleNames FROM SMS_Admin')
    $withRoles = @($admins | Where-Object { @($_.RoleNames | Where-Object { $_ }).Count -gt 0 })
    $fullAdmins = @($withRoles | Where-Object { @($_.RoleNames) -contains 'Full Administrator' }).Count
    $data = [pscustomobject]@{
        Administrators     = $admins.Count
        Groups             = @($admins | Where-Object { $_.IsGroup }).Count
        FullAdministrators = $null
        RolesReturned      = ($withRoles.Count -gt 0)
    }
    if ($admins.Count -eq 0) {
        return New-SctResult -Id $id -Name $name -Area $area -Status Error -SiteCode $SiteCode -Source $source -Data $data `
            -Summary 'No administrative users were returned.'
    }
    if ($withRoles.Count -eq 0) {
        return New-SctResult -Id $id -Name $name -Area $area -Status Info -SiteCode $SiteCode -Source $source -Data $data `
            -Summary "$($admins.Count) administrative users or groups. Their roles were not returned, so Full Administrators could not be counted."
    }
    $data.FullAdministrators = $fullAdmins
    if ($fullAdmins -gt $MaxFullAdministrators) { $status = 'Warning' } else { $status = 'Pass' }
    New-SctResult -Id $id -Name $name -Area $area -Status $status -SiteCode $SiteCode -Source $source -Data $data `
        -Summary "$($admins.Count) administrative users or groups, $fullAdmins with the Full Administrator role. Limit: $MaxFullAdministrators."
}

function Test-SctForest {
    <#
    .SYNOPSIS
    Counts the Active Directory forests the hierarchy knows about.
    .NOTES
    Data source is not confirmed; check against a live site.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string] $SiteCode,
        [string] $SiteServer = 'localhost',
        $CimSession
    )
    $id = 'SCT.SEC.004'; $name = 'Forests managed by the hierarchy'; $area = 'Security'
    $source = 'https://learn.microsoft.com/intune/configmgr/core/plan-design/hierarchy/communications-between-endpoints'
    $forests = @(Get-SctCimData -SiteCode $SiteCode -SiteServer $SiteServer -CimSession $CimSession `
            -Query 'SELECT ForestFQDN FROM SMS_ADForest')
    $names = @($forests | ForEach-Object { [string]$_.ForestFQDN } | Where-Object { $_ } | Sort-Object -Unique)
    $data = [pscustomobject]@{ Count = $names.Count; Forests = $names }
    if ($names.Count -gt 1) {
        return New-SctResult -Id $id -Name $name -Area $area -Status Info -SiteCode $SiteCode -Source $source -Data $data `
            -Summary "The hierarchy knows $($names.Count) forests. One hierarchy that manages several forests or security tiers links their security."
    }
    New-SctResult -Id $id -Name $name -Area $area -Status Info -SiteCode $SiteCode -Source $source -Data $data `
        -Summary "The hierarchy knows $($names.Count) forest."
}

function Get-SctWorstStatus {
    # Shared by the two summarizer checks: 2 = critical, 1 = warning, 0 = OK.
    [CmdletBinding()]
    param($Rows, [string] $NameProperty, [string] $What)
    $rows = @($Rows)
    $critical = @($rows | Where-Object { [int]$_.Status -eq 2 })
    $warning = @($rows | Where-Object { [int]$_.Status -eq 1 })
    $data = [pscustomobject]@{
        Total    = $rows.Count
        Critical = $critical.Count
        Warning  = $warning.Count
        Names    = @($critical | ForEach-Object { [string]$_.$NameProperty } | Sort-Object -Unique)
    }
    if ($rows.Count -eq 0) { $status = 'Error'; $summary = "No $What status was returned." }
    elseif ($critical.Count -gt 0) { $status = 'Fail'; $summary = "$($critical.Count) of $($rows.Count) $What are in a critical state, $($warning.Count) in warning." }
    elseif ($warning.Count -gt 0) { $status = 'Warning'; $summary = "$($warning.Count) of $($rows.Count) $What are in a warning state." }
    else { $status = 'Pass'; $summary = "All $($rows.Count) $What report OK." }
    [pscustomobject]@{ Status = $status; Summary = $summary; Data = $data }
}

function Test-SctComponentStatus {
    <#
    .SYNOPSIS
    Reports site components that are in a warning or critical state since midnight.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string] $SiteCode,
        [string] $SiteServer = 'localhost',
        $CimSession,
        # Tally interval "since 12:00 AM". Microsoft requires an interval in every query of this class.
        [string] $TallyInterval = '0001128000100008'
    )
    $id = 'SCT.OPS.001'; $name = 'Site components are healthy'; $area = 'Site operations'
    $source = 'https://learn.microsoft.com/intune/configmgr/develop/reference/core/servers/manage/sms_componentsummarizer-server-wmi-class'
    $rows = @(Get-SctCimData -SiteCode $SiteCode -SiteServer $SiteServer -CimSession $CimSession `
            -Query ("SELECT ComponentName, MachineName, Status FROM SMS_ComponentSummarizer WHERE SiteCode='{0}' AND TallyInterval='{1}'" -f $SiteCode, $TallyInterval))
    $worst = Get-SctWorstStatus -Rows $rows -NameProperty 'ComponentName' -What 'site components'
    New-SctResult -Id $id -Name $name -Area $area -Status $worst.Status -SiteCode $SiteCode -Source $source -Data $worst.Data -Summary $worst.Summary
}

function Test-SctSiteSystemStatus {
    <#
    .SYNOPSIS
    Reports site system roles that are in a warning or critical state.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string] $SiteCode,
        [string] $SiteServer = 'localhost',
        $CimSession
    )
    $id = 'SCT.OPS.002'; $name = 'Site system roles are healthy'; $area = 'Site operations'
    $source = 'https://learn.microsoft.com/intune/configmgr/core/servers/manage/use-alerts-and-the-status-system'
    $rows = @(Get-SctCimData -SiteCode $SiteCode -SiteServer $SiteServer -CimSession $CimSession `
            -Query ("SELECT Role, SiteSystem, Status FROM SMS_SiteSystemSummarizer WHERE SiteCode='{0}'" -f $SiteCode))
    $worst = Get-SctWorstStatus -Rows $rows -NameProperty 'Role' -What 'site system roles'
    New-SctResult -Id $id -Name $name -Area $area -Status $worst.Status -SiteCode $SiteCode -Source $source -Data $worst.Data -Summary $worst.Summary
}

function Test-SctUpdateSync {
    <#
    .SYNOPSIS
    Reports whether the last software update synchronization succeeded.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string] $SiteCode,
        [string] $SiteServer = 'localhost',
        $CimSession
    )
    $id = 'SCT.OPS.003'; $name = 'Software update synchronization succeeds'; $area = 'Software updates'
    $source = 'https://learn.microsoft.com/intune/configmgr/develop/reference/sum/sms_supsyncstatus-server-wmi-class'
    $rows = @(Get-SctCimData -SiteCode $SiteCode -SiteServer $SiteServer -CimSession $CimSession `
            -Query ("SELECT WSUSServerName, LastSyncState, LastSyncErrorCode, LastSuccessfulSyncTime FROM SMS_SUPSyncStatus WHERE SiteCode='{0}'" -f $SiteCode))
    if ($rows.Count -eq 0) {
        return New-SctResult -Id $id -Name $name -Area $area -Status Info -SiteCode $SiteCode -Source $source `
            -Data ([pscustomobject]@{ Servers = 0; Failed = 0; OutOfSync = 0 }) -Summary 'No software update synchronization status exists for this site.'
    }
    $failed = @($rows | Where-Object { [int]$_.LastSyncState -eq 6703 }).Count
    $outOfSync = @($rows | Where-Object { [int]$_.LastSyncState -eq 6707 }).Count
    $data = [pscustomobject]@{ Servers = $rows.Count; Failed = $failed; OutOfSync = $outOfSync }
    if ($failed -gt 0) { $status = 'Fail'; $summary = "Synchronization failed on $failed of $($rows.Count) update servers." }
    elseif ($outOfSync -gt 0) { $status = 'Warning'; $summary = "$outOfSync of $($rows.Count) update servers are out of sync with their upstream server." }
    else { $status = 'Pass'; $summary = "No synchronization failure on the $($rows.Count) update server(s)." }
    New-SctResult -Id $id -Name $name -Area $area -Status $status -SiteCode $SiteCode -Source $source -Data $data -Summary $summary
}

function Test-SctBoundaryWithoutGroup {
    <#
    .SYNOPSIS
    Reports boundaries that are not a member of any boundary group.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string] $SiteCode,
        [string] $SiteServer = 'localhost',
        $CimSession
    )
    $id = 'SCT.OPS.004'; $name = 'Boundaries belong to a boundary group'; $area = 'Site operations'
    $source = 'https://learn.microsoft.com/intune/configmgr/core/servers/deploy/configure/boundary-groups'
    $rows = @(Get-SctCimData -SiteCode $SiteCode -SiteServer $SiteServer -CimSession $CimSession `
            -Query 'SELECT BoundaryID, GroupCount FROM SMS_Boundary')
    $orphans = @($rows | Where-Object { [int]$_.GroupCount -eq 0 }).Count
    $data = [pscustomobject]@{ Boundaries = $rows.Count; WithoutGroup = $orphans }
    if ($orphans -gt 0) {
        return New-SctResult -Id $id -Name $name -Area $area -Status Warning -SiteCode $SiteCode -Source $source -Data $data `
            -Summary "$orphans of $($rows.Count) boundaries are in no boundary group, so clients there find no site systems."
    }
    New-SctResult -Id $id -Name $name -Area $area -Status Pass -SiteCode $SiteCode -Source $source -Data $data `
        -Summary "All $($rows.Count) boundaries belong to a boundary group."
}

function Invoke-SctAssessment {
    <#
    .SYNOPSIS
    Runs every check against one site and returns one result row per check.
    .EXAMPLE
    Invoke-SctAssessment | Format-Table Id, Status, Summary -AutoSize
    #>
    [CmdletBinding()]
    param(
        [string] $SiteServer = 'localhost',
        [string] $SiteCode,
        $CimSession
    )
    if (-not $SiteCode) { $SiteCode = Get-SctSiteCode -SiteServer $SiteServer -CimSession $CimSession }
    $common = @{ SiteCode = $SiteCode; SiteServer = $SiteServer; CimSession = $CimSession }
    foreach ($check in $script:SctCheckTable) {
        try {
            & $check.Command @common
        }
        catch {
            New-SctResult -Id $check.Id -Name $check.Command -Area 'Run' -Status Error -SiteCode $SiteCode `
                -Summary ("The check could not run: {0}" -f $_.Exception.Message)
        }
    }
}

function Get-SctCheck {
    <#
    .SYNOPSIS
    Lists every check with its priority and whether Microsoft documents its data source.
    #>
    [CmdletBinding()]
    param()
    $script:SctCheckTable
}

function Export-SctResult {
    <#
    .SYNOPSIS
    Saves assessment results to a JSON file so a run can be kept, reported on later and compared with another run.
    .EXAMPLE
    Invoke-SctAssessment | Export-SctResult -Path .\run-1.json
    .NOTES
    The file holds server names and site codes. Keep it out of public places.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true, ValueFromPipeline = $true)] $Result,
        [Parameter(Mandatory = $true)][string] $Path
    )
    begin { $all = New-Object System.Collections.Generic.List[object] }
    process { foreach ($item in @($Result)) { $all.Add($item) } }
    end {
        $rows = @(foreach ($item in $all) {
                [ordered]@{
                    Id         = $item.Id
                    Name       = $item.Name
                    Area       = $item.Area
                    Priority   = $item.Priority
                    Status     = $item.Status
                    Summary    = $item.Summary
                    SiteCode   = $item.SiteCode
                    Source     = $item.Source
                    DataSource = $item.DataSource
                    Data       = $item.Data
                    CheckedAt  = ([datetime]$item.CheckedAt).ToString('o')
                }
            })
        $document = [ordered]@{
            Tool          = 'SccmToolkit'
            ModuleVersion = $MyInvocation.MyCommand.Module.Version.ToString()
            GeneratedAt   = (Get-Date).ToString('o')
            Results       = $rows
        }
        $fullPath = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Path)
        $json = $document | ConvertTo-Json -Depth 8
        [System.IO.File]::WriteAllText($fullPath, $json, (New-Object System.Text.UTF8Encoding($false)))
        Get-Item -LiteralPath $fullPath
    }
}

function Import-SctResult {
    <#
    .SYNOPSIS
    Reads results saved by Export-SctResult.
    #>
    [CmdletBinding()]
    param([Parameter(Mandatory = $true)][string] $Path)
    $fullPath = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Path)
    $document = [System.IO.File]::ReadAllText($fullPath) | ConvertFrom-Json
    @($document.Results)
}

function Compare-SctResult {
    <#
    .SYNOPSIS
    Compares two runs and shows which checks changed status, appeared or disappeared.
    .EXAMPLE
    Compare-SctResult -Reference (Import-SctResult .\run-1.json) -Difference (Import-SctResult .\run-2.json)
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][AllowEmptyCollection()] $Reference,
        [Parameter(Mandatory = $true)][AllowEmptyCollection()] $Difference
    )
    $before = @{}; foreach ($item in @($Reference)) { $before[[string]$item.Id] = $item }
    $after = @{}; foreach ($item in @($Difference)) { $after[[string]$item.Id] = $item }
    $ids = @(@($before.Keys) + @($after.Keys) | Sort-Object -Unique)
    foreach ($id in $ids) {
        $old = $before[$id]; $new = $after[$id]
        if (-not $old) { $change = 'Added' }
        elseif (-not $new) { $change = 'Removed' }
        elseif ([string]$old.Status -ne [string]$new.Status) { $change = 'Changed' }
        else { $change = 'Unchanged' }
        $shown = $new; if (-not $shown) { $shown = $old }
        $statusBefore = $null; if ($old) { $statusBefore = [string]$old.Status }
        $statusAfter = $null; if ($new) { $statusAfter = [string]$new.Status }
        [pscustomobject]@{
            Id           = $id
            Name         = $shown.Name
            Change       = $change
            StatusBefore = $statusBefore
            StatusAfter  = $statusAfter
            Summary      = $shown.Summary
        }
    }
}

function Export-SctHtmlReport {
    <#
    .SYNOPSIS
    Writes assessment results as one self-contained HTML page, findings that need attention first.
    .EXAMPLE
    Invoke-SctAssessment | Export-SctHtmlReport -Path .\assessment.html
    .NOTES
    The page holds server names and site codes. Keep it out of public places.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true, ValueFromPipeline = $true)] $Result,
        [Parameter(Mandatory = $true)][string] $Path,
        [string] $Title = 'Configuration Manager assessment'
    )
    begin { $all = New-Object System.Collections.Generic.List[object] }
    process { foreach ($item in @($Result)) { $all.Add($item) } }
    end {
        $statusRank = @{ Fail = 0; Warning = 1; Error = 2; Info = 3; Pass = 4 }
        $priorityRank = @{ High = 0; Medium = 1; Low = 2 }
        $sorted = @($all | Sort-Object -Property `
                @{ Expression = { if ($statusRank.ContainsKey([string]$_.Status)) { $statusRank[[string]$_.Status] } else { 9 } } },
                @{ Expression = { if ($priorityRank.ContainsKey([string]$_.Priority)) { $priorityRank[[string]$_.Priority] } else { 9 } } },
                @{ Expression = { [string]$_.Id } })
        $encode = { param($text) [System.Net.WebUtility]::HtmlEncode([string]$text) }
        $builder = New-Object System.Text.StringBuilder
        [void]$builder.AppendLine('<!DOCTYPE html>')
        [void]$builder.AppendLine('<html lang="en"><head><meta charset="utf-8">')
        [void]$builder.AppendLine("<title>$(& $encode $Title)</title>")
        [void]$builder.AppendLine('<style>body{font-family:Segoe UI,Arial,sans-serif;margin:2rem;color:#1b1b1b}h1{font-size:1.6rem}table{border-collapse:collapse;width:100%}th,td{border:1px solid #d0d0d0;padding:.4rem .6rem;text-align:left;vertical-align:top;font-size:.9rem}th{background:#f3f3f3}.tiles span{display:inline-block;margin:0 1rem 1rem 0;padding:.4rem .8rem;border:1px solid #d0d0d0;border-radius:4px}.Fail{color:#a4262c;font-weight:600}.Warning{color:#8a5300;font-weight:600}.Error{color:#5c2e91;font-weight:600}.Pass{color:#0b6a0b}.Info{color:#404040}.note{color:#555;font-size:.85rem}</style>')
        [void]$builder.AppendLine('</head><body>')
        [void]$builder.AppendLine("<h1>$(& $encode $Title)</h1>")
        [void]$builder.AppendLine('<p class="tiles">')
        foreach ($status in @('Fail', 'Warning', 'Error', 'Info', 'Pass')) {
            $count = @($all | Where-Object { [string]$_.Status -eq $status }).Count
            [void]$builder.AppendLine("<span class=`"$status`">${status}: $count</span>")
        }
        [void]$builder.AppendLine('</p>')
        [void]$builder.AppendLine('<table><thead><tr><th>Status</th><th>Priority</th><th>Check</th><th>Finding</th><th>Area</th><th>Id</th></tr></thead><tbody>')
        foreach ($item in $sorted) {
            $status = [string]$item.Status
            $nameCell = & $encode $item.Name
            if ($item.Source) { $nameCell = "<a href=`"$(& $encode $item.Source)`">$nameCell</a>" }
            $finding = & $encode $item.Summary
            if ([string]$item.DataSource -eq 'Undocumented') { $finding = $finding + ' <span class="note">(unconfirmed data source)</span>' }
            [void]$builder.AppendLine("<tr><td class=`"$(& $encode $status)`">$(& $encode $status)</td><td>$(& $encode $item.Priority)</td><td>$nameCell</td><td>$finding</td><td>$(& $encode $item.Area)</td><td>$(& $encode $item.Id)</td></tr>")
        }
        [void]$builder.AppendLine('</tbody></table>')
        [void]$builder.AppendLine("<p class=`"note`">$($all.Count) checks. Generated $(& $encode ((Get-Date).ToString('yyyy-MM-dd HH:mm'))) by SccmToolkit $(& $encode $MyInvocation.MyCommand.Module.Version). Read-only assessment; nothing was changed on the site.</p>")
        [void]$builder.AppendLine('</body></html>')
        $fullPath = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Path)
        [System.IO.File]::WriteAllText($fullPath, $builder.ToString(), (New-Object System.Text.UTF8Encoding($false)))
        Get-Item -LiteralPath $fullPath
    }
}

Export-ModuleMember -Function Invoke-SctAssessment, Get-SctCheck, Get-SctSiteCode, Get-SctSupportTable,
    ConvertFrom-SctCoMgmtWorkloadFlag, Test-SctSiteVersion, Test-SctSiteBackupTask, Test-SctCoManagement,
    Test-SctClientPush, Test-SctClientPushAccount, Test-SctNetworkAccessAccount, Test-SctDiscoveryMethod,
    Test-SctInactiveClient, Test-SctClientOperatingSystem, Test-SctSoftwareUpdatePoint, Test-SctApplication,
    Test-SctTaskSequence, Test-SctCoMgmtWorkload, Test-SctCoManagedDevice, Test-SctDeviceJoinState,
    Test-SctCloudManagementGateway, Test-SctPxePassword, Test-SctBootImageCommandSupport, Test-SctAdministrator,
    Test-SctForest, Test-SctComponentStatus, Test-SctSiteSystemStatus, Test-SctUpdateSync, Test-SctBoundaryWithoutGroup,
    Export-SctResult, Import-SctResult, Compare-SctResult, Export-SctHtmlReport
