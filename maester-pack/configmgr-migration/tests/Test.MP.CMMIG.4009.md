Checks that Intune holds attack surface reduction rules.

This pack does not check this itself. It runs Maester's own test **MT.1178** and shows that test's result here, so the migration picture is complete in one place. When that test cannot run, this one ends as Investigate with the reason.

Why it matters for a migration: the Endpoint Protection workload moves these settings from Configuration Manager antimalware and Exploit Guard policies to Intune.

#### Remediation action

See the remediation steps of Maester's test MT.1178.

#### Related links

- [Attack surface reduction policy in Intune](https://learn.microsoft.com/intune/intune-service/protect/endpoint-security-asr-policy)

<!--- Results --->
%TestResult%
