# Site documentation: what is at the site, object by object

**Status: first version, 2026-12-10. Not yet read from a live site.** Every listing is unverified until it has been compared with the console; the pages say so.

## What it is for

The assessment says what needs attention. The site documentation says **what is there**: every application, package, collection, deployment, update rule, role and boundary. It is the starting point of a migration plan (the lists become the work lists) and the record of the site before it changes.

The maintainer's choices (recorded in [05-decisions.md](05-decisions.md), 2026-12-10):

- Four groups, all in the first round: what must be rebuilt in Intune; who gets what; Windows updates; the site itself.
- A page per group with a front page.
- The pages show the fields a person needs to rebuild or decide; **every** property read is kept in the data files.
- Written on every assessment run; `-NoDocumentation` leaves it out.

## How to get it

```powershell
# With the assessment (the default): <run folder>\documentation
.\Invoke-SccmAssessment.ps1

# A quick assessment without it
.\Invoke-SccmAssessment.ps1 -NoDocumentation

# By itself
Import-Module .\src\SccmToolkit\SccmToolkit.psd1
Get-SctSiteInventory | Export-SctSiteInventory -Path .\Output\documentation

# One group only, or without reading each application's definition (very large sites)
Get-SctSiteInventory -Group Updates, Site | Export-SctSiteInventory -Path .\Output\documentation
Get-SctSiteInventory -SkipApplicationDetail | Export-SctSiteInventory -Path .\Output\documentation
```

It is read-only: one `SELECT` per listing through the module's single reader, plus one read per application for its definition (about a second per ten applications).

## What is written

| File | What it holds |
|---|---|
| `index.html` | The front page: every listing, its row count, whether it could be read, why it matters for a migration |
| `rebuild-in-intune.html` | Applications with deployment types and detection, packages and programs, task sequences and their steps, scripts, baselines, configuration policies, antimalware policies, boot images, operating system images, driver packages |
| `who-gets-what.html` | Collections, their membership rules and maintenance windows, deployments, client settings and the values of custom ones |
| `windows-updates.html` | Synchronization, products and classifications, update groups, deployment packages, automatic deployment rules and servicing plans, third-party catalogs |
| `the-site.html` | Sites, site system roles, distribution points, boundaries, boundary groups, discovery method settings, administrators, security roles, maintenance tasks, updates and servicing history, forests |
| `data\<listing>.csv` | The columns shown on the page, for Excel: the work lists |
| `data\<listing>.json` | Every property the site returned for that listing |
| `site-inventory.json` | The whole inventory in one file |

The files name servers, accounts, applications and collections, and command lines can carry keys or passwords. Keep them out of public places and out of GitHub.

## How to read the "Read" column

- **Read**: the listing has rows.
- **None at this site**: the read worked and returned nothing.
- **Could not be read**: the read failed; the reason is shown (missing access, or a class this site does not have). The other listings are not affected.
- A note "The site returned no property named ..." means a column is empty because the site has no such property. That is a fault in the listing's definition, to be corrected when seen on a real site.

## The listings that take longest

Five listings fetch each object in full, one extra read per object: applications (their definition), collection membership rules, maintenance windows, task sequence steps, client setting values. Allow about a second per ten objects. On a site with thousands of collections, `Get-SctSiteInventory -SkipObjectDetail` leaves the last four out, and `-SkipApplicationDetail` the first.

An object that cannot be read in full gives one row that says so; the listing goes on.

## Not listed yet

The default client settings (only custom client settings have their values listed); the content of configuration items and of firewall and other endpoint protection policies beyond their names. Roadmap item 15 in [07-status-and-roadmap.md](07-status-and-roadmap.md).

## How to add or correct a listing

All listings are one table, `$script:SctInventoryTable`, in `src/SccmToolkit/SccmToolkit.psm1`: a key, a group, a title, the query, the fields for the page (property, then heading), a sort field and one sentence on why it matters. Add or change an entry, add made-up rows to `tests/SccmSiteInventory.Tests.ps1`, and nothing else is needed: the reader, the pages and the files follow the table.

Class and property names come from Microsoft's SMS Provider reference and from what the checks already read. Written new for this toolkit; no code was copied from any other documentation script.
