# Lab test plan

Copy-and-paste steps for proving the toolkit on a throwaway lab (a site server VM and a client VM) before the
lab is discarded. Each step says what to keep. Nothing here has been run yet; the point of the plan is to find
out what does not work.

Keep every output file out of this repository: results name servers, accounts and the site code.

## The short way: one paste per machine

`tools/Invoke-SctLabRun.ps1` runs every read-only piece and packs the result into one zip on the desktop. It runs
no repair and changes nothing. A step that fails is listed in `steps.txt` inside the zip and the run goes on.
Sections A to C below stay as the long form and for the repair tests, which are done by hand.

On the site server VM, PowerShell as administrator:

```powershell
Set-ExecutionPolicy -Scope Process Bypass -Force
$v = 'SCCM-Toolkit-v20'
$zip = "$env:TEMP\$v.zip"
Invoke-WebRequest https://github.com/l2g2h/SCCM-Toolkit/archive/refs/heads/main.zip -OutFile $zip
Expand-Archive $zip -DestinationPath "$env:TEMP\$v-unpack" -Force
Move-Item "$env:TEMP\$v-unpack\SCCM-Toolkit-main" "C:\$v"
Remove-Item $zip, "$env:TEMP\$v-unpack" -Recurse -Force
& "C:\$v\tools\Invoke-SctLabRun.ps1" -Role SiteServer
```

On the client VM, the same block with the last line changed to:

```powershell
& "C:\$v\tools\Invoke-SctLabRun.ps1" -Role Client
```

Each prints the path of a zip on the desktop (`sccm-toolkit-lab-siteserver-<time>.zip`,
`sccm-toolkit-lab-client-<time>.zip`). Hand the two zips over privately (they name servers, accounts and
software; never GitHub), then delete them: `Remove-Item "$env:USERPROFILE\Desktop\sccm-toolkit-lab-*.zip"`.
Not yet run on a real machine.

## A. On the site server VM (site module)

PowerShell as administrator.

```powershell
Set-ExecutionPolicy -Scope Process Bypass -Force
$v = 'SCCM-Toolkit-v14'
$zip = "$env:TEMP\$v.zip"
Invoke-WebRequest https://github.com/l2g2h/SCCM-Toolkit/archive/refs/heads/main.zip -OutFile $zip
Expand-Archive $zip -DestinationPath "$env:TEMP\$v-unpack" -Force
Move-Item "$env:TEMP\$v-unpack\SCCM-Toolkit-main" "C:\$v"
Remove-Item $zip, "$env:TEMP\$v-unpack" -Recurse -Force
Set-Location "C:\$v"
.\Invoke-SccmAssessment.ps1
```

Keep: the newest folder under `C:\SCCM-Toolkit-v14\Output` (results.json, results.csv, assessment.html, summary.md).

Then, from site module 0.14.0 on, the two exports built from that run:

```powershell
Import-Module .\src\SccmToolkit\SccmToolkit.psd1 -Force
$run = Get-ChildItem .\Output -Directory | Sort-Object Name | Select-Object -Last 1
$rows = Import-SctResult -Path (Join-Path $run.FullName 'results.json')
Export-SctSiteDocumentation -Result $rows -Path (Join-Path $run.FullName 'doc')
Export-SctVerificationSheet -Result $rows -Path (Join-Path $run.FullName 'worksheet.md')
```

Keep: the `doc` folder and `worksheet.md`. The worksheet lists, per check, where to look in the console to
confirm the finding.

### A2. The site documentation (from site module 0.18.0 on)

The run above also wrote `documentation` inside the run folder: a front page, a page per group, and a CSV and a
JSON file per listing. None of its 35 listings has been read from a live site before, so this is its first proof.

1. Open `documentation\index.html` from the newest run folder. Look at the column **Read**:
   - "Could not be read" names a listing whose class this site does not have or the account may not read. The
     reason is on the group page.
   - On the group pages, a line "The site returned no property named ..." names a column that stayed empty.
   Both are faults in the listing's definition, not in the site. They are what this run is meant to find.
2. Compare a handful of listings with the console. The row count is enough; no screenshot needed unless they differ.

| Listing | Where in the console |
|---|---|
| Applications and deployment types | Software Library > Application Management > Applications |
| Packages | Software Library > Application Management > Packages |
| Task sequences, and the steps of one | Software Library > Operating Systems > Task Sequences > (one) > Edit |
| Collections, and the rules of one | Assets and Compliance > Device Collections > (one) > Properties > Membership Rules |
| Maintenance windows of one collection | Assets and Compliance > Device Collections > (one) > Properties > Maintenance Windows |
| Deployments | Monitoring > Deployments |
| Client settings, and the values of a custom one | Administration > Client Settings |
| Software update groups | Software Library > Software Updates > Software Update Groups |
| Automatic deployment rules | Software Library > Software Updates > Automatic Deployment Rules |
| Site system roles | Administration > Site Configuration > Servers and Site System Roles |
| Boundaries and boundary groups | Administration > Hierarchy Configuration > Boundaries, and Boundary Groups |
| Administrative users and security roles | Administration > Security > Administrative Users, and Security Roles |

