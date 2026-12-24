# Word export (module SccmToolkit.Word)

State: Word module 0.5.0, a draft. Unit-tested with made-up rows; samples written from made-up Contoso data pass an
Open XML schema check and render correctly in LibreOffice (cover, picture, colors, clickable links).
**No document has been opened in Microsoft Word yet, and none has been written from real results.**

## What it writes

One landscape document from the rows of an assessment run:

1. Cover page: the cover picture when one is given, the title, the site code, "Prepared by ... for ...", the date,
   then a page break (see [The look](#the-look-cover-branding-file-colors)).
2. At a glance: how many checks ended in each result.
3. What needs attention: every Fail, Warning and could-not-be-judged row, most urgent first, with its priority.
4. All checks by area: one table per area.
5. Devices (only with `-DeviceResultPath`): one line per device, then the device findings.
6. About these results: how many checks are not yet confirmed against the console.

The layout follows the Copilot readiness document of the Maester fork so the two read alike. Result words in the
document: Fail, Warning, Could not be judged (Investigate), Pass, For information (Info), Nothing to judge (Skipped).

## Use it

```powershell
Import-Module .\src\SccmToolkit.Word\SccmToolkit.Word.psd1 -Force
Export-SctWordReport -ResultPath .\Output\<time stamp>\results.json -Path .\Output\<time stamp>\Assessment.docx -PreparedFor 'Contoso' -PreparedBy 'Your name'
Export-SctWordReport -ResultPath .\Output\<time stamp>\results.json -Path .\Assessment.docx -DeviceResultPath \\server\share\SccmToolkit
```

No installation of Word is needed. The document holds server, account and computer names from the run: keep it
out of public places.

The module writes three documents, and all three take the same look and the same parameters for it:

| Command | Document |
|---|---|
| `Export-SctWordReport` | The assessment of a site (and, with `-PackResultPath`, the Intune tests that need attention) |
| `Export-SctIntuneWordReport` | The Intune and Microsoft Entra results of the Maester pack |
| `Export-SctSiteWordDocument` | The site documentation ([18-site-documentation.md](18-site-documentation.md)) |

`Export-SccmReportSet.ps1` writes whichever of them the scenario needs and passes the look on, so one command
brands the whole set:

```powershell
.\Export-SccmReportSet.ps1 -ResultPath .\Output\<time stamp>\results.json -BrandingFile C:\Branding\branding.json -PreparedFor 'Contoso'
```

## The look: cover, branding file, colors

Owner's decision of 2026-12-24: these documents get the same look as the Secure Score set of
https://github.com/l2g2h/maester-secure-score, from **the same branding file**, so a client who holds both sets
sees one style.

The cover page, top to bottom: the cover picture (centered, when there is one), the title, a subtitle (the site
code where there is one, otherwise "Assessment results" or "Site documentation"), one line "Prepared by A for B"
(or only the half that is known), a gray date line, then a page break. The footer of every page is the title and
the page number. The title, the headings and the table headers take the accent color.

With no branding file and no parameter for the look, nothing fails: the cover has the title, the subtitle and the
date, no picture and no name, in the color 1F3864.

### The branding file

JSON, four optional values, the same names as `Export-MtWordReport` of the Secure Score set reads. A made-up
example is [`samples/branding.sample.json`](../samples/branding.sample.json):

```json
{
  "PreparedBy": "Contoso Consulting",
  "CoverImage": "cover.png",
  "CoverImageWidthInches": 6.5,
  "AccentColor": "1F3864"
}
```

| Value | Meaning | When it is wrong or missing |
|---|---|---|
| `PreparedBy` | Who prepared the document, for the cover | No name on the cover |
| `CoverImage` | A PNG or JPEG picture. A relative path is read from the folder of the branding file | Missing file: the command stops with "The cover picture was not found". Not a PNG or JPEG: a warning, and a cover without a picture |
| `CoverImageWidthInches` | The width of the picture on the page; its height follows from the picture's own proportions | Not above 0 and at most 9: 6.5 is used |
| `AccentColor` | Six hexadecimal digits | Anything else: 1F3864 is used, without a message |

Any other value in the file is ignored. The organization the document is *for* is not in the file, because it
changes with every engagement: give it with `-PreparedFor`.

**Keep your own branding file and picture outside any shared repository.** This repository holds no picture and
no real name; the sample is made up, and its `cover.png` does not exist until you put a picture of your own beside
your copy of the file.

### The parameters

The same names as the Secure Score exporter uses, on all three commands and on `Export-SccmReportSet.ps1`:

| Parameter | Meaning |
|---|---|
| `-BrandingFile` | The JSON file above. A file that does not exist, or is not valid JSON, stops the command with a plain message and nothing is written |
| `-PreparedBy` | Overrides the file |
| `-PreparedFor` | The organization the document is for |
| `-CoverImage` | A PNG or JPEG picture. Overrides the file |
| `-AccentColor` | Six hexadecimal digits. Overrides the file |

A parameter that is given wins over the file. `Export-SccmReportSet.ps1` passes on only what you gave, so its own
empty `-PreparedBy` never wipes out the name in the file; it looks for the branding file and the picture before
it writes anything.

### Where the look differs from the Secure Score set

- The cover and branding code is this module's own (`Get-SctWordBranding`, `Get-SctWordCover` in
  `SccmToolkit.Word.psm1`), written after the code that is inline in the fork's
  `powershell/public/report/Export-MtWordReport.ps1` and `powershell/internal/report/word/Get-MtWordSecureScoreBody.ps1`
  as read at commit 6f9542e. It is not a copy that a test compares; if the fork changes its cover, this one has to
  be changed by hand.
- A branding file that is not valid JSON stops the command here. In the fork the JSON error is shown and the
  documents are then written without branding.
- The fork takes "Prepared for" from the tenant name in the results when it is not given. A site assessment holds
  no organization name, so here the line is left out.
- These documents are landscape, so the page is 6.5 inches high between the margins and the picture shares that
  height with the title and the lines under it. The sample that was looked at had a picture 6.5 inches wide and
  1.8 inches high. A picture that is much higher will push the text to a second page; where that starts was not
  measured. Use a wide, low picture, or a smaller `CoverImageWidthInches`.
- Changed with 0.5.0: the footer no longer names who prepared the document (the fork's footer does not), the
  sentence "This document reports what a read-only assessment found" moved from the cover to the top of page two,
  and the date line reads "Document written on <date>".

## Links

Since 0.5.0 a web address in the text is a real hyperlink (blue, underlined, clickable) and no longer plain text:

- the "What to do" texts of the site checks, which end "See https://learn.microsoft.com/...";
- "What was found" and "What to do" of the Intune tests, where a markdown link `[title](https://...)` shows its
  title, and the "Related links" of the test's own page follow the advice under "Read more:" (the `Links` value of
  a pack row, which was not printed before);
- the "Left behind" lines and the explanation above a listing of the site documentation.

Rules: only an address that starts with `http://` or `https://` is linked; a full stop, comma or bracket that ends
the sentence is not part of the link; text with no address is written exactly as before; a tenant ID in an address
(`tid=...`) is removed from the link and from the text shown. Not linked on purpose: the cells of the site
documentation's listings, because an address there is a value of the site (a cloud management gateway, an update
source), not something to send a reader to. The site checks carry no source link of their own, so there is none to
print; their Microsoft Learn link is the one in "What to do".

