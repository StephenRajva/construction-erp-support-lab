# KB-005: Job cost inquiry or report became slow after an upgrade or data import

**Category:** Performance

## Diagnose
1. `hc_02_long_running.sql` while the user runs the report.
2. `hc_03_index_fragmentation.sql` - indexes over 30% fragmented (100+ pages).
3. `hc_04_missing_indexes.sql` - optimizer suggestions (treat as hints, not instructions).

## Resolve
- Update statistics: `UPDATE STATISTICS dbo.JobCostDetail WITH FULLSCAN;` (large imports leave statistics stale).
- Rebuild/reorganize fragmented indexes in a maintenance window.
- Do not create indexes from missing-index suggestions on a customer system yourself; send them to development with the query and the suggestion.
