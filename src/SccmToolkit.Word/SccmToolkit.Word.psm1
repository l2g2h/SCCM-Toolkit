# SccmToolkit.Word: writes the assessment as a Word document (.docx). No installation of Word is needed.
# MIT License. Works on Windows PowerShell 5.1 and PowerShell 7. ASCII only.
#
# The low-level writer (paragraphs, tables, the .docx package) is a vendored copy of the writer in
# https://github.com/l2g2h/maester-secure-score ; see the header of SctWordWriter.ps1 for the commit and the
# rule that keeps the two copies in step. This file only decides WHAT goes into the document.

Set-StrictMode -Version 2.0
. (Join-Path $PSScriptRoot 'SctWordWriter.ps1')

$script:SctWordStatusColor = @{ Fail = 'C62828'; Warning = 'B26A00'; Investigate = '5C2E91'; Pass = '2E7D32'; Info = '404040'; Skipped = '005A9E' }
$script:SctWordStatusText = @{ Fail = 'Fail'; Warning = 'Warning'; Investigate = 'Could not be judged'; Pass = 'Pass'; Info = 'For information'; Skipped = 'Nothing to judge' }

function Get-SctWordValue {
    <#
    .SYNOPSIS
    Reads a property that may be missing from a row read back from JSON. Internal.
    #>
    [CmdletBinding()]
    param($Row, [Parameter(Mandatory = $true)][string] $Name)
    if ($null -eq $Row) { return $null }
    $p = $Row.PSObject.Properties[$Name]
    if ($null -eq $p) { return $null }
    $p.Value
}

function Get-SctWordStatusCell {
    <#
    .SYNOPSIS
    A table cell with the status word in its colour, bold. Internal.
    #>
    [CmdletBinding()]
    param([string] $Status)
    $text = $Status
    if ($script:SctWordStatusText.ContainsKey($Status)) { $text = $script:SctWordStatusText[$Status] }
    $color = ''
    if ($script:SctWordStatusColor.ContainsKey($Status)) { $color = $script:SctWordStatusColor[$Status] }
    Get-MtWordParagraph -Runs (Get-MtWordRun -Text $text -Bold -Color $color -Size 19)
}

