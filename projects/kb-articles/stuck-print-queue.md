# Windows print queue stuck

**Applies to:** Windows 10/11 · **Category:** Printer · **Typical fix time:** 5 minutes

## Symptoms
- Documents sit in the queue with status **Error** or **Printing** and never print.
- Cancelling the job does nothing; new jobs queue behind it.

## Resolution
1. **Restart the printer** and confirm it shows Ready and has paper and toner.
2. **Clear the spooler** (elevated PowerShell):
   ```powershell
   Stop-Service -Name Spooler -Force
   Remove-Item -Path "$env:SystemRoot\System32\spool\PRINTERS\*" -Force
   Start-Service -Name Spooler
   ```
3. Print a test page from **Settings → Bluetooth & devices → Printers & scanners → (printer) → Print a test page**.
4. If it still fails, remove the printer and add it again, which reinstalls the driver.

## Escalate to Desktop Support if
- The spooler service stops again by itself (often a corrupt driver; needs driver cleanup).
- Every user on the same printer is affected (check the print server instead of the PC).
