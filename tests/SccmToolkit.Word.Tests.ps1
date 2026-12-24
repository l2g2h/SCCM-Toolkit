# Unit tests for the Word export. Made-up Contoso rows; the document is opened as a ZIP and its XML is parsed.

BeforeAll {
    Import-Module (Join-Path $PSScriptRoot '..\src\SccmToolkit.Word\SccmToolkit.Word.psd1') -Force
    Add-Type -AssemblyName System.IO.Compression.FileSystem -ErrorAction SilentlyContinue
    function Read-TestDocx {
        param([string] $File)
        $zip = [System.IO.Compression.ZipFile]::OpenRead($File)
        try {
            $entry = $zip.GetEntry('word/document.xml')
            $reader = New-Object System.IO.StreamReader($entry.Open())
            try { $reader.ReadToEnd() } finally { $reader.Dispose() }
        }
        finally { $zip.Dispose() }
    }
    function Read-TestDocxPart {
        # One part of the package as text; $null when the document has no such part.
        param([string] $File, [string] $Part)
        $zip = [System.IO.Compression.ZipFile]::OpenRead($File)
        try {
            $entry = $zip.GetEntry($Part)
            if ($null -eq $entry) { return $null }
            $reader = New-Object System.IO.StreamReader($entry.Open())
            try { $reader.ReadToEnd() } finally { $reader.Dispose() }
        }
        finally { $zip.Dispose() }
    }
    $script:Rows = @(
        [pscustomobject]@{ Id = 'SCT.CLOUD.004'; Name = 'Clients talk over HTTPS or Enhanced HTTP'; Area = 'Cloud attach'; Priority = 'High'; Status = 'Fail'; Summary = 'Plain HTTP is allowed <and> Enhanced HTTP is off.'; SiteCode = 'CON'; Verified = $true }
        [pscustomobject]@{ Id = 'SCT.SUP.003'; Name = 'Software update points use SSL'; Area = 'Software updates'; Priority = 'Medium'; Status = 'Warning'; Summary = 'One software update point does not use SSL.'; SiteCode = 'CON'; Verified = $false }
        [pscustomobject]@{ Id = 'SCT.INV.001'; Name = 'Hierarchy'; Area = 'Site inventory'; Priority = 'Low'; Status = 'Info'; Summary = 'One primary site.'; SiteCode = 'CON'; Verified = $false }
    )
}

