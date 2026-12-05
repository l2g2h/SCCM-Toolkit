Reads Intune's device platform restrictions and checks whether any of them blocks the Windows (MDM) platform.

The test passes when none does. It asks you to investigate and lists the restrictions when one does. It also tells you when personally owned Windows devices are blocked, which is common and usually intended.

Why it matters for a migration: a restriction that blocks Windows stops enrollment for the users it applies to, whatever else is configured.

#### Remediation action

Intune admin center > Devices > Enrollment > Device platform restriction > allow **Windows (MDM)** for the users who are to be co-managed.

#### Related links

- [Set enrollment restrictions](https://learn.microsoft.com/intune/intune-service/enrollment/enrollment-restrictions-set)

<!--- Results --->
%TestResult%
