Checks whether enabled Windows device objects in Microsoft Entra ID have signed in within the pack's limit (90 days by default; set in `helpers/Get-CmMigrationLimit.ps1`).

The row passes when none is stale. Otherwise it asks you to investigate and shows the stale count by join type. Device names are not listed, because there can be thousands; use the Entra admin center to list them. It is skipped when the directory holds no enabled Windows device objects.

Why it matters during a migration: every plan starts from a device count. Stale objects make the job look bigger than it is and hide which devices are real.

#### Remediation action

Review, disable, then delete stale devices: [How to manage stale devices in Microsoft Entra ID](https://learn.microsoft.com/entra/identity/devices/manage-stale-devices).

#### Related links

- [device resource type](https://learn.microsoft.com/graph/api/resources/device)

<!--- Results --->
%TestResult%
