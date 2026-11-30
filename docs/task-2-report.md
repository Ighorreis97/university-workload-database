# Analytical SQL and performance — technical report notes

Portfolio summary of the original Task 2 group report (10 pages), IV1351, KTH.

## Analytical workloads

The project evaluates planned hours, allocated hours, individual teacher workload, teacher allocation thresholds and differences between planned and allocated work.

One important design observation is that joining independent one-to-many relationships before aggregating can multiply rows. The report demonstrates this with a seven-by-seven join that produces 49 intermediate rows and inflated totals. Aggregating each side separately avoids that fan-out.

## Performance experiments

The report identifies full-table scans and disk-spilling sorts as major costs for the large synthetic workload. It evaluates targeted indexes and materialized views using EXPLAIN ANALYZE.

| Query | Runs/day in assignment workload | Before (ms) | After (ms) |
| --- | ---: | ---: | ---: |
| Planned hours | 8 | 1,033 | 75 |
| Allocated hours | 12 | 2,731 | 192 |
| Individual teacher | 5 | 4.3 | 1.6 |
| Teachers over instance threshold | 20 | 417 | 11 |
| Workload mismatch | 3 | 370 | 33 |

Four heavy reporting queries use materialized views; the lightweight individual-teacher query uses a name index. The report also explains why an index on a widely selected allocation column was ignored by the optimizer.

The materialized-view refresh experiment demonstrates the freshness trade-off. After two allocations were inserted, the view remained stale until refreshed. The reported refresh cost was approximately 2.4 seconds.

See [benchmark CSV](benchmarks.csv) and [Task 2 scripts](../Task2/). These are historical group results, not independently repeated benchmarks. The original assessed report is not distributed here.
