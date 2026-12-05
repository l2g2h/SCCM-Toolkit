function Invoke-CmMigrationBuiltInTest {
    <#
    .SYNOPSIS
    Runs one or more of Maester's built-in tests and reports their outcome as the calling test's result.

    .DESCRIPTION
    Maester already checks many settings that matter for a Configuration Manager migration. Instead of writing
    those checks a second time, a test in this pack calls this helper with the IDs of Maester's tests.
    The helper runs them through Maester's engine (Invoke-MtTest -Id, the supported way for a pack
    test to call a built-in test), which applies each test's own connection and licence requirements.

    With several IDs the worst outcome wins: any failure fails the calling test, otherwise any
    Investigate makes it Investigate, otherwise it passes when at least one test passed. Tests that
    could not run are listed; when none could run the calling test ends as Investigate with their reasons
    (this pack's rule: could not run = Investigate; ran and nothing configured = Failed).

    .PARAMETER Id
    The IDs of Maester's built-in tests, for example MT.1174.

    .OUTPUTS
    $true when the outcome is a pass, $false when it is a failure, needs investigation, or could not run.
    #>
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)]
        [string[]] $Id
    )

    $failed = 0
    $investigate = 0
    $passed = 0
    $sections = [System.Collections.Generic.List[string]]::new()
    $notRun = [System.Collections.Generic.List[string]]::new()

    foreach ($testId in $Id) {
        $row = @(Invoke-MtTest -Id $testId) | Select-Object -First 1
        if (-not $row) {
            $notRun.Add("$testId was not found; this pack needs a Maester version that includes it")
            continue
        }
        $detail = "$($row.ResultDetail.TestResult)".Trim()
        if (-not $detail) { $detail = "$($row.ReasonDetail)".Trim() }
        $outcome = "$($row.Result)"
        if ($outcome -eq 'Passed') { $passed++ }
        elseif ($outcome -eq 'Failed') { $failed++ }
        elseif ($outcome -eq 'Investigate') { $investigate++ }
        else {
            # Maester's own reason often starts with the outcome word ("Skipped. Not connected ..."); do not say it twice.
            $why = ($detail -replace "^\s*$([regex]::Escape($outcome))\.?\s*", '').Trim()
            $reason = "$testId was $($outcome.ToLower())"
            if ($outcome -notin 'Skipped', 'NotRun') { $reason = "$testId ended as $outcome" }
            if ($why) { $reason += ": $why" }
            $notRun.Add($reason)
            continue
        }
        $sections.Add("**$testId** ($($row.Title)): **$($row.Result)**`n`n$detail")
    }

    if (($failed + $investigate + $passed) -eq 0) {
        # Verdict rule of this pack: a test that could not run ends as Investigate, with the reason.
        Add-MtTestResultDetail -Investigate -Result ("This test could not run, so it says nothing about the tenant yet. Maester's own test did not run: " + ($notRun -join ' | '))
        return $false
    }

    $text = "Result of Maester's own tests:`n`n" + ($sections -join "`n`n")
    if ($notRun.Count -gt 0) {
        $text += "`n`nNot run:`n`n" + (($notRun | ForEach-Object { "- $_" }) -join "`n")
    }

    if ($failed -gt 0) {
        Add-MtTestResultDetail -Result $text
        return $false
    }
    if ($investigate -gt 0) {
        Add-MtTestResultDetail -Investigate -Result $text
        return $false
    }
    Add-MtTestResultDetail -Result $text
    return $true
}
