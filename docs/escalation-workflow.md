# Escalation workflow

| Level | Who | When to escalate | What to attach |
|---|---|---|---|
| L1 | Support engineer | Known issue with a KB article | KB link, steps done |
| L2 | Senior TechOps | No KB match, data fix needed, upgrade failure | Health report, error text, SQL error number, timestamps |
| Hosting partner | Partner NOC (per contract) | Server down, disk, firewall/network, backup infrastructure | KB-006 checklist results, server name, time window, impact |
| Development | Product team | Reproducible defect | Ticket template filled in (below), steps to reproduce on a test copy |

## Rules
- Severity 1 (posting/payroll down for all users): call and log the ticket; update the customer every 60 minutes.
- Never send passwords or customer data by email or ticket comments.
- Every action on a customer database (KILL, data fix, index change) needs written approval in the ticket first.
