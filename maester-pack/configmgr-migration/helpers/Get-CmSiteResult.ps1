function Get-CmSiteResult {
    <#
    .SYNOPSIS
    Reads the site assessment's results file once and returns its rows with the time of the run.

    .DESCRIPTION
    WHERE THE FILE IS: the setting ConfigMgrSite.ResultsPath in maester-config.json (GlobalSettings). When the
    setting is empty: results.json in the folder Maester runs in.
    WHAT THE FILE IS: the results.json that Invoke-SccmAssessment.ps1 (or Export-SctResult) writes: one JSON
    document with Tool, ModuleVersion, GeneratedAt and Results.
    The file is read once per PowerShell session and kept in a script variable; the key is the full path and
    the file's last write time, so a newer file is read again.

    .OUTPUTS
    One object: Path, GeneratedAt (text), ModuleVersion, Rows (a hashtable of result rows keyed by check Id),
    or Error (text) when the file is missing or is not an SccmToolkit results file.

    PRIVACY: the Error text goes into the result of every imported test and from there into results files and
    reports. A full path under C:\Users\<name> would put a person's Windows user name there, so the text shows
    the path relative to the folder Maester runs in, or only the last folder and the file name. Path itself
    stays the full path for code that needs it; do not write it into a result.
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param()
    $path = ''
    try { $path = "$(Get-MtSetting -Name 'ConfigMgrSite.ResultsPath')" } catch { $path = '' }
    if (-not $path) { $path = Join-Path (Get-Location).Path 'results.json' }
    # The form of the path that may be shown (see PRIVACY above).
    $shown = Split-Path -Leaf $path
    $here = (Get-Location).Path.TrimEnd('\', '/')
    if ($path.Length -gt ($here.Length + 1) -and $path.StartsWith($here, [System.StringComparison]::OrdinalIgnoreCase) -and $path.Substring($here.Length, 1) -in @('\', '/')) { $shown = $path.Substring($here.Length + 1) }
    else {
        $parent = Split-Path -Parent $path
        if ($parent) { $shown = Join-Path (Join-Path '...' (Split-Path -Leaf $parent)) $shown }
    }
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
        return [pscustomobject]@{ Path = $path; GeneratedAt = ''; ModuleVersion = ''; Rows = @{}; Error = "No results file at '$shown'. Run Invoke-SccmAssessment.ps1 against the site first, then point the setting ConfigMgrSite.ResultsPath at its results.json or copy the file into the folder Maester runs in." }
    }
    $item = Get-Item -LiteralPath $path
    $key = "$($item.FullName)|$($item.LastWriteTimeUtc.Ticks)"
    if ($script:CmSiteResultCache -and $script:CmSiteResultCache.Key -eq $key) { return $script:CmSiteResultCache.Value }
    $value = $null
    try {
        $document = Get-Content -LiteralPath $path -Raw -Encoding UTF8 | ConvertFrom-Json
        $names = @($document.PSObject.Properties.Name)
        if ($names -notcontains 'Results' -or "$($document.Tool)" -notlike 'SccmToolkit*') { throw 'the file is not an SccmToolkit results file (no Tool and Results properties).' }
        # PowerShell 7 turns the date text into a date; Windows PowerShell 5.1 leaves text. Show one form.
        $generated = $document.GeneratedAt
        if ($generated -is [datetime]) { $generated = $generated.ToString('yyyy-MM-dd HH:mm') } else { $generated = ("$generated" -replace 'T', ' ') -replace '^(\d{4}-\d{2}-\d{2} \d{2}:\d{2}).*$', '$1' }
        $rows = @{}
        foreach ($row in @($document.Results)) { if ($row.Id) { $rows["$($row.Id)"] = $row } }
        $value = [pscustomobject]@{ Path = $item.FullName; GeneratedAt = $generated; ModuleVersion = "$($document.ModuleVersion)"; Rows = $rows; Error = '' }
    }
    catch {
        $value = [pscustomobject]@{ Path = $item.FullName; GeneratedAt = ''; ModuleVersion = ''; Rows = @{}; Error = "Could not read '$shown': $("$($_.Exception.Message)".Replace($item.FullName, $shown).Replace($path, $shown))" }
    }
    $script:CmSiteResultCache = @{ Key = $key; Value = $value }
    $value
}