Describe 'Export-SctWordReport' {
    It 'writes a document that is valid XML, with the findings first and text escaped' {
        $file = Join-Path $TestDrive 'assessment.docx'
        $path = Export-SctWordReport -Result $script:Rows -Path $file -PreparedFor 'Contoso'
        Test-Path -LiteralPath $path | Should -Be $true
        $xml = Read-TestDocx -File $path
        { [xml]$xml } | Should -Not -Throw
        $xml | Should -Match 'Prepared for Contoso'
        $xml | Should -Match 'Site CON'
        $xml | Should -Match '(?s)What needs attention.*SCT\.CLOUD\.004.*SCT\.SUP\.003.*All checks by area'
        $xml | Should -Match '&lt;and&gt;'
        $xml | Should -Match '2 of 3 checks have not yet been confirmed'
    }
    It 'adds a devices part from a folder of device results' {
        $devices = Join-Path $TestDrive 'devices'
        $null = New-Item -ItemType Directory -Path $devices
        [pscustomobject]@{ ComputerName = 'PC001'; RanAt = '2026-12-07T10:00:00'; Results = @([pscustomobject]@{ Id = 'SCT.DEV.002'; Name = 'Client service'; Status = 'Fail'; Summary = 'Stopped.' }) } | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath (Join-Path $devices 'PC001.json')
        $path = Export-SctWordReport -Result $script:Rows -Path (Join-Path $TestDrive 'with-devices.docx') -DeviceResultPath $devices
        $xml = Read-TestDocx -File $path
        { [xml]$xml } | Should -Not -Throw
        $xml | Should -Match '(?s)Devices.*PC001.*SCT\.DEV\.002'
    }
    It 'reads a results file and copes with a run that has no findings' {
        $json = Join-Path $TestDrive 'results.json'
        @($script:Rows | Where-Object { $_.Status -eq 'Info' }) | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $json
        $path = Export-SctWordReport -ResultPath $json -Path (Join-Path $TestDrive 'clean.docx')
        (Read-TestDocx -File $path) | Should -Match 'No check ended in Fail or Warning'
    }
    It 'reads the results file the run script writes (rows under Results), not only a bare list' {
        # The run script and Export-SctResult write one document: Tool, ModuleVersion, GeneratedAt, Results.
        # Until 0.1.1 that document was taken for a single row and the report came out empty.
        $json = Join-Path $TestDrive 'wrapped.json'
        [pscustomobject]@{ Tool = 'SccmToolkit'; ModuleVersion = '0.14.1'; GeneratedAt = '2026-12-08T09:00:00'; Results = $script:Rows } | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $json
        $path = Export-SctWordReport -ResultPath $json -Path (Join-Path $TestDrive 'wrapped.docx')
        $xml = Read-TestDocx -File $path
        $xml | Should -Match 'SCT\.CLOUD\.004'
        $xml | Should -Match 'Site CON'
    }
    It 'names the source commit of the vendored Word writer' {
        (Get-Content -LiteralPath (Join-Path $PSScriptRoot '..\src\SccmToolkit.Word\SctWordWriter.ps1') -Raw) | Should -Match 'Commit:\s+[0-9a-f]{7}'
    }
}

Describe 'Export-SctIntuneWordReport and the Intune section of Export-SctWordReport' {
    BeforeAll {
        $script:PackFile = Join-Path $TestDrive 'pack.json'
        Set-Content -LiteralPath $script:PackFile -Value '[{"Id":"MP.CMMIG.4002","Title":"A compliance policy exists","Result":"Failed","Severity":"High","Detail":"None found & <none>.","Recommendation":"Create one: [Compliance policies](https://learn.microsoft.com/intune/x)"},{"Id":"MP.CMMIG.2001","Title":"Devices are counted","Result":"Passed","Severity":"Info","Detail":"| Managed by | Devices |\n| --- | --- |\n| Intune only | 2 |"},{"Id":"MP.CMMIG.9001","Title":"Site version","Result":"Passed","Severity":"Medium","Detail":"site row"}]'
        $script:ReadDocx = {
            param($file)
            Add-Type -AssemblyName System.IO.Compression.FileSystem -ErrorAction SilentlyContinue
            $zip = [System.IO.Compression.ZipFile]::OpenRead($file)
            try { $reader = New-Object System.IO.StreamReader(($zip.Entries | Where-Object { $_.FullName -eq 'word/document.xml' }).Open()); $text = $reader.ReadToEnd(); $reader.Dispose() } finally { $zip.Dispose() }
            $text
        }
    }
    It 'writes the Intune document: valid XML, left behind, what to do, no site rows' {
        $left = @([pscustomobject]@{ Item = 'Devices still tied to the site'; State = 'Still to do'; Found = '3 co-managed'; WhatToDo = 'Move them.'; Source = 'MP.CMMIG.2001' })
        $out = Join-Path $TestDrive 'Intune.docx'
        Export-SctIntuneWordReport -PackResultPath $script:PackFile -Path $out -LeftBehind $left -PreparedFor 'Contoso' | Out-Null
        $xml = & $script:ReadDocx $out
        { [xml]$xml } | Should -Not -Throw
        $xml | Should -Match 'Left behind'
        $xml | Should -Match 'Still to do'
        # Since Word module 0.5.0 a markdown link is a real hyperlink: the title is shown, the address is a relationship.
        $xml | Should -Match '<w:hyperlink r:id="rIdLink1"[^>]*><w:r><w:rPr><w:rStyle w:val="Hyperlink"/>.*?</w:rPr><w:t xml:space="preserve">Compliance policies</w:t>'
        $xml | Should -Not -Match 'Compliance policies \(https://'
        (Read-TestDocxPart -File $out -Part 'word/_rels/document.xml.rels') | Should -Match 'Id="rIdLink1" [^>]*Target="https://learn.microsoft.com/intune/x" TargetMode="External"'
        $xml | Should -Match 'None found &amp; &lt;none&gt;'
        $xml | Should -Match 'Managed by: Devices'
        $xml | Should -Not -Match 'MP\.CMMIG\.9001'
    }
    It 'leaves the Left behind section out when no lines are given' {
        $out = Join-Path $TestDrive 'Intune2.docx'
        Export-SctIntuneWordReport -PackResultPath $script:PackFile -Path $out | Out-Null
        (& $script:ReadDocx $out) | Should -Not -Match 'Left behind'
    }
    It 'adds the Intune tests that need attention to the site document when -PackResultPath is given' {
        $rows = @([pscustomobject]@{ Id = 'SCT.SITE.001'; Name = 'Site version'; Area = 'Site'; Priority = 'Medium'; Status = 'Pass'; Summary = 'ok'; SiteCode = 'CON'; Verified = $false })
        $out = Join-Path $TestDrive 'Co.docx'
        Export-SctWordReport -Result $rows -PackResultPath $script:PackFile -Path $out | Out-Null
        $xml = & $script:ReadDocx $out
        { [xml]$xml } | Should -Not -Throw
        $xml | Should -Match 'Intune and Microsoft Entra'
        $xml | Should -Match 'A compliance policy exists \(MP\.CMMIG\.4002\)'
    }
}

