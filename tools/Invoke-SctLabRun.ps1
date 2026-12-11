<#
.SYNOPSIS
One command for a test run: runs every read-only piece of the toolkit on this machine and packs what it wrote
into one zip on the desktop.
.DESCRIPTION
Meant for a lab, so that a test session is one paste instead of a page of steps. It changes nothing on the site
and nothing on the device: no repair and no change is ever named here.

  -Role SiteServer   (on the site server, or a machine that can reach the SMS Provider)
      1. Invoke-SccmAssessment.ps1: the checks and the site documentation (pages, data files, site-data.xlsx).
      2. The verification worksheet for the run (where to look in the console for each finding).
      3. Export-SccmReportSet.ps1 -Scenario Site: the hand-over set, with the Word documents.
  -Role Client       (on a device with or without the client)
      1. Invoke-SctDeviceCheck with no repairs; results and log are copied into the run folder.

A step that fails is written to steps.txt in the run folder and the run goes on, so one fault does not cost the
whole session. The zip is written to the desktop (or -ZipFolder). The script leaves no temporary files: it
creates only the run folder under the toolkit's Output folder and the one zip.

THE ZIP NAMES SERVERS, ACCOUNTS, COLLECTIONS AND SOFTWARE OF THE SITE. Hand it over privately, never put it in
GitHub or an issue, and delete it when it has been handed over.
.PARAMETER Role
SiteServer or Client.
.PARAMETER SiteServer
Site role only: the server with the SMS Provider. Default localhost.
.PARAMETER SiteCode
Site role only: the site code. Default: found from the provider.
.PARAMETER ZipFolder
Where the zip goes. Default: the desktop of the account running the script.
.PARAMETER NoZip
Leave the run folder as it is and write no zip.
.EXAMPLE
.\tools\Invoke-SctLabRun.ps1 -Role SiteServer
.EXAMPLE
.\tools\Invoke-SctLabRun.ps1 -Role Client
.OUTPUTS
One object: Role, RunFolder, Zip, Steps (name, result, detail).
.NOTES
Run it in PowerShell as administrator. Not yet run on a real machine. It runs no repair; the lab test plan
(docs/12-lab-test-plan.md) lists the repair tests to do by hand afterwards.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][ValidateSet('SiteServer', 'Client')][string] $Role,
    [string] $SiteServer = 'localhost',
    [string] $SiteCode,
    [string] $ZipFolder = [Environment]::GetFolderPath('Desktop'),
    [switch] $NoZip
)
Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$steps = New-Object System.Collections.Generic.List[object]

function Invoke-LabStep {
    param([string] $Name, [scriptblock] $Action)
    Write-Host "== $Name"
    try {
        $detail = & $Action
        $steps.Add([pscustomobject]@{ Step = $Name; Result = 'Done'; Detail = "$detail" })
    }
    catch {
        Write-Warning "$Name failed: $($_.Exception.Message)"
        $steps.Add([pscustomobject]@{ Step = $Name; Result = 'FAILED'; Detail = "$($_.Exception.Message)" })
    }
}

