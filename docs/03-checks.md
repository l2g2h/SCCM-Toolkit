# Check reference

Every check in the module, in the order `Invoke-SctAssessment` runs them. This page is generated from the same text as the help inside the module (`Get-Help Test-SctSiteVersion -Full`); when a check changes, change its help and this page together.

How to read an entry:

- **Reads**: the SMS Provider class and properties the check queries. Nothing else is touched.
- **Decides**: how the status is chosen. Status words are explained in [02-using.md](02-using.md#what-the-status-words-mean).
- **Why**: why the answer matters for a move to co-management or to Intune only.
- **Data source**: `Documented` means Microsoft documents the class and properties. `Undocumented` means the check reads site settings Microsoft does not document, so its names came from general knowledge of the product or from what community tools read.
- **Verified on a live site**: as of 2026-12-04, **no check has been run against a live site**. Every entry says "No" until someone compares it with the console. See [07-status-and-roadmap.md](07-status-and-roadmap.md).

## Summary

| Id | Check | Area | Priority | Data source | Command |
|---|---|---|---|---|---|
| SCT.SITE.001 | Site version is in support | Site | Medium | Documented | `Test-SctSiteVersion` |
| SCT.SITE.002 | Site backup task is enabled | Site | High | Documented | `Test-SctSiteBackupTask` |
| SCT.COMGMT.001 | Co-management is configured | Co-management | High | Undocumented | `Test-SctCoManagement` |
| SCT.COMGMT.002 | Co-management workloads on Intune | Co-management | High | Undocumented | `Test-SctCoMgmtWorkload` |
| SCT.COMGMT.005 | Clients enrolled in Intune | Co-management | High | Undocumented | `Test-SctCoManagedDevice` |
| SCT.JOIN.001 | Device join state | Identity | High | Undocumented | `Test-SctDeviceJoinState` |
| SCT.CLOUD.001 | Cloud management gateway in use | Cloud attach | High | Undocumented | `Test-SctCloudManagementGateway` |
| SCT.CLIENT.001 | Automatic client push is off | Client deployment | High | Undocumented | `Test-SctClientPush` |
| SCT.CLIENT.003 | Client push installation accounts | Client deployment | High | Undocumented | `Test-SctClientPushAccount` |
| SCT.ACCT.001 | Network access accounts | Accounts | High | Undocumented | `Test-SctNetworkAccessAccount` |
| SCT.DISC.001 | Discovery methods that are enabled | Discovery | High | Undocumented | `Test-SctDiscoveryMethod` |
| SCT.CLIENT.002 | Inactive clients are within the limit | Client health | Medium | Documented | `Test-SctInactiveClient` |
| SCT.CLIENT.006 | Servers and workstations among clients | Client deployment | High | Documented | `Test-SctClientOperatingSystem` |
| SCT.SUP.001 | Software update points in use | Software updates | High | Documented | `Test-SctSoftwareUpdatePoint` |
| SCT.REPL.001 | Applications to replace | Content to replace | High | Documented | `Test-SctApplication` |
| SCT.REPL.003 | Task sequences to replace | Content to replace | High | Documented | `Test-SctTaskSequence` |
| SCT.OPS.001 | Site components are healthy | Site operations | Medium | Documented | `Test-SctComponentStatus` |
| SCT.OPS.002 | Site system roles are healthy | Site operations | Medium | Documented | `Test-SctSiteSystemStatus` |
| SCT.OPS.003 | Software update synchronization succeeds | Software updates | Medium | Documented | `Test-SctUpdateSync` |
| SCT.OPS.004 | Boundaries belong to a boundary group | Site operations | Low | Documented | `Test-SctBoundaryWithoutGroup` |
| SCT.SEC.001 | PXE distribution points have a password | Security | Medium | Undocumented | `Test-SctPxePassword` |
| SCT.SEC.002 | Boot images have command support off | Security | Medium | Documented | `Test-SctBootImageCommandSupport` |
| SCT.SEC.003 | Administrative users | Security | Medium | Documented | `Test-SctAdministrator` |
| SCT.SEC.004 | Forests managed by the hierarchy | Security | Medium | Undocumented | `Test-SctForest` |
| SCT.BG.001 | Boundary groups have boundaries and site systems | Site operations | Low | Documented | `Test-SctBoundaryGroup` |
| SCT.COLL.001 | Incrementally updated collections are within the limit | Site operations | Low | Documented | `Test-SctIncrementalCollection` |
| SCT.COLL.002 | Collections that carry variables | Security | Medium | Documented | `Test-SctCollectionVariable` |
| SCT.SUP.002 | Automatic deployment rules | Software updates | Medium | Documented | `Test-SctAutoDeploymentRule` |
| SCT.REPL.010 | Packages to replace | Content to replace | High | Documented | `Test-SctPackage` |
| SCT.REPL.012 | Deployments by type | Content to replace | Medium | Documented | `Test-SctDeployment` |
| SCT.OPS.005 | Content is distributed without errors | Site operations | Medium | Documented | `Test-SctContentDistribution` |
| SCT.SRV.001 | Site server disks have free space | Site server | Medium | Documented | `Test-SctSiteServerDisk` |
| SCT.SRV.002 | Local administrators of the site server | Site server | Medium | Documented | `Test-SctSiteServerAdministrator` |

## SCT.SITE.001 Site version is in support

`Test-SctSiteVersion` | Area: Site | Priority: Medium | Data source: Documented | Verified on a live site: No

Reads the site version and reports whether Microsoft still supports it.

- **Reads**: SMS_Site (Version, BuildNumber) for the site.
- **Decides**: looks the build number up in the support table (Get-SctSupportTable). Fail = past its support end date, or an old build that is not in the table. Warning = support ends within -WarnDays. Pass = supported. Info = the build is newer than the table (update the table). Investigate = the site was not returned.
- **Why**: an unsupported site no longer gets security or quality fixes from Microsoft.
- **Settings you can change**: `-WarnDays`: Days before the support end date at which the check starts to warn. Default 90: this toolkit's convention, not a Microsoft number. `-AsOf`: Date to judge against. Default: today. Exists so tests give the same answer on any day.
- **Microsoft source**: https://learn.microsoft.com/intune/configmgr/core/servers/manage/updates#baseline-and-update-versions

## SCT.SITE.002 Site backup task is enabled

`Test-SctSiteBackupTask` | Area: Site | Priority: High | Data source: Documented | Verified on a live site: No

Reports whether the built-in site backup maintenance task is enabled.

- **Reads**: SMS_SCI_SQLTask, the task named "Backup SMS Site Server" (Enabled).
- **Decides**: Pass when enabled. Warning when off (the site may be backed up by SQL Server instead; confirm). Investigate when the task is not found.
- **Why**: a migration changes the site; you want a way back before you start.
- **Note**: An enabled task does not prove that the last backup succeeded.
- **Microsoft source**: https://learn.microsoft.com/intune/configmgr/core/servers/manage/backup-and-recovery

## SCT.COMGMT.001 Co-management is configured

`Test-SctCoManagement` | Area: Co-management | Priority: High | Data source: Undocumented | Verified on a live site: No

Reports whether co-management is configured at the site.

- **Reads**: SMS_ConfigurationPolicy rows whose name starts with CoMgmtSettings (CoMgmtSettingsProd is production; the others are pilot policies) and whether each is assigned.
- **Decides**: always Info. Says not configured, configured for production, or policies exist but production is not assigned.
- **Why**: co-management is the bridge to Intune; everything else in a move to Intune builds on it.
- **Note**: NOT VERIFIED: the policy names are not documented by Microsoft. Returns little until a tenant is attached.
- **Note**: Workload slider positions are read by Test-SctCoMgmtWorkload.
- **Microsoft source**: https://learn.microsoft.com/intune/configmgr/comanage/how-to-enable

## SCT.COMGMT.002 Co-management workloads on Intune

`Test-SctCoMgmtWorkload` | Area: Co-management | Priority: High | Data source: Undocumented | Verified on a live site: No

Reads which co-management workloads are switched to Intune for production.

- **Reads**: the definition XML of policy CoMgmtSettingsProd. Takes every Rule in it (name and constant value), picks the rule whose name contains "Workload", or the third rule when none does, and decodes its number with ConvertFrom-SctCoMgmtWorkloadFlag.
- **Decides**: Pass when all seven workloads are on Intune. Info when none or some are (lists them). Info when no production policy exists. Investigate when the number cannot be read.
- **Why**: a workload still on Configuration Manager stops working when the client is removed.
- **Note**: NOT VERIFIED: the policy layout is not documented. Data.Rules returns every rule found, so the layout can
- **Note**: be confirmed on a live site and this check corrected.
- **Microsoft source**: https://learn.microsoft.com/intune/configmgr/comanage/how-to-switch-workloads

## SCT.COMGMT.005 Clients enrolled in Intune

`Test-SctCoManagedDevice` | Area: Co-management | Priority: High | Data source: Undocumented | Verified on a live site: No

Counts clients that report a co-management state and how many of them are enrolled in Intune.

- **Reads**: SMS_Client_ComanagementState (MDMEnrolled, ComgmtPolicyPresent).
- **Decides**: always Info, with the counts.
- **Why**: a client that is not enrolled in Intune is unmanaged the moment its Configuration Manager client is removed.
- **Note**: NOT VERIFIED: data source is not documented by Microsoft. Returns nothing until co-management is enabled.
- **Microsoft source**: https://learn.microsoft.com/intune/configmgr/comanage/how-to-monitor

## SCT.JOIN.001 Device join state

`Test-SctDeviceJoinState` | Area: Identity | Priority: High | Data source: Undocumented | Verified on a live site: No

Counts clients by join state: hybrid joined, Microsoft Entra joined, or neither.

- **Reads**: SMS_Client_ComanagementState (HybridAADJoined, AADJoined).
- **Decides**: always Info, with the counts.
- **Why**: hybrid joined devices still depend on AD DS. Moving off AD DS means re-provisioning them as Microsoft Entra joined; this count is the size of that job.
- **Note**: Covers only clients that report a co-management state. NOT VERIFIED: data source is not documented.
- **Microsoft source**: https://learn.microsoft.com/intune/solutions/cloud-native-endpoints/entra-join-types

## SCT.CLOUD.001 Cloud management gateway in use

`Test-SctCloudManagementGateway` | Area: Cloud attach | Priority: High | Data source: Undocumented | Verified on a live site: No

Reports whether the site has cloud management gateway connection points.

- **Reads**: SMS_SystemResourceList where RoleName is "SMS Cloud Proxy Connector".
- **Decides**: always Info, with the server names.
- **Why**: internet-only clients talk to the site through the gateway, and the gateway is an Azure resource that has to be deleted from the console, not left behind.
- **Note**: Shows that a gateway is set up, not whether it is healthy. NOT VERIFIED: the role name string.
- **Microsoft source**: https://learn.microsoft.com/intune/configmgr/core/clients/manage/cmg/modify-cloud-management-gateway#delete-the-service

## SCT.CLIENT.001 Automatic client push is off

`Test-SctClientPush` | Area: Client deployment | Priority: High | Data source: Undocumented | Verified on a live site: No

Reports whether automatic site-wide client push is on and whether it may fall back to NTLM.

- **Reads**: SMS_SCI_SCProperty for item type SMS_DISCOVERY_DATA_MANAGER: property SETTINGS (Value1 = Active means automatic push is on) and ENABLEKERBEROSCHECK (Value 3 = Kerberos only; anything else allows NTLM fallback).
- **Decides**: Warning when automatic push is on, or when NTLM fallback is allowed. Pass otherwise. Investigate when the setting is not found.
- **Why**: automatic push reinstalls clients you remove during a cutover, and push with NTLM fallback is a known way to capture and relay the push account's credentials.
- **Note**: NOT VERIFIED: both property names and the value 3 are not documented by Microsoft.
- **Microsoft source**: https://learn.microsoft.com/intune/configmgr/core/clients/deploy/deploy-clients-to-windows-computers#client-push-installation

## SCT.CLIENT.003 Client push installation accounts

`Test-SctClientPushAccount` | Area: Client deployment | Priority: High | Data source: Undocumented | Verified on a live site: No

Lists the client push installation accounts configured at the site.

- **Reads**: SMS_SCI_SCPropertyList where PropertyListName is "Reserved2" (the list of push account names).
- **Decides**: Pass when there are none. Warning when there are any, with the names in Data.
- **Why**: push accounts are local administrators on clients. They are a known attack path and must be removed when the site is decommissioned.
- **Note**: NOT VERIFIED: "Reserved2" is what community tools read; Microsoft does not document it.
- **Note**: Data holds account names. Keep results out of public places.
- **Microsoft source**: https://learn.microsoft.com/intune/configmgr/core/clients/deploy/deploy-clients-to-windows-computers#client-push-installation

## SCT.ACCT.001 Network access accounts

`Test-SctNetworkAccessAccount` | Area: Accounts | Priority: High | Data source: Undocumented | Verified on a live site: No

Reports whether network access accounts are configured at the site.

- **Reads**: SMS_SCI_ClientComp for client component "Software Distribution", property list "Network Access User Names".
- **Decides**: Pass when there are none. Warning when there are any, with the names in Data. Investigate when the component is not found.
- **Why**: the network access account's password is sent to every client and can be recovered there. With Enhanced HTTP or PKI it is usually not needed at all.
- **Note**: NOT VERIFIED: the component and list names are not documented by Microsoft.
- **Microsoft source**: https://learn.microsoft.com/intune/configmgr/core/plan-design/hierarchy/accounts#network-access-account

## SCT.DISC.001 Discovery methods that are enabled

`Test-SctDiscoveryMethod` | Area: Discovery | Priority: High | Data source: Undocumented | Verified on a live site: No

Lists which Active Directory and network discovery methods are enabled.

- **Reads**: SMS_SCI_Component rows whose name contains DISCOVERY; for each known method, property SETTINGS (Value1 = ACTIVE means enabled). Known methods: System, User, Group and Forest discovery, Network Discovery.
- **Decides**: always Info, listing the enabled methods. Investigate when no discovery component is found.
- **Why**: discovery keeps creating device records from Active Directory. It has to be off before decommission and it shows how much the site still depends on AD DS.
- **Note**: NOT VERIFIED: the setting name and value. Heartbeat Discovery is not covered (its setting name is unknown).
- **Microsoft source**: https://learn.microsoft.com/intune/configmgr/core/servers/deploy/configure/run-discovery

## SCT.CLIENT.002 Inactive clients are within the limit

`Test-SctInactiveClient` | Area: Client health | Priority: Medium | Data source: Documented | Verified on a live site: No

Reports the share of clients in All Systems that the site counts as inactive.

- **Reads**: SMS_CH_SummaryCurrent for one collection (ClientsTotal, ClientsInactive).
- **Decides**: Warning when the inactive share is above -MaxInactivePercent. Pass otherwise. Info when the site has no clients. Investigate when no summary row exists.
- **Why**: inactive clients are devices nobody is managing; in a migration they are the ones that get left behind.
- **Settings you can change**: `-MaxInactivePercent`: Limit in percent. Default 10: this toolkit's convention, not a Microsoft limit. `-CollectionId`: Collection to read. Default SMS00001 (All Systems).
- **Microsoft source**: https://learn.microsoft.com/intune/configmgr/develop/reference/core/clients/status/sms_ch_summarycurrent-server-wmi-class

## SCT.CLIENT.006 Servers and workstations among clients

`Test-SctClientOperatingSystem` | Area: Client deployment | Priority: High | Data source: Documented | Verified on a live site: No

Counts clients by server and workstation operating systems.

- **Reads**: SMS_R_System where Client = 1 (OperatingSystemNameandVersion).
- **Decides**: always Info. Counts records whose operating system text contains "Server" or "Workstation"; the rest are "other".
- **Why**: Intune does not manage Windows Server in production, so servers need their own plan before a site is removed.
- **Note**: NOT VERIFIED: that the text always contains "Server" or "Workstation". A large "other" count means the match needs work.
- **Note**: Reads one row per client, so it is the slowest check on a large site.
- **Microsoft source**: https://learn.microsoft.com/azure/azure-arc/servers/modernize-server-management

## SCT.SUP.001 Software update points in use

`Test-SctSoftwareUpdatePoint` | Area: Software updates | Priority: High | Data source: Documented | Verified on a live site: No

Reports whether the site has software update points.

- **Reads**: SMS_SystemResourceList where RoleName is "SMS Software Update Point".
- **Decides**: always Info, with the server names.
- **Why**: clients that scan against WSUS keep pointing at it after the site is gone unless their scan source settings are cleaned up first.
- **Note**: NOT VERIFIED: the exact role name string.
- **Microsoft source**: https://learn.microsoft.com/intune/configmgr/sum/deploy-use/integrate-windows-update-client-policies

## SCT.REPL.001 Applications to replace

`Test-SctApplication` | Area: Content to replace | Priority: High | Data source: Documented | Verified on a live site: No

Counts applications, and how many are deployed, retired or superseded.

- **Reads**: SMS_Application where IsLatest = 1 (IsDeployed, IsExpired, IsSuperseded, NumberOfDeploymentTypes).
- **Decides**: always Info, with the counts.
- **Why**: every deployed application has to be rebuilt in Intune (usually as a Win32 app). The deployed count is the size of that job; retired and superseded ones usually do not need to move.
- **Microsoft source**: https://learn.microsoft.com/intune/app-management/deployment/win32

## SCT.REPL.003 Task sequences to replace

`Test-SctTaskSequence` | Area: Content to replace | Priority: High | Data source: Documented | Verified on a live site: No

Counts task sequences, and how many deploy an operating system.

- **Reads**: SMS_TaskSequencePackage (BootImageID).
- **Decides**: always Info. A task sequence with a boot image is counted as operating system deployment.
- **Why**: task sequences have no direct Intune equivalent; operating system deployment moves to Windows Autopilot and the others to apps or scripts.
- **Microsoft source**: https://learn.microsoft.com/autopilot/tutorial/autopilot-scenarios

## SCT.OPS.001 Site components are healthy

`Test-SctComponentStatus` | Area: Site operations | Priority: Medium | Data source: Documented | Verified on a live site: No

Reports site components that are in a warning or critical state since midnight.

- **Reads**: SMS_ComponentSummarizer (ComponentName, Status) for one tally interval.
- **Decides**: Fail when any component is critical, Warning when any is in warning, Pass when all are OK, Investigate when nothing is returned. This is the same view as Monitoring > Component Status in the console.
- **Why**: do not start a migration on a site that is already unhealthy; fix or note it first.
- **Settings you can change**: `-TallyInterval`: Period to summarize. Default 0001128000100008 = since 12:00 AM. The class needs an interval in every query.
- **Note**: NOT VERIFIED: the tally interval value.
- **Microsoft source**: https://learn.microsoft.com/intune/configmgr/develop/reference/core/servers/manage/sms_componentsummarizer-server-wmi-class

## SCT.OPS.002 Site system roles are healthy

`Test-SctSiteSystemStatus` | Area: Site operations | Priority: Medium | Data source: Documented | Verified on a live site: No

Reports site system roles that are in a warning or critical state.

- **Reads**: SMS_SiteSystemSummarizer (Role, SiteSystem, Status).
- **Decides**: as Test-SctComponentStatus. Same view as Monitoring > Site System Status in the console.
- **Why**: shows servers that are down or out of disk space before you rely on them for a migration.
- **Microsoft source**: https://learn.microsoft.com/intune/configmgr/core/servers/manage/use-alerts-and-the-status-system

## SCT.OPS.003 Software update synchronization succeeds

`Test-SctUpdateSync` | Area: Software updates | Priority: Medium | Data source: Documented | Verified on a live site: No

Reports whether the last software update synchronization succeeded.

- **Reads**: SMS_SUPSyncStatus (LastSyncState). Microsoft documents 6703 = failed and 6707 = out of sync with the upstream server.
- **Decides**: Fail on any failed server, Warning on any out-of-sync server, Pass otherwise, Info when the site has no synchronization status (no software update point).
- **Why**: if updates are not synchronizing, devices may already be behind before update management moves to Intune.
- **Microsoft source**: https://learn.microsoft.com/intune/configmgr/develop/reference/sum/sms_supsyncstatus-server-wmi-class

## SCT.OPS.004 Boundaries belong to a boundary group

`Test-SctBoundaryWithoutGroup` | Area: Site operations | Priority: Low | Data source: Documented | Verified on a live site: No

Reports boundaries that are not a member of any boundary group.

- **Reads**: SMS_Boundary (GroupCount).
- **Decides**: Warning when any boundary has GroupCount 0. Pass otherwise.
- **Why**: clients in a boundary with no group find no management point or content, which shows up as "unhealthy clients" that are really a site configuration gap.
- **Microsoft source**: https://learn.microsoft.com/intune/configmgr/core/servers/deploy/configure/boundary-groups

## SCT.SEC.001 PXE distribution points have a password

`Test-SctPxePassword` | Area: Security | Priority: Medium | Data source: Undocumented | Verified on a live site: No

Reports distribution points that answer PXE requests without a password.

- **Reads**: SMS_SCI_SysResUse for role "SMS Distribution Point"; properties IsPXE (1 = PXE on), PXEPassword (Value1 filled = a password is set) and SupportUnknownMachines (1 = answers unknown computers).
- **Decides**: Pass when no distribution point has PXE on, or all PXE ones have a password. Warning when any has none.
- **Why**: without a PXE password anyone on the network can start a deployment and read what the task sequence carries, including accounts. Idea from Misconfiguration Manager (PXE credential theft); no code copied.
- **Note**: NOT VERIFIED: the property names. The check cannot judge how strong a password is.
- **Microsoft source**: https://learn.microsoft.com/intune/configmgr/osd/deploy-use/use-pxe-to-deploy-windows-over-the-network

## SCT.SEC.002 Boot images have command support off

`Test-SctBootImageCommandSupport` | Area: Security | Priority: Medium | Data source: Documented | Verified on a live site: No

Reports boot images that have command support (the F8 command prompt) enabled.

- **Reads**: SMS_BootImagePackage (EnableLabShell).
- **Decides**: Warning when any boot image has it on. Pass otherwise.
- **Why**: command support gives anyone at the keyboard a system command prompt during deployment. Useful in a lab, a risk in production.
- **Microsoft source**: https://learn.microsoft.com/intune/configmgr/osd/get-started/manage-boot-images

## SCT.SEC.003 Administrative users

`Test-SctAdministrator` | Area: Security | Priority: Medium | Data source: Documented | Verified on a live site: No

Counts administrative users and, where the role names are returned, Full Administrators.

- **Reads**: SMS_Admin (LogonName, IsGroup, RoleNames).
- **Decides**: Warning when Full Administrators exceed -MaxFullAdministrators. Pass otherwise. Info when the role names come back empty (they may be a lazy property), with the plain count. Investigate when no administrator is returned.
- **Why**: a Full Administrator controls every managed device. Fewer is safer, and the list is what has to be reviewed before and after a migration.
- **Settings you can change**: `-MaxFullAdministrators`: Limit. Default 5: this toolkit's convention, not a Microsoft limit.
- **Note**: NOT VERIFIED: whether RoleNames is returned by a query. Names are counted, not returned in Data.
- **Microsoft source**: https://learn.microsoft.com/intune/configmgr/core/understand/fundamentals-of-role-based-administration

## SCT.SEC.004 Forests managed by the hierarchy

`Test-SctForest` | Area: Security | Priority: Medium | Data source: Undocumented | Verified on a live site: No

Counts the Active Directory forests the hierarchy knows about.

- **Reads**: SMS_ADForest (ForestFQDN).
- **Decides**: always Info, with the forest names.
- **Why**: one hierarchy that manages several forests or security tiers links their security: whoever controls the site controls devices in all of them. Idea from Misconfiguration Manager; no code copied.
- **Note**: NOT VERIFIED: class and property name.
- **Microsoft source**: https://learn.microsoft.com/intune/configmgr/core/plan-design/hierarchy/communications-between-endpoints

## SCT.BG.001 Boundary groups have boundaries and site systems

`Test-SctBoundaryGroup` | Area: Site operations | Priority: Low | Data source: Documented | Verified on a live site: No

Reports boundary groups that have no boundaries or no site systems.

- **Reads**: SMS_BoundaryGroup (Name, MemberCount, SiteSystemCount).
- **Decides**: Warning when any boundary group has no boundaries or no site systems. Pass otherwise. Info when the site has no boundary groups.
- **Why**: a boundary group with no site systems gives its clients nowhere to get content or policy from, and one with no boundaries does nothing. Both are leftovers worth cleaning up before the boundaries are used to plan a migration by location.
- **Note**: Group names are not returned in Data, only counts.
- **Microsoft source**: https://learn.microsoft.com/intune/configmgr/develop/reference/core/servers/configure/sms_boundarygroup-server-wmi-class

## SCT.COLL.001 Incrementally updated collections are within the limit

`Test-SctIncrementalCollection` | Area: Site operations | Priority: Low | Data source: Documented | Verified on a live site: No

Counts collections that use incremental updates and compares the count with Microsoft's guidance.

- **Reads**: SMS_Collection (RefreshType). Microsoft documents the values 1 = manual, 2 = periodic, 4 = constant (incremental) update; 6 is periodic and incremental together.
- **Decides**: Fail when more than -FailIncremental collections update incrementally. Warning when more than -MaxIncremental do. Pass otherwise. Info when no refresh type is returned (see the note).
- **Why**: Microsoft's best-practice page says to keep incrementally updated collections to about 200, because more can delay collection evaluation. Slow evaluation makes pilot and migration collections lag behind reality.
- **Settings you can change**: `-MaxIncremental` (default 125, warning) and `-FailIncremental` (default 200, the number in Microsoft's best-practice guidance).
- **Note**: NOT VERIFIED: Microsoft marks RefreshType as a lazy property, so a query may return it empty. The check then reports Info instead of a wrong count.
- **Microsoft source**: https://learn.microsoft.com/intune/configmgr/core/clients/manage/collections/best-practices-for-collections#limit-incremental-updates

## SCT.COLL.002 Collections that carry variables

`Test-SctCollectionVariable` | Area: Security | Priority: Medium | Data source: Documented | Verified on a live site: No

Counts collections that have collection variables defined.

- **Reads**: SMS_Collection (CollectionVariablesCount). Only the count per collection is read; variable names and values are not.
- **Decides**: Warning when any collection has variables, with the number of collections and variables. Pass when none has.
- **Why**: collection variables are handed to task sequences and often hold passwords or keys. Misconfiguration Manager lists them as a place credentials are recovered from. They need reviewing, and removing when the site is decommissioned. Idea from Misconfiguration Manager; no code copied.
- **Note**: The check cannot tell whether a variable holds a secret. It only tells you where to look: the collection properties, Collection Variables tab.
- **Microsoft source**: https://learn.microsoft.com/intune/configmgr/develop/reference/core/clients/collections/sms_collection-server-wmi-class

## SCT.SUP.002 Automatic deployment rules

`Test-SctAutoDeploymentRule` | Area: Software updates | Priority: Medium | Data source: Documented | Verified on a live site: No

Counts automatic deployment rules and reports enabled rules whose last run failed.

- **Reads**: SMS_AutoDeployment (AutoDeploymentEnabled, LastErrorCode, IsServicingPlan).
- **Decides**: Warning when an enabled rule has a last error code other than 0. Info otherwise, with the counts. Info when there are no rules.
- **Why**: automatic deployment rules are how the site patches devices. Each enabled rule is something Intune update rings or Windows Autopatch has to take over, and a failing rule means devices may already be behind.
- **Note**: A last error code stays until the next successful run; a rule that failed once long ago and has not run since still counts.
- **Microsoft source**: https://learn.microsoft.com/intune/configmgr/develop/reference/sum/sms_autodeployment-server-wmi-class

## SCT.REPL.010 Packages to replace

`Test-SctPackage` | Area: Content to replace | Priority: High | Data source: Documented | Verified on a live site: No

Counts classic software distribution packages.

- **Reads**: SMS_Package where PackageType = 0 (regular software distribution packages; other types are drivers, images and so on).
- **Decides**: always Info, with the count.
- **Why**: classic packages and programs have no Intune equivalent. Each one still in use has to become a Win32 app or a script. This count sits beside the application count as the size of the repackaging job.
- **Note**: NOT VERIFIED: that PackageType 0 excludes everything except classic packages. Whether a package is still deployed is not checked here.
- **Microsoft source**: https://learn.microsoft.com/intune/app-management/deployment/win32

## SCT.REPL.012 Deployments by type

`Test-SctDeployment` | Area: Content to replace | Priority: Medium | Data source: Documented | Verified on a live site: No

Counts the deployments the site is running, by type.

- **Reads**: SMS_DeploymentSummary (FeatureType). Types counted: 1 application, 2 program (classic package), 5 software update, 6 configuration baseline, 7 task sequence; anything else is "other".
- **Decides**: always Info, with the count per type.
- **Why**: a deployment is something the site is actively doing to devices. The counts show what is really in use, as opposed to what merely exists, and so what stops when the client is removed.
- **Note**: NOT VERIFIED: the meaning of each FeatureType number, which is from general product knowledge.
- **Microsoft source**: https://learn.microsoft.com/intune/configmgr/core/servers/manage/use-alerts-and-the-status-system

## SCT.OPS.005 Content is distributed without errors

`Test-SctContentDistribution` | Area: Site operations | Priority: Medium | Data source: Documented | Verified on a live site: No

Reports distribution point groups that have content in an error state.

- **Reads**: SMS_DPGroupInfo (NumberErrors, NumberInProgress, NumberSuccess) for each distribution point group.
- **Decides**: Warning when any group reports errors. Pass otherwise. Info when the site has no distribution point groups (content sent to single distribution points is not covered).
- **Why**: content that failed to reach its distribution points means installs fail in those locations, which shows up during a migration as "the app works here but not there".
- **Note**: NOT VERIFIED: that these counters match Monitoring > Distribution Status > Distribution Point Group Status in the console.
- **Microsoft source**: https://learn.microsoft.com/intune/configmgr/develop/reference/core/servers/configure/sms_dpgroupinfo-server-wmi-class

## SCT.SRV.001 Site server disks have free space

`Test-SctSiteServerDisk` | Area: Site server | Priority: Medium | Data source: Documented | Requires: ServerWmi | Verified on a live site: No

Reports fixed disks on the site server that are low on free space.

- **Reads**: Win32_LogicalDisk where DriveType = 3 (fixed disks) in root\cimv2 on the site server.
- **Decides**: Fail when any disk has less than -FailPercent free. Warning when any has less than -WarnPercent free. Pass otherwise. Skipped when Windows on the server cannot be read.
- **Why**: a full disk stops the site: inboxes back up, content cannot be distributed, the database stops growing. Every community health tool looked at checks this first.
- **Settings you can change**: `-WarnPercent` (default 20) and `-FailPercent` (default 10). Both are this toolkit's defaults, not Microsoft limits.
- **Note**: Covers only the server named in -SiteServer, not every site system.
- **Microsoft source**: https://learn.microsoft.com/windows/win32/cimwin32prov/win32-logicaldisk

## SCT.SRV.002 Local administrators of the site server

`Test-SctSiteServerAdministrator` | Area: Site server | Priority: Medium | Data source: Documented | Requires: ServerWmi | Verified on a live site: No

Lists the members of the local Administrators group on the site server.

- **Reads**: Win32_Group with SID S-1-5-32-544 (the built-in Administrators group, whatever its name is in the server's language), then Win32_GroupUser for its members, in root\cimv2 on the site server.
- **Decides**: always Info, with the number of members and their names in Data. Skipped when Windows on the server cannot be read.
- **Why**: a local administrator of the site server can take over the whole hierarchy and every device it manages. Misconfiguration Manager treats the site server as a top-tier asset for that reason. Idea from Misconfiguration Manager; no code copied.
- **Note**: Members of nested groups are not expanded. Data holds account names; keep results out of public places.
- **Microsoft source**: https://learn.microsoft.com/windows/win32/cimwin32prov/win32-groupuser