Describe 'Export-SctWordReport -WhatToDo' {
    It 'adds the advice for Fail and Warning rows and leaves the column out without the table' {
        $out = Join-Path $TestDrive 'advice.docx'
        Export-SctWordReport -Result $script:Rows -Path $out -WhatToDo @{ 'SCT.CLOUD.004' = 'Turn on Enhanced HTTP.' } | Out-Null
        $xml = Read-TestDocx -File $out
        { [xml]$xml } | Should -Not -Throw
        $xml | Should -Match 'What to do'
        $xml | Should -Match 'Turn on Enhanced HTTP\.'
        $plain = Join-Path $TestDrive 'no-advice.docx'
        Export-SctWordReport -Result $script:Rows -Path $plain | Out-Null
        (Read-TestDocx -File $plain) | Should -Not -Match 'What to do'
    }
}

Describe 'Export-SctSiteWordDocument' {
    BeforeAll {
        function script:Get-DocumentText {
            param([string] $File)
            Add-Type -AssemblyName System.IO.Compression.FileSystem
            $zip = [System.IO.Compression.ZipFile]::OpenRead($File)
            try {
                $reader = New-Object System.IO.StreamReader(($zip.Entries | Where-Object { $_.FullName -eq 'word/document.xml' }).Open())
                try { $reader.ReadToEnd() } finally { $reader.Dispose() }
            }
            finally { $zip.Dispose() }
        }
        $many = @(1..5 | ForEach-Object { [pscustomobject]@{ Name = "Collection $_"; MemberCount = $_ } })
        $script:Inventory = [pscustomobject]@{
            Tool = 'SccmToolkit'; Version = '0.20.0'; SiteCode = 'CON'; ReadAt = '2026-12-10 09:00'
            Listings = @(
                [pscustomobject]@{ Key = 'collections'; Group = 'Assign'; Title = 'Collections'; Why = 'Who is targeted.'; Status = 'Read'; Note = ''
                    Columns = @([pscustomobject]@{ Property = 'Name'; Heading = 'Collection' }, [pscustomobject]@{ Property = 'MemberCount'; Heading = 'Members' }); Rows = $many; Data = $many }
                [pscustomobject]@{ Key = 'scripts'; Group = 'Rebuild'; Title = 'Scripts'; Why = ''; Status = 'Empty'; Note = ''; Columns = @(); Rows = @(); Data = @() }
                [pscustomobject]@{ Key = 'site-features'; Group = 'Site'; Title = 'Site features'; Why = ''; Status = 'NotRead'; Note = 'Invalid class'; Columns = @(); Rows = @(); Data = @() }
            )
        }
    }
    It 'writes a document with a table per listing, and says so when a listing is empty or could not be read' {
        $path = Export-SctSiteWordDocument -Inventory $script:Inventory -Path (Join-Path $TestDrive 'site.docx') -PreparedFor 'Contoso'
        Test-Path $path | Should -BeTrue
        $text = Get-DocumentText -File $path
        $text | Should -Match 'Collection 5'
        $text | Should -Match 'Nothing found\.'
        $text | Should -Match 'Could not be read: Invalid class'
        $text | Should -Match 'Site CON'
    }
    It 'cuts a long listing at -MaxRows and names the data file that holds the rest' {
        $text = Get-DocumentText -File (Export-SctSiteWordDocument -Inventory $script:Inventory -Path (Join-Path $TestDrive 'cut.docx') -MaxRows 2)
        $text | Should -Match 'Collection 2'
        $text | Should -Not -Match 'Collection 3'
        $text | Should -Match 'The first 2 of 5 rows are shown'
        $text | Should -Match 'collections\.csv'
    }
    It 'reads the inventory file of a run, given the file or its folder, and can keep to one group' {
        $folder = Join-Path $TestDrive 'documentation'
        New-Item -ItemType Directory -Path $folder -Force | Out-Null
        $script:Inventory | ConvertTo-Json -Depth 6 | Set-Content -Path (Join-Path $folder 'site-inventory.json') -Encoding UTF8
        $text = Get-DocumentText -File (Export-SctSiteWordDocument -InventoryPath $folder -Path (Join-Path $TestDrive 'folder.docx') -Group Assign)
        $text | Should -Match 'Collection 1'
        $text | Should -Not -Match 'Site features'
    }
    It 'stops with a plain message when there is no inventory' {
        { Export-SctSiteWordDocument -InventoryPath (Join-Path $TestDrive 'nothing') -Path (Join-Path $TestDrive 'no.docx') } | Should -Throw '*No site inventory*'
    }
}

