# User locked out of Active Directory

**Applies to:** domain accounts · **Category:** Account Access · **Typical fix time:** 5 minutes (15+ if it keeps relocking)

## Symptoms
- "The referenced account is currently locked out" at sign-in.
- Account locks again shortly after being unlocked.

## Verify identity first
Confirm the caller's identity using the approved verification process **before** unlocking or resetting anything. Never unlock based on an email request alone.

## Resolution
1. In **Active Directory Users and Computers**, open the user → **Account** tab → check **Unlock account**. Or in PowerShell: `Unlock-ADAccount -Identity <username>`.
2. If the user also forgot the password, reset it and check **User must change password at next logon**.
3. Ask the user to sign in now while you're on the call.

## If it locks again within minutes
Something is still trying an old password. Common culprits:
- Phone or tablet email app with the old password
- Mapped drives or saved credentials in **Credential Manager**
- A disconnected Remote Desktop session still signed in somewhere
- Scheduled tasks or services running as the user

Use `Get-ADUser <username> -Properties LockedOut, BadLogonCount, LastBadPasswordAttempt` and the domain controller security log (Event ID **4740**) to find the source computer.

## Escalate to Systems team if
The lockout source is a server or service account, or more than one account is affected (possible password-spray attempt; also notify Security).
