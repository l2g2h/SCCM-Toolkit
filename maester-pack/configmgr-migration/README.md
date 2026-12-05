# Configuration Manager to Intune migration readiness (Maester pack)

The Microsoft 365 half of the SCCM-Toolkit assessment. The `SccmToolkit` module in this repository reads the on-premises site; this pack reads what Intune and Microsoft Entra ID see of the same devices. It is a pack for [Maester](https://github.com/maester365/maester) 3.0 or later and only reads.

Status: version 0.1.0, six tests. **Not yet run against a tenant.** Validated with Maester's own checker (`Test-MtPack`: valid, risk Low) and run offline against made-up devices.

## What it tests

One pack, one code (`CMMIG`), themes as number ranges:

| Range | Theme | State |
|---|---|---|
| 1xxx | Can Windows devices enroll | Planned |
| 2xxx | Co-management as Intune sees it | Built: 2001 to 2004 |
| 3xxx | Join state | Built: 3001, 3002 |
| 4xxx | Does Intune hold a replacement for what the site does | Planned |

| Id | Test | Result | Pairs with on-premises check |
|---|---|---|---|
| MP.CMMIG.2001 | Windows devices in Intune, counted by who manages them | Information: always passes | SCT.COMGMT.005 |
| MP.CMMIG.2002 | Workloads Intune manages on co-managed devices, counted | Information: always passes | SCT.COMGMT.002 |
| MP.CMMIG.2003 | The Configuration Manager client is healthy on co-managed devices | Pass, or Investigate with the devices | SCT.CLIENT.002, SCT.OPS.001 |
| MP.CMMIG.2004 | Co-managed devices have synced with Intune recently (21 days) | Pass, or Investigate with the devices | |
| MP.CMMIG.3001 | Windows devices in Microsoft Entra ID, counted by join type | Information: always passes | SCT.JOIN.001 |
| MP.CMMIG.3002 | Enabled Windows device objects are not stale (90 days) | Pass, or Investigate with counts | |

Each test has a page beside it (`tests\Test.MP.CMMIG.<n>.md`) that says what it shows, why it matters for a migration, and what to do. Maester puts that text in its report.

The full plan, with the rows still to build, is in [docs/08-microsoft-365-pack-plan.md](../../docs/08-microsoft-365-pack-plan.md).

## Run it

From the repository folder, one command:

```powershell
.\Invoke-CmMigrationPack.ps1
```

It checks and installs the Graph module if missing, loads Maester, signs you in, runs the tests and writes `results.json`, `results.csv` and `summary.md` to `.\Output\<time stamp>\`. `Get-Help .\Invoke-CmMigrationPack.ps1 -Full` has the options.

By hand, in a session where Maester 3.0 is loaded and `Connect-Maester` has been run:

```powershell
Invoke-MtTest -Path .\maester-pack\configmgr-migration
```

## What it needs

- Maester 3.0 or later.
- Graph permissions, read only: `DeviceManagementManagedDevices.Read.All` (2xxx) and `Device.Read.All` or `Directory.Read.All` (3xxx).
- A tenant with Intune. Without co-managed devices, tests 2002 to 2004 are skipped with that reason.

## How it is built

| Path | What it is |
|---|---|
| `maester-pack.json` | The pack's manifest: Id `l2g2h.configmgr-migration`, code `CMMIG`, the permissions it reads with |
| `tests\suite.json` | The suite the tests belong to |
| `tests\Test.MP.CMMIG.<n>.ps1` | One test each: a function with a `[MaesterTest(...)]` attribute that returns true (passed), false (failed or investigate) or nothing (skipped) |
| `tests\Test.MP.CMMIG.<n>.md` | The description Maester shows for that test |
| `helpers\Get-CmMigrationManagedDevice.ps1` | The one read of Intune's Windows devices; all 2xxx tests use it |
| `helpers\Get-CmMigrationEntraDevice.ps1` | The one read of Entra's Windows device objects; all 3xxx tests use it |
| `helpers\Get-CmMigrationManagementKind.ps1` | Sorts Intune's `managementAgent` into co-managed, tenant-attached only, Intune only, other |
| `helpers\Get-CmMigrationLimit.ps1` | The pack's limits (21 and 90 days), in one place |

Rules Maester's checker enforces, learned the hard way in the maintainer's other pack: no code at the top level of any file in the pack folder (functions only), and no computed imports. That is why the run script sits outside this folder.

## Adding a test

1. Pick the next free number in the theme's range. Never reuse or renumber an Id.
2. Copy an existing `.ps1` and `.md` pair. Keep the attribute block; change Id, Title, Feature, Area, Severity.
3. Read tenant data through a helper, with `Invoke-MtGraphRequest`, so Maester's cache and paging are used. Add the Graph permission to `maester-pack.json` if it is new.
4. End every path with `Add-MtTestResultDetail` and a return value. Information rows use Severity `Info` and always return true. Use `-Investigate` where a person has to look. Use `-SkippedBecause Custom` when there is nothing to judge.
5. Check the pack: `Test-MtPack .\maester-pack\configmgr-migration` must say valid.
6. Update the tables above and in `docs/08-microsoft-365-pack-plan.md`, and add a line to `CHANGELOG.md`.

## Not verified

- Anything against a real tenant.
- That `configurationManagerClientHealthState` is filled when Intune devices are listed (it is a beta property). If it is not, test 2003 shows every device as "unknown".
- The exact set of `managementAgent` values a tenant returns. Unrecognised values are counted under "Other".
- That the standard `Connect-Maester` sign-in already asks for the two permissions. The run script warns when the session lacks them.

## Licence

MIT. See [LICENSE](LICENSE).
