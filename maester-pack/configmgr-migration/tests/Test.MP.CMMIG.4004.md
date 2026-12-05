Checks that Intune holds at least one update ring for Windows 10 and later, and that it is assigned.

The test passes when one is assigned and lists every ring with its assignment. Otherwise it asks you to investigate. **Windows Autopatch groups are not read**: a tenant that patches only through Autopatch will be asked to investigate, and that is expected.

Why it matters for a migration: update rings (or Autopatch) are what take over from the software update point and the automatic deployment rules. It pairs with the on-premises checks **SCT.SUP.001** and **SCT.SUP.002**.

#### Remediation action

[Configure update rings for Windows 10 and later](https://learn.microsoft.com/intune/intune-service/protect/windows-10-update-rings), or set up Windows Autopatch.

#### Related links

- [Co-management workloads: Windows Update policies](https://learn.microsoft.com/intune/configmgr/comanage/workloads#windows-update-policies)

<!--- Results --->
%TestResult%
