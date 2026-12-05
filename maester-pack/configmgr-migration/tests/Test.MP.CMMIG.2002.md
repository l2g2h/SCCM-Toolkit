For the co-managed Windows devices, shows on how many of them Intune manages each workload: compliance policies, device configuration, resource access policies, Windows Update policies, client apps and inventory.

This is an information row. It always passes. It is skipped when Intune lists no co-managed devices.

It pairs with the on-premises check **SCT.COMGMT.002**: the site says which workloads are *switched* to Intune; this row says on how many devices the switch has *actually arrived*. A gap between the two means devices that have not picked up the change, or pilot collections that do not cover everyone.

Graph reports six workloads here. Endpoint Protection and Office Click-to-Run apps, which the Configuration Manager console also lists, are not part of this property.

#### Remediation action

Move the remaining workloads when their replacement in Intune is ready: [How to switch workloads to Intune](https://learn.microsoft.com/intune/configmgr/comanage/how-to-switch-workloads).

#### Related links

- [Co-management workloads](https://learn.microsoft.com/intune/configmgr/comanage/workloads)
- [configurationManagerClientEnabledFeatures resource type](https://learn.microsoft.com/graph/api/resources/intune-devices-configurationmanagerclientenabledfeatures)

<!--- Results --->
%TestResult%
