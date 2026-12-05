Checks that Windows feature update policies in Intune do not pin devices to a Windows version Microsoft no longer supports.

This pack does not check this itself. It runs Maester's own test **MT.1102** and shows that test's result here, so the migration picture is complete in one place. When that test cannot run, this one ends as Investigate with the reason.

Why it matters for a migration: feature update policies replace the site's servicing plans and upgrade task sequences; a stale one holds devices on an unsupported build.

#### Remediation action

See the remediation steps of Maester's test MT.1102.

#### Related links

- [Feature updates for Windows in Intune](https://learn.microsoft.com/intune/intune-service/protect/windows-10-feature-updates)

<!--- Results --->
%TestResult%
