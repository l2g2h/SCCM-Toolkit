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
| `rebuild-in-intune.html` | Applications with deployment types and detection, packages and programs, task sequences and their steps, scripts, configuration items, baselines, configuration policies, antimalware policies, boot images, operating system images, driver packages |
| `who-gets-what.html` | Collections, their membership rules and maintenance windows, deployments, client settings and every value of the custom ones (the default object holds no values in the SMS Provider; the site-wide defaults are under "Site-wide client settings" on the site page) |
| `windows-updates.html` | Synchronization, software update point settings, products and classifications, update groups, deployment packages, automatic deployment rules and servicing plans, third-party catalogs |
| `the-site.html` | Sites, site settings, site features, cloud services, tenants and app registrations, site system roles and every setting of each, site-wide client settings (client push), distribution points, boundaries, boundary groups, discovery method settings, administrators, security roles, maintenance tasks, updates and servicing history, forests |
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

## As one Excel workbook

Every run also writes `site-data.xlsx` into the documentation folder: a contents sheet, then one sheet per listing with **every property** the site returned (the same data as the `.json` files, flat). It is written without Excel being installed. Numbers are numbers; everything else is text, so Excel does not turn a version or an Id into a date. Long sheet names are cut to Excel's 31 characters; the contents sheet gives the full titles.

## As a Word document

```powershell
Import-Module .\src\SccmToolkit.Word\SccmToolkit.Word.psd1
Export-SctSiteWordDocument -InventoryPath .\Output\<run>\documentation -Path '.\Site documentation.docx' -PreparedFor 'Contoso'
```

One chapter per group, one table per listing, with a table up front of what was read, what was empty and what could not be read. A listing longer than 200 rows is cut there (maintainer's choice, 2026-12-10: cut by default, the full data stays in the workbook and the data files) and the document names the data file that holds the rest (`-MaxRows 0` for no limit; `-Group` for some chapters only). `Export-SccmReportSet.ps1` writes it as `Site documentation.docx` when the run's `documentation` folder sits beside the results file. The site is not contacted: the document is written from `site-inventory.json`. Since Word module 0.5.0 it starts with a cover page and takes `-BrandingFile`, `-CoverImage`, `-PreparedBy` and `-AccentColor` like the other Word documents ([13-word-export.md](13-word-export.md)). Not yet opened in Microsoft Word.

## Secrets are never kept

A property whose name contains `password`, `secret`, `credential` or `privatekey` is never written, on a page or in a data file: only "(set, not shown)" or "(not set)". The app registrations listing asks the site for three named fields only (ID, client app or not, when the secret expires). Command lines of programs and task sequence steps are shown as stored, and those can carry keys: treat the output as confidential.

## First read from a live site (2026-12-24)

A lab site on version 2603 was read with site module 0.21.0: all 44 listings were read, none was unreadable and no
page column was missing. 23 listings had rows and 21 were empty, because the lab has no applications, task
sequences, baselines, deployments, custom client settings, update groups and the like. So the class and column
names of the empty ones are still unproven on a live site. One fault was found and fixed (the default client
settings object has no values to list). The pages and Word files of that run have not yet been compared with the
console row by row.

## Names checked against Microsoft's reference (2026-12-10)

The class and every page column of these listings were compared with the SMS Provider reference on Microsoft
Learn (https://learn.microsoft.com/intune/configmgr/develop/reference/). All matched; nothing had to be changed.

Packages and programs; task sequences (also the `Sequence` property the steps are read from); boot images;
operating system images; baselines; configuration items (as `SMS_ConfigurationItem`; the `...Latest` form the
listing reads has no page of its own); collections; software update point synchronization; products and
classifications; software update groups; automatic deployment rules; sites; site system roles; distribution
points; boundaries; boundary groups; administrative users; security roles; maintenance tasks; forests.

Not checked, because no reference page was found or reached: deployments (`SMS_DeploymentSummary`), client
settings and their values, maintenance windows, collection rules, scripts, configuration policies, antimalware
policies, driver packages and software update packages (they inherit the package properties that did match),
third-party catalogs, site features, site updates, cloud services, tenants and app registrations, and the four
listings read from the site control data. These are the ones to watch on the first live run. A reference page
proves a name exists, not that a live site fills it: the lab run is still the proof.

## Not listed

- The content of configuration items and of configuration and endpoint protection policies (firewall, exploit guard, application control, Windows Update for Business and the like) beyond their names. They are all in the "Configuration policies" listing by name.
- The hardware and operating system of each site server: the SMS Provider does not hold them.
- Accounts as a list of their own: the assessment's account checks name them; no password is ever read.

Roadmap item 15 in [07-status-and-roadmap.md](07-status-and-roadmap.md).

## How to add or correct a listing

All listings are one table, `$script:SctInventoryTable`, in `src/SccmToolkit/SccmToolkit.psm1`: a key, a group, a title, the query, the fields for the page (property, then heading), a sort field and one sentence on why it matters. Add or change an entry, add made-up rows to `tests/SccmSiteInventory.Tests.ps1`, and nothing else is needed: the reader, the pages and the files follow the table.

Class and property names come from Microsoft's SMS Provider reference and from what the checks already read. Written new for this toolkit; no code was copied from any other documentation script.
