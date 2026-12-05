Shows the state of the Configuration Manager client on co-managed Windows devices as Intune sees it: healthy, installed, unknown, install failed, update failed or communication error.

The row passes when no device reports a broken client (install failed, update failed, communication error). Otherwise it asks you to investigate and lists up to 20 devices. It is skipped when Intune lists no co-managed devices.

Why it matters during a migration: while a device is co-managed, the workloads not yet moved depend on a working Configuration Manager client. A device with a broken client is already half unmanaged.

It pairs with the on-premises checks **SCT.CLIENT.002** (inactive clients) and **SCT.OPS.001** (site component health).

#### Remediation action

Repair or reinstall the client on the listed devices, or move their remaining workloads to Intune.

#### Related links

- [How to monitor co-management](https://learn.microsoft.com/intune/configmgr/comanage/how-to-monitor)
- [configurationManagerClientHealthState resource type](https://learn.microsoft.com/graph/api/resources/intune-devices-configurationmanagerclienthealthstate?view=graph-rest-beta)

<!--- Results --->
%TestResult%
