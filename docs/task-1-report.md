# Database design — technical report notes

Portfolio summary of the original Task 1 group report (8 pages), IV1351, KTH. See the [schema](../Task1/create_database.sql) and [physical model](../Task1/model_screenshot.png).

## Design and verification

The group developed a fourteen-table relational model for university teaching workload. The design represents courses, dated layouts, instances, planned activities, teaching activity factors, people, addresses, employees, departments, job titles, salary history, skills, allocations and configurable constants.

The report describes mapping entities and relationships to tables, choosing cardinalities and keys, checking normalization and running PostgreSQL queries against sample data.

## Engineering decisions

- Stable course identity is separated from versioned layouts. Instances reference the layout that applied to them.
- Salary records retain effective dates rather than overwriting old values.
- Natural keys are used where stable identifiers exist; surrogate keys simplify references to versioned entities.
- A configurable maximum allocation count is enforced by a database trigger; valid academic periods are constrained.
- In the Task 1 design, examination and administration hours are derived instead of duplicated.
- The report identifies an intentional normalization exception: postal code determines city in the address table.

Versioning preserves historical reporting at the cost of more rows and more complex temporal queries. Database-level configuration gives multiple clients a consistent rule, at the cost of additional database logic.

## Scope

These are group report findings, not new independent results. Original assessed PDFs, declarations and contact details are excluded. Publication of group source material requires the relevant permissions.
