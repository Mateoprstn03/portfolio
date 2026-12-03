# Windows Patch Compliance Audit (PowerShell)

A read-only audit script that checks each Windows machine for:

- OS name and build
- the most recent installed update and how many days ago it was installed
- whether a reboot is pending
- a status of **Compliant**, **Reboot Required**, **Non-Compliant** (no update within the patch window) or **Unreachable**

Results are exported to CSV and summarized on screen.

## Run it

```powershell
# Local machine, 30-day patch window
.\Invoke-PatchAudit.ps1

# A list of machines (one per line), 14-day window, custom report path
.\Invoke-PatchAudit.ps1 -ComputerListPath .\computers.txt -MaxDaysSincePatch 14 -OutputPath .\report.csv -Verbose
```

Remote machines are queried with `Invoke-Command`, so PowerShell Remoting (WinRM) must be enabled and your account needs admin rights on the targets. Run `Get-Help .\Invoke-PatchAudit.ps1 -Full` for all options.

## Design notes

- **Read-only.** It never installs, removes or reboots anything, so it is safe to run against production endpoints.
- **One bad host doesn't stop the run.** Unreachable machines are recorded with their error message.
- **Two pending-reboot signals** are checked (Component Based Servicing and Windows Update registry keys).
