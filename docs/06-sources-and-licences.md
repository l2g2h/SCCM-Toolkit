# Sources and licences

This page records where the ideas came from and the rules for using other people's work. It is a working record, **not legal advice**. Licence questions that matter (a customer contract, an employer's claim on code written at work) need the people responsible for them.

## The rules this project follows

1. **This project is MIT.** Anyone may use, change and sell it, provided the licence notice is kept.
2. **Code is copied only from sources whose licence allows it** (MIT, BSD, Apache 2.0, or an explicit Microsoft sample licence), and then the original notice is kept with it and the source is recorded on this page.
3. **Code is never copied from a script with no licence.** No licence means all rights reserved, however widely the script is shared. Such scripts are reading material only.
4. **Code is never copied from share-alike (GPL, LGPL, AGPL) sources.** Copying would require this project to take the same licence. Their *ideas* (what is worth checking, which setting holds the answer) are not protected and may be re-implemented in new code. Such a tool may also be *run unmodified, as a separate tool*, alongside this one.
5. **Facts are free.** The name of a WMI class, a property, or a setting's value is a fact about the product, not someone's creative work.
6. When in doubt, re-implement from the Microsoft documentation and say so.

**As of version 0.7.1, no code in this repository was copied from any other project.** Every check was written new.

## Where the ideas came from

| Source | Licence (read from the repository on 2026-12-04) | How it was used |
|---|---|---|
| Microsoft Learn | Documentation | The reason behind each check and, where documented, the class and property names. Each check links its page |
| [Misconfiguration Manager](https://github.com/subat0mik/Misconfiguration-Manager) | GPL-3.0 | As a list of what a secure Configuration Manager should look like (its PREVENT and DETECT items and the attack paths behind them). Source of the idea for the PXE password, client push, network access account, administrator and multi-forest checks, and for marking those High or Medium. No code or text copied |
| Community health and documentation tools (see list below) | Mixed | Read to see which classes and settings experienced administrators look at. Several undocumented names used by this project's checks (for example the property list that holds client push accounts) are names those tools also read. No code copied |
| [Maester](https://github.com/maester365/maester) | MIT | The model for the product shape: small tests with stable Ids, each with a Microsoft link. The planned Microsoft 365 half of this work will be a Maester pack |

`Invoke-CmMigrationPack.ps1` follows the steps of the run script in the maintainer's own Copilot readiness pack (https://github.com/l2g2h/Maester-Copilot-Assessment, MIT, same publisher), and the pack's layout follows that pack's.

## The reference set

In step 1 of the project, 30 public repositories were reviewed (ten each for assessment, health and migration). Their licences, as found in each repository's root on 2026-12-04, decide what may be done with them. Check again before relying on this: licences change, and one tool in this set changed its licence between versions.

| Repository | Licence file found | What that allows here |
|---|---|---|
| BrentOzarULTD/SQL-Server-First-Responder-Kit | MIT | Run, or copy with notice |
| MSEndpointMgr/IntuneWin32App | MIT | Run, or copy with notice |
| Micke-K/IntuneManagement | MIT | Run, or copy with notice |
| SamBashirUoB/ConfigMgrClientHealth-Modern | MIT (see risk note 1) | See note |
| Skatterbrainz/CMHealthCheck | MIT | Run, or copy with notice |
| Skatterbrainz/cmhealth | MIT | Run, or copy with notice |
| awarre/Optimize-WsusServer | MIT | Run, or copy with notice |
| microsoft/mggraph-intune-samples | MIT | Run, or copy with notice |
| olahallengren/sql-server-maintenance-solution | MIT | Run, or copy with notice |
| ugurkocde/IntuneAssignmentChecker | MIT | Run, or copy with notice |
| OSDeploy/OSD | GPL | Run unmodified as a separate tool; ideas only |
| SkipToTheEndpoint/OpenIntuneBaseline | GPL | Use as a separate baseline; ideas only |
| bryandam/SoftwareUpdateScripts | GPL | Run unmodified as a separate tool; ideas only |
| codaamok/Get-CMUnusedSources | GPL | Run unmodified as a separate tool; ideas only |
| codaamok/PSCMContentMgmt | GPL | Run unmodified as a separate tool; ideas only |
| dotraphael/HealthCheckToolkit_Community | GPL | Run unmodified as a separate tool; ideas only |
| stevecapacity/intunemigration-v9 | GPL | Run unmodified as a separate tool; ideas only |
| subat0mik/Misconfiguration-Manager | GPL | Ideas only (it is a knowledge base) |
| PSAppDeployToolkit/PSAppDeployToolkit | LGPL | Use as a separate, unmodified toolkit; do not copy its code in |
| byteben/Win32App-Migration-Tool | Custom "Non-Commercial Licence" | Not for paid work in its current versions (see risk note 2) |
| AndersRodland/ConfigMgrClientHealth | None found | Reading only |
| ChadSimmons/Scripts | None found | Reading only |
| EvotecIT/GPOZaurr | None found in the repository root (see risk note 3) | Unconfirmed |
| EvotecIT/Testimo | None found in the repository root (see risk note 3) | Unconfirmed |
| MSEndpointMgr/ConfigMgr | None found | Reading only |
| jmanuelng/MEM_RemoveSccmClient | None found | Reading only |
| marobin/ConfigMgrClientHealth-2023 | None found | Reading only |
| microsoft/Microsoft-Win32-Content-Prep-Tool | None found in the repository root | It is Microsoft's packaging tool; use it as Microsoft distributes it |
| paulwetter/ConfigMgrClientHealthV3 | None found | Reading only |
| paulwetter/DocumentConfigMgrCB | None found | Reading only |

"None found" means no licence file in the repository root on that date. A licence may be stated elsewhere (a file header, a module manifest, a package gallery page); look before concluding.

## Risks flagged for the maintainer to decide

1. **ConfigMgrClientHealth-Modern** carries an MIT licence but is a rewrite of ConfigMgrClientHealth, which has none. Whether the MIT grant is sound depends on how much of the original it carries. Plan: write client health checks new, from a check list.
2. **Win32App-Migration-Tool** moved from GPL to a custom non-commercial licence (from its version 3.0.06). Current versions may not be used in paid work; older GPL versions carry GPL terms.
3. **GPOZaurr and Testimo** are widely described as MIT, but no licence file was found in the repository roots. Confirm from the module manifests or the PowerShell Gallery pages before building on them.
4. **Running an unlicensed script unmodified at a customer** is a different question from copying its code, but still one for whoever carries the risk.
5. **Code written on an employer's time or equipment** may belong to the employer under the employment contract, whatever licence the repository carries. Settle that before contributing work done on the job.

## If code is ever copied in

Add a row here: source repository and commit, licence, which file it went into. Keep the original copyright and licence notice in that file. If the licence is not MIT-compatible, do not copy.
