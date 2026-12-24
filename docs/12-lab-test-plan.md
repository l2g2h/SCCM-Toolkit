# Lab test plan

Copy-and-paste steps for proving the toolkit on a throwaway lab (a site server VM and a client VM) before the
lab is discarded. Each step says what to keep. Nothing here has been run yet; the point of the plan is to find
out what does not work.

Keep every output file out of this repository: results name servers, accounts and the site code.

## The short way: complete scripts to paste

`tools/Invoke-SctLabRun.ps1` runs every read-only piece and packs the result into one zip. It runs no repair and
changes nothing. A step that fails is listed in `steps.txt` inside the zip and the run goes on. Sections A to C
below stay as the long form and for the repair tests, which are done by hand.

Each block below is complete: paste the whole block, nothing else is needed. All three work in Windows PowerShell
5.1 and in PowerShell 7, opened as administrator. Each is one statement (`& { ... }`), so press Enter once more if
the prompt still shows `>>` after pasting. Pick ONE of the two ways:

| Way | Where you paste | The VMs need internet |
|---|---|---|
| 1. From the Hyper-V host, both VMs in one go | the Hyper-V host | No (the host downloads the toolkit and copies it in) |
| 2. Inside each VM | the site server VM, then the client VM | Yes |

What a run writes: the toolkit folder `C:\SCCM-Toolkit-v20` in the VM (with its `Output` folder), on a client also
the toolkit's own results under `C:\ProgramData\SccmToolkit\Device`, and one zip. Section D removes them.

The zips name servers, accounts and software: hand them over privately, never GitHub, then delete them.
Not yet run on a real machine.

### Way 1: from the Hyper-V host (PowerShell Direct)

Change the two VM names on the first lines to yours. You are asked once for an account that is an administrator in
both VMs and a full administrator of the site. Results land in `sccm-lab-results\<time>` under your user profile:
the two zips, each unpacked into a folder of its own, and `host-run.txt`.

```powershell
& {
    $siteServerVm = 'SITE-SERVER-VM'     # the Hyper-V name of the site server VM
    $clientVm     = 'CLIENT-VM'          # the Hyper-V name of a VM with the Configuration Manager client
    $v = 'SCCM-Toolkit-v20'
    $ErrorActionPreference = 'Stop'
    $ProgressPreference = 'SilentlyContinue'
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    if (-not ([Security.Principal.WindowsPrincipal] $identity).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
        throw 'Open PowerShell as administrator and paste again.'
    }
    $cred = Get-Credential -Message 'An administrator in both VMs that is also a full administrator of the site'
    $resultRoot = Join-Path $HOME ('sccm-lab-results\' + (Get-Date -Format 'yyyyMMdd-HHmm'))
    [void](New-Item -ItemType Directory -Path $resultRoot -Force)
    $log = New-Object System.Collections.Generic.List[string]
    $say = { param($text) Write-Host $text; $log.Add([string] $text) }

    & $say '[1/4] Download the toolkit to this computer'
    $zip = Join-Path $env:TEMP "$v.zip"
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    Invoke-WebRequest -UseBasicParsing -Uri 'https://github.com/l2g2h/SCCM-Toolkit/archive/refs/heads/main.zip' -OutFile $zip

    $number = 1
    foreach ($target in @(@{ VM = $siteServerVm; Role = 'SiteServer' }, @{ VM = $clientVm; Role = 'Client' })) {
        $number++
        $role = $target.Role
        & $say ''
        & $say "[$number/4] $($target.VM), role $role (the site server part can take several minutes)"
        $session = $null
        try {
            $session = New-PSSession -VMName $target.VM -Credential $cred
            $there = Invoke-Command -Session $session -ArgumentList $v -ScriptBlock { param($v) Test-Path -LiteralPath "C:\$v" }
            if ($there) {
                & $say "  C:\$v is already in the VM: used as it is, not replaced."
            }
            else {
                Copy-Item -Path $zip -Destination "C:\Windows\Temp\$v.zip" -ToSession $session
                Invoke-Command -Session $session -ArgumentList $v -ScriptBlock {
                    param($v)
                    $ProgressPreference = 'SilentlyContinue'
                    Expand-Archive -LiteralPath "C:\Windows\Temp\$v.zip" -DestinationPath "C:\Windows\Temp\$v-unpack" -Force
                    Move-Item -LiteralPath "C:\Windows\Temp\$v-unpack\SCCM-Toolkit-main" -Destination "C:\$v"
                    Remove-Item -LiteralPath "C:\Windows\Temp\$v.zip", "C:\Windows\Temp\$v-unpack" -Recurse -Force
                }
            }
            $answer = Invoke-Command -Session $session -ArgumentList $v, $role -ScriptBlock {
                param($v, $role)
                try { Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass -Force } catch { }
                $outFolder = "C:\$v-out"
                [void](New-Item -ItemType Directory -Path $outFolder -Force)
                $all = @(& "C:\$v\tools\Invoke-SctLabRun.ps1" -Role $role -ZipFolder $outFolder)
                $last = $all[-1]
                [pscustomobject]@{
                    Zip       = [string] $last.Zip
                    StepLines = @($last.Steps | ForEach-Object { '{0} | {1} | {2}' -f $_.Step, $_.Result, $_.Detail })
                }
            }
            foreach ($line in $answer.StepLines) { & $say "    $line" }
            if (-not $answer.Zip) { throw 'No zip was written in the VM.' }
            Copy-Item -FromSession $session -Path $answer.Zip -Destination $resultRoot
            Expand-Archive -LiteralPath (Join-Path $resultRoot (Split-Path -Leaf $answer.Zip)) -DestinationPath (Join-Path $resultRoot $role) -Force
            Invoke-Command -Session $session -ArgumentList $answer.Zip -ScriptBlock { param($file) Remove-Item -LiteralPath $file -Force }
            & $say "  Copied out and unpacked to $(Join-Path $resultRoot $role); the zip inside the VM is deleted."
        }
        catch {
            & $say "  FAILED: $($_.Exception.Message)"
        }
        finally {
            if ($session) { Remove-PSSession $session }
        }
    }

    & $say ''
    & $say '[4/4] Clean up on this computer'
    Remove-Item -LiteralPath $zip -Force
    Set-Content -Path (Join-Path $resultRoot 'host-run.txt') -Value $log -Encoding UTF8
    Write-Host "Results: $resultRoot"
}
```