3. Pack the run folder to hand over (it holds the assessment and the documentation), and delete the zip after
   you have uploaded it:

```powershell
$run = Get-ChildItem C:\SCCM-Toolkit-v14\Output -Directory | Sort-Object Name | Select-Object -Last 1
$zip = "$env:USERPROFILE\Desktop\sccm-lab-run-$($run.Name).zip"
Compress-Archive -Path $run.FullName -DestinationPath $zip -Force
Write-Host "Upload this file to the chat, then delete it: $zip"
# After uploading:
# Remove-Item $zip
```

The lab kit's site has little in it (few or no applications, task sequences or custom client settings). A listing
that reads "None at this site" proves the read worked, not that its columns are right. Where you can, create one
application, one custom client settings object and one collection with a query rule and a maintenance window
before the run, so those listings have a row to show.

## B. On the client VM (device module)

PowerShell as administrator. Same download block as in A, then:

```powershell
Import-Module "C:\SCCM-Toolkit-v14\src\SccmToolkit.Device\SccmToolkit.Device.psd1" -Force
Invoke-SctDeviceCheck | Format-Table Id, Priority, Status, Summary -Wrap
```

Keep: `C:\ProgramData\SccmToolkit\Device\results.json` (copy it as `results-1-checks.json`).

| Test | Command | What to look for |
|---|---|---|
| B1 Checks only | as above | 17 rows; none `Investigate` on a healthy client |
| B2 Dry run of repairs | `Invoke-SctDeviceCheck -Repair ClientService, ProvisioningMode -WhatIf` | "What if" lines only when the check found the problem; nothing changes |
| B3 A real repair | Stop the client: `Stop-Service CcmExec -Force`, then `Invoke-SctDeviceCheck -Repair ClientService` | SCT.DEV.002 goes from Fail to Pass; `device.log` says `Ran` |
| B4 Named but not needed | `Invoke-SctDeviceCheck -Repair ClientService` again | `device.log` says `NotNeeded` |
| B5 Force | `Invoke-SctDeviceCheck -Repair HardwareInventory -Force` | `Ran`; a hardware inventory cycle starts |
| B6 Repair line at the top | edit the DEFAULTS block: `Repair = @('ClientService')`, import again, stop the client service, run `Invoke-SctDeviceCheck` with no `-Repair` | the service is repaired; `device.log` says `Ran`. Set the line back to `@()` afterwards |
| B7 Export | `Export-SctDeviceScript -Target ConfigMgrRunScript -Repair ClientService -OutputPath C:\SCCM-Toolkit-v14\out` then run the written `.ps1` | one summary line; exit code 0 |
| B8 Gather | copy two results files into one folder, `Export-SctDeviceReport -Path <folder> -OutputPath C:\SCCM-Toolkit-v14\devices` | `devices.html` opens and lists both |

Keep: `device.log`, and `results.json` after B3 and B5.

## C. Removal, last, on the client VM only

```powershell
Invoke-SctDeviceCheck -Repair RemoveClient -WhatIf
Invoke-SctDeviceCheck -Repair RemoveClient
Invoke-SctDeviceCheck | Where-Object Id -eq 'SCT.DEV.017' | Format-List Status, Summary
Invoke-SctDeviceCheck -Repair RemoveClientFolders, RemoveClientRegistry, RemoveClientCertificates -WhatIf
Invoke-SctDeviceCheck -Repair RemoveClientFolders, RemoveClientRegistry, RemoveClientCertificates
Invoke-SctDeviceCheck | Format-Table Id, Status, Summary -Wrap
```

What to look for: how long the uninstall takes and whether the step waits long enough (unproven); what
SCT.DEV.017 lists as left over after the supported uninstall (this tells us whether the leftover list is right);
after the clean-up, SCT.DEV.017 should be Pass and the client checks Skipped.

Keep: `device.log`, `results.json` after each of the three real runs, and `C:\Windows\ccmsetup\logs\ccmsetup.log`
copied BEFORE the folder clean-up.

## D. Clean up the lab machines

```powershell
Remove-Item 'C:\SCCM-Toolkit-v14' -Recurse -Force
Remove-Item 'C:\ProgramData\SccmToolkit' -Recurse -Force
```
