-- Indexes over 30% fragmented with at least 100 pages (small indexes are not worth rebuilding)
SELECT  OBJECT_NAME(s.object_id) AS table_name, i.name AS index_name,
        CAST(s.avg_fragmentation_in_percent AS DECIMAL(5,1)) AS fragmentation_pct,
        s.page_count,
        CASE WHEN s.avg_fragmentation_in_percent > 30 THEN 'REBUILD' ELSE 'REORGANIZE' END AS suggested_action
FROM sys.dm_db_index_physical_stats(DB_ID(), NULL, NULL, NULL, 'LIMITED') s
JOIN sys.indexes i ON i.object_id = s.object_id AND i.index_id = s.index_id
WHERE s.avg_fragmentation_in_percent > 30 AND s.page_count >= 100 AND i.name IS NOT NULL;