### Way 2: inside each VM

On the SITE SERVER VM:

```powershell
& {
    $role = 'SiteServer'
    $v = 'SCCM-Toolkit-v20'
    $ErrorActionPreference = 'Stop'
    $ProgressPreference = 'SilentlyContinue'
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    if (-not ([Security.Principal.WindowsPrincipal] $identity).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
        throw 'Open PowerShell as administrator and paste again.'
    }
    try { Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass -Force } catch { }
    if (Test-Path -LiteralPath "C:\$v") {
        Write-Host "C:\$v is already here: used as it is, not replaced."
    }
    else {
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        $zip = "$env:TEMP\$v.zip"
        Invoke-WebRequest -UseBasicParsing -Uri 'https://github.com/l2g2h/SCCM-Toolkit/archive/refs/heads/main.zip' -OutFile $zip
        Expand-Archive -LiteralPath $zip -DestinationPath "$env:TEMP\$v-unpack" -Force
        Move-Item -LiteralPath "$env:TEMP\$v-unpack\SCCM-Toolkit-main" -Destination "C:\$v"
        Remove-Item -LiteralPath $zip, "$env:TEMP\$v-unpack" -Recurse -Force
    }
    & "C:\$v\tools\Invoke-SctLabRun.ps1" -Role $role | Out-Null
}
```

On the CLIENT VM (the same script; only the first line differs):

```powershell
& {
    $role = 'Client'
    $v = 'SCCM-Toolkit-v20'
    $ErrorActionPreference = 'Stop'
    $ProgressPreference = 'SilentlyContinue'
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    if (-not ([Security.Principal.WindowsPrincipal] $identity).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
        throw 'Open PowerShell as administrator and paste again.'
    }
    try { Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass -Force } catch { }
    if (Test-Path -LiteralPath "C:\$v") {
        Write-Host "C:\$v is already here: used as it is, not replaced."
    }
    else {
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        $zip = "$env:TEMP\$v.zip"
        Invoke-WebRequest -UseBasicParsing -Uri 'https://github.com/l2g2h/SCCM-Toolkit/archive/refs/heads/main.zip' -OutFile $zip
        Expand-Archive -LiteralPath $zip -DestinationPath "$env:TEMP\$v-unpack" -Force
        Move-Item -LiteralPath "$env:TEMP\$v-unpack\SCCM-Toolkit-main" -Destination "C:\$v"
        Remove-Item -LiteralPath $zip, "$env:TEMP\$v-unpack" -Recurse -Force
    }
    & "C:\$v\tools\Invoke-SctLabRun.ps1" -Role $role | Out-Null
}
```

Each prints the path of a zip on the desktop (`sccm-toolkit-lab-siteserver-<time>.zip`,
`sccm-toolkit-lab-client-<time>.zip`). After handing the two zips over, delete them:
`Remove-Item "$env:USERPROFILE\Desktop\sccm-toolkit-lab-*.zip"`.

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
Remove-Item 'C:\SCCM-Toolkit-v14', 'C:\SCCM-Toolkit-v20', 'C:\SCCM-Toolkit-v20-out' -Recurse -Force -ErrorAction SilentlyContinue
Remove-Item 'C:\ProgramData\SccmToolkit' -Recurse -Force
```
