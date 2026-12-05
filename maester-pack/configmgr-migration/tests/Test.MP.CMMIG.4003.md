Counts the Windows configuration profiles Intune holds, settings catalog policies and template-based profiles, and how many of each are assigned.

This is an information row. It always passes. There is no right number; it shows how much configuration already lives in Intune, to set against the configuration baselines in the site and the Group Policy objects in Active Directory.

Why it matters for a migration: the Device configuration workload, and any move off Group Policy, needs its settings rebuilt here first.

#### Remediation action

None for the row itself. To see which Group Policy settings Intune supports: [Analyze your on-premises GPOs with Group Policy analytics](https://learn.microsoft.com/intune/intune-service/configuration/group-policy-analytics).

#### Related links

- [Co-management workloads: device configuration](https://learn.microsoft.com/intune/configmgr/comanage/workloads#device-configuration)

<!--- Results --->
%TestResult%
