# University Teaching Workload & Database Optimization

[![PostgreSQL smoke test](https://github.com/Ighorreis97/university-workload-database/actions/workflows/postgres-smoke.yml/badge.svg)](https://github.com/Ighorreis97/university-workload-database/actions/workflows/postgres-smoke.yml)

[Engineering portfolio](https://github.com/Ighorreis97) · PostgreSQL · database design · optimization

A PostgreSQL database for university course planning, teaching workload allocation, and analytical reporting. Developed collaboratively for IV1351 — Data Storage Paradigms at KTH Royal Institute of Technology.

The project moves from a conceptual model to an implemented relational database, then evaluates the performance of analytical queries using a synthetic workload of one million additional teaching allocations.

**Project status:** Tasks 1 and 2 documented; Task 3 pending. This is a separate portfolio copy of ongoing group coursework.

**Technologies:** PostgreSQL · SQL · PL/pgSQL · pgAdmin 4 · Astah · Git

## Project highlights

- 14-table relational schema with primary and foreign keys, composite keys, check constraints and a configurable allocation-limit trigger.
- Versioned course layouts and salary history to preserve historical information.
- Analytical reports for planned hours, allocated hours, individual workloads and workload discrepancies.
- Synthetic scalability testing: 12,500 teachers, 50,000 course instances, 250,000 planned activities and 1,000,000 additional allocation rows.
- Query execution analysis with `EXPLAIN ANALYZE`, targeted indexes and materialized views.
- Up to **37.9× faster query execution** in the group's reported benchmark.

## Performance results

![Query execution times before and after optimization](docs/query-performance.svg)

Reported query times from the group's Task 2 report, visualized on a logarithmic scale. The full measurements and methods are also available in the [browser-readable technical report](docs/task-2-report.md).

The group measured the following query execution times before and after optimization on the large synthetic dataset. These are historical project measurements, not guaranteed performance on another machine.

| Analytical query | Before (ms) | After (ms) | Speedup | Technique |
| --- | ---: | ---: | ---: | --- |
| Planned hours per course instance | 1,033 | 75 | 13.8× | Materialized view |
| Allocated hours per teacher and instance | 2,731 | 192 | 14.2× | Materialized view |
| Individual teacher workload | 4.3 | 1.6 | 2.7× | Teacher-name index |
| Teachers exceeding an instance threshold | 417 | 11 | 37.9× | Materialized view and index |
| Planned versus allocated hours mismatch | 370 | 33 | 11.2× | Materialized view |

Four expensive reporting queries were materialized; the already inexpensive individual-teacher query was optimized with an index instead. An experiment also showed that the query planner may prefer a sequential scan to an index when a large share of a table must be read.

Materialized views trade freshness and storage for faster reads. In the reported experiment, a view remained stale after two new allocations were inserted and returned the updated result only after `REFRESH MATERIALIZED VIEW`. The refresh took approximately 2.4 seconds.

## Database architecture

![Logical and physical database model in crow's-foot notation](Task1/model_screenshot.png)

The database separates stable course identity from dated course layouts. Course instances reference a particular layout version. Planned activities describe the workload; employee allocations assign portions of that workload to teachers. Employees, departments, job titles, skills, addresses and salary history form the supporting data model.

```mermaid
flowchart LR
    C[Course] --> L[Versioned course layout]
    L --> I[Course instance]
    I --> P[Planned activity]
    T[Teaching activity] --> P
    P --> A[Employee activity allocation]
    E[Employee] --> A
    D[Department] --> E
    E --> S[Salary history]
    A --> R[Analytical reports]
    P --> R
```

This simplified diagram shows the main data flow and relationships; the full physical model above includes all tables and constraints.

### Design decisions

- Natural keys are used where stable identifiers exist; surrogate keys are used where they simplify references to versioned entities.
- Composite keys represent dependent records and associations.
- A deferrable foreign key handles the circular relationship between a department and its manager.
- The allocation trigger reads a configurable limit from the database, rather than relying on application code.
- The design follows normalization principles, with an explicit practical exception for the postal-code/city dependency in the address table.
- In Task 1, examination and administration hours are derived; Task 2 calculates and inserts these as planned-activity records to support allocation to teachers.

## Analytical reporting

| Report | Purpose |
| --- | --- |
| Planned hours | Calculate weighted teaching hours per course instance and activity type. |
| Allocated hours | Show weighted hours assigned to each teacher per instance. |
| Individual workload | Retrieve the teaching assignments of a selected teacher. |
| Instance threshold | Identify teachers allocated to more than a selected number of instances in a period. |
| Workload mismatch | Flag instances where allocated and planned hours differ by more than 15%. |

The mismatch query aggregates planned hours and allocated hours independently before joining their totals. Joining the two one-to-many relationships before aggregating can multiply rows and inflate both totals. This is demonstrated in the advanced SQL experiments.

## Repository structure

```text
Task1/
  physical_model.asta       # Editable Astah model
  model_screenshot.png      # Physical model diagram
  create_database.sql       # PostgreSQL schema and allocation trigger
  insert_data.sql            # Initial demonstration dataset
Task2/
  create_database.sql       # Same schema as Task 1
  insert_data_2.sql          # Extended demonstration dataset
  query1.sql                # Planned hours per instance
  query2.sql                # Allocated hours per teacher and instance
  query3.sql                # Individual teacher workload
  query4.sql                # Teachers exceeding an instance threshold
  step_1_adv.sql            # Large synthetic dataset generation
  step_2_adv.sql            # Workload mismatch and incorrect-join comparison
  step_3_adv.sql            # Query plans, indexes, materialized views and refresh experiments
Task3/
  README.md                 # Reserved for the future optional task
docs/
  benchmarks.csv            # Reported timings in machine-readable form
  provenance.md             # Scope and publication notes
```

## Quick smoke test (Docker)

```bash
bash scripts/smoke-test.sh
```

This post-coursework, AI-assisted portfolio-maintenance script starts a disposable PostgreSQL 16 container without exposing a network port, loads the original Task 2 schema and sample data, checks the table count, allocation-limit setting and negative-value constraint, and executes the four original reporting queries. The container is removed at exit. [GitHub Actions](https://github.com/Ighorreis97/university-workload-database/actions) runs the same check. This smoke test is not a full verification of every constraint, analytical result or historical performance benchmark.

## Reproducing the experiments

Use a new, disposable PostgreSQL database. The schema scripts contain `DROP TABLE ... CASCADE`, and the advanced scripts modify the dataset and create database objects. Do not execute them on a production database.

1. Run `Task2/create_database.sql`.
2. Run `Task2/insert_data_2.sql`.
3. Run the four query scripts and inspect the outputs using pgAdmin or another SQL client.
4. For scalability testing, run `Task2/step_1_adv.sql` once on the seeded database. It temporarily disables the allocation-limit trigger during bulk insertion and re-enables it afterward. The generated data should be independently checked against the limit if reusing the generator.
5. Run the mismatch experiments in `Task2/step_2_adv.sql` and the individual benchmark sections in `Task2/step_3_adv.sql` in their documented order.

The original query scripts use 2025 and example teacher names as fixed test parameters. Adjust those values to explore different data. Benchmark results depend on the machine, PostgreSQL configuration, cache and dataset distribution.

## Task 3 — future extension

The optional third task has not been added yet. See [Task3/README.md](Task3/README.md). Tasks 1 and 2 can be explored independently.

The timing data are also available as [CSV](docs/benchmarks.csv). See [provenance and scope](docs/provenance.md) for what was preserved and what remains unverified.

## Further technical report notes

- [Task 1 — Database design and engineering decisions](docs/task-1-report.md)
- [Task 2 — Analytical SQL and performance experiments](docs/task-2-report.md)

## Academic context and contributors

This was a collaborative project completed for IV1351 — Data Storage Paradigms at KTH Royal Institute of Technology in 2026.

Original project team: Elaheh Farhadi, Ighor Halmenschlager Reis and Raghav Vijay. The reports describe the work as a group contribution; individual ownership of specific components is not asserted here.

This portfolio README is separate from the original assessed submission. Publish source files and model assets only when permitted by the course and all contributors. Do not include private contact information or restricted teaching materials.
