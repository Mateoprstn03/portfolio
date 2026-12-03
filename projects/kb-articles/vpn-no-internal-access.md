# VPN connects but internal sites won't load

**Applies to:** Windows 10/11 laptops on the corporate VPN · **Category:** Network · **Typical fix time:** 10 minutes

## Symptoms
- VPN client shows **Connected**, but intranet sites and file shares time out.
- Public websites may or may not load.

## Quick checks
1. Is the user on a hotel, airport or other captive-portal Wi-Fi? Have them open any public site first and accept the portal terms, then reconnect the VPN.
2. Does `ping <internal file server>` fail but `ping <its IP address>` work? Then it's DNS (go to step 2 below).

## Resolution
1. **Reconnect cleanly.** Disconnect the VPN, wait 10 seconds, reconnect.
2. **Flush DNS.** In an elevated Command Prompt run `ipconfig /flushdns`, then `ipconfig /all` and confirm the VPN adapter lists the corporate DNS servers.
3. **Check for an IP conflict.** If the home network uses the same range as the corporate network (often `192.168.1.x` or `10.0.0.x`), traffic goes to the home router. Have the user restart their router or connect to a phone hotspot to confirm.
4. **Reset the network stack** (last resort, needs a reboot): `netsh winsock reset` then `netsh int ip reset`.

## Escalate to Network team if
- Several users report the same problem at the same time (possible VPN concentrator issue).
- `ipconfig /all` shows no DNS servers on the VPN adapter after a reconnect.

Include in the escalation: user, location, VPN client version, output of `ipconfig /all`, and steps already tried.
