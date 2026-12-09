# KB-001: AP batch posting hangs or times out

**Applies to:** ERP on SQL Server, client/server or hosted  **Category:** Performance / locking

## Symptoms
- Users report "the screen freezes" when posting an AP or payroll batch; after 30+ seconds the client shows a timeout.
- Other users posting at the same time are unaffected, or everyone is stuck behind one user.

## Cause
Another session holds locks on the rows being posted (often an open transaction from a report, a crashed client, or a long import), so the posting session waits on an `LCK_M_*` wait type.

## Diagnose (read-only)
1. Run `sql/healthchecks/hc_01_blocking.sql`. Note `blocking_session` and `wait_type`.
2. Find who owns the blocker: `SELECT session_id, login_name, host_name, program_name, last_request_end_time FROM sys.dm_exec_sessions WHERE session_id = <blocking_session>;`
3. Check whether the blocker is still active (`sys.dm_exec_requests`) or idle with an open transaction (`open_transaction_count` in `sys.dm_exec_sessions`).

## Resolve
- Ask the owning user to finish or close their screen/report first.
- If the session is orphaned (client crashed) and the customer approves, end it: `KILL <session_id>;` - the open transaction rolls back. **Never kill a session without the customer's approval**, and record it in the ticket.
- If it recurs, capture the blocking query and escalate to development with the evidence (ticket template, section "Evidence").

## Verify
Re-run hc_01: no rows. Ask the user to post the batch again.
