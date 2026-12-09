# KB-002: Upgrade stopped part-way / "database version does not match application version"

**Category:** Upgrades and migrations

## Symptoms
After an upgrade the client refuses to open, or reports a version mismatch; the upgrade log ends with an error.

## Diagnose
1. `python -m erplab.runner status` - which versions are applied and which are PENDING.
2. Check for **checksum drift**: a script edited after it was applied means the database and the script no longer match.
3. Read the upgrade log for the failing statement and SQL error number.

## Resolve
- Each version runs in its own transaction, so a failed version is rolled back completely and the earlier versions stay applied. Fix the cause (space, permissions, blocking) and run `migrate` again: applied versions are skipped.
- Version scripts are written to be re-runnable (guards such as `IF COL_LENGTH(...) IS NULL`).
- If the database is in an unknown state, restore the pre-upgrade backup (see docs/upgrade-runbook.md) and repeat.

## Prevent
Always take and verify a full backup, check free space and blocking before starting (runbook pre-checks).