## Where the Word writer comes from, and the rule that keeps it in step

The low-level writer (paragraphs, runs, tables, links, the picture size, the .docx package) is a copy of seven
functions from https://github.com/l2g2h/maester-secure-score (folder `powershell/internal/report/word`, MIT). The
copy is the file `src/SccmToolkit.Word/SctWordWriter.ps1`; its header names the commit it was copied from.

| Function | What it does | In the copy since |
|---|---|---|
| `ConvertTo-MtWordText`, `Get-MtWordRun`, `Get-MtWordParagraph`, `Get-MtWordTable`, `Export-MtWordDocument` | Text, paragraphs, tables, the package with its styles, footer and cover picture part | 2026-12-07, copied again at commit e413719 on 2026-12-08 |
| `Get-MtWordLink` | A hyperlink and its relationship | 2026-12-24 |
| `Get-MtWordImageSize` | Width and height of a PNG or JPEG from its header | 2026-12-24 |

The two added on 2026-12-24 were last changed in the fork at commit 16a9c22, so they are the same at e413719 (the
commit the record names) and at 6f9542e (the head of the fork on the day they were copied). They call no fork
function that is not in the copy.

- Do not edit the copied functions here. Change them in the fork, then copy again and update the commit in the header.
- **A test enforces this** (since 2026-12-24): `src/SccmToolkit.Word/SctWordWriter.source.json` records the source
  commit and the SHA-256 of each of the seven source files, and `tests/SccmToolkit.WordWriterCopy.Tests.ps1` rebuilds
  each file's bytes from the function's text here and compares. It fails when a copied function was edited, is
  missing, is defined a second time in the module, or when the header and the record name different commits. After
  copying again, update the commit, the date and the hashes in that file in the same pull request.
