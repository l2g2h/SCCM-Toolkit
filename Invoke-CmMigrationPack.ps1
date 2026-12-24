<#
.SYNOPSIS
Runs the Microsoft 365 half of the assessment (the Maester pack in maester-pack\configmgr-migration) with one
command and writes the results into an Output folder.

.DESCRIPTION
WHAT IT DOES, in five numbered steps shown on screen:
  1. Checks the requirements and installs what is missing for the current user (unless -SkipInstall):
     the module Microsoft.Graph.Authentication.
  2. Finds and loads Maester, version 3.0 or later.
  3. Signs in to Microsoft Graph through Maester (unless -SkipConnect).
  4. Runs every test of the pack.
  5. Writes results.json, results.csv and summary.md to <OutputPath>\<yyyyMMdd-HHmmss>\. Each row holds
     Id, Title, Result, Severity, Detail, Recommendation (what to do, from the test's own page) and Links.

WHAT IT CHANGES: nothing in the tenant. The pack only reads. Graph permissions, all read-only:
DeviceManagementManagedDevices.Read.All, Device.Read.All (or Directory.Read.All),
DeviceManagementServiceConfig.Read.All, DeviceManagementConfiguration.Read.All, DeviceManagementApps.Read.All
DeviceManagementScripts.Read.All, Organization.Read.All, User.Read.All and, for one test, Policy.Read.All. A missing permission is reported at sign-in; the other tests still run. On this computer it may
install one module for the current user and it creates the Output folder.

WHERE MAESTER COMES FROM, in this order: -MaesterPath; a Maester module already loaded in this session; a
folder named maester or maester-secure-score next to this repository; the installed Maester module.

The result files name devices of the tenant. Keep them out of public places. The Output folder is listed in
the file .gitignore so it cannot be committed here by accident.

This is the companion of Invoke-SccmAssessment.ps1, which runs the on-premises half against the site.

.PARAMETER OutputPath
Folder under which a time-stamped run folder is created. Default: .\Output in the folder you run from.

.PARAMETER MaesterPath
Path to Maester.psd1, or to a clone of Maester (its powershell\Maester.psd1 is used).

.PARAMETER TenantId
Tenant to sign in to. Leave out to use the account's home tenant.

.PARAMETER UseDeviceCode
Sign in with a device code instead of a browser window.

.PARAMETER SkipConnect
Do not sign in; use the Graph session that is already open.

.PARAMETER SkipInstall
Do not install missing modules; stop and say what is missing instead.

.PARAMETER Quiet
Show only the numbered steps and the final summary, not the detailed progress of Maester and the sign-in.

.PARAMETER SiteResultsPath
The results.json of a site assessment (written by Invoke-SccmAssessment.ps1). With it, the pack's 56 imported
site tests (MP.CMMIG.9xxx) show that assessment's results. Without it they look for results.json in the current
folder and otherwise end as Investigate ("could not run").

.PARAMETER SiteOnly
Run only the imported site tests. No sign-in and no tenant are needed: the tests read the results file.

.PARAMETER IntuneOnly
Run only the Intune and Microsoft Entra tests and leave the 56 imported site tests out of the run and of the
results. For a tenant with no Configuration Manager site, or when no site assessment is at hand.
Cannot be given together with -SiteOnly or -SiteResultsPath.

.PARAMETER MaesterReport
OFF unless you give it. Also writes Maester's own report (HTML, JSON, markdown) into a subfolder "maester"
of the run folder. Maester only makes that report for an INSTALLED pack, so with this switch the script
first installs the pack from this repository's folder into the folder you run from (Install-MtPack with
-Scope Project), then runs it with Invoke-Maester -Pack CMMIG -SkipBuiltIn. The tests run once; this
script's own result files are written from the same run.
What that leaves behind: maester-config.json and maester-packs.lock.json in the folder you run from (both
name the path of this repository on your computer), and a copy of the pack in Maester's pack store under
your user profile (.maester\packs). Nothing is sent anywhere: a local folder is not reported by
Install-MtPack, Invoke-Maester is called with -DisableTelemetry, and MAESTER_DISABLE_TELEMETRY is set to 1
for the length of the run. Without this switch none of this happens.
WHICH FOLDER TO HAND OVER: Maester's own files name the computer and the account that ran it and hold full
local paths (found in Maester 3.0.0: SystemInfo.MachineName, UserName and UserDomain; InvokeCommand;
OutputFiles; ScriptBlockFile on every test row; MaesterConfig.Packs.Source; script paths and stack traces in
a test's ErrorRecord; the "Source" line of every test in the Markdown report; and the same data packed inside
the HTML report, where a text search does not find it). This script's own files (results.json, results.csv,
summary.md) hold none of that. So with this switch the script also writes a folder "maester-to-share" beside
"maester": a copy of each report file with those details removed, and a README.txt that lists what was removed
and what was kept. "maester" stays exactly as Maester wrote it. Hand over "maester-to-share"; the last lines
on screen and summary.md say so.
  Removed: those fields get the text "(removed)" (the properties stay, so Maester's HTML report still finds
  them); ScriptBlockFile is cut to "...\<file name>"; OutputFiles keeps the file names only.
  Shortened everywhere else: the full path of a local folder (the run folder, the folder you run from, this
  repository, Maester, the temporary folder, any user profile or home folder) is cut to its last part; the
  account name becomes "(user)" and the computer name "(computer)", as whole words and only for names of at
  least three characters. An account called like an ordinary word (for example "admin") is replaced wherever
  that word stands: read the copy before you hand it over.
  Kept: everything about the tenant (test results, tenant name and ID, the signed-in account, affected
  objects), the operating system, the PowerShell version, the loaded modules.
  A file that cannot be cleaned safely is left out of the copy and README.txt names it (an HTML report that
  carries attachments, an Excel file). If the cleaning fails as a whole, the run still succeeds, a warning
  says that no cleaned copy was written, and the folder is not left half-made.
  CHECKED AGAINST MAESTER 3.0.0 ONLY, with made-up data (tests\MaesterReport.OfflineRun.ps1). When Maester
  changes what it writes, the files must be read again; until then look through the copy before handing it over.
TRIED ONLY WITH MADE-UP DATA on PowerShell 7 (Linux, and Windows in the workflow); not yet against a tenant.

.EXAMPLE
.\Invoke-CmMigrationPack.ps1

.EXAMPLE
.\Invoke-CmMigrationPack.ps1 -SiteOnly -SiteResultsPath .\Output\20261208-090000\results.json

Shows a site assessment as Maester results (results.json, results.csv, summary.md). No sign-in.
Add -MaesterReport to get Maester's own HTML report as well.

.EXAMPLE
.\Invoke-CmMigrationPack.ps1 -MaesterReport

Runs the pack through Maester itself, so the run folder also holds Maester's HTML report (folder "maester")
and the copy to hand over (folder "maester-to-share"). "maester" names your computer and your account; see the
parameter for that and for what the switch leaves in the folder you run from.