function Export-SctWordReport {
    <#
    .SYNOPSIS
    Writes the assessment of a site, and optionally the device results, as one Word document.
    .DESCRIPTION
    DRAFT: first version, for the maintainer to try; the layout follows the Copilot readiness document of the
    Maester fork (cover, counts, what needs attention, one table per area) so the two read alike.

    Parts, in order: a cover; "At a glance" (how many checks ended in each result); "What needs attention" (every
    Fail, Warning and could-not-be-judged row, most urgent first); one section per area with every check; when
    -DeviceResultPath is given, "Devices" (one line per device, then the rows that need a look); and a closing note
    on how many checks have not yet been confirmed against the console.

    It reads the rows of a run. It reads nothing from the site.
    .PARAMETER Result
    Rows from Invoke-SctAssessment or Import-SctResult.
    .PARAMETER ResultPath
    A results.json written by the assessment, instead of -Result.
    .PARAMETER Path
    The .docx file to write. An existing file is replaced.
    .PARAMETER DeviceResultPath
    Folder or share holding the device module's results files (<computer name>.json).
    .PARAMETER PackResultPath
    The results.json of an Intune pack run (Invoke-CmMigrationPack.ps1). Adds a section "Intune and Microsoft
    Entra": its counts and the tests that need attention, with what to do. For the co-management scenario.
    .PARAMETER WhatToDo
    Advice per check: a table of check Id and text. Adds a "What to do" column to "What needs attention" for
    Fail and Warning rows. Build it from the site module: `$advice = @{}; Get-SctCheck | ForEach-Object {
    $advice[$_.Id] = $_.WhatToDo }`. Export-SccmReportSet.ps1 does this for you.
    .PARAMETER Title
    Title on the cover.
    .PARAMETER PreparedFor
    Organization the document is for, shown on the cover.
    .PARAMETER PreparedBy
    Who prepared it, shown on the cover and in the footer.
    .PARAMETER AccentColor
    Colour of the title, headings and table headers as six hexadecimal digits.
    .EXAMPLE
    Export-SctWordReport -ResultPath .\Output\20261207-124200\results.json -Path .\Output\20261207-124200\Assessment.docx -PreparedFor 'Contoso'
    .OUTPUTS
    The full path of the document.
    .NOTES
    The document holds server, account and computer names from the run: keep it out of public places.
    Not yet opened in Microsoft Word on real results.
    #>
    [CmdletBinding(DefaultParameterSetName = 'Rows')]
    param(
        [Parameter(Mandatory = $true, ParameterSetName = 'Rows')][AllowEmptyCollection()][object[]] $Result,
        [Parameter(Mandatory = $true, ParameterSetName = 'File')][string] $ResultPath,
        [Parameter(Mandatory = $true)][string] $Path,
        [string] $DeviceResultPath,
        [string] $PackResultPath,
        [hashtable] $WhatToDo,
        [string] $Title = 'Configuration Manager assessment',
        [string] $PreparedFor = '',
        [string] $PreparedBy = '',
        [string] $AccentColor = '1F3864'
    )
    if ($PSCmdlet.ParameterSetName -eq 'File') {
        if (-not (Test-Path -LiteralPath $ResultPath)) { throw "Results file not found: $ResultPath" }
        # A results.json from the run script is one document with the rows under Results; a bare list of rows
        # is accepted too. (Until 0.1.1 the document itself was taken for a row, which gave an empty report.)
        $document = Get-Content -LiteralPath $ResultPath -Raw | ConvertFrom-Json
        if ($null -ne $document -and $document -isnot [array] -and $null -ne $document.PSObject.Properties['Results']) {
            $Result = @($document.Results)
        }
        else {
            $Result = @($document)
        }
    }
    $rows = @($Result)
    $order = 'Fail', 'Warning', 'Investigate', 'Pass', 'Info', 'Skipped'
    $priorityRank = @{ High = 0; Medium = 1; Low = 2 }
    $statusRank = @{ Fail = 0; Warning = 1; Investigate = 2; Skipped = 3; Info = 4; Pass = 5 }
    $rankOf = {
        param($row)
        $s = 9; $p = 9
        if ($statusRank.ContainsKey([string]$row.Status)) { $s = $statusRank[[string]$row.Status] }
        $pr = [string](Get-SctWordValue -Row $row -Name 'Priority')
        if ($priorityRank.ContainsKey($pr)) { $p = $priorityRank[$pr] }
        ($s * 10) + $p
    }
    $siteCodes = @($rows | ForEach-Object { [string](Get-SctWordValue -Row $_ -Name 'SiteCode') } | Where-Object { $_ } | Sort-Object -Unique)
    $body = New-Object System.Text.StringBuilder

    # Cover
    [void]$body.Append((Get-MtWordParagraph -Text $Title -Style Title))
    $sub = (Get-Date).ToString('yyyy-MM-dd')
    if ($siteCodes.Count -gt 0) { $sub = "Site $($siteCodes -join ', ')   |   $sub" }
    [void]$body.Append((Get-MtWordParagraph -Text $sub -Style Subtitle))
    if ($PreparedFor) { [void]$body.Append((Get-MtWordParagraph -Text "Prepared for $PreparedFor")) }
    if ($PreparedBy) { [void]$body.Append((Get-MtWordParagraph -Text "Prepared by $PreparedBy")) }
    [void]$body.Append((Get-MtWordParagraph -Text 'This document reports what a read-only assessment found. Nothing was changed on the site.' -Style Note))

    # At a glance
    [void]$body.Append((Get-MtWordParagraph -Text 'At a glance' -Style Heading1))
    $countRows = New-Object System.Collections.Generic.List[object]
    foreach ($s in $order) {
        $n = @($rows | Where-Object { [string]$_.Status -eq $s }).Count
        if ($n -gt 0) { $countRows.Add(@((Get-SctWordStatusCell -Status $s), "$n")) }
    }
    [void]$body.Append((Get-MtWordParagraph -Text "$($rows.Count) checks were run."))
    [void]$body.Append((Get-MtWordTable -Header 'Result', 'Checks' -Row $countRows.ToArray() -Width 4000, 2000 -HeaderFill $AccentColor))

    # What needs attention
    [void]$body.Append((Get-MtWordParagraph -Text 'What needs attention' -Style Heading1))
    $attention = @($rows | Where-Object { [string]$_.Status -eq 'Fail' -or [string]$_.Status -eq 'Warning' -or [string]$_.Status -eq 'Investigate' } | Sort-Object { & $rankOf $_ }, Id)
    if ($attention.Count -eq 0) { [void]$body.Append((Get-MtWordParagraph -Text 'No check ended in Fail or Warning, and every check could be judged.')) }
    else {
        $list = New-Object System.Collections.Generic.List[object]
        foreach ($row in $attention) {
            $cells = @("$($row.Name) ($($row.Id))", (Get-SctWordStatusCell -Status ([string]$row.Status)), [string](Get-SctWordValue -Row $row -Name 'Priority'), [string]$row.Summary)
            if ($null -ne $WhatToDo) {
                # Advice is for findings (Fail, Warning); a row that could not be judged has nothing to fix yet.
                $advice = ''
                if ([string]$row.Status -ne 'Investigate' -and $WhatToDo.ContainsKey([string]$row.Id)) { $advice = [string]$WhatToDo[[string]$row.Id] }
                $cells += $advice
            }
            $list.Add($cells)
        }
        if ($null -ne $WhatToDo) {
            [void]$body.Append((Get-MtWordTable -Header 'Check', 'Result', 'Priority', 'What was found', 'What to do' -Row $list.ToArray() -Width 2700, 1300, 1000, 4000, 3960 -HeaderFill $AccentColor))
        }
        else {
            [void]$body.Append((Get-MtWordTable -Header 'Check', 'Result', 'Priority', 'What was found' -Row $list.ToArray() -Width 3600, 1500, 1100, 6760 -HeaderFill $AccentColor))
        }
    }

    # One section per area
    [void]$body.Append((Get-MtWordParagraph -Text 'All checks by area' -Style Heading1))
    foreach ($area in @($rows | ForEach-Object { [string]$_.Area } | Sort-Object -Unique)) {
        [void]$body.Append((Get-MtWordParagraph -Text $area -Style Heading2 -KeepNext))
        $list = New-Object System.Collections.Generic.List[object]
        foreach ($row in @($rows | Where-Object { [string]$_.Area -eq $area } | Sort-Object { & $rankOf $_ }, Id)) {
            $list.Add(@("$($row.Name) ($($row.Id))", (Get-SctWordStatusCell -Status ([string]$row.Status)), [string]$row.Summary))
        }
        [void]$body.Append((Get-MtWordTable -Header 'What was checked', 'Result', 'What was found' -Row $list.ToArray() -Width 3900, 1700, 7360 -HeaderFill $AccentColor))
    }

    # Devices
    if ($DeviceResultPath) {
        if (-not (Test-Path -LiteralPath $DeviceResultPath)) { throw "Folder not found: $DeviceResultPath" }
        [void]$body.Append((Get-MtWordParagraph -Text 'Devices' -Style Heading1))
        $deviceRows = New-Object System.Collections.Generic.List[object]
        $look = New-Object System.Collections.Generic.List[object]
        foreach ($file in @(Get-ChildItem -LiteralPath $DeviceResultPath -Filter '*.json' -File | Sort-Object Name)) {
            try { $doc = Get-Content -LiteralPath $file.FullName -Raw | ConvertFrom-Json } catch { continue }
            if ($null -eq $doc -or $null -eq $doc.PSObject.Properties['Results']) { continue }
            $r = @($doc.Results)
            $deviceRows.Add(@([string]$doc.ComputerName, [string]$doc.RanAt, "$(@($r | Where-Object { $_.Status -eq 'Fail' }).Count)", "$(@($r | Where-Object { $_.Status -eq 'Warning' }).Count)", "$(@($r | Where-Object { $_.Status -eq 'Investigate' }).Count)", "$(@($r | Where-Object { $_.Status -eq 'Pass' }).Count)"))
            foreach ($row in @($r | Where-Object { $_.Status -eq 'Fail' -or $_.Status -eq 'Warning' })) {
                $look.Add(@([string]$doc.ComputerName, "$($row.Name) ($($row.Id))", (Get-SctWordStatusCell -Status ([string]$row.Status)), [string]$row.Summary))
            }
        }
        [void]$body.Append((Get-MtWordParagraph -Text "$($deviceRows.Count) device(s) reported."))
        if ($deviceRows.Count -gt 0) {
            [void]$body.Append((Get-MtWordTable -Header 'Computer', 'Ran at', 'Fail', 'Warning', 'Could not be judged', 'Pass' -Row $deviceRows.ToArray() -Width 3600, 3000, 1300, 1300, 2260, 1500 -HeaderFill $AccentColor))
        }
        if ($look.Count -gt 0) {
            [void]$body.Append((Get-MtWordParagraph -Text 'Device findings' -Style Heading2 -KeepNext))
            [void]$body.Append((Get-MtWordTable -Header 'Computer', 'Check', 'Result', 'What was found' -Row $look.ToArray() -Width 2400, 3300, 1500, 5760 -HeaderFill $AccentColor))
        }
    }

    # Intune and Microsoft Entra (co-management scenario)
    if ($PackResultPath) {
        $packRows = @(Get-SctWordPackRow -PackResultPath $PackResultPath)
        [void]$body.Append((Get-MtWordParagraph -Text 'Intune and Microsoft Entra' -Style Heading1))
        $packCounts = @(foreach ($s in @('Failed', 'Investigate', 'Error', 'Skipped', 'Passed')) { $n = @($packRows | Where-Object { [string]$_.Result -eq $s }).Count; if ($n -gt 0) { "$s $n" } }) -join ', '
        [void]$body.Append((Get-MtWordParagraph -Text "What Intune and Microsoft Entra ID show, from a read-only run of the Maester pack: $($packRows.Count) tests ($packCounts). Below are the tests that need attention; the Intune page of the report set lists all of them."))
        [void]$body.Append((Get-SctWordPackAttention -Row $packRows -AccentColor $AccentColor))
    }

    # Closing note
    [void]$body.Append((Get-MtWordParagraph -Text 'About these results' -Style Heading1))
    $unverified = @($rows | Where-Object { -not [bool](Get-SctWordValue -Row $_ -Name 'Verified') }).Count
    [void]$body.Append((Get-MtWordParagraph -Text "$unverified of $($rows.Count) checks have not yet been confirmed against the Configuration Manager console by the toolkit's maintainers. Treat their findings as leads to confirm, not as proof."))
    [void]$body.Append((Get-MtWordParagraph -Text '"Could not be judged" means the check could not read what it needs (access, or a class that is missing); it says nothing about the site yet.' -Style Note))

    $footer = $Title
    if ($PreparedBy) { $footer = "$Title   |   $PreparedBy" }
    Export-MtWordDocument -Path $Path -Body $body.ToString() -AccentColor $AccentColor -FooterText $footer -Landscape
}

