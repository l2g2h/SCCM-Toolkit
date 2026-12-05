Checks that Intune removes devices that have not checked in for a set time.

This pack does not check this itself. It runs Maester's own test **MT.1053** and shows that test's result here, so the migration picture is complete in one place. When that test cannot run, this one ends as Investigate with the reason.

Why it matters for a migration: a migration leaves many dead device records behind (reimaged, replaced, re-enrolled); the clean-up rule keeps the device counts this pack reports honest.

#### Remediation action

See the remediation steps of Maester's test MT.1053.

#### Related links

- [Automatically hide devices with clean-up rules](https://learn.microsoft.com/intune/intune-service/remote-actions/devices-wipe#automatically-hide-devices-with-cleanup-rules)

<!--- Results --->
%TestResult%
