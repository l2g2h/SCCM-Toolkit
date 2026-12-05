Shows how many Windows device objects Microsoft Entra ID holds, split by join type: Microsoft Entra joined, Microsoft Entra hybrid joined, Microsoft Entra registered.

This is an information row. It always passes. The hybrid joined count is the size of the job of moving off on-premises Active Directory, because those devices have to be provisioned again as Microsoft Entra joined.

It pairs with the on-premises check **SCT.JOIN.001**, which shows the same split for the clients that report a co-management state to the site. This row covers every Windows device object in the directory, including ones not managed at all.

#### Remediation action

None for the row itself. For the plan: [Microsoft Entra joined vs. hybrid joined in cloud-native endpoints](https://learn.microsoft.com/intune/solutions/cloud-native-endpoints/entra-join-types).

#### Related links

- [device resource type](https://learn.microsoft.com/graph/api/resources/device)
- [What is a device identity?](https://learn.microsoft.com/entra/identity/devices/overview)

<!--- Results --->
%TestResult%