$script:SctWordPackColor = @{ Failed = 'C62828'; Error = 'C62828'; Investigate = '5C2E91'; Passed = '2E7D32'; Skipped = '005A9E'; NotRun = '005A9E'; Done = '2E7D32'; 'Still to do' = 'C62828'; 'Could not tell' = '5C2E91'; 'Not checked' = '005A9E' }

function Get-SctWordPackCell {
    <#
    .SYNOPSIS
    A table cell with a Maester result word, or a "left behind" state, in its colour, bold. Internal.
    #>
    [CmdletBinding()]
    param([string] $Word)
    $color = ''
    if ($script:SctWordPackColor.ContainsKey($Word)) { $color = $script:SctWordPackColor[$Word] }
    Get-MtWordParagraph -Runs (Get-MtWordRun -Text $Word -Bold -Color $color -Size 19)
}

function ConvertTo-SctWordPlainText {
    <#
    .SYNOPSIS
    Markdown from a test's result or guide page as plain text for a table cell: links become "text (address)",
    bold marks and table rules are dropped, table rows become "a: b" lines. Internal.
    #>
    [CmdletBinding()]
    param([string] $Text)
    if (-not $Text) { return '' }
    $t = [regex]::Replace($Text, '\[([^\]]+)\]\((https?://[^\s)]+)\)', '$1 ($2)')
    $t = $t -replace '\*\*', ''
    $lines = New-Object System.Collections.Generic.List[string]
    foreach ($line in ($t -split "`r?`n")) {
        if ($line -match '^\s*\|[\s\-:|]+\|\s*$') { continue }
        if ($line -match '^\s*\|(.+)\|\s*$') { $lines.Add(((($Matches[1] -split '\|') | ForEach-Object { $_.Trim() }) -join ': ')); continue }
        $lines.Add($line)
    }
    (($lines -join "`n") -replace "(`n){3,}", "`n`n").Trim()
}