.EXAMPLE
.\Invoke-CmMigrationPack.ps1 -IntuneOnly

Runs the 31 Intune and Microsoft Entra tests and nothing else.

.EXAMPLE
.\Invoke-CmMigrationPack.ps1 -SiteResultsPath .\Output\20261208-090000\results.json

Runs the Intune and Microsoft Entra tests and the imported site tests together.

.EXAMPLE
.\Invoke-CmMigrationPack.ps1 -MaesterPath ..\maester -Quiet

.NOTES
Works in Windows PowerShell 5.1 and PowerShell 7. MIT License. Documentation: docs\08-microsoft-365-pack-plan.md
and maester-pack\configmgr-migration\README.md. NOT YET RUN AGAINST A TENANT.
#>
[CmdletBinding()]
param(
    [string] $OutputPath = (Join-Path (Get-Location) 'Output'),
    [string] $MaesterPath,
    [string] $TenantId,
    [switch] $UseDeviceCode,
    [switch] $SkipConnect,
    [switch] $SkipInstall,
    [switch] $Quiet,
    [string] $SiteResultsPath,
    [switch] $SiteOnly,
    [switch] $IntuneOnly,
    [switch] $MaesterReport
)

Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'
if ($IntuneOnly -and ($SiteOnly -or $SiteResultsPath)) { throw '-IntuneOnly leaves the site tests out; it cannot be combined with -SiteOnly or -SiteResultsPath.' }
$started = Get-Date
$detail = -not $Quiet          # passed as -Verbose: to the commands whose progress is worth seeing
function Write-Step { param([string] $Text) Write-Host $Text }
function Get-Elapsed { '{0:N0}s' -f ((Get-Date) - $started).TotalSeconds }

