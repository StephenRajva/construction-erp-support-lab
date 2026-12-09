# KB-004: Error 9002 - transaction log is full

**Category:** Storage

## Symptoms
All posting stops with "The transaction log for database is full due to 'LOG_BACKUP'".

## Diagnose
1. `sql/healthchecks/hc_05_space_and_log.sql` - log used %.
2. `SELECT name, recovery_model_desc, log_reuse_wait_desc FROM sys.databases WHERE name = DB_NAME();`

## Resolve (by `log_reuse_wait_desc`)
- `LOG_BACKUP`: the database is in FULL recovery and log backups are not running. Take a log backup now; then confirm the scheduled log-backup job exists and succeeds.
- `ACTIVE_TRANSACTION`: a long-running transaction - see KB-001 to find it.
- Disk full: add space or a log file on another drive (customer / hosting partner action).

Do **not** switch to SIMPLE recovery or shrink files without the customer's DBA approval: it breaks their point-in-time restore chain.
