Checks that Intune holds a Windows LAPS policy for the local administrator password.

This pack does not check this itself. It runs Maester's own test **MT.1177** and shows that test's result here, so the migration picture is complete in one place. When that test cannot run, this one ends as Investigate with the reason.

Why it matters for a migration: devices that leave on-premises Active Directory lose the legacy LAPS that stored passwords there; Windows LAPS with Microsoft Entra ID replaces it.

#### Remediation action

See the remediation steps of Maester's test MT.1177.

#### Related links

- [Windows LAPS in Intune](https://learn.microsoft.com/intune/intune-service/protect/windows-laps-overview)

<!--- Results --->
%TestResult%
