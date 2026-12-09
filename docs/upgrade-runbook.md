# Upgrade runbook (customer database)

## 1. Pre-checks (day before)
- [ ] Customer approval and maintenance window confirmed in the ticket
- [ ] Current version: `python -m erplab.runner status`
- [ ] Health report clean: `python -m erplab.runner health` (no blocking, log < 70%, files < 85%, no integrity findings - or findings acknowledged by the customer)
- [ ] Free disk space >= 2x database size for backup + upgrade growth
- [ ] Client machines / app server versions listed for the client update

## 2. Backup (start of window)
```sql
BACKUP DATABASE ConstructERP TO DISK = N'D:\Backup\ConstructERP_preR2.bak' WITH COPY_ONLY, CHECKSUM, COMPRESSION, STATS = 10;
RESTORE VERIFYONLY FROM DISK = N'D:\Backup\ConstructERP_preR2.bak' WITH CHECKSUM;
```
`COPY_ONLY` so the customer's backup chain is not disturbed.

## 3. Apply
- Ask users to log out; confirm with `sys.dm_exec_sessions` that no application sessions remain.
- `python -m erplab.runner migrate` - each version in its own transaction, recorded in `dbo.SchemaVersion`.

## 4. Verify
- `status` shows every version applied, no checksum drift.
- Health report clean; spot-check `dbo.vw_JobCostSummary` totals against the pre-upgrade report.
- One key user logs in and posts a test batch.

## 5. Rollback (if verification fails)
Restore the pre-upgrade backup `WITH REPLACE`, re-map users (KB-003), record what failed, escalate to development.
