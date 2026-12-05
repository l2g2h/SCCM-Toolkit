# Overview: what, who, why, when, where

## What it is

SCCM-Toolkit is a PowerShell module (`SccmToolkit`) of read-only checks for a Microsoft Configuration Manager site (also called SCCM, MECM or ConfigMgr). You point it at a site, it reads the site's own management interface (the SMS Provider), and it returns one result row per check: what was found, whether it needs attention, why it matters, and the Microsoft page behind it. The rows can be saved, compared between runs, and written as an HTML report.

It is aimed at one kind of project: an organization moving its Windows devices from Configuration Manager toward co-management with Microsoft Intune, or all the way to Intune only, often together with moving off on-premises Active Directory (AD DS). The checks answer three questions for that project:

1. **Is the site healthy and safe enough to start from?** (version in support, backup, component and role health, security settings)
2. **What blocks or complicates a cutover?** (automatic client push, discovery, accounts, software update points, cloud management gateway, servers among the clients)
3. **How much has to be replaced?** (applications, task sequences, join state, co-management workloads)

## Who it is for

- A consultant or engineer assessing a customer's or employer's site before and during a migration.
- An administrator who wants a repeatable health and readiness report for their own site.
- Anyone who wants to add checks: the project is public and MIT licensed so it can be reused commercially and improved by others.

## Who maintains it

The owner of the GitHub account that hosts it (https://github.com/l2g2h/SCCM-Toolkit) reviews and merges every change. The code and these documents were drafted with an AI assistant (Claude) working under the maintainer's direction, one pull request per change; commits written that way carry a `Co-Authored-By: Claude` line. The copyright line is "SCCM-Toolkit contributors" so that later contributors are covered by the same notice.

## Why it exists

- The well-known community scripts for Configuration Manager health and assessment are mostly several years old, written before or outside the Pester test framework, and many have no licence or a share-alike licence. That makes them hard to reuse in paid work or to hand to a customer. (Details: [06-sources-and-licences.md](06-sources-and-licences.md).)
- The goal is a foundation under the MIT licence that any organization can use, including for profit, and that is built with the community instead of by one person.
- Each check is small, documented, and unit tested, so it can be trusted, corrected, and extended one piece at a time.

## What it deliberately is not

- **It does not change anything.** The module only sends `SELECT` queries. Scripts that change things (removing clients, cleaning up update settings, migrating applications) are planned as separate pieces, kept apart from the assessment so that running an assessment is always safe.
- **It does not need the Configuration Manager console or its PowerShell module.** It reads the SMS Provider directly over CIM, so it runs from any Windows machine that can reach the provider.
- **It does not look at the Microsoft 365 side** (Intune, Microsoft Entra ID). That half is planned as a pack for [Maester](https://github.com/maester365/maester), the MIT-licensed Microsoft 365 test framework, because Maester already handles sign-in, reporting and a large set of existing tests. See [05-decisions.md](05-decisions.md).
- **It does not replace existing good tools.** Where a maintained tool already does a job well (application packaging, Group Policy analysis, Intune export), the plan is to use it alongside, within what its licence allows, not to rewrite it.

## When

- Started 2026-12-04. The first eight pull requests (24 checks, results output, tests on two PowerShell editions) were merged the same day; documentation, a run script and seven more checks followed.
- As of that date **nothing has been run against a live site**. The checks are unit tested with made-up data only. [07-status-and-roadmap.md](07-status-and-roadmap.md) is the honest list of what is and is not proven.

## Where

- Code: https://github.com/l2g2h/SCCM-Toolkit (public, MIT).
- It runs on the site server, or on any Windows machine with network access to the SMS Provider, under Windows PowerShell 5.1 or PowerShell 7.
- Results stay where you run it. Nothing is sent anywhere. Results contain server names, site codes and sometimes account names, so they must never be put in this repository, in issues, or in pull requests.

## The words used

| Word | Meaning here |
|---|---|
| Site | One Configuration Manager site, identified by a three-character site code |
| SMS Provider | The site's management interface (WMI). Everything the console shows comes through it |
| CIM | The standard way PowerShell reads WMI (`Get-CimInstance`). Works in 5.1 and 7 |
| Check | One function that reads something and returns one result row |
| Result row | The standard object every check returns. See [02-using.md](02-using.md#the-result-row) |
| Co-management | A device managed by both Configuration Manager and Intune, with "workloads" switched to one or the other |
| Cutover | The point where devices stop depending on Configuration Manager (or AD DS) |
| Pester | The PowerShell test framework. Used for this project's unit tests, and optional for running the checks |
| Maester | A Pester-based framework for testing Microsoft 365 tenant configuration |