- Project rule (maintainer, 2026-12-24): every project builds its own Word documents from its own repository with a
  copy of this writer; no project needs another project's repository to make a Word file.
- Whenever the writer changes in either repository, the other is told, so every place that uses it gets the
  improvement (maintainer's rule, 2026-12-07).
- What the copy changes, and nothing else: the byte order mark is removed, three characters outside ASCII are written
  as escapes, and the compression assembly is loaded for Windows PowerShell 5.1. Both fixes were taken into the
  source (its commit e413719); the copy was made again from that commit on 2026-12-08 and now differs only by
  the byte order mark.
- Not copied: HTML-to-Word conversion (`ConvertFrom-MtWordHtml`). It was not needed: the texts here are plain text
  and markdown, not HTML. Copy it the same way if that changes.
- Nothing in this module loads or needs the fork. Not copied either, and written here instead: the cover and the
  reading of the branding file, which in the fork are not functions but lines inside its exporter (see above).

Licence note for the maintainer to judge: the fork's LICENSE file is Maester's (MIT, Copyright (c) 2024 Maester
Team). The Word writer was added in the fork, not by the Maester team; the copy keeps the MIT notice and names the
source.

## Choices made in this draft, for the maintainer to confirm or change

| Choice | Value now |
|---|---|
| One document, not one per audience | One |
| Info rows | Listed in the area tables, not in "What needs attention" |
| Site documentation (what is there) in Word | Not included; the HTML page and JSON hold it |
| Intune pack results in Word | Built 2026-12-09, first version: `Export-SctIntuneWordReport -PackResultPath <results.json> -Path Intune.docx [-LeftBehind (Get-SctLeftBehind ...)]` writes the Intune document; `Export-SctWordReport -PackResultPath` adds the Intune tests that need attention to the site document. `Export-SccmReportSet.ps1` does both, by scenario. Not yet opened in Microsoft Word |
| Branding file and cover picture | Built 2026-12-24 (0.5.0), the owner's decision: the same look and the same branding file as the Secure Score set |
| Clickable links | Built 2026-12-24 (0.5.0), the owner's decision |

## What is not verified

- No document of this module has been opened in Microsoft Word. The samples pass an Open XML schema check and
  were rendered with LibreOffice, where the cover, the picture, the colors and the links look right.
- No link has been clicked in Word, and no address has been opened: the shell that built this cannot reach
  learn.microsoft.com.
- The tests embed a PNG picture only. A JPEG was tried once by hand (embedded, schema check passed, rendered).
- One branding file has not been run through both projects side by side; the field names and the rules were read
  from the fork's code and tests.
- Nothing here has been written from the results of a live site or tenant.
