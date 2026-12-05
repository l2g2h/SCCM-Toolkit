Shows Intune's device limit restrictions: how many devices one user may enroll.

This is an information row. It always passes. It is skipped when no limit is returned.

Why it matters for a migration: staff who sign in to many shared or lab machines can hit the limit while those machines enroll through co-management, and the enrollment then fails for no visible reason.

#### Remediation action

Raise the limit for the affected users, or use a device enrollment manager account for shared devices: [Create device limit restrictions](https://learn.microsoft.com/intune/intune-service/enrollment/device-limit-intune-azure).

#### Related links

- [Set enrollment restrictions](https://learn.microsoft.com/intune/intune-service/enrollment/enrollment-restrictions-set)

<!--- Results --->
%TestResult%
