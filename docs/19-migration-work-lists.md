# Migration work lists

Status: first version (site module 0.21.0, 2026-12-11). Built and tested with made-up data only; not yet built from a live site.

## What it is

The [site documentation](18-site-documentation.md) says what is at the site. The work lists turn that into four to-do lists for a move to Intune. Every run of `Invoke-SccmAssessment.ps1` writes them to `<run folder>\work-lists`:

| File | What it is |
|---|---|
| `work-lists.html` | The four lists on one page |
| `work-lists.xlsx` | A sheet per list with every column: sort, filter, and fill in "Keep?" |
| `apps.csv`, `collections.csv`, `policies.csv`, `task-sequences.csv` | The same per list |

```powershell
Get-SctSiteInventory -SiteCode CON | Get-SctMigrationWorkList | Export-SctMigrationWorkList -Path .\work-lists
```

The site is read once, by `Get-SctSiteInventory`; the work lists read nothing more and change nothing.

## The three columns that matter

- **In use**: what the site itself knows. Deployed or not, how many devices were targeted, how many reported success. On an old site the success numbers are often stale: they are a hint, never a reason to drop something. When the deployments could not be read, the lists say "Unknown" and never suggest retiring anything.
- **Suggested route**: a starting point from the simple rules below. It is a suggestion, not a decision.
- **Keep?**: always empty. The customer's IT fills it in; for collections, the identity team. The toolkit's purpose is the fastest safe cutover with targeting still working. Which applications, groups and policies are still wanted, and who owns and cleans them up afterwards, is the customer's decision (maintainer's rule, 2026-12-11).

## The four lists and their rules

**Applications and packages to move.** Not deployed, retired or superseded: "Likely retire". An App-V deployment type: Intune has no App-V app type, so it must be converted. Everything else: look in the Enterprise App catalog first when the customer is licensed for Enterprise App Management, then the Microsoft Store app type, otherwise repackage as a Win32 app. Packages and programs: repackage as a Win32 app, or a platform script or Remediation when the program only runs a script. The row carries the install and uninstall commands, detection and content source a packager needs.

Ask the customer early whether they hold Enterprise App Management (part of the Intune Suite, and of some Microsoft 365 plans since July 2026): it decides how many applications need no packaging at all. The toolkit cannot look an application up in the catalog. See https://learn.microsoft.com/mem/intune/apps/apps-enterprise-app-management

**Collections to rebuild as groups.** Only collections that something is deployed to or that carry a maintenance window. Built-in: Intune's own "All devices" and "All users". Exactly one query rule: a dynamic Entra group or an Intune filter, which keep working after the site is gone (check the rule can be written with Entra properties; hardware inventory classes cannot). Anything else: synchronize the collection to an Entra group now, so the group exists before the cutover.

Collection synchronization is Microsoft's own feature: https://learn.microsoft.com/intune/configmgr/core/clients/manage/collections/synchronize-collections-aad-group . It is one-way, into a group of membership type Assigned, and needs Entra integration, Entra user discovery and a management point on HTTPS or Enhanced HTTP. Only members that have an Entra record appear in the group. That page does not say what becomes of the group when the site is removed; an assigned group's members are not expected to change by themselves, which is why each such group needs an owner afterwards. Confirm it in a test before relying on it.

**Policies and settings to rebuild.** Baselines, configuration items, configuration policies, antimalware policies, custom client settings, automatic deployment rules and software update groups, each with the kind of Intune policy that usually replaces that kind of object. It is not a setting-by-setting translation.

**Task sequences to replace.** A sequence with a step that applies or upgrades an operating system: Windows Autopilot replaces the build; its application steps become required apps and its settings become policy. Any other sequence: a Win32 app, a platform script or a Remediation. The row counts the steps, the application and package steps and the disabled steps.

## Tools others publish for the packaging work

The toolkit lists the work; it does not package or upload applications. These do, and are named here as pointers only. **Read each tool's licence yourself before you use it, above all for paid or customer work. Nothing here is legal advice, and no code from them is in this toolkit.**

| Tool | What it does | Licence, as its repository stated it when read (2026-12-11) |
|---|---|---|
| Win32 App Migration Tool, by Ben Whitmore: https://github.com/byteben/Win32App-Migration-Tool | Reads applications and deployment types from the site, builds `.intunewin` files and creates the Win32 apps in Intune | Its own "Non-Commercial Licence" from version 3.0.06; earlier versions 2.0.20 to 3.0.03 were released under the GNU GPL. Check which applies to your use |
| IntuneWin32App, by MSEndpointMgr: https://github.com/MSEndpointMgr/IntuneWin32App | PowerShell module to create, upload and assign Win32 apps through Microsoft Graph | MIT |
| Microsoft Win32 Content Prep Tool: https://github.com/microsoft/Microsoft-Win32-Content-Prep-Tool | Microsoft's tool that wraps a setup folder into an `.intunewin` file | Microsoft's own licence terms, in its repository |

## Not built

- No packaging and no upload to Intune.
- No setting-by-setting translation of policies. The content of configuration items is next (roadmap item 15).
- "Reported success" is the only sign of real use; the site knows nothing of whether a business still needs something.
