-- Sessions currently blocked by another session (users see "the screen hangs" while posting a batch)
SELECT  r.session_id            AS blocked_session,
        r.blocking_session_id   AS blocking_session,
        r.wait_type,
        r.wait_time / 1000.0    AS wait_seconds,
        DB_NAME(r.database_id)  AS database_name,
        SUBSTRING(t.text, 1, 200) AS blocked_sql
FROM sys.dm_exec_requests r
CROSS APPLY sys.dm_exec_sql_text(r.sql_handle) t
WHERE r.blocking_session_id <> 0;