Describe 'The look of the documents: cover, branding file, cover picture (Word module 0.5.0)' {
    BeforeAll {
        $script:Look = Join-Path $TestDrive 'look'
        $null = New-Item -ItemType Directory -Path $script:Look
        # A picture of one pixel, made here from bytes: no real logo is in the repository.
        $script:Png = [Convert]::FromBase64String('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==')
        [System.IO.File]::WriteAllBytes((Join-Path $script:Look 'cover.png'), $script:Png)
        $script:Branding = Join-Path $script:Look 'branding.json'
        Set-Content -LiteralPath $script:Branding -Value '{ "PreparedBy": "Contoso Consulting", "CoverImage": "cover.png", "CoverImageWidthInches": 2, "AccentColor": "aa0000" }'
        $script:LookPack = Join-Path $script:Look 'pack.json'
        Set-Content -LiteralPath $script:LookPack -Value '[{"Id":"MP.CMMIG.4002","Title":"A compliance policy exists","Result":"Failed","Severity":"High","Detail":"None found.","Recommendation":"Create one."}]'
        $script:LookInventory = [pscustomobject]@{
            Tool = 'SccmToolkit'; Version = '0.20.0'; SiteCode = 'CON'; ReadAt = '2026-12-10 09:00'
            Listings = @([pscustomobject]@{ Key = 'collections'; Group = 'Assign'; Title = 'Collections'; Why = 'Who is targeted. See https://learn.microsoft.com/intune/configmgr/collections.'; Status = 'Read'; Note = ''
                    Columns = @([pscustomobject]@{ Property = 'Name'; Heading = 'Collection' }); Rows = @([pscustomobject]@{ Name = 'https://cmg.contoso.example/all' }); Data = @() })
        }
    }
    It 'still writes a document with no branding: a cover with the title, the site and the date, no picture, the usual color' {
        $file = Export-SctWordReport -Result $script:Rows -Path (Join-Path $script:Look 'plain.docx')
        $xml = Read-TestDocx -File $file
        { [xml]$xml } | Should -Not -Throw
        # The cover is the first page: title, subtitle, date line, page break, and only then the report.
        $xml | Should -Match '(?s)<w:pStyle w:val="Title"/>.*Configuration Manager assessment.*<w:pStyle w:val="Subtitle"/>.*Site CON.*Document written on \d{4}-\d{2}-\d{2}.*<w:br w:type="page"/>.*At a glance'
        $xml | Should -Not -Match 'rIdCover'
        $xml | Should -Not -Match 'Prepared (by|for)'
        (Read-TestDocxPart -File $file -Part 'word/styles.xml') | Should -Match 'w:styleId="Title".*?<w:color w:val="1F3864"/>'
        (Read-TestDocxPart -File $file -Part 'word/_rels/document.xml.rels') | Should -Not -Match 'rIdCover|hyperlink'
        (Read-TestDocxPart -File $file -Part 'word/media/cover.png') | Should -BeNullOrEmpty
    }
    It 'takes the name and the color from the branding file' {
        $file = Export-SctWordReport -Result $script:Rows -Path (Join-Path $script:Look 'branded.docx') -BrandingFile $script:Branding -PreparedFor 'Fabrikam'
        (Read-TestDocx -File $file) | Should -Match 'Prepared by Contoso Consulting for Fabrikam'
        $styles = Read-TestDocxPart -File $file -Part 'word/styles.xml'
        $styles | Should -Match 'w:styleId="Title".*?<w:color w:val="AA0000"/>'
        $styles | Should -Not -Match '1F3864'
        # Table headers take the same color.
        (Read-TestDocx -File $file) | Should -Match 'w:fill="aa0000"'
    }
    It 'lets a parameter win over the branding file, and falls back to the usual color for one that is not six hexadecimal digits' {
        $file = Export-SctWordReport -Result $script:Rows -Path (Join-Path $script:Look 'wins.docx') -BrandingFile $script:Branding -PreparedBy 'Someone Else' -AccentColor 'not a color'
        $xml = Read-TestDocx -File $file
        $xml | Should -Match 'Prepared by Someone Else<'
        $xml | Should -Not -Match 'Contoso Consulting'
        (Read-TestDocxPart -File $file -Part 'word/styles.xml') | Should -Match 'w:styleId="Title".*?<w:color w:val="1F3864"/>'
    }
    It 'puts the cover picture named in the branding file into the document, at the width the file gives' {
        $file = Export-SctWordReport -Result $script:Rows -Path (Join-Path $script:Look 'picture.docx') -BrandingFile $script:Branding
        $xml = Read-TestDocx -File $file
        { [xml]$xml } | Should -Not -Throw
        # 2 inches wide; a picture of one pixel by one is as high as it is wide. 914400 units to the inch.
        $xml | Should -Match '<wp:extent cx="1828800" cy="1828800"/>'
        $xml | Should -Match '(?s)r:embed="rIdCover".*<w:pStyle w:val="Title"/>'
        (Read-TestDocxPart -File $file -Part 'word/_rels/document.xml.rels') | Should -Match 'Id="rIdCover" [^>]*Target="media/cover.png"'
        $zip = [System.IO.Compression.ZipFile]::OpenRead($file)
        try { $zip.GetEntry('word/media/cover.png').Length | Should -Be $script:Png.Length } finally { $zip.Dispose() }
    }
    It 'takes -CoverImage over the branding file and brands the Intune document and the site documentation the same way' {
        $other = Join-Path $script:Look 'other.png'
        [System.IO.File]::WriteAllBytes($other, $script:Png)
        $intune = Export-SctIntuneWordReport -PackResultPath $script:LookPack -Path (Join-Path $script:Look 'intune.docx') -BrandingFile $script:Branding -CoverImage $other -PreparedFor 'Fabrikam'
        $site = Export-SctSiteWordDocument -Inventory $script:LookInventory -Path (Join-Path $script:Look 'site.docx') -BrandingFile $script:Branding -PreparedFor 'Fabrikam'
        foreach ($file in @($intune, $site)) {
            $xml = Read-TestDocx -File $file
            { [xml]$xml } | Should -Not -Throw
            $xml | Should -Match 'r:embed="rIdCover"'
            $xml | Should -Match 'Prepared by Contoso Consulting for Fabrikam'
            $xml | Should -Match '<w:br w:type="page"/>'
            (Read-TestDocxPart -File $file -Part 'word/styles.xml') | Should -Match 'w:styleId="Title".*?<w:color w:val="AA0000"/>'
        }
        (Read-TestDocx -File $site) | Should -Match 'Site read at 2026-12-10 09:00'
    }
    It 'stops with a plain message when the branding file or the cover picture is missing, and writes nothing' {
        $target = Join-Path $script:Look 'never.docx'
        { Export-SctWordReport -Result $script:Rows -Path $target -BrandingFile (Join-Path $script:Look 'no-such.json') } | Should -Throw '*The branding file was not found*'
        { Export-SctWordReport -Result $script:Rows -Path $target -CoverImage (Join-Path $script:Look 'no-such.png') } | Should -Throw '*The cover picture was not found*'
        $missing = Join-Path $script:Look 'missing-picture.json'
        Set-Content -LiteralPath $missing -Value '{ "CoverImage": "no-such.png" }'
        { Export-SctSiteWordDocument -Inventory $script:LookInventory -Path $target -BrandingFile $missing } | Should -Throw '*The cover picture was not found*'
        Test-Path -LiteralPath $target | Should -Be $false
    }
    It 'stops with a plain message when the branding file is not JSON' {
        $bad = Join-Path $script:Look 'bad.json'
        Set-Content -LiteralPath $bad -Value '{ this is not JSON'
        { Export-SctIntuneWordReport -PackResultPath $script:LookPack -Path (Join-Path $script:Look 'never2.docx') -BrandingFile $bad } | Should -Throw '*The branding file is not valid JSON*'
        Test-Path -LiteralPath (Join-Path $script:Look 'never2.docx') | Should -Be $false
    }
    It 'warns and leaves the picture out when the cover picture is neither PNG nor JPEG' {
        $text = Join-Path $script:Look 'not-a-picture.png'
        Set-Content -LiteralPath $text -Value 'This is a text file with the name of a picture.'
        # The warning stream is read with 3>&1: that works the same in Windows PowerShell 5.1 and PowerShell 7.
        $output = @(Export-SctWordReport -Result $script:Rows -Path (Join-Path $script:Look 'no-picture.docx') -CoverImage $text 3>&1)
        $warnings = @($output | Where-Object { $_ -is [System.Management.Automation.WarningRecord] })
        $file = @($output | Where-Object { $_ -isnot [System.Management.Automation.WarningRecord] })[0]
        $warnings.Count | Should -Be 1
        "$($warnings[0].Message)" | Should -Match 'not a PNG or JPEG and is left out'
        Test-Path -LiteralPath $file | Should -Be $true
        (Read-TestDocx -File $file) | Should -Not -Match 'rIdCover'
    }
    It 'ignores a width outside 0 to 9 inches and values the branding file does not define' {
        $odd = Join-Path $script:Look 'odd.json'
        Set-Content -LiteralPath $odd -Value '{ "CoverImage": "cover.png", "CoverImageWidthInches": 40, "PreparedFor": "Not a field", "Logo": "x" }'
        $xml = Read-TestDocx -File (Export-SctWordReport -Result $script:Rows -Path (Join-Path $script:Look 'odd.docx') -BrandingFile $odd)
        # 6.5 inches, the width used when none is given.
        $xml | Should -Match '<wp:extent cx="5943600" cy="5943600"/>'
        $xml | Should -Not -Match 'Not a field'
    }
    It 'ships a sample branding file that is made up, parses, and holds only the four values that are read' {
        $sample = Join-Path $PSScriptRoot '..\samples\branding.sample.json'
        $values = Get-Content -LiteralPath $sample -Raw | ConvertFrom-Json
        @($values.PSObject.Properties | ForEach-Object { $_.Name } | Sort-Object) | Should -Be @('AccentColor', 'CoverImage', 'CoverImageWidthInches', 'PreparedBy')
        $values.PreparedBy | Should -Match 'Contoso'
        $values.AccentColor | Should -Match '^[0-9A-Fa-f]{6}$'
    }
}

