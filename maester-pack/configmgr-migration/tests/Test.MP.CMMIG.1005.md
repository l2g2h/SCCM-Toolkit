Checks whether at least one Enrollment Status Page profile is set to show app and profile configuration progress.

The test passes when one is. Otherwise it asks you to investigate.

Why it matters for a migration: when operating system deployment moves from task sequences to Windows Autopilot, the Enrollment Status Page is what holds the user at setup until required apps and policies are installed, the job the task sequence used to do.

#### Remediation action

Intune admin center > Devices > Enrollment > Enrollment Status Page: [Set up the Enrollment Status Page](https://learn.microsoft.com/intune/intune-service/enrollment/windows-enrollment-status).

#### Related links

- [Windows Autopilot overview](https://learn.microsoft.com/autopilot/overview)

<!--- Results --->
%TestResult%
