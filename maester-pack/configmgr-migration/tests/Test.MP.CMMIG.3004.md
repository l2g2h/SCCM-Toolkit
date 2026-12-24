Shows whether Microsoft Entra ID still synchronizes from on-premises Active Directory, when it last did, and how many user accounts come from Active Directory.

This is an information row. It always passes. Synchronized users are normal while a migration is under way; the number is the size of the identity work that remains before Active Directory can be retired.

Why it matters for a migration: moving devices off Active Directory is only half of leaving it. While users are mastered there, domain controllers and the synchronization server have to stay.

No user names are listed.

Not yet run against a tenant.

#### Remediation action

None for the row itself. See [Microsoft's road map to cloud-first identity: source of authority](https://learn.microsoft.com/entra/identity/hybrid/concept-source-of-authority-overview).

#### Related links

- [organization resource type](https://learn.microsoft.com/graph/api/resources/organization)
- [user resource type: onPremisesSyncEnabled](https://learn.microsoft.com/graph/api/resources/user)

<!--- Results --->
%TestResult%