function Get-SctWordPackRow {
    <#
    .SYNOPSIS
    Reads the rows of an Intune pack run from its results.json, without the imported site rows. Internal.
    #>
    [CmdletBinding()]
    param([Parameter(Mandatory = $true)][string] $PackResultPath)
    if (-not (Test-Path -LiteralPath $PackResultPath)) { throw "Pack results file not found: $PackResultPath" }
    $pack = @(Get-Content -LiteralPath $PackResultPath -Raw | ConvertFrom-Json)
    # ConvertFrom-Json hands a top-level list back as one object in Windows PowerShell 5.1; flatten it.
    @($pack | ForEach-Object { $_ } | Where-Object { "$($_.Id)" -notmatch '^MP\.CMMIG\.9\d+$' })
}

function Get-SctWordPackAttention {
    <#
    .SYNOPSIS
    The Word table of the pack rows that need attention (Failed, Investigate, Error), most urgent first. Internal.
    #>
    [CmdletBinding()]
    param([AllowEmptyCollection()][object[]] $Row, [string] $AccentColor)
    $resultRank = @{ Failed = 0; Investigate = 1; Error = 2 }
    $severityRank = @{ Critical = 0; High = 1; Medium = 2; Low = 3; Info = 4 }
    $attention = @($Row | Where-Object { $resultRank.ContainsKey([string]$_.Result) } | Sort-Object { $resultRank[[string]$_.Result] }, { if ($severityRank.ContainsKey([string]$_.Severity)) { $severityRank[[string]$_.Severity] } else { 9 } }, Id)
    if ($attention.Count -eq 0) { return (Get-MtWordParagraph -Text 'No test ended as Failed, Investigate or Error.') }
    $list = New-Object System.Collections.Generic.List[object]
    # The loop variable must not be called $row: the parameter $Row is typed as a list and would capture it.
    foreach ($item in $attention) {
        $list.Add(@("$($item.Title) ($($item.Id))", (Get-SctWordPackCell -Word ([string]$item.Result)), [string]$item.Severity, (ConvertTo-SctWordPlainText -Text ([string]$item.Detail)), (ConvertTo-SctWordPlainText -Text ([string](Get-SctWordValue -Row $item -Name 'Recommendation')))))
    }
    Get-MtWordTable -Header 'Test', 'Result', 'Severity', 'What was found', 'What to do' -Row $list.ToArray() -Width 2700, 1300, 1000, 4480, 3480 -HeaderFill $AccentColor
}

