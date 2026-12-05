Counts the Win32 apps in Intune and how many are assigned.

The test passes when at least one is assigned. Otherwise it asks you to investigate. Only Win32 apps are read; Microsoft Store apps, line-of-business installers and Microsoft 365 Apps are other ways to deliver software and are not counted here.

Why it matters for a migration: the Client apps workload moves app delivery to Intune, and every Configuration Manager application or package still needed has to exist here first. It pairs with the on-premises checks **SCT.REPL.001** (applications) and **SCT.REPL.010** (packages): the gap between those counts and this one is the repackaging job.

#### Remediation action

[Add, assign and monitor a Win32 app in Intune](https://learn.microsoft.com/intune/app-management/deployment/win32).

#### Related links

- [Co-management workloads: client apps](https://learn.microsoft.com/intune/configmgr/comanage/workloads#client-apps)

<!--- Results --->
%TestResult%
