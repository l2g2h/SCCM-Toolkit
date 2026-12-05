Checks that co-managed Windows devices have synced with Intune within the pack's limit (21 days by default; set in `helpers/Get-CmMigrationLimit.ps1`).

The row passes when every co-managed device has synced within the limit. Otherwise it asks you to investigate and lists up to 20 devices, oldest first. It is skipped when Intune lists no co-managed devices.

Why it matters during a migration: switching a workload to Intune only helps devices that actually talk to Intune. A device that stopped syncing keeps its old state and is missed by every Intune policy.

#### Remediation action

Check whether the listed devices are still in use. If they are, look at their enrollment and sync from the device (Settings > Accounts > Access work or school > Info > Sync). If they are not, retire them and let the device clean-up rule remove them.

#### Related links

- [Troubleshoot co-management: auto-enroll existing devices](https://learn.microsoft.com/troubleshoot/mem/intune/comanage-configmgr/troubleshoot-co-management-auto-enrolling)
- [Automatically hide or remove devices with clean-up rules](https://learn.microsoft.com/intune/intune-service/remote-actions/devices-wipe#automatically-hide-devices-with-cleanup-rules)

<!--- Results --->
%TestResult%