$runFolder = $null
if ($Role -eq 'SiteServer') {
    $outputRoot = Join-Path $root 'Output'
    # Folders of earlier runs, so that a failed run is never mistaken for one of them.
    $before = @()
    if (Test-Path -LiteralPath $outputRoot) { $before = @(Get-ChildItem -LiteralPath $outputRoot -Directory | ForEach-Object { $_.Name }) }
    Invoke-LabStep -Name 'Assessment and site documentation' -Action {
        $arguments = @{ SiteServer = $SiteServer; OutputRoot = $outputRoot; Quiet = $true }
        if ($SiteCode) { $arguments['SiteCode'] = $SiteCode }
        & (Join-Path $root 'Invoke-SccmAssessment.ps1') @arguments | Out-Null
        'written'
    }
    if (Test-Path -LiteralPath $outputRoot) {
        $newest = Get-ChildItem -LiteralPath $outputRoot -Directory | Where-Object { $before -notcontains $_.Name } | Sort-Object Name | Select-Object -Last 1
        if ($null -ne $newest) { $runFolder = $newest.FullName }
    }
    if (-not $runFolder) {
        $runFolder = Join-Path $outputRoot ('labrun-' + (Get-Date).ToString('yyyyMMdd-HHmmss'))
        [void](New-Item -ItemType Directory -Path $runFolder -Force)
    }
    $results = Join-Path $runFolder 'results.json'
    Invoke-LabStep -Name 'Verification worksheet' -Action {
        if (-not (Test-Path -LiteralPath $results)) { throw 'The assessment wrote no results.json.' }
        Import-Module (Join-Path $root 'src\SccmToolkit\SccmToolkit.psd1') -Force
        $rows = Import-SctResult -Path $results
        Export-SctVerificationSheet -Result $rows -Path (Join-Path $runFolder 'worksheet.md') | Out-Null
        "$(@($rows).Count) rows"
    }
    Invoke-LabStep -Name 'Report set with Word documents' -Action {
        if (-not (Test-Path -LiteralPath $results)) { throw 'The assessment wrote no results.json.' }
        & (Join-Path $root 'Export-SccmReportSet.ps1') -ResultPath $results -Path (Join-Path $runFolder 'report-set') -Scenario Site | Out-Null
        'written'
    }
    Invoke-LabStep -Name 'What the documentation could not read' -Action {
        $inventoryFile = Join-Path (Join-Path $runFolder 'documentation') 'site-inventory.json'
        if (-not (Test-Path -LiteralPath $inventoryFile)) { throw 'No documentation folder was written.' }
        $inventory = Get-Content -LiteralPath $inventoryFile -Raw | ConvertFrom-Json
        $lines = @($inventory.Listings | ForEach-Object { '{0} | {1} | {2} rows | {3}' -f $_.Key, $_.Status, @($_.Rows).Count, $_.Note })
        Set-Content -LiteralPath (Join-Path $runFolder 'documentation-listings.txt') -Value $lines -Encoding UTF8
        $notRead = @($inventory.Listings | Where-Object { $_.Status -eq 'NotRead' })
        "$(@($inventory.Listings).Count) listings, $($notRead.Count) could not be read"
    }
}
else {
    $runFolder = Join-Path (Join-Path $root 'Output') ('device-' + (Get-Date).ToString('yyyyMMdd-HHmmss'))
    [void](New-Item -ItemType Directory -Path $runFolder -Force)
    Invoke-LabStep -Name 'Device checks (no repairs)' -Action {
        Import-Module (Join-Path $root 'src\SccmToolkit.Device\SccmToolkit.Device.psd1') -Force
        $rows = @(Invoke-SctDeviceCheck)
        $rows | Select-Object Id, Priority, Status, Summary | Format-Table -Wrap | Out-String | Set-Content -LiteralPath (Join-Path $runFolder 'device-checks.txt') -Encoding UTF8
        $rows | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath (Join-Path $runFolder 'device-rows.json') -Encoding UTF8
        "$($rows.Count) rows; " + ((@($rows | Group-Object Status | ForEach-Object { "$($_.Name) $($_.Count)" })) -join ', ')
    }
    Invoke-LabStep -Name 'Copy the device results and log' -Action {
        $source = Join-Path $env:ProgramData 'SccmToolkit\Device'
        if (-not (Test-Path -LiteralPath $source)) { throw "Nothing at $source." }
        $copied = 0
        foreach ($file in @(Get-ChildItem -LiteralPath $source -File)) { Copy-Item -LiteralPath $file.FullName -Destination $runFolder -Force; $copied++ }
        "$copied file(s)"
    }
}

$environment = @(
    "Role: $Role"
    "When: $((Get-Date).ToString('yyyy-MM-dd HH:mm'))"
    "PowerShell: $($PSVersionTable.PSVersion)"
    "Windows: $([Environment]::OSVersion.Version)"
    ''
) + @($steps | ForEach-Object { '{0} | {1} | {2}' -f $_.Step, $_.Result, $_.Detail })
Set-Content -LiteralPath (Join-Path $runFolder 'steps.txt') -Value $environment -Encoding UTF8

$zip = ''
if (-not $NoZip) {
    $zip = Join-Path $ZipFolder ("sccm-toolkit-lab-$($Role.ToLowerInvariant())-" + (Get-Date).ToString('yyyyMMdd-HHmmss') + '.zip')
    Compress-Archive -Path (Join-Path $runFolder '*') -DestinationPath $zip -Force
}

Write-Host ''
$steps | Format-Table Step, Result, Detail -Wrap | Out-String | Write-Host
Write-Host "Run folder: $runFolder"
if ($zip) {
    Write-Host "Zip to hand over: $zip"
    Write-Host 'It names servers, accounts and software of this site: hand it over privately, never to GitHub, then delete it.'
}
[pscustomobject]@{ Role = $Role; RunFolder = $runFolder; Zip = $zip; Steps = $steps.ToArray() }