function Export-SctIntuneWordReport {
    <#
    .SYNOPSIS
    Writes the Intune and Microsoft Entra results of the Maester pack as one Word document.
    .DESCRIPTION
    DRAFT: first version, for the maintainer to try. For the third reporting scenario (an organisation that has
    left Configuration Manager, or wants the Microsoft 365 side alone); the layout follows Export-SctWordReport
    so the two documents read alike.

    Parts, in order: a cover; "At a glance" (how many tests ended in each result); "Left behind" when -LeftBehind
    is given; "What needs attention" (Failed, Investigate and Error rows, most urgent first, with what was found
    and what to do); one section per theme with every test.

    "What to do" is the Recommendation each row carries: the "Remediation action" text of the test's own page,
    put there by Invoke-CmMigrationPack.ps1. A results file written before that field existed gives an empty column.

    It reads a results file. It reads nothing from the tenant. Imported site rows (MP.CMMIG.9xxx) are left out.
    .PARAMETER PackResultPath
    The results.json written by Invoke-CmMigrationPack.ps1.
    .PARAMETER Path
    The .docx file to write. An existing file is replaced.
    .PARAMETER LeftBehind
    The lines of the "Left behind" section, from Get-SctLeftBehind (module SccmToolkit). Leave out for no section.
    .PARAMETER Title
    Title on the cover.
    .PARAMETER PreparedFor
    Organization the document is for, shown on the cover.
    .PARAMETER PreparedBy
    Who prepared it, shown on the cover and in the footer.
    .PARAMETER AccentColor
    Colour of the title, headings and table headers as six hexadecimal digits.
    .EXAMPLE
    Export-SctIntuneWordReport -PackResultPath .\Output\20261209-090000\results.json -Path .\Intune.docx -PreparedFor 'Contoso'
    .EXAMPLE
    $rows = Get-Content .\results.json -Raw | ConvertFrom-Json
    Export-SctIntuneWordReport -PackResultPath .\results.json -Path .\Intune.docx -LeftBehind (Get-SctLeftBehind -PackResult $rows)
    .OUTPUTS
    The full path of the document.
    .NOTES
    The document names policies and counts devices of the tenant: keep it out of public places.
    Not yet opened in Microsoft Word, and not yet run on the results of a real tenant.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string] $PackResultPath,
        [Parameter(Mandatory = $true)][string] $Path,
        [object[]] $LeftBehind,
        [string] $Title = 'Intune and Microsoft Entra readiness',
        [string] $PreparedFor = '',
        [string] $PreparedBy = '',
        [string] $AccentColor = '1F3864'
    )
    $rows = @(Get-SctWordPackRow -PackResultPath $PackResultPath)
    $body = New-Object System.Text.StringBuilder

    # Cover
    [void]$body.Append((Get-MtWordParagraph -Text $Title -Style Title))
    [void]$body.Append((Get-MtWordParagraph -Text (Get-Date).ToString('yyyy-MM-dd') -Style Subtitle))
    if ($PreparedFor) { [void]$body.Append((Get-MtWordParagraph -Text "Prepared for $PreparedFor")) }
    if ($PreparedBy) { [void]$body.Append((Get-MtWordParagraph -Text "Prepared by $PreparedBy")) }
    [void]$body.Append((Get-MtWordParagraph -Text 'This document reports what a read-only run found in Intune and Microsoft Entra ID. Nothing was changed in the tenant.' -Style Note))

    # At a glance
    [void]$body.Append((Get-MtWordParagraph -Text 'At a glance' -Style Heading1))
    $countRows = New-Object System.Collections.Generic.List[object]
    foreach ($s in @('Failed', 'Investigate', 'Error', 'Skipped', 'NotRun', 'Passed')) {
        $n = @($rows | Where-Object { [string]$_.Result -eq $s }).Count
        if ($n -gt 0) { $countRows.Add(@((Get-SctWordPackCell -Word $s), "$n")) }
    }
    [void]$body.Append((Get-MtWordParagraph -Text "$($rows.Count) tests were run."))
    if ($countRows.Count -gt 0) { [void]$body.Append((Get-MtWordTable -Header 'Result', 'Tests' -Row $countRows.ToArray() -Width 4000, 2000 -HeaderFill $AccentColor)) }
    [void]$body.Append((Get-MtWordParagraph -Text 'Failed: the test read the tenant and found something to fix. Investigate: a person has to look, either because the answer depends on your plans or because the test could not read what it needed (the text says which). Skipped: nothing to judge.' -Style Note))

    # Left behind
    if ($null -ne $LeftBehind -and @($LeftBehind).Count -gt 0) {
        [void]$body.Append((Get-MtWordParagraph -Text 'Left behind' -Style Heading1))
        [void]$body.Append((Get-MtWordParagraph -Text 'Is anything still hanging on to Configuration Manager or Active Directory? "Could not tell" means the test could not answer, not that all is well.'))
        $list = New-Object System.Collections.Generic.List[object]
        foreach ($left in @($LeftBehind)) {
            $list.Add(@([string]$left.Item, (Get-SctWordPackCell -Word ([string]$left.State)), [string]$left.Found, (ConvertTo-SctWordPlainText -Text ([string]$left.WhatToDo))))
        }
        [void]$body.Append((Get-MtWordTable -Header 'Item', 'State', 'What was found', 'What to do' -Row $list.ToArray() -Width 3000, 1500, 4230, 4230 -HeaderFill $AccentColor))
    }

    # What needs attention
    [void]$body.Append((Get-MtWordParagraph -Text 'What needs attention' -Style Heading1))
    [void]$body.Append((Get-SctWordPackAttention -Row $rows -AccentColor $AccentColor))

    # Every test by theme (the pack's themes, by the first digit of the test number)
    [void]$body.Append((Get-MtWordParagraph -Text 'All tests by theme' -Style Heading1))
    $themes = @(@('1', 'Can Windows devices enrol'), @('2', 'Co-management as Intune sees it'), @('3', 'Join state and identity'), @('4', 'Does Intune hold a replacement for what the site did'))
    $rank = @{ Failed = 0; Investigate = 1; Error = 2; Skipped = 3; NotRun = 4; Passed = 5 }
    foreach ($theme in $themes) {
        $themeRows = @($rows | Where-Object { "$($_.Id)" -match ('^MP\.CMMIG\.' + $theme[0] + '\d+$') } | Sort-Object { if ($rank.ContainsKey([string]$_.Result)) { $rank[[string]$_.Result] } else { 9 } }, Id)
        if ($themeRows.Count -eq 0) { continue }
        [void]$body.Append((Get-MtWordParagraph -Text $theme[1] -Style Heading2 -KeepNext))
        $list = New-Object System.Collections.Generic.List[object]
        foreach ($row in $themeRows) {
            $list.Add(@("$($row.Title) ($($row.Id))", (Get-SctWordPackCell -Word ([string]$row.Result)), (ConvertTo-SctWordPlainText -Text ([string]$row.Detail))))
        }
        [void]$body.Append((Get-MtWordTable -Header 'What was tested', 'Result', 'What was found' -Row $list.ToArray() -Width 3900, 1700, 7360 -HeaderFill $AccentColor))
    }

    # Closing note
    [void]$body.Append((Get-MtWordParagraph -Text 'About these results' -Style Heading1))
    [void]$body.Append((Get-MtWordParagraph -Text 'None of these tests has yet been proven against a production tenant by the toolkit''s maintainers. Treat their findings as leads to confirm, not as proof.'))

    $footer = $Title
    if ($PreparedBy) { $footer = "$Title   |   $PreparedBy" }
    Export-MtWordDocument -Path $Path -Body $body.ToString() -AccentColor $AccentColor -FooterText $footer -Landscape
}

