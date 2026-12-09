-- Files above 85% full or transaction log above 70% used (error 9002 "log full" stops all posting)
SELECT  f.name AS file_name, f.type_desc,
        CAST(f.size / 128.0 AS DECIMAL(10,1)) AS size_mb,
        CAST(FILEPROPERTY(f.name, 'SpaceUsed') / 128.0 AS DECIMAL(10,1)) AS used_mb,
        CAST(100.0 * FILEPROPERTY(f.name, 'SpaceUsed') / NULLIF(f.size, 0) AS DECIMAL(5,1)) AS used_pct
FROM sys.database_files f
WHERE 100.0 * FILEPROPERTY(f.name, 'SpaceUsed') / NULLIF(f.size, 0) > 85
UNION ALL
SELECT 'transaction log', 'LOG (dm_db_log_space_usage)',
       CAST(total_log_size_in_bytes / 1048576.0 AS DECIMAL(10,1)),
       CAST(used_log_space_in_bytes / 1048576.0 AS DECIMAL(10,1)),
       CAST(used_log_space_in_percent AS DECIMAL(5,1))
FROM sys.dm_db_log_space_usage
WHERE used_log_space_in_percent > 70;
