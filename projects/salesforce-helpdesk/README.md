# Salesforce IT Help Desk App (Salesforce DX)

A declarative (no-code) ticketing app for an internal IT help desk, built with point-and-click tools and stored as Salesforce DX source so it can be version-controlled and deployed to any org.

## What's in it

| Component | Purpose |
|---|---|
| **Ticket__c** custom object | Auto-numbered tickets (`TKT-0001`), history tracking on key fields, private sharing |
| **Fields** | Priority, Status, Category, Requester (User lookup), Description, Resolution Notes, SLA Due, Resolved At, Escalated |
| **Formula fields** | `Is_Overdue__c` (open and past SLA), `Resolution_Hours__c` |
| **Record-triggered Flow** `Ticket_SLA_and_Escalation` | Before-save flow: sets **SLA Due** from priority (Critical 4h / High 8h / Medium 24h / Low 72h), sets **Escalated** on Critical tickets, stamps **Resolved At** the first time a ticket is Resolved or Closed |
| **Validation rules** | Resolution notes required to resolve or close; category required before work starts |
| **List views** | All Tickets, Overdue Tickets, Escalated - Open |
| **Permission set** `Help_Desk_Agent` | Least privilege: create, read, edit (no delete); automation-owned fields are read-only |

## Why it's built this way

- **Before-save flow, not after-save:** it only updates fields on the triggering record, so before-save is faster and uses no extra DML.
- **Permission set, not profile:** follows the current Salesforce model of minimal profiles plus permission sets.
- **Automation owns the SLA fields:** agents can read them but not edit them, so SLA reporting can be trusted.
- **Validation rules feed the knowledge base:** a ticket can't be closed without notes on the fix.

## Deploy it to a free Developer Edition org

```bash
npm install --global @salesforce/cli
sf org login web --alias helpdesk
sf project deploy start --source-dir force-app --target-org helpdesk
sf org assign permset --name Help_Desk_Agent --target-org helpdesk
```

Then in Setup, create a custom tab for **Tickets** (Setup → Tabs → New) and add it to an app.

## Try it

1. Create a ticket with Priority = **Critical**. SLA Due is set 4 hours out and Escalated is checked.
2. Change Status to **In Progress** without a category: the validation rule blocks it.
3. Set Status to **Resolved** without notes: blocked. Add notes: Resolved At is stamped and Resolution Hours calculates.
