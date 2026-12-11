# Tests for tools/Invoke-SctLabRun.ps1. No site and no client are needed: the point is that a run with nothing
# to reach still finishes, says what failed, and packs what there is.
Describe 'Invoke-SctLabRun.ps1' {
    BeforeAll {
        $script:Tool = Join-Path (Split-Path -Parent $PSScriptRoot) 'tools/Invoke-SctLabRun.ps1'
    }
    It 'parses, has help, and names no repair' {
        $errors = $null
        $null = [System.Management.Automation.Language.Parser]::ParseFile($script:Tool, [ref]$null, [ref]$errors)
        @($errors).Count | Should -Be 0
        $text = Get-Content -LiteralPath $script:Tool -Raw
        $text | Should -Match '\.SYNOPSIS'
        $text | Should -Not -Match '-Repair\s'
        $text | Should -Not -Match '-Force\s*$'
    }
    It 'finishes with a zip and a list of failed steps when the site cannot be reached' {
        $zipFolder = Join-Path $TestDrive 'zip'
        New-Item -ItemType Directory -Path $zipFolder -Force | Out-Null
        $result = & $script:Tool -Role SiteServer -SiteServer 'sct-no-such-server.invalid' -SiteCode CON -ZipFolder $zipFolder 3>$null 6>$null
        $result = @($result)[-1]
        $result.Role | Should -Be 'SiteServer'
        @($result.Steps | Where-Object { $_.Result -eq 'FAILED' }).Count | Should -BeGreaterThan 0
        Test-Path -LiteralPath $result.Zip | Should -BeTrue
        (Join-Path $result.RunFolder 'steps.txt') | Should -FileContentMatch 'FAILED'
        Remove-Item -LiteralPath $result.RunFolder -Recurse -Force
    }
}
