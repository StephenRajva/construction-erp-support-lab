# KB-003: "Login failed for user" (error 18456) after moving or restoring the database

**Category:** Security / migration

## Symptoms
After restoring the company database to a new server (hosting move, test refresh), users get error 18456 although their accounts exist.

## Cause
SQL logins are server-level; database users are mapped by SID. A restored database brings its users but the new server's logins have different SIDs, leaving **orphaned users**.

## Diagnose
Run `sql/healthchecks/hc_07_orphaned_users.sql`.

## Resolve
For each orphaned user, re-map it to the login of the same name:
```sql
ALTER USER [erp_app] WITH LOGIN = [erp_app];
```
If the login does not exist on the new server, create it first (password from the customer's secure channel - never by email or ticket comment).

## Verify
hc_07 returns no rows; user can log in.