function Export-SctSiteWordDocument {
    <#
    .SYNOPSIS
    Writes the site documentation as one Word document.
    .DESCRIPTION
    Takes the inventory that Get-SctSiteInventory read (or the site-inventory.json that Export-SctSiteInventory
    and Invoke-SccmAssessment.ps1 wrote into the documentation folder) and writes it as a Word document: a
    contents table of what was read, then one chapter per group (what must be rebuilt in Intune, who gets what,
    Windows updates, the site itself) with one table per listing.

    A Word table of thousands of rows is of no use to a reader, so a listing longer than -MaxRows is cut there
    and the document says how many rows are left out and names the data file that holds them all.

    The site is not contacted: this only reads the inventory it is given. Nothing is sent anywhere.
    .PARAMETER InventoryPath
    The site-inventory.json file, or the documentation folder that holds it.
    .PARAMETER Inventory
    The object Get-SctSiteInventory returned, instead of a file.
    .PARAMETER Path
    The .docx file to write.
    .PARAMETER Group
    Only these groups: Rebuild, Assign, Updates, Site. Default: all four.
    .PARAMETER MaxRows
    The most rows of one listing to put in the document. Default 200. 0 means no limit.
    .PARAMETER Title
    Title on the first page.
    .PARAMETER PreparedFor
    Organization named on the first page. Optional.
    .PARAMETER PreparedBy
    Author named on the first page and in the footer. Optional.
    .PARAMETER AccentColor
    Colour of the title, headings and table headers as six hexadecimal digits.
    .EXAMPLE
    Export-SctSiteWordDocument -InventoryPath .\Output\20261210-090000\documentation -Path .\Site.docx -PreparedFor 'Contoso'
    .EXAMPLE
    Get-SctSiteInventory -SiteCode CON | ForEach-Object { Export-SctSiteWordDocument -Inventory $_ -Path .\Site.docx -Group Rebuild -MaxRows 0 }
    .OUTPUTS
    The full path of the document.
    .NOTES
    The document names servers, accounts, collections and software of the site: treat it as confidential.
    Not yet opened in Microsoft Word, and not yet written from the inventory of a live site.
    #>
    [CmdletBinding(DefaultParameterSetName = 'Path')]
    param(
        [Parameter(Mandatory = $true, ParameterSetName = 'Path')][string] $InventoryPath,
        [Parameter(Mandatory = $true, ParameterSetName = 'Object')][object] $Inventory,
        [Parameter(Mandatory = $true)][string] $Path,
        [ValidateSet('Rebuild', 'Assign', 'Updates', 'Site')][string[]] $Group = @('Rebuild', 'Assign', 'Updates', 'Site'),
        [ValidateRange(0, 100000)][int] $MaxRows = 200,
        [string] $Title = 'Configuration Manager site documentation',
        [string] $PreparedFor = '',
        [string] $PreparedBy = '',
        [string] $AccentColor = '1F3864'
    )
    if ($PSCmdlet.ParameterSetName -eq 'Path') {
        $file = $InventoryPath
        if (Test-Path -LiteralPath $file -PathType Container) { $file = Join-Path $file 'site-inventory.json' }
        if (-not (Test-Path -LiteralPath $file -PathType Leaf)) { throw "No site inventory at '$file'. Give the site-inventory.json file or the documentation folder of a run." }
        $Inventory = Get-Content -LiteralPath $file -Raw | ConvertFrom-Json
    }
    $listings = @(Get-SctWordValue $Inventory 'Listings')
    if ($listings.Count -eq 0) { throw 'The inventory holds no listings.' }
    $siteCode = [string](Get-SctWordValue $Inventory 'SiteCode')
    $readAt = [string](Get-SctWordValue $Inventory 'ReadAt')
    $version = [string](Get-SctWordValue $Inventory 'Version')
    $groupTitle = @{ Rebuild = 'What must be rebuilt in Intune'; Assign = 'Who gets what'; Updates = 'Windows updates'; Site = 'The site itself' }
    $statusWord = @{ Read = 'Read'; Empty = 'Nothing found'; NotRead = 'Could not be read' }
    $total = 12960
    $body = New-Object System.Text.StringBuilder

    [void]$body.Append((Get-MtWordParagraph -Text $Title -Style Title))
    $sub = (Get-Date).ToString('yyyy-MM-dd')
    if ($siteCode) { $sub = "Site $siteCode   |   $sub" }
    [void]$body.Append((Get-MtWordParagraph -Text $sub -Style Subtitle))
    if ($PreparedFor) { [void]$body.Append((Get-MtWordParagraph -Text "Prepared for $PreparedFor")) }
    if ($PreparedBy) { [void]$body.Append((Get-MtWordParagraph -Text "Prepared by $PreparedBy")) }
    $how = 'This document lists what a read-only run found in the Configuration Manager site. Nothing was changed in the site.'
    if ($readAt) { $how += " The site was read at $readAt." }
    [void]$body.Append((Get-MtWordParagraph -Text $how -Style Note))

    [void]$body.Append((Get-MtWordParagraph -Text 'What was read' -Style Heading1))
    $contents = New-Object System.Collections.Generic.List[object]
    foreach ($name in $Group) {
        foreach ($listing in @($listings | Where-Object { [string](Get-SctWordValue $_ 'Group') -eq $name })) {
            $status = [string](Get-SctWordValue $listing 'Status')
            $shown = $status
            if ($statusWord.ContainsKey($status)) { $shown = $statusWord[$status] }
            $contents.Add(@($groupTitle[$name], [string](Get-SctWordValue $listing 'Title'), $shown, "$(@(Get-SctWordValue $listing 'Rows').Count)"))
        }
    }
    [void]$body.Append((Get-MtWordTable -Header 'Chapter', 'Listing', 'State', 'Rows' -Row $contents.ToArray() -Width 3600, 6160, 2000, 1200 -HeaderFill $AccentColor))
    [void]$body.Append((Get-MtWordParagraph -Text '"Could not be read" means the site refused or does not offer that listing; it does not mean the site has none.' -Style Note))

    foreach ($name in $Group) {
        $inGroup = @($listings | Where-Object { [string](Get-SctWordValue $_ 'Group') -eq $name })
        if ($inGroup.Count -eq 0) { continue }
        [void]$body.Append((Get-MtWordParagraph -Text $groupTitle[$name] -Style Heading1))
        foreach ($listing in $inGroup) {
            $key = [string](Get-SctWordValue $listing 'Key')
            $status = [string](Get-SctWordValue $listing 'Status')
            $tableRows = @(Get-SctWordValue $listing 'Rows' | Where-Object { $null -ne $_ })
            [void]$body.Append((Get-MtWordParagraph -Text ([string](Get-SctWordValue $listing 'Title')) -Style Heading2 -KeepNext))
            $why = [string](Get-SctWordValue $listing 'Why')
            if ($why) { [void]$body.Append((Get-MtWordParagraph -Text $why)) }
            if ($status -eq 'NotRead') {
                [void]$body.Append((Get-MtWordParagraph -Text "Could not be read: $([string](Get-SctWordValue $listing 'Note'))" -Style Note))
                continue
            }
            if ($tableRows.Count -eq 0) {
                [void]$body.Append((Get-MtWordParagraph -Text 'Nothing found.' -Style Note))
                continue
            }
            $columns = @(Get-SctWordValue $listing 'Columns' | Where-Object { $null -ne $_ })
            $properties = @($columns | ForEach-Object { [string](Get-SctWordValue $_ 'Property') })
            $headings = @($columns | ForEach-Object { [string](Get-SctWordValue $_ 'Heading') })
            if ($properties.Count -eq 0) {
                $properties = @($tableRows[0].PSObject.Properties | ForEach-Object { $_.Name })
                $headings = $properties
            }
            $shownRows = $tableRows
            if ($MaxRows -gt 0 -and $tableRows.Count -gt $MaxRows) { $shownRows = @($tableRows | Select-Object -First $MaxRows) }
            $list = New-Object System.Collections.Generic.List[object]
            foreach ($item in $shownRows) {
                $cells = New-Object System.Collections.Generic.List[object]
                foreach ($property in $properties) {
                    $cell = Get-SctWordValue $item $property
                    if ($null -eq $cell) { $cell = '' }
                    $text = (@($cell) | ForEach-Object { "$_" }) -join '; '
                    if ($text.Length -gt 400) { $text = $text.Substring(0, 400) + ' ...' }
                    $cells.Add($text)
                }
                $list.Add($cells.ToArray())
            }
            $each = [int][math]::Floor($total / $properties.Count)
            $widths = @($properties | ForEach-Object { $each })
            [void]$body.Append((Get-MtWordTable -Header $headings -Row $list.ToArray() -Width $widths -HeaderFill $AccentColor))
            if ($shownRows.Count -lt $tableRows.Count) {
                [void]$body.Append((Get-MtWordParagraph -Text "The first $($shownRows.Count) of $($tableRows.Count) rows are shown. All of them, with every property the site returned, are in data\$key.csv and data\$key.json in the documentation folder." -Style Note))
            }
        }
    }

    [void]$body.Append((Get-MtWordParagraph -Text 'About this document' -Style Heading1))
    $about = 'The listings come from the SMS Provider of the site, read with the toolkit''s read-only account. Values whose name suggests a secret are never kept. The listings have not yet been compared with the console of a live site by the toolkit''s maintainers: check anything you act on.'
    if ($version) { $about += " Toolkit site module $version." }
    [void]$body.Append((Get-MtWordParagraph -Text $about))

    $footer = $Title
    if ($PreparedBy) { $footer = "$Title   |   $PreparedBy" }
    Export-MtWordDocument -Path $Path -Body $body.ToString() -AccentColor $AccentColor -FooterText $footer -Landscape
}

Export-ModuleMember -Function Export-SctWordReport, Export-SctIntuneWordReport, Export-SctSiteWordDocument
