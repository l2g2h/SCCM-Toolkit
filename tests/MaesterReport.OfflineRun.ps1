<#
.SYNOPSIS
Runs Invoke-CmMigrationPack.ps1 -MaesterReport against an empty made-up tenant and checks that Maester's own
report is written. No tenant, no sign-in.

.DESCRIPTION
WHY: -MaesterReport is the only path that installs the pack (Install-MtPack from the local folder) and runs it
through Invoke-Maester. Run on a bare folder, Maester does not load the pack's helpers and every test ends as
Error; this run proves the install-then-run route end to end, on Windows in the workflow.

HOW: the script defines its own Invoke-MgGraphRequest and Get-MgContext as global functions (PowerShell
prefers a function to a cmdlet of the same name), every Graph list is answered empty, and the run script is
started in a new temporary folder with -IntuneOnly -SkipConnect -SkipInstall. The folder is deleted at the end.
The pack store copy that Install-MtPack keeps under the user profile (.maester\packs) is left alone.

CHECKS: 31 result rows and none is Error; the run folder holds a "maester" folder with an HTML report;
maester-config.json and maester-packs.lock.json were written to the folder the script ran from.

THE COPY TO HAND OVER (folder "maester-to-share"): it exists with a README.txt and one file for each of
Maester's files; Maester's own folder is still there and still names the account (so the check means
something); no file of the copy holds the account name, the computer name, the home folder, the run folder's
full path or the temporary work folder; the cleaned JSON still reads as JSON, with the same test rows (Id and
Result, in order) as the original and "(removed)" in the fields that named the computer and the account; the
cleaned HTML is Maester's page unchanged around its data, and the data unpacks, reads as JSON and holds none
of the above; summary.md names both folders.
The account name and the computer name are taken from the environment when the test runs; none is written in
this file. A name shorter than three characters is not searched for as a word (the cleaning leaves such a name
alone in running text, by design); the fields that hold it are still checked to be "(removed)".

.PARAMETER MaesterPath
A clone of Maester (its powershell\Maester.psd1 is used), version 3 or later.

.EXAMPLE
pwsh -File .\tests\MaesterReport.OfflineRun.ps1 -MaesterPath C:\src\maester

.NOTES
PowerShell 7 only. Throws on the first mismatch; prints "Maester report offline run: OK" otherwise.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)] [string] $MaesterPath
)
Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent

function global:Get-MgContext {
    [pscustomobject]@{ TenantId = '00000000-0000-0000-0000-000000000001'; Account = 'admin@contoso.example'; AuthType = 'Delegated'; Environment = 'Global'; ClientId = 'offline-run'; Scopes = @() }
}
function global:Invoke-MgGraphRequest {
    param($Method = 'GET', $Uri, $Headers, $OutputType = 'Hashtable', $Body)
    $data = '{"@odata.context":"offline","value":[]}'
    if ("$OutputType" -eq 'PSObject') { $data | ConvertFrom-Json } else { $data | ConvertFrom-Json -AsHashtable }
}