Describe 'Web addresses become real links (Word module 0.5.0)' {
    BeforeAll {
        $script:LinkFolder = Join-Path $TestDrive 'links'
        $null = New-Item -ItemType Directory -Path $script:LinkFolder
    }
    It 'turns the address in a "What to do" text into a hyperlink relationship, without the full stop that ends the sentence' {
        $advice = @{
            'SCT.CLOUD.004' = 'Turn on Enhanced HTTP. See https://learn.microsoft.com/intune/configmgr/enhanced-http.'
            'SCT.SUP.003'   = 'Use SSL (see https://learn.microsoft.com/intune/configmgr/sup#ssl). Then check again.'
        }
        $file = Export-SctWordReport -Result $script:Rows -Path (Join-Path $script:LinkFolder 'advice.docx') -WhatToDo $advice
        $xml = Read-TestDocx -File $file
        { [xml]$xml } | Should -Not -Throw
        $relationships = Read-TestDocxPart -File $file -Part 'word/_rels/document.xml.rels'
        { [xml]$relationships } | Should -Not -Throw
        $relationships | Should -Match 'Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/hyperlink" Target="https://learn.microsoft.com/intune/configmgr/enhanced-http" TargetMode="External"'
        $relationships | Should -Match 'Target="https://learn.microsoft.com/intune/configmgr/sup#ssl" TargetMode="External"'
        @([regex]::Matches($relationships, 'relationships/hyperlink"')).Count | Should -Be 2
        # Every link in the text points at a relationship that exists, and the words around it are kept.
        foreach ($id in @([regex]::Matches($xml, '<w:hyperlink r:id="([^"]+)"') | ForEach-Object { $_.Groups[1].Value })) { $relationships | Should -Match ('Id="' + $id + '"') }
        $xml | Should -Match 'Turn on Enhanced HTTP\. See <'
        $xml | Should -Match '>https://learn.microsoft.com/intune/configmgr/sup#ssl</w:t></w:r></w:hyperlink><w:r>.*?>\)\.</w:t></w:r><w:r>.*?> Then check again\.<'
    }
    It 'leaves text with no address as it was, and does not link an address that is not http or https' {
        $advice = @{ 'SCT.CLOUD.004' = 'Turn on Enhanced HTTP.'; 'SCT.SUP.003' = 'Copy it from ftp://files.contoso.example/x or file://server/share.' }
        $file = Export-SctWordReport -Result $script:Rows -Path (Join-Path $script:LinkFolder 'plain.docx') -WhatToDo $advice
        $xml = Read-TestDocx -File $file
        $xml | Should -Not -Match '<w:hyperlink'
        $xml | Should -Match '>Turn on Enhanced HTTP\.<'
        $xml | Should -Match 'ftp://files\.contoso\.example/x or file://server/share\.'
        (Read-TestDocxPart -File $file -Part 'word/_rels/document.xml.rels') | Should -Not -Match 'hyperlink'
    }
    It 'links the advice and the related links of a pack row, shows the titles, and drops a tenant ID from an address' {
        $pack = Join-Path $script:LinkFolder 'pack.json'
        Set-Content -LiteralPath $pack -Value '[{"Id":"MP.CMMIG.4002","Title":"A compliance policy exists","Result":"Failed","Severity":"High","Detail":"None found. Look at https://intune.microsoft.com/?tid=11111111-2222-3333-4444-555555555555#view/x","Recommendation":"Create one: [Compliance policies](https://learn.microsoft.com/intune/x). Then assign it.","Links":"- [Device compliance](https://learn.microsoft.com/intune/y)\n- [Monitor compliance](https://learn.microsoft.com/intune/z)"}]'
        foreach ($file in @(
                (Export-SctIntuneWordReport -PackResultPath $pack -Path (Join-Path $script:LinkFolder 'intune.docx')),
                (Export-SctWordReport -Result $script:Rows -PackResultPath $pack -Path (Join-Path $script:LinkFolder 'co.docx')))) {
            $xml = Read-TestDocx -File $file
            { [xml]$xml } | Should -Not -Throw
            $relationships = Read-TestDocxPart -File $file -Part 'word/_rels/document.xml.rels'
            foreach ($address in 'https://learn.microsoft.com/intune/x', 'https://learn.microsoft.com/intune/y', 'https://learn.microsoft.com/intune/z') {
                $relationships | Should -Match ('Target="' + [regex]::Escape($address) + '" TargetMode="External"')
            }
            # The copied Get-MtWordLink leaves the question mark that stood before the tenant ID.
            $relationships | Should -Match 'Target="https://intune\.microsoft\.com/\?#view/x"'
            $relationships | Should -Not -Match '11111111-2222'
            $xml | Should -Not -Match '11111111-2222'
            $xml | Should -Match '>Read more:<'
            $xml | Should -Match '>Device compliance</w:t></w:r></w:hyperlink>'
            $xml | Should -Match '>Monitor compliance</w:t></w:r></w:hyperlink>'
            $xml | Should -Not -Match '\]\(https://'
            foreach ($id in @([regex]::Matches($xml, '<w:hyperlink r:id="([^"]+)"') | ForEach-Object { $_.Groups[1].Value })) { $relationships | Should -Match ('Id="' + $id + '"') }
        }
    }
    It 'links the address in the explanation above a listing of the site documentation and keeps the cells of the listing plain' {
        $inventory = [pscustomobject]@{
            Tool = 'SccmToolkit'; Version = '0.20.0'; SiteCode = 'CON'; ReadAt = ''
            Listings = @([pscustomobject]@{ Key = 'collections'; Group = 'Assign'; Title = 'Collections'; Why = 'Who is targeted. See https://learn.microsoft.com/intune/configmgr/collections.'; Status = 'Read'; Note = ''
                    Columns = @([pscustomobject]@{ Property = 'Name'; Heading = 'Collection' }); Rows = @([pscustomobject]@{ Name = 'https://cmg.contoso.example/all' }); Data = @() })
        }
        $file = Export-SctSiteWordDocument -Inventory $inventory -Path (Join-Path $script:LinkFolder 'site.docx')
        $relationships = Read-TestDocxPart -File $file -Part 'word/_rels/document.xml.rels'
        $relationships | Should -Match 'Target="https://learn.microsoft.com/intune/configmgr/collections" TargetMode="External"'
        $relationships | Should -Not -Match 'cmg\.contoso\.example'
        (Read-TestDocx -File $file) | Should -Match '>https://cmg\.contoso\.example/all<'
    }
}
