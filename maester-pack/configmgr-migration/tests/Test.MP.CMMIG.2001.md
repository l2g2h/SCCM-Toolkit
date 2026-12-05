Shows how many Windows devices Intune lists, split by who manages them: both Configuration Manager and Intune (co-managed), Configuration Manager alone (visible through tenant attach), Intune alone, or something else.

This is an information row. It always passes. Use the numbers to see how far the move has come: a finished move to Intune only has every device under "Intune only".

It pairs with the on-premises check **SCT.COMGMT.005** in the SccmToolkit module: the site says how many clients report as enrolled; this row says how many Intune actually holds.

#### Remediation action

None for the row itself. Devices under "Configuration Manager only" still need enrolling: [How to enable co-management](https://learn.microsoft.com/intune/configmgr/comanage/how-to-enable).

#### Related links

- [What is co-management?](https://learn.microsoft.com/intune/configmgr/comanage/overview)
- [managedDevice resource type](https://learn.microsoft.com/graph/api/resources/intune-devices-manageddevice)

<!--- Results --->
%TestResult%
