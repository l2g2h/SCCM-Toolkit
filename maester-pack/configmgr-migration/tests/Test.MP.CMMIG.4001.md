Checks the tenant-wide compliance setting that decides how a device with no compliance policy is treated.

This pack does not check this itself. It runs Maester's own test **MT.1054** and shows that test's result here, so the migration picture is complete in one place. When that test cannot run, this one ends as Investigate with the reason.

Why it matters for a migration: devices arriving through co-management have no Intune compliance policy at first; with the default setting they count as compliant and pass Conditional Access unchecked.

#### Remediation action

See the remediation steps of Maester's test MT.1054.

#### Related links

- [Compliance policy settings](https://learn.microsoft.com/intune/intune-service/protect/device-compliance-get-started#compliance-policy-settings)

<!--- Results --->
%TestResult%