# ---- The copy of Maester's report that can be handed over (-MaesterReport) ---------------------------------
# Maester's own report files name the computer and the account that ran it and hold full local paths. The
# functions below write a second folder with those details removed. They change nothing in Maester's folder.
# CHECKED AGAINST MAESTER 3.0.0 ONLY (tests\MaesterReport.OfflineRun.ps1). When Maester changes what it writes,
# read its files again and adjust the lists in Get-ShareCopyRule.
function Get-ShareCopyRule {
    <#
    .SYNOPSIS
    Builds the set of rules used to clean a copy of Maester's report: which fields go, which folders are local,
    and which two names (account, computer) are replaced.

    .DESCRIPTION
    READS: the environment only ([Environment]::UserName, MachineName, the user profile folder).
    DECIDES:
      - RemovedKeys: JSON properties whose text is replaced by "(removed)" wherever they occur.
      - SystemInfoKept: the only properties of SystemInfo that keep their value. Every other text there becomes
        "(removed)", so a property Maester adds later is removed until someone lists it here.
      - Roots: the local folders whose full path is cut to "...\<last part>". Longest first. A folder shorter
        than four characters or a bare drive is left out, so that ordinary text is not damaged.
      - User and Computer: replaced as whole words, and only when at least three characters long.
    NOT PROVEN: only tried on PowerShell 7 with made-up data. The user domain is not replaced in running text:
    on a domain-joined computer it can equal the organization's own name, which belongs in the report.

    .PARAMETER RunFolder
    The run folder. Its full path is written relative to it (".\maester\file").

    .PARAMETER KnownFolder
    Other local folders that can show up in Maester's files: the folder the script ran from, this repository,
    Maester's own folder, the temporary folder. Empty entries are ignored.

    .OUTPUTS
    A hashtable. Not meant to be read outside these functions.
    #>
    param([Parameter(Mandatory)] [string] $RunFolder, [string[]] $KnownFolder = @())
    $segment = '[^\\/\s"''<>|*?:;,()\[\]{}`]'       # one character of a folder or file name in running text
    $tail = "(?<rest>(?:[\\/]+$segment+)*[\\/]*)"
    $notInsideUrl = '(?<![A-Za-z0-9_.~%/\\-])'       # "/home/x" at the start of a path, not inside a link
    $toPattern = {
        param([string] $Path)
        $parts = @($Path -split '[\\/]+' | Where-Object { $_ -ne '' } | ForEach-Object { [regex]::Escape($_) })
        $body = $parts -join '[\\/]+'
        if ($Path -match '^[A-Za-z]:') { $start = '(?<![A-Za-z0-9])' }
        elseif ($Path -match '^[\\/]{2}') { $start = '[\\/]{2,}' }
        else { $start = $notInsideUrl + '[\\/]+' }
        "$start$body(?!$segment)$tail"
    }
    $options = [System.Text.RegularExpressions.RegexOptions]::IgnoreCase
    $homeFolder = [Environment]::GetFolderPath('UserProfile')
    if (-not $homeFolder) { $homeFolder = "$HOME" }
    $seen = @{}
    $roots = New-Object System.Collections.Generic.List[object]
    $candidates = @(@{ Path = $RunFolder; Kind = 'Run' }) + @(@{ Path = $homeFolder; Kind = 'Home' })
    foreach ($entry in @($KnownFolder)) { $candidates += @{ Path = $entry; Kind = 'Folder' } }
    foreach ($candidate in $candidates) {
        $trimmed = "$($candidate.Path)".TrimEnd('\', '/')
        if ($trimmed.Length -lt 4 -or $trimmed -match '^[A-Za-z]:$' -or $seen.ContainsKey($trimmed.ToLowerInvariant())) { continue }
        $seen[$trimmed.ToLowerInvariant()] = $true
        $roots.Add([pscustomobject]@{ Kind = $candidate.Kind; Length = $trimmed.Length; Regex = (New-Object regex ((& $toPattern $trimmed), $options)) })
    }
    # The run folder first (it is written relative), then the longest folder first, so that a folder inside
    # another one is handled before its parent.
    $ordered = @($roots | Where-Object { $_.Kind -eq 'Run' }) + @($roots | Where-Object { $_.Kind -ne 'Run' } | Sort-Object Length -Descending)
    # Any user profile or home folder, also one that is not this account's or is written in the short 8.3 form.
    $profiles = @(
        (New-Object regex ("(?<![A-Za-z0-9])[A-Za-z]:[\\/]+(?:Users|Documents and Settings)[\\/]+$segment+$tail", $options))
        (New-Object regex ("$notInsideUrl/(?:home|Users)/$segment+$tail"))
        (New-Object regex ("$notInsideUrl/(?:r)oot(?!$segment)$tail"))      # the home folder of the Linux administrator account
    )
    $word = { param([string] $Name) New-Object regex (('(?<![A-Za-z0-9_])' + [regex]::Escape($Name) + '(?![A-Za-z0-9_])'), $options) }
    $userName = "$([Environment]::UserName)"
    $computerName = "$([Environment]::MachineName)"
    $rule = @{
        Roots          = $ordered
        Profiles       = $profiles
        User           = $null
        Computer       = $null
        JsonString     = '"[^"\\]*(?:\\.[^"\\]*)*"'
        RemovedKeys    = @('InvokeCommand', 'ScriptStackTrace', 'PositionMessage', 'ScriptName', 'PSScriptRoot', 'PSCommandPath')
        SystemInfoKept = @('OSDescription', 'OSPlatform')
        UserCount      = 0
        ComputerCount  = 0
    }
    if ($userName.Length -ge 3) { $rule.User = & $word $userName }
    if ($computerName.Length -ge 3) { $rule.Computer = & $word $computerName }
    $interest = '[\\/]'
    if ($rule.User) { $interest += '|' + [regex]::Escape($userName) }
    if ($rule.Computer) { $interest += '|' + [regex]::Escape($computerName) }
    $rule.Interest = New-Object regex ($interest, $options)
    $rule
}

function ConvertTo-ShareCopyLeaf {
    <#
    .SYNOPSIS
    Cuts one path to "...\<last part>" (with the separator the path itself uses). Text with no separator is
    returned as it is.
    #>
    param([string] $Path)
    $value = "$Path".TrimEnd('\', '/')
    if ($value -notmatch '[\\/]') { return $value }
    $separator = '\'
    if ($value.LastIndexOf('/') -gt $value.LastIndexOf('\')) { $separator = '/' }
    '...' + $separator + @($value -split '[\\/]+')[-1]
}

function ConvertTo-ShareCopyText {
    <#
    .SYNOPSIS
    Cleans one piece of plain text: shortens local paths, then replaces the account name and the computer name.

    .DESCRIPTION
    DECIDES, in this order:
      1. The run folder's full path becomes a path relative to it: ".\maester\file" (the folder alone: ".").
      2. A path under one of the known local folders, or under any user profile or home folder
         (C:\Users\<name>, /home/<name>, /Users/<name>, the Linux administrator's home), is cut to "...\<last part>". The home folder
         alone becomes "(home)". The same idea as the PRIVACY note in the pack's Get-CmSiteResult.ps1.
      3. The account name becomes "(user)" and the computer name "(computer)": whole words only, any letter
         case, and only for a name of at least three characters. The two counters in the rule are raised.
    LIMITS: a path ends at the first space, quote, bracket, comma, colon or semicolon, so of a path with a space
    after the known folder only the part before the space is cut. The known folders themselves may hold spaces
    (this account's profile is one of them). ANOTHER account's profile folder with a space in its name is cut
    only up to the space, so the rest of that name stays. A path on a
    drive or share that is not one of the known folders is left as it is: it can be the organization's own data.
    An account called like an ordinary word (for example "admin") is replaced wherever that word stands.

    .PARAMETER Text
    The text to clean. Not JSON-encoded: for JSON use ConvertTo-ShareCopyJson, which calls this for every string.

    .PARAMETER Rule
    From Get-ShareCopyRule.
    #>
    param([AllowEmptyString()] [string] $Text, [Parameter(Mandatory)] [hashtable] $Rule)
    if (-not $Text) { return $Text }
    foreach ($root in $Rule.Roots) {
        if ($root.Kind -eq 'Run') {
            $Text = $root.Regex.Replace($Text, { param($m) '.' + $m.Groups['rest'].Value.TrimEnd('\', '/') })
        }
        elseif ($root.Kind -eq 'Home') {
            $Text = $root.Regex.Replace($Text, { param($m) if ($m.Groups['rest'].Value.Trim('\', '/')) { ConvertTo-ShareCopyLeaf $m.Value } else { '(home)' } })
        }
        else {
            $Text = $root.Regex.Replace($Text, { param($m) ConvertTo-ShareCopyLeaf $m.Value })
        }
    }
    foreach ($regex in $Rule.Profiles) {
        $Text = $regex.Replace($Text, { param($m) if ($m.Groups['rest'].Value.Trim('\', '/')) { ConvertTo-ShareCopyLeaf $m.Value } else { '(home)' } })
    }
    if ($Rule.User) {
        $Rule.UserCount += $Rule.User.Matches($Text).Count
        $Text = $Rule.User.Replace($Text, '(user)')
    }
    if ($Rule.Computer) {
        $Rule.ComputerCount += $Rule.Computer.Matches($Text).Count
        $Text = $Rule.Computer.Replace($Text, '(computer)')
    }
    $Text
}

function ConvertFrom-ShareCopyJsonString {
    <#
    .SYNOPSIS
    Turns one JSON string literal (with its quotes) into the text it stands for. Written out here, instead of
    ConvertFrom-Json, because that command turns text that looks like a date into a date.
    #>
    param([Parameter(Mandatory)] [string] $Literal)
    $body = $Literal.Substring(1, $Literal.Length - 2)
    if ($body.IndexOf('\') -lt 0) { return $body }
    [regex]::Replace($body, '\\(u[0-9A-Fa-f]{4}|.)', {
            param($m)
            $code = $m.Groups[1].Value
            if ($code.Length -eq 5) { return [string][char][Convert]::ToInt32($code.Substring(1), 16) }
            switch -CaseSensitive ($code) {
                'n' { return "`n" }
                'r' { return "`r" }
                't' { return "`t" }
                'b' { return "`b" }
                'f' { return "`f" }
            }
            $code
        }, [System.Text.RegularExpressions.RegexOptions]::Singleline)
}

function ConvertTo-ShareCopyJsonString {
    <#
    .SYNOPSIS
    Writes text as one JSON string literal (with quotes). Escapes the quote, the backslash and control
    characters; every other character is written as it is.
    #>
    param([AllowEmptyString()] [string] $Text)
    $builder = New-Object System.Text.StringBuilder
    [void]$builder.Append('"')
    foreach ($character in "$Text".ToCharArray()) {
        $number = [int]$character
        if ($number -eq 34) { [void]$builder.Append('\"') }
        elseif ($number -eq 92) { [void]$builder.Append('\\') }
        elseif ($number -eq 10) { [void]$builder.Append('\n') }
        elseif ($number -eq 13) { [void]$builder.Append('\r') }
        elseif ($number -eq 9) { [void]$builder.Append('\t') }
        elseif ($number -lt 32) { [void]$builder.Append('\u' + $number.ToString('x4')) }
        else { [void]$builder.Append($character) }
    }
    [void]$builder.Append('"')
    $builder.ToString()
}

function ConvertTo-ShareCopyJson {
    <#
    .SYNOPSIS
    Cleans the text of one of Maester's JSON files (or the JSON inside its HTML report) and returns the new text.

    .DESCRIPTION
    Works on the TEXT of the file and rewrites only string values, so numbers, dates, the order of properties
    and the layout stay exactly as Maester wrote them. (Reading the file into objects and writing it again would
    change dates and deep values.)
    DECIDES, in this order:
      1. SystemInfo: every text value becomes "(removed)" except the properties listed as kept (the operating
         system's name and platform). MachineName, UserName and UserDomain are the ones Maester 3.0.0 writes.
      2. InvokeCommand (the command line, with the output folder), and in a test's ErrorRecord the properties
         ScriptStackTrace, PositionMessage, ScriptName, PSScriptRoot and PSCommandPath (local script paths):
         "(removed)".
      3. ScriptBlockFile of every test row: "...\<file name>".
      4. OutputFiles: OutputFolder becomes "(removed)", each file path becomes the file's name.
      5. Every string in the file, property names too, goes through ConvertTo-ShareCopyText. This is what
         shortens MaesterConfig.Packs.Source and any path in a message.
    WHY "(removed)" AND NOT NO PROPERTY: Maester's HTML report reads these properties by name. Text in their
    place keeps its pages working and shows the reader that something was taken out on purpose. An empty value
    and null are left as they are.
    Test results, the tenant's name and ID, the signed-in account and affected objects are NOT changed.
    NOT PROVEN: a SystemInfo or OutputFiles that holds another object inside it is not matched by steps 1 and 4
    (step 5 still runs). The caller checks the result for what is left (Test-ShareCopyText).

    .PARAMETER Json
    The JSON text, spread over lines or compact.

    .PARAMETER Rule
    From Get-ShareCopyRule.
    #>
    param([Parameter(Mandatory)] [string] $Json, [Parameter(Mandatory)] [hashtable] $Rule)
    $string = $Rule.JsonString
    $flatObject = '\{(?:[^{}"]|' + $string + ')*\}'
    $pair = '(?<key>' + $string + ')(?<colon>\s*:\s*)(?<value>' + $string + ')'
    $Json = [regex]::Replace($Json, '(?<head>"SystemInfo"\s*:\s*)(?<body>' + $flatObject + ')', {
            param($m)
            $m.Groups['head'].Value + [regex]::Replace($m.Groups['body'].Value, $pair, {
                    param($p)
                    $name = ConvertFrom-ShareCopyJsonString $p.Groups['key'].Value
                    if ($Rule.SystemInfoKept -contains $name -or $p.Groups['value'].Value -eq '""') { return $p.Value }
                    $p.Groups['key'].Value + $p.Groups['colon'].Value + '"(removed)"'
                })
        })
    $keys = @($Rule.RemovedKeys | ForEach-Object { [regex]::Escape($_) }) -join '|'
    $Json = [regex]::Replace($Json, '(?<head>"(?:' + $keys + ')"\s*:\s*)(?<value>' + $string + ')', {
            param($m)
            if ($m.Groups['value'].Value -eq '""') { return $m.Value }
            $m.Groups['head'].Value + '"(removed)"'
        })
    $Json = [regex]::Replace($Json, '(?<head>"ScriptBlockFile"\s*:\s*)(?<value>' + $string + ')', {
            param($m)
            $m.Groups['head'].Value + (ConvertTo-ShareCopyJsonString (ConvertTo-ShareCopyLeaf (ConvertFrom-ShareCopyJsonString $m.Groups['value'].Value)))
        })
    $Json = [regex]::Replace($Json, '(?<head>"OutputFiles"\s*:\s*)(?<body>' + $flatObject + ')', {
            param($m)
            $m.Groups['head'].Value + [regex]::Replace($m.Groups['body'].Value, $pair, {
                    param($p)
                    $name = ConvertFrom-ShareCopyJsonString $p.Groups['key'].Value
                    $value = ConvertFrom-ShareCopyJsonString $p.Groups['value'].Value
                    if (-not $value -or $name -eq 'OutputFolderFileName') { return $p.Value }
                    if ($name -eq 'OutputFolder') { $shown = '(removed)' } else { $shown = @($value.TrimEnd('\', '/') -split '[\\/]+')[-1] }
                    $p.Groups['key'].Value + $p.Groups['colon'].Value + (ConvertTo-ShareCopyJsonString $shown)
                })
        })
    # Every string. A loop over the matches, not a replace with a script block per string: a large tenant's
    # file holds hundreds of thousands of strings and most need no change.
    $builder = New-Object System.Text.StringBuilder
    $position = 0
    foreach ($match in [regex]::Matches($Json, $string)) {
        if (-not $Rule.Interest.IsMatch($match.Value)) { continue }
        $before = ConvertFrom-ShareCopyJsonString $match.Value
        $after = ConvertTo-ShareCopyText -Text $before -Rule $Rule
        if ($after -ceq $before) { continue }
        [void]$builder.Append($Json, $position, $match.Index - $position)
        [void]$builder.Append((ConvertTo-ShareCopyJsonString $after))
        $position = $match.Index + $match.Length
    }
    [void]$builder.Append($Json, $position, $Json.Length - $position)
    $builder.ToString()
}

function Test-ShareCopyText {
    <#
    .SYNOPSIS
    Looks for what must not be in a cleaned file and returns a description of each kind still found (nothing
    when the text is clean). The descriptions never repeat the name or the path itself.

    .DESCRIPTION
    CHECKS: the run folder's path, the home folder, the other known local folders, any user profile or home
    folder path, the account name and the computer name (the last two under the same rules as the cleaning:
    whole word, at least three characters). Works on plain text and on JSON text: in JSON a backslash is written
    twice, and the patterns accept any number of separators.
    #>
    param([AllowEmptyString()] [string] $Text, [Parameter(Mandatory)] [hashtable] $Rule)
    $found = @()
    foreach ($root in $Rule.Roots) {
        if ($root.Regex.IsMatch($Text)) {
            switch ($root.Kind) { 'Run' { $found += "the run folder's full path" } 'Home' { $found += 'the home folder' } default { $found += 'a local folder' } }
        }
    }
    foreach ($regex in $Rule.Profiles) { if ($regex.IsMatch($Text)) { $found += 'a path under a user profile' } }
    if ($Rule.User -and $Rule.User.IsMatch($Text)) { $found += 'the account name' }
    if ($Rule.Computer -and $Rule.Computer.IsMatch($Text)) { $found += 'the computer name' }
    @($found | Select-Object -Unique)
}

function Test-ShareCopyJson {
    <#
    .SYNOPSIS
    Throws when the text is not JSON. Uses System.Text.Json (PowerShell 7, which Maester 3 needs anyway); where
    that is missing it falls back to ConvertFrom-Json.
    #>
    param([Parameter(Mandatory)] [string] $Json)
    $type = 'System.Text.Json.JsonDocument' -as [type]
    try {
        if ($type) { $document = $type::Parse($Json); $document.Dispose() }
        else { [void](ConvertFrom-Json -InputObject $Json) }
    }
    catch { throw 'the text is not JSON (before or after cleaning)' }
}

function ConvertTo-ShareCopyHtml {
    <#
    .SYNOPSIS
    Cleans Maester's HTML report and returns the new HTML. Throws when the report is not built the way this
    function knows; the caller then leaves the HTML out of the copy.

    .DESCRIPTION
    WHAT MAESTER 3.0.0 WRITES: one fixed page (the same for every run) with one element
    <script id="maester-report-data" data-encoding="gzip+base64"> that holds the results as JSON, compressed
    with gzip and written as base64. That is why a search of the HTML file finds no name: the data is packed.
    WHAT THIS DOES: unpacks that one element, cleans the JSON with ConvertTo-ShareCopyJson, checks that the
    result is still JSON and holds nothing it should not (Test-ShareCopyText), packs it the same way and puts
    it back. Nothing else in the page is touched, so the fixed page stays byte for byte Maester's.
    THROWS (no half-cleaned HTML): the element is missing or is there more than once; its encoding is not
    gzip+base64; the page carries attachments (elements "maester-attachment-...", added with
    Add-MtReportAttachment: other reports whose content this function cannot judge); the cleaned data is not
    JSON or is not clean; the packed data does not unpack to the same text again.
    NOT PROVEN: the cleaned page was not opened in a browser by a test; the tests unpack the data and read it
    as JSON.
    #>
    param([Parameter(Mandatory)] [string] $Html, [Parameter(Mandatory)] [hashtable] $Rule)
    $singleLine = [System.Text.RegularExpressions.RegexOptions]::Singleline
    if ([regex]::IsMatch($Html, '<script\b[^>]*\bid="maester-attachment-')) { throw 'the report carries attachments, which cannot be cleaned' }
    $found = [regex]::Matches($Html, '(?<open><script\b[^>]*\bid="maester-report-data"[^>]*>)(?<data>.*?)(?<close></script>)', $singleLine)
    if ($found.Count -ne 1) { throw "expected one data element (maester-report-data), found $($found.Count)" }
    $element = $found[0]
    if ($element.Groups['open'].Value -notmatch 'data-encoding="gzip\+base64"') { throw 'the data element is not gzip+base64' }
    $unpack = {
        param([string] $Base64)
        $source = New-Object System.IO.MemoryStream (, [Convert]::FromBase64String($Base64))
        try {
            $gzip = New-Object System.IO.Compression.GZipStream ($source, [System.IO.Compression.CompressionMode]::Decompress)
            $reader = New-Object System.IO.StreamReader ($gzip, [System.Text.Encoding]::UTF8)
            try { $reader.ReadToEnd() } finally { $reader.Dispose() }
        }
        finally { $source.Dispose() }
    }
    $json = ConvertTo-ShareCopyJson -Json (& $unpack ($element.Groups['data'].Value -replace '\s', '')) -Rule $Rule
    Test-ShareCopyJson -Json $json
    $left = @(Test-ShareCopyText -Text $json -Rule $Rule)
    if ($left.Count -gt 0) { throw "the cleaned data still holds: $($left -join ', ')" }
    $bytes = (New-Object System.Text.UTF8Encoding($false)).GetBytes($json)
    $buffer = New-Object System.IO.MemoryStream
    try {
        $gzip = New-Object System.IO.Compression.GZipStream ($buffer, [System.IO.Compression.CompressionLevel]::Optimal, $true)
        try { $gzip.Write($bytes, 0, $bytes.Length) } finally { $gzip.Dispose() }
        $packed = [Convert]::ToBase64String($buffer.ToArray())
    }
    finally { $buffer.Dispose() }
    if ((& $unpack $packed) -cne $json) { throw 'the packed data does not unpack to the same text' }
    $Html.Substring(0, $element.Groups['data'].Index) + $packed + $Html.Substring($element.Groups['data'].Index + $element.Groups['data'].Length)
}

function Export-MaesterShareCopy {
    <#
    .SYNOPSIS
    Writes a second folder beside Maester's report folder: a copy of each report file with the details of this
    computer and this account removed, and a README.txt that says what was done. Maester's folder is only read.

    .DESCRIPTION
    READS: every file directly in -MaesterFolder (Maester 3.0.0 writes no folders there).
    DECIDES, per file:
      .json            ConvertTo-ShareCopyJson, then checked to still be JSON.
      .html, .htm      ConvertTo-ShareCopyHtml.
      .md, .csv, .txt  ConvertTo-ShareCopyText; in the Markdown report the "Source" line of each test is cut
                       to the file name as well.
      anything else    left out (for example an Excel file: not text this function can clean).
    Every cleaned file is then checked with Test-ShareCopyText. A file that still holds the account name, the
    computer name or a local folder, or that fails in any other way, is LEFT OUT and README.txt says so: no
    half-cleaned file is written. A byte order mark at the start of a file is kept.
    WRITES: -ShareFolder (made new; an older one is replaced) with the files and README.txt.
    THROWS on anything that stops the whole copy; the run script catches that, warns, and removes the folder.
    NOT PROVEN: tried with made-up data on PowerShell 7 against Maester 3.0.0 only; not against a tenant.

    .PARAMETER MaesterFolder
    The folder Maester wrote its report into. Not changed.

    .PARAMETER ShareFolder
    The folder to write.

    .PARAMETER RunFolder
    The run folder (the parent of both).

    .PARAMETER KnownFolder
    Other local folders whose path is to be shortened; see Get-ShareCopyRule.

    .PARAMETER MaesterVersion
    Written into README.txt.

    .OUTPUTS
    One object: Folder, Files (names written), LeftOut (text per file left out, with the reason).
    #>
    param(
        [Parameter(Mandatory)] [string] $MaesterFolder,
        [Parameter(Mandatory)] [string] $ShareFolder,
        [Parameter(Mandatory)] [string] $RunFolder,
        [string[]] $KnownFolder = @(),
        [string] $MaesterVersion = ''
    )
    $rule = Get-ShareCopyRule -RunFolder $RunFolder -KnownFolder $KnownFolder
    if (Test-Path -LiteralPath $ShareFolder) { Remove-Item -LiteralPath $ShareFolder -Recurse -Force }
    [void](New-Item -ItemType Directory -Path $ShareFolder -Force)
    $written = @()
    $leftOut = @()
    foreach ($folderInside in @(Get-ChildItem -LiteralPath $MaesterFolder -Directory | Sort-Object Name)) { $leftOut += "$($folderInside.Name) (a folder; only files are copied)" }
    foreach ($file in @(Get-ChildItem -LiteralPath $MaesterFolder -File | Sort-Object Name)) {
        try {
            $kind = $file.Extension.ToLowerInvariant()
            if (@('.json', '.html', '.htm', '.md', '.csv', '.txt') -notcontains $kind) { throw 'not a kind of file that can be cleaned' }
            $bytes = [System.IO.File]::ReadAllBytes($file.FullName)
            $mark = ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF)
            $start = 0
            if ($mark) { $start = 3 }
            $text = (New-Object System.Text.UTF8Encoding($false)).GetString($bytes, $start, $bytes.Length - $start)
            if ($kind -eq '.json') {
                $text = ConvertTo-ShareCopyJson -Json $text -Rule $rule
                Test-ShareCopyJson -Json $text
            }
            elseif ($kind -eq '.html' -or $kind -eq '.htm') {
                # Checked inside: the data is packed, so the check below cannot see into it.
                $text = ConvertTo-ShareCopyHtml -Html $text -Rule $rule
            }
            else {
                if ($kind -eq '.md') { $text = [regex]::Replace($text, '(?<head>\*\*Source\*\*: `)(?<path>[^`\r\n]+)(?<end>`)', { param($m) $m.Groups['head'].Value + (ConvertTo-ShareCopyLeaf $m.Groups['path'].Value) + $m.Groups['end'].Value }) }
                $text = ConvertTo-ShareCopyText -Text $text -Rule $rule
            }
            if ($kind -ne '.html' -and $kind -ne '.htm') {
                $left = @(Test-ShareCopyText -Text $text -Rule $rule)
                if ($left.Count -gt 0) { throw "the cleaned text still holds: $($left -join ', ')" }
            }
            [System.IO.File]::WriteAllText((Join-Path $ShareFolder $file.Name), $text, (New-Object System.Text.UTF8Encoding($mark)))
            $written += $file.Name
        }
        catch {
            $leftOut += "$($file.Name) ($(ConvertTo-ShareCopyText -Text "$($_.Exception.Message)" -Rule $rule))"
        }
    }
    $lines = New-Object System.Collections.Generic.List[string]
    $lines.Add("Maester report: the copy to hand over")
    $lines.Add('')
    $lines.Add("Written by Invoke-CmMigrationPack.ps1 (SCCM-Toolkit) from the folder 'maester' beside this one. Maester $MaesterVersion.")
    $lines.Add("The folder 'maester' holds the files exactly as Maester wrote them. They name the computer and the")
    $lines.Add('account that ran the assessment and hold full local paths. Keep that folder; hand over this one.')
    $lines.Add('')
    $lines.Add('FILES IN THIS FOLDER')
    if ($written.Count -eq 0) { $lines.Add('  (none)') }
    foreach ($name in $written) { $lines.Add("  $name") }
    $lines.Add('')
    $lines.Add('LEFT OUT (could not be cleaned safely; the original is in the folder maester)')
    if ($leftOut.Count -eq 0) { $lines.Add('  (nothing)') }
    foreach ($entry in $leftOut) { $lines.Add("  $entry") }
    $lines.Add('')
    $lines.Add('REMOVED OR SHORTENED')
    $lines.Add('  SystemInfo: MachineName, UserName, UserDomain and any other text there except the operating')
    $lines.Add('    system name and platform: "(removed)".')
    $lines.Add('  InvokeCommand (the command line): "(removed)".')
    $lines.Add('  In error records: ScriptStackTrace, PositionMessage, ScriptName, PSScriptRoot, PSCommandPath: "(removed)".')
    $lines.Add('  ScriptBlockFile of every test (JSON, HTML) and the Source line of every test (Markdown): cut to')
    $lines.Add('    "...\<file name>".')
    $lines.Add('  OutputFiles: the folder "(removed)", each file by its name only.')
    $lines.Add('  Everywhere else: the full path of a local folder (the run folder, the folder the script ran from, the')
    $lines.Add('    toolkit, Maester, the temporary folder, any user profile or home folder) is cut to its last part;')
    $lines.Add('    the account name is written "(user)" and the computer name "(computer)" (whole words, names of')
    $lines.Add('    three characters or more).')
    $lines.Add("  In running text the account name was replaced $($rule.UserCount) time(s) and the computer name $($rule.ComputerCount) time(s).")
    $lines.Add('    If the account is called like an ordinary word (for example admin), that word was replaced too:')
    $lines.Add('    read the copy before you hand it over.')
    $lines.Add('')
    $lines.Add('KEPT')
    $lines.Add('  Everything about the tenant: the test results, the tenant name and ID, the signed-in account, affected')
    $lines.Add('  objects. Also the operating system, the PowerShell version, the loaded modules and the time of the run.')
    $lines.Add('  A path on another drive or share that appears in a result is kept: it can be the tenant''s own data.')
    $lines.Add('')
    $lines.Add('The cleaning was checked against Maester 3.0.0 only. With another version, look through the files')
    $lines.Add('before you hand them over.')
    [System.IO.File]::WriteAllLines((Join-Path $ShareFolder 'README.txt'), $lines, (New-Object System.Text.UTF8Encoding($false)))
    [pscustomobject]@{ Folder = $ShareFolder; Files = @($written); LeftOut = @($leftOut) }
}


$packPath = Join-Path $PSScriptRoot 'maester-pack\configmgr-migration'
if (-not (Test-Path -LiteralPath (Join-Path $packPath 'maester-pack.json'))) {
    throw "The pack was not found at $packPath. Keep this script in the repository folder."
}

# ---- Step 1: requirements ------------------------------------------------------------------------------
Write-Step 'Step 1 of 5: checking requirements'
$needed = @{ 'Microsoft.Graph.Authentication' = '2.27.0' }   # the version Maester 3.0 asks for
$missing = @()
foreach ($name in $needed.Keys) {
    $have = Get-Module -Name $name -ListAvailable | Sort-Object Version -Descending | Select-Object -First 1
    if ($have -and $have.Version -ge [version]$needed[$name]) {
        Write-Step "         $name $($have.Version) is installed."
        continue
    }
    if ($SkipInstall) { $missing += $name; continue }
    Write-Step "         Installing $name for the current user (this can take a few minutes)..."
    Install-Module -Name $name -MinimumVersion $needed[$name] -Scope CurrentUser -Force -AllowClobber -Verbose:$detail
}
if ($missing.Count -gt 0) {
    $commands = ($missing | ForEach-Object { "Install-Module $_ -Scope CurrentUser" }) -join '; '
    throw "Missing: $($missing -join ', '). Install with: $commands   (or run without -SkipInstall)."
}

# ---- Step 2: find and load Maester -----------------------------------------------------------------------
Write-Step "Step 2 of 5: loading Maester (from source files this can take a minute or more) ($(Get-Elapsed))"
$manifest = $null
if ($MaesterPath) {
    if (Test-Path -LiteralPath $MaesterPath -PathType Container) { $manifest = Join-Path $MaesterPath 'powershell/Maester.psd1' } else { $manifest = $MaesterPath }
    if (-not (Test-Path -LiteralPath $manifest)) { throw "Maester was not found at '$manifest'." }
}
elseif (-not (Get-Module -Name Maester)) {
    # A clone next to this repository, under either of the two names the maintainer uses.
    $root = Split-Path -Parent $PSScriptRoot
    foreach ($name in @('maester', 'maester-secure-score')) {
        $candidate = Join-Path $root "$name/powershell/Maester.psd1"
        if (Test-Path -LiteralPath $candidate) { $manifest = $candidate; break }
    }
}
if ($manifest) { Import-Module $manifest -Force -Verbose:$detail }
elseif (-not (Get-Module -Name Maester)) { Import-Module Maester -Verbose:$detail }
$maester = Get-Module -Name Maester | Select-Object -First 1
if (-not $maester) { throw 'Maester could not be loaded. Put a copy next to this repository (git clone https://github.com/maester365/maester) or pass -MaesterPath.' }
if ($maester.Version -lt [version]'3.0') { throw "This pack needs Maester 3.0 or later; version $($maester.Version) was loaded from $($maester.ModuleBase). Pass -MaesterPath with the path to a newer copy." }
Write-Step "         Maester $($maester.Version) from $($maester.ModuleBase)"

# ---- Step 3: sign in -------------------------------------------------------------------------------------
if ($SiteOnly) {
    Write-Step "Step 3 of 5: no sign-in (-SiteOnly): only the imported site assessment tests run, and they read a file ($(Get-Elapsed))"
}
elseif ($SkipConnect) {
    Write-Step "Step 3 of 5: sign-in skipped (-SkipConnect); using the open Graph session ($(Get-Elapsed))"
}
else {
    Write-Step "Step 3 of 5: signing in to Microsoft Graph; a browser window or a device code follows ($(Get-Elapsed))"
    $connect = @{ Service = 'Graph'; IncludePreview = $true }
    if ($TenantId) { $connect['TenantId'] = $TenantId }
    if ($UseDeviceCode) { $connect['UseDeviceCode'] = $true }
    Connect-Maester @connect -Verbose:$detail
}
# Say up front if the session lacks a permission the pack reads with. The tests still run; the ones that
# cannot read are reported by Maester as skipped or failed with the reason.
$context = $null
if (-not $SiteOnly) { $context = Get-MgContext }
$scopes = @()
if ($context -and $context.Scopes) { $scopes = @($context.Scopes) }
# Each entry: the permission, what else would do instead, and which tests read with it.
$wanted = @(
    @{ Scope = 'DeviceManagementManagedDevices.Read.All'; Or = @('DeviceManagementManagedDevices.ReadWrite.All'); Tests = 'co-management tests (2xxx)' }
    @{ Scope = 'Device.Read.All'; Or = @('Directory.Read.All'); Tests = 'join state tests (3xxx)' }
    @{ Scope = 'DeviceManagementServiceConfig.Read.All'; Or = @('DeviceManagementServiceConfig.ReadWrite.All'); Tests = 'enrollment tests (1003 to 1005) and the Autopilot test (4010)' }
    @{ Scope = 'DeviceManagementConfiguration.Read.All'; Or = @('DeviceManagementConfiguration.ReadWrite.All'); Tests = 'compliance, configuration and update ring tests (4002 to 4004)' }
    @{ Scope = 'DeviceManagementApps.Read.All'; Or = @('DeviceManagementApps.ReadWrite.All'); Tests = 'the Win32 app test (4006)' }
    @{ Scope = 'DeviceManagementScripts.Read.All'; Or = @('DeviceManagementScripts.ReadWrite.All'); Tests = 'the scripts and Remediations count (4013)' }
    @{ Scope = 'Organization.Read.All'; Or = @('Directory.Read.All'); Tests = 'the synchronised users count (3004)' }
    @{ Scope = 'User.Read.All'; Or = @('Directory.Read.All'); Tests = 'the synchronised users count (3004)' }
    @{ Scope = 'Policy.Read.All'; Or = @(); Tests = 'the automatic enrollment test (1002), which then ends as Investigate with the manual steps' }
)
if ($SiteOnly) { $wanted = @() }
foreach ($item in $wanted) {
    $held = @(@($item.Scope) + @($item.Or) | Where-Object { $scopes -contains $_ })
    if ($held.Count -eq 0) {
        Write-Warning "The Graph session does not hold $($item.Scope). Affected: $($item.Tests). Those end as Investigate; the other tests continue."
    }
}

# ---- Step 4: run the pack --------------------------------------------------------------------------------
Write-Step "Step 4 of 5: running the pack's tests ($(Get-Elapsed))"
# The imported site assessment tests (9xxx) read a results.json from Invoke-SccmAssessment.ps1. -SiteResultsPath
# tells them where it is, through the pack's setting ConfigMgrSite.ResultsPath. Maester takes settings from
# -Config; once -Config is given it no longer looks for a maester-config.json by itself, so a local one is
# passed along first when it exists.
$config = $null
if ($SiteResultsPath) {
    $siteFile = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($SiteResultsPath)
    if (-not (Test-Path -LiteralPath $siteFile -PathType Leaf)) { throw "Site results file not found: $siteFile" }
    $config = @()
    $localConfig = Join-Path (Get-Location).Path 'maester-config.json'
    if (Test-Path -LiteralPath $localConfig) { $config += $localConfig }
    $config += [pscustomobject]@{ GlobalSettings = [pscustomobject]@{ 'ConfigMgrSite.ResultsPath' = $siteFile } }
}
elseif (-not $IntuneOnly -and -not (Test-Path -LiteralPath (Join-Path (Get-Location).Path 'results.json'))) {
    Write-Step '         No -SiteResultsPath and no results.json in this folder: the 56 imported site tests (9xxx) will end as Investigate ("could not run"). Give -SiteResultsPath to include a site assessment, or -IntuneOnly to leave those tests out.'
}
$siteIds = @(Get-ChildItem -LiteralPath (Join-Path $packPath 'tests') -Filter 'Test.MP.CMMIG.9*.ps1' | ForEach-Object { $_.BaseName -replace '^Test\.', '' })
$run = @{ Path = $packPath }
if ($null -ne $config) { $run['Config'] = $config }
if ($SiteOnly) { $run['Id'] = $siteIds }
if ($IntuneOnly) {
    $run['Id'] = @(Get-ChildItem -LiteralPath (Join-Path $packPath 'tests') -Filter 'Test.MP.CMMIG.*.ps1' | ForEach-Object { $_.BaseName -replace '^Test\.', '' } | Where-Object { $siteIds -notcontains $_ })
}
$folder = Join-Path $OutputPath $started.ToString('yyyyMMdd-HHmmss')
$maesterFolder = $null
if ($MaesterReport) {
    # Maester writes its own report only for an installed pack (run on a bare folder, the pack's helper
    # functions are not loaded and every test ends as Error). So: install from this folder into the folder
    # the script is run from, then run through Invoke-Maester. No telemetry at any point.
    $oldTelemetry = $env:MAESTER_DISABLE_TELEMETRY
    $env:MAESTER_DISABLE_TELEMETRY = '1'
    try {
        Write-Step '         -MaesterReport: installing the pack from this repository into the current folder (writes maester-config.json and maester-packs.lock.json here; nothing is sent anywhere)'
        Install-MtPack $packPath -Scope Project -Force -NonInteractive -AcceptRisk Low | Out-Null
        $maesterFolder = Join-Path $folder 'maester'
        [void](New-Item -ItemType Directory -Path $maesterFolder -Force)
        $maesterRun = @{
            Pack = 'CMMIG'; SkipBuiltIn = $true; DisableTelemetry = $true; SkipGraphConnect = $true
            SkipVersionCheck = $true; NonInteractive = $true; NoLogo = $true; PassThru = $true
            OutputFolder = $maesterFolder
        }
        if ($null -ne $config) {
            # The install has just written the pack into the local maester-config.json; pass it along with
            # the setting, because -Config stops Maester looking for the file by itself.
            $maesterRun['Config'] = @((Join-Path (Get-Location).Path 'maester-config.json'), $config[-1])
        }
        if ($run.ContainsKey('Id')) { $maesterRun['TestId'] = $run['Id'] }
        if ($Quiet) { $maesterRun['Verbosity'] = 'None' }
        $maesterResult = Invoke-Maester @maesterRun
        # With -SiteOnly or -IntuneOnly Maester lists the tests left out as NotRun; they stay out of this script's files.
        $rows = @($maesterResult.Tests | Where-Object { "$($_.Result)" -ne 'NotRun' })
    }
    finally { $env:MAESTER_DISABLE_TELEMETRY = $oldTelemetry }
}
else {
    $rows = @(Invoke-MtTest @run -Verbose:$detail)
}
foreach ($row in $rows) { Write-Host ('         {0,-12} {1,-15} {2}' -f $row.Result, $row.Id, $row.Title) }

# ---- Step 5: write the results ---------------------------------------------------------------------------
Write-Step "Step 5 of 5: writing results ($(Get-Elapsed))"
[void](New-Item -ItemType Directory -Path $folder -Force)
# Maester's own files name this computer and this account. Write the copy that can be handed over. A failure
# here must not fail the run: the results are already there.
$share = $null
if ($maesterFolder) {
    $shareFolder = Join-Path $folder 'maester-to-share'
    try {
        $known = @($OutputPath, (Get-Location).Path, $PSScriptRoot, $maester.ModuleBase, (Split-Path -Parent $maester.ModuleBase), [System.IO.Path]::GetTempPath())
        if ($MaesterPath) { $known += $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($MaesterPath) }
        if ($SiteResultsPath) { $known += (Split-Path -Parent $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($SiteResultsPath)) }
        $runFolderFull = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($folder)
        $share = Export-MaesterShareCopy -MaesterFolder $maesterFolder -ShareFolder $shareFolder -RunFolder $runFolderFull -KnownFolder $known -MaesterVersion "$($maester.Version)"
    }
    catch {
        $share = $null
        Write-Warning "The copy of Maester's report to hand over could not be made: $($_.Exception.Message) NO cleaned copy was written. The folder 'maester' names this computer and this account: do not hand it over as it is."
        if (Test-Path -LiteralPath $shareFolder) { Remove-Item -LiteralPath $shareFolder -Recurse -Force -ErrorAction SilentlyContinue }
    }
}
# "What to do" and the links come from each test's own page (tests\Test.<Id>.md, the sections "Remediation
# action" and "Related links"): the same text Maester shows in its report. Empty when a page has no such section.
function Get-GuideSection {
    param([string] $Id, [string] $Heading)
    $page = Join-Path (Join-Path $packPath 'tests') "Test.$Id.md"
    if (-not (Test-Path -LiteralPath $page)) { return '' }
    $lines = @(Get-Content -LiteralPath $page)
    $out = New-Object System.Collections.Generic.List[string]
    $inside = $false
    foreach ($line in $lines) {
        if ($line -match '^#{2,6}\s+(.+?)\s*$') { $inside = ($Matches[1] -eq $Heading); continue }
        if ($line -match '^<!--') { $inside = $false; continue }
        if ($inside) { $out.Add($line) }
    }
    ($out -join "`n").Trim()
}
$flat = @(foreach ($row in $rows) {
        $text = "$($row.ResultDetail.TestResult)".Trim()
        if (-not $text) { $text = "$($row.ReasonDetail)".Trim() }
        [pscustomobject]@{
            Id = $row.Id; Title = $row.Title; Result = "$($row.Result)"; Severity = "$($row.Severity)"; Detail = $text
            Recommendation = (Get-GuideSection -Id "$($row.Id)" -Heading 'Remediation action')
            Links = (Get-GuideSection -Id "$($row.Id)" -Heading 'Related links')
        }
    })
$utf8 = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText((Join-Path $folder 'results.json'), ($flat | ConvertTo-Json -Depth 5), $utf8)
$flat | Export-Csv -LiteralPath (Join-Path $folder 'results.csv') -NoTypeInformation -Encoding UTF8
$tenant = ''
if ($context -and $context.TenantId) { $tenant = $context.TenantId }
$lines = New-Object System.Collections.Generic.List[string]
$lines.Add('# Configuration Manager to Intune migration readiness: Microsoft 365 side')
$lines.Add('')
$lines.Add("Run: $($started.ToString('yyyy-MM-dd HH:mm')). Maester $($maester.Version). Tenant: $tenant. Read-only run.")
$lines.Add('')
$summaryCounts = @($flat | Group-Object Result | Sort-Object Name | ForEach-Object { "$($_.Name) $($_.Count)" }) -join ', '
$lines.Add("Tests: $($flat.Count). $summaryCounts")
foreach ($row in $flat) {
    $lines.Add('')
    $lines.Add("## $($row.Id) $($row.Title)")
    $lines.Add('')
    $lines.Add("**$($row.Result)**")
    $lines.Add('')
    $lines.Add($row.Detail)
}
if ($maesterFolder) {
    $lines.Add('')
    $lines.Add("## Maester's own report: which folder to hand over")
    $lines.Add('')
    $lines.Add('- `maester`: the files as Maester wrote them. They name the computer and the account that ran this assessment and hold full local paths. Keep this folder; do not hand it over.')
    if ($share) {
        $lines.Add('- `maester-to-share`: the same report with those details removed. Hand over this folder. Its README.txt lists what was removed and what was kept.')
        if ($share.LeftOut.Count -gt 0) { $lines.Add('- Left out of `maester-to-share` because it could not be cleaned safely: ' + ($share.LeftOut -join '; ') + '.') }
    }
    else { $lines.Add('- No cleaned copy was written: the cleaning failed (see the warning of the run).') }
}
$lines.Add('')
$lines.Add('These files name devices of the tenant. Keep them out of public places.')
[System.IO.File]::WriteAllLines((Join-Path $folder 'summary.md'), $lines, $utf8)

Write-Host ''
Write-Host "Pack finished in $(Get-Elapsed): $summaryCounts"
Write-Host "Results: $folder"
if ($maesterFolder) {
    Write-Host "Maester's own report: $maesterFolder"
    Write-Host '   It names this computer and this account and holds full local paths. Keep it; do not hand it over.'
    if ($share) {
        Write-Host "To hand over:         $($share.Folder)"
        Write-Host "   The same report with those details removed ($($share.Files.Count) file(s)); README.txt in it says what was removed."
        if ($share.LeftOut.Count -gt 0) { Write-Warning "Left out of the copy to hand over, because it could not be cleaned safely: $($share.LeftOut -join '; ')" }
    }
}
Write-Host 'These files name devices of the tenant. Keep them out of public places.'
