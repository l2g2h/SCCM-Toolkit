Checks the MDM user scope of Microsoft Intune in Microsoft Entra ID: None, Some or All.

The test passes when the scope is All or Some, and fails when it is None. When the session does not hold the permission `Policy.Read.All` (one permission more than the rest of this pack needs) the test cannot run and ends as **Investigate, with the reason and the manual steps**.

Why it matters for a migration: co-management enrolls existing Configuration Manager clients into Intune automatically, and that only works for users inside the MDM user scope.

#### Remediation action

Microsoft Entra admin center > Mobility (MDM and WIP) > Microsoft Intune > set **MDM user scope** to All or to the groups that hold your users.

#### Related links

- [Enable MDM automatic enrollment for Windows](https://learn.microsoft.com/intune/intune-service/enrollment/windows-enroll#enable-windows-automatic-enrollment)
- [mobilityManagementPolicy resource type](https://learn.microsoft.com/graph/api/resources/mobilitymanagementpolicy?view=graph-rest-beta)

<!--- Results --->
%TestResult%
