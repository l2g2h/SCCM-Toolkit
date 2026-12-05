Checks that Intune is the mobile device management authority of the tenant.

This pack does not check this itself. It runs Maester's own test **MT.1105** and shows that test's result here, so the migration picture is complete in one place. When that test cannot run, this one ends as Investigate with the reason.

Why it matters for a migration: no Windows device can enroll, and co-management cannot be switched on, until the authority is Intune.

#### Remediation action

See the remediation steps of Maester's test MT.1105.

#### Related links

- [Set the mobile device management authority](https://learn.microsoft.com/intune/intune-service/fundamentals/mdm-authority-set)

<!--- Results --->
%TestResult%
