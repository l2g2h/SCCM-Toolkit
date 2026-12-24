# The Word writer in src/SccmToolkit.Word/SctWordWriter.ps1 is a COPY of seven functions from another repository.
# These tests fail when the copy no longer matches what SctWordWriter.source.json records, so a change made here
# by mistake, or a copy left half done, is caught by a test and not by someone reading a log.
#
# To fix a failure: never edit the copied function here. Either put the function back as it was, or change it in
# the source repository, copy it again, and update Commit, CopiedOn and the hashes in SctWordWriter.source.json
# in the same pull request (docs/13-word-export.md).
Describe 'The copied Word writer matches its recorded source' {
    BeforeAll {
        $folder = Join-Path (Split-Path -Parent $PSScriptRoot) 'src/SccmToolkit.Word'
        $script:WriterFile = Join-Path $folder 'SctWordWriter.ps1'
        $script:Record = Get-Content -LiteralPath (Join-Path $folder 'SctWordWriter.source.json') -Raw | ConvertFrom-Json
        $script:FindFunction = {
            param([string] $File)
            $errors = $null
            $ast = [System.Management.Automation.Language.Parser]::ParseFile($File, [ref]$null, [ref]$errors)
            if (@($errors).Count -gt 0) { throw "$File does not parse: $($errors[0].Message)" }
            @($ast.FindAll({ param($node) $node -is [System.Management.Automation.Language.FunctionDefinitionAst] }, $false))
        }
        $script:Copied = @(& $script:FindFunction $script:WriterFile)
        # The hash of a function as its file is in the source repository: byte order mark, text with line feeds,
        # one final line feed. Line endings are made line feeds first, because Git on Windows may check the file
        # out with carriage returns.
        $script:SourceHash = {
            param([string] $Text)
            $body = ($Text -replace "`r`n", "`n") + "`n"
            $bytes = [byte[]](0xEF, 0xBB, 0xBF) + [System.Text.Encoding]::UTF8.GetBytes($body)
            $sha = [System.Security.Cryptography.SHA256]::Create()
            try { -join ($sha.ComputeHash($bytes) | ForEach-Object { $_.ToString('x2') }) } finally { $sha.Dispose() }
        }
    }
    It 'holds exactly the functions the record names, no more and no fewer' {
        @($script:Copied | ForEach-Object { $_.Name } | Sort-Object) | Should -Be @($script:Record.Files | ForEach-Object { $_.Function } | Sort-Object)
    }
    It 'has every copied function byte for byte as in the source' {
        foreach ($file in $script:Record.Files) {
            $function = @($script:Copied | Where-Object { $_.Name -eq $file.Function })
            $function.Count | Should -Be 1 -Because "$($file.Function) must be in SctWordWriter.ps1 once"
            (& $script:SourceHash $function[0].Extent.Text) | Should -Be $file.Sha256 -Because "$($file.Function) differs from $($file.SourceFile) at commit $($script:Record.Commit) of the source. Do not edit it here: restore it, or change the source, copy again and update SctWordWriter.source.json"
        }
    }
    It 'names the same source commit in the file header and in the record' {
        $header = Get-Content -LiteralPath $script:WriterFile -Raw
        $header | Should -Match ("Commit:\s+" + [regex]::Escape([string]$script:Record.Commit) + '\b')
        $header | Should -Match ([regex]::Escape([string]$script:Record.Source))
        $header | Should -Match 'Copyright \(c\) 2024 Maester Team'
    }
    It 'is not overridden: the module defines none of the copied functions a second time' {
        $own = @(& $script:FindFunction (Join-Path (Split-Path -Parent $script:WriterFile) 'SccmToolkit.Word.psm1') | ForEach-Object { $_.Name })
        foreach ($file in $script:Record.Files) { $own | Should -Not -Contain $file.Function }
    }
    It 'notices a change (the check itself works)' {
        # The same text with line feeds and with carriage returns must give one hash; one added space another.
        $lineFeeds = $script:Copied[0].Extent.Text -replace "`r`n", "`n"
        (& $script:SourceHash ($lineFeeds + ' ')) | Should -Not -Be (& $script:SourceHash $lineFeeds)
        (& $script:SourceHash ($lineFeeds -replace "`n", "`r`n")) | Should -Be (& $script:SourceHash $lineFeeds)
    }
}
