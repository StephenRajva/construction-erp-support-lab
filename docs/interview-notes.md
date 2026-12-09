# Interview notes (for the author)

**Pitch:** A small construction-ERP database on SQL Server with what a TechOps engineer actually uses: versioned upgrade scripts with a version table, read-only health checks built on DMVs, six knowledge-base articles, an upgrade runbook and an escalation workflow. CI runs it all against a real SQL Server 2022 container.

**Know cold**
- What each DMV shows: `sys.dm_exec_requests` (blocking_session_id, wait_type), `sys.dm_exec_sessions`, `sys.dm_db_index_physical_stats`, missing-index DMVs, `sys.dm_db_log_space_usage`.
- Blocking vs deadlock: blocking waits; a deadlock is a cycle SQL Server breaks by killing a victim (error 1205).
- Why each migration runs in its own transaction and why re-runnable guards matter.
- Orphaned users after restore, error 18456, `ALTER USER ... WITH LOGIN`.
- Log full 9002 and `log_reuse_wait_desc`; why not to shrink or switch recovery model without approval.
- Port 1433, SQL Browser UDP 1434 for named instances, `Test-NetConnection`.
- Customer-first rule: diagnose read-only, get approval before any change, write it in the ticket.

**Be honest about:** the ERP schema and data are a fictional, simplified model; this is a lab, not Viewpoint/Trimble software.
