-- Missing-index suggestions recorded by the optimizer since the last restart (review before creating any!)
SELECT TOP (10)
        OBJECT_NAME(d.object_id, d.database_id) AS table_name,
        d.equality_columns, d.inequality_columns, d.included_columns,
        s.user_seeks, CAST(s.avg_user_impact AS DECIMAL(5,1)) AS avg_impact_pct
FROM sys.dm_db_missing_index_details d
JOIN sys.dm_db_missing_index_groups g ON g.index_handle = d.index_handle
JOIN sys.dm_db_missing_index_group_stats s ON s.group_handle = g.index_group_handle
WHERE d.database_id = DB_ID()
ORDER BY s.user_seeks * s.avg_user_impact DESC;