$work = Join-Path ([System.IO.Path]::GetTempPath()) ("sct-maester-report-" + [guid]::NewGuid().ToString('N'))
[void](New-Item -ItemType Directory -Path $work)
Push-Location $work
try {
    & (Join-Path $root 'Invoke-CmMigrationPack.ps1') -MaesterPath $MaesterPath -IntuneOnly -SkipConnect -SkipInstall -Quiet -MaesterReport -WarningAction SilentlyContinue | Out-Null
    $runFolder = @(Get-ChildItem -LiteralPath (Join-Path $work 'Output') -Directory)
    if ($runFolder.Count -ne 1) { throw "Expected one run folder under Output; found $($runFolder.Count)." }
    $rows = @(Get-Content -LiteralPath (Join-Path $runFolder[0].FullName 'results.json') -Raw | ConvertFrom-Json)
    if ($rows.Count -ne 31) { throw "Expected 31 rows with -IntuneOnly; found $($rows.Count)." }
    $errors = @($rows | Where-Object { $_.Result -eq 'Error' })
    if ($errors.Count -gt 0) { throw "$($errors.Count) test(s) ended as Error (first: $($errors[0].Id)). The pack's helpers were probably not loaded." }
    $html = @(Get-ChildItem -LiteralPath (Join-Path $runFolder[0].FullName 'maester') -Filter '*.html')
    if ($html.Count -lt 1) { throw "No HTML report in the run folder's 'maester' folder." }
    foreach ($name in 'maester-config.json', 'maester-packs.lock.json') {
        if (-not (Test-Path -LiteralPath (Join-Path $work $name))) { throw "$name was not written to the folder the script ran from." }
    }
    "Rows: $($rows.Count). Report: $($html[0].Name) ($($html[0].Length) bytes)."

    # ---- The copy to hand over ---------------------------------------------------------------------------
    $runPath = $runFolder[0].FullName
    $original = Join-Path $runPath 'maester'
    $shared = Join-Path $runPath 'maester-to-share'
    if (-not (Test-Path -LiteralPath $shared -PathType Container)) { throw "No 'maester-to-share' folder in the run folder: the cleaned copy was not written." }
    if (-not (Test-Path -LiteralPath (Join-Path $shared 'README.txt'))) { throw 'The cleaned folder has no README.txt.' }
    $originalFiles = @(Get-ChildItem -LiteralPath $original -File | Sort-Object Name)
    if ($originalFiles.Count -lt 3) { throw "Maester's own folder should still hold its files; found $($originalFiles.Count)." }
    foreach ($file in $originalFiles) {
        if (-not (Test-Path -LiteralPath (Join-Path $shared $file.Name))) { throw "The cleaned folder lacks $($file.Name) (see its README.txt for the reason)." }
    }
    $userName = [Environment]::UserName
    $computerName = [Environment]::MachineName
    $homeFolder = [Environment]::GetFolderPath('UserProfile')
    # What must not be in the copy. Paths are searched as written and as JSON writes them (backslash twice).
    $paths = [ordered]@{ "the run folder's full path" = $runPath; 'the work folder' = $work; 'the home folder' = $homeFolder }
    $words = [ordered]@{ 'the account name' = $userName; 'the computer name' = $computerName }
    function Assert-NoLocalDetail {
        param([string] $Text, [string] $Where)
        foreach ($label in $paths.Keys) {
            $value = "$($paths[$label])".TrimEnd('\', '/')
            if ($value.Length -lt 4) { continue }
            foreach ($form in @($value, $value.Replace('\', '\\'))) {
                if ($Text.IndexOf($form, [System.StringComparison]::OrdinalIgnoreCase) -ge 0) { throw "$Where still holds $label." }
            }
        }
        foreach ($label in $words.Keys) {
            $value = "$($words[$label])"
            if ($value.Length -lt 3) { continue }
            if ([regex]::IsMatch($Text, '(?<![A-Za-z0-9_])' + [regex]::Escape($value) + '(?![A-Za-z0-9_])', 'IgnoreCase')) { throw "$Where still holds $label." }
        }
    }
    function Get-ReportData {
        # The results inside Maester's HTML report: one script element, gzip then base64. Returns the element's
        # place in the page and the unpacked JSON text.
        param([string] $Html)
        $found = [regex]::Matches($Html, '(?s)<script\b[^>]*\bid="maester-report-data"[^>]*>(?<data>.*?)</script>')
        if ($found.Count -ne 1) { throw "Expected one maester-report-data element in the HTML report; found $($found.Count)." }
        $source = [System.IO.MemoryStream]::new([Convert]::FromBase64String(($found[0].Groups['data'].Value -replace '\s', '')))
        $gzip = [System.IO.Compression.GZipStream]::new($source, [System.IO.Compression.CompressionMode]::Decompress)
        $reader = [System.IO.StreamReader]::new($gzip, [System.Text.Encoding]::UTF8)
        try { $json = $reader.ReadToEnd() } finally { $reader.Dispose(); $source.Dispose() }
        [pscustomobject]@{ Index = $found[0].Groups['data'].Index; Length = $found[0].Groups['data'].Length; Json = $json }
    }
    function Assert-Removed {
        param($Data, [string] $Where)
        foreach ($name in 'MachineName', 'UserName', 'UserDomain') {
            if ("$($Data.SystemInfo.$name)" -ne '(removed)') { throw "$Where SystemInfo.$name is not '(removed)'." }
        }
        if ("$($Data.InvokeCommand)" -ne '(removed)') { throw "$Where InvokeCommand is not '(removed)'." }
        if ("$($Data.OutputFiles.OutputFolder)" -ne '(removed)') { throw "$Where OutputFiles.OutputFolder is not '(removed)'." }
        foreach ($test in @($Data.Tests)) {
            if ("$($test.ScriptBlockFile)" -and "$($test.ScriptBlockFile)" -notmatch '^\.\.\.[\\/][^\\/]+$') { throw "$Where a test's ScriptBlockFile is not cut to its file name ($($test.Id))." }
        }
    }
    function Assert-SameRows {
        param($Before, $After, [string] $Where)
        $left = @($Before.Tests | ForEach-Object { "$($_.Id)=$($_.Result)" })
        $right = @($After.Tests | ForEach-Object { "$($_.Id)=$($_.Result)" })
        if ($left.Count -lt 31) { throw "$Where the original holds only $($left.Count) test rows." }
        if ($left.Count -ne $right.Count) { throw "$Where $($right.Count) test rows after cleaning, $($left.Count) before." }
        for ($i = 0; $i -lt $left.Count; $i++) { if ($left[$i] -cne $right[$i]) { throw "$Where row $i differs after cleaning: '$($right[$i])' was '$($left[$i])'." } }
    }
    $checked = 0
    foreach ($file in @(Get-ChildItem -LiteralPath $shared -File | Sort-Object Name)) {
        $text = [System.IO.File]::ReadAllText($file.FullName)
        if ($file.Extension -eq '.html') {
            $before = [System.IO.File]::ReadAllText((Join-Path $original $file.Name))
            $dataBefore = Get-ReportData $before
            $dataAfter = Get-ReportData $text
            # Around the data the page must be Maester's own, byte for byte: it is the same for every run.
            if ($text.Substring(0, $dataAfter.Index) -cne $before.Substring(0, $dataBefore.Index) -or $text.Substring($dataAfter.Index + $dataAfter.Length) -cne $before.Substring($dataBefore.Index + $dataBefore.Length)) {
                throw 'The cleaned HTML differs from the original outside its data element.'
            }
            Assert-NoLocalDetail -Text $dataAfter.Json -Where "The data inside the cleaned $($file.Name)"
            $pageBefore = $dataBefore.Json | ConvertFrom-Json
            $pageAfter = $dataAfter.Json | ConvertFrom-Json     # throws when the cleaned data is not JSON
            Assert-Removed -Data $pageAfter -Where 'Cleaned HTML data:'
            Assert-SameRows -Before $pageBefore -After $pageAfter -Where 'HTML data:'
            if ("$($pageBefore.SystemInfo.UserName)" -ne $userName) { throw "The original HTML report no longer names the account in SystemInfo.UserName: Maester's files changed; read them again." }
        }
        else {
            Assert-NoLocalDetail -Text $text -Where "The cleaned $($file.Name)"
        }
        $checked++
    }
    $jsonName = @($originalFiles | Where-Object { $_.Name -match '^TestResults-[\d-]+\.json$' })
    if ($jsonName.Count -ne 1) { throw "Expected one TestResults-<time>.json from Maester; found $($jsonName.Count)." }
    $jsonBefore = Get-Content -LiteralPath $jsonName[0].FullName -Raw | ConvertFrom-Json
    $jsonAfter = Get-Content -LiteralPath (Join-Path $shared $jsonName[0].Name) -Raw | ConvertFrom-Json
    Assert-SameRows -Before $jsonBefore -After $jsonAfter -Where 'JSON:'
    Assert-Removed -Data $jsonAfter -Where 'Cleaned JSON:'
    # Maester's own folder was not changed: it still names the account and a full output folder.
    if ("$($jsonBefore.SystemInfo.UserName)" -ne $userName) { throw "Maester's own JSON no longer holds the account name in SystemInfo.UserName: either the original was changed or Maester's format changed." }
    if (-not [System.IO.Path]::IsPathRooted("$($jsonBefore.OutputFiles.OutputFolder)")) { throw "Maester's own JSON no longer holds a full OutputFolder path." }
    if ("$($jsonAfter.TenantId)" -ne "$($jsonBefore.TenantId)" -or "$($jsonAfter.Account)" -ne "$($jsonBefore.Account)") { throw 'The tenant ID or the signed-in account was changed by the cleaning; they must be kept.' }
    $summary = Get-Content -LiteralPath (Join-Path $runPath 'summary.md') -Raw
    if ($summary -notmatch 'maester-to-share' -or $summary -notmatch 'do not hand it over') { throw 'summary.md does not say which folder to hand over.' }
    Assert-NoLocalDetail -Text $summary -Where 'summary.md'
    "Cleaned copy: $checked file(s) checked in maester-to-share; rows, tenant and account kept."
    'Maester report offline run: OK'
}
finally {
    Pop-Location
    Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue
}
