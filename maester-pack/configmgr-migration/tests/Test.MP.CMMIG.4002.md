Checks that Intune holds at least one Windows 10 and later compliance policy, and that it is assigned (to All users, All devices or a group; an exclusion alone does not count).

The test passes when one is assigned and lists every Windows compliance policy with its assignment. Otherwise it asks you to investigate.

Why it matters for a migration: Compliance policies is usually the first co-management workload moved. It pairs with the on-premises check **SCT.COMGMT.002**, which shows whether the site has switched it.

#### Remediation action

[Create a compliance policy for Windows](https://learn.microsoft.com/intune/intune-service/protect/compliance-policy-create-windows) and assign it, first to a pilot group.

#### Related links

- [Co-management workloads: compliance policies](https://learn.microsoft.com/intune/configmgr/comanage/workloads#compliance-policies)

<!--- Results --->
%TestResult%
