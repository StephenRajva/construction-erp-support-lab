-- Requests running longer than 30 seconds (excluding this check's own session)
SELECT  r.session_id, r.status, r.command,
        r.total_elapsed_time / 1000.0 AS elapsed_seconds,
        DB_NAME(r.database_id) AS database_name,
        SUBSTRING(t.text, 1, 200) AS sql_text
FROM sys.dm_exec_requests r
CROSS APPLY sys.dm_exec_sql_text(r.sql_handle) t
WHERE r.session_id <> @@SPID AND r.session_id > 50 AND r.total_elapsed_time > 30000;
