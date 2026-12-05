Checks that Intune holds a BitLocker disk encryption policy.

This pack does not check this itself. It runs Maester's own test **MT.1123** and shows that test's result here, so the migration picture is complete in one place. When that test cannot run, this one ends as Investigate with the reason.

Why it matters for a migration: a site that runs BitLocker management, or encryption steps in task sequences, needs Intune to take that over before the client is removed.

#### Remediation action

See the remediation steps of Maester's test MT.1123.

#### Related links

- [Manage BitLocker policy for Windows devices with Intune](https://learn.microsoft.com/intune/intune-service/protect/encrypt-devices)

<!--- Results --->
%TestResult%
