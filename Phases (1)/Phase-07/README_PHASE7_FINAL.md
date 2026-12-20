# Group 9 — Phase 7 Submission Package

**Project:** Rehabilitation and Recovery Management System (RecoveryPath)  
**Target DBMS:** PostgreSQL 18  
**Database Tool:** pgAdmin 4  
**Group:** 9

## 1. Package Contents

The Phase 7 submission contains the following files:

- `Group9_Phase7_Final_queries.sql` — 24 SQL queries addressing questions relevant to the RecoveryPath domain.
- `Group9_Phase7_Final_views.sql` — Four views, including a counsellor-specific view and reporting views.
- `Group9_Phase7_Final_indexes.sql` — Two permanent indexes, real-table EXPLAIN tests, and separate large-data benchmark tests.
- `Bonus_Star_Schema_PostgreSQL18.sql` — Optional analytical star schema, maintained separately from the operational schema.
- `Evidence/` — Available screenshots and supporting execution evidence.

## 2. Compatibility and Relationship with Previous Phases

Phase 7 is designed for PostgreSQL 18 and pgAdmin 4 and builds on the operational database developed in Phases 1–6.

The SQL uses the existing RecoveryPath entities, relationships, attributes, and constraints. It does not replace the normalized operational schema.

The Phase 7 work includes:

- 24 domain-related SQL queries.
- Four views for access-specific and reporting purposes.
- Two permanent indexes based on the project's requirements.
- EXPLAIN tests to examine query execution plans before and after index creation.
- A separate optional star schema for analytical reporting.

## 3. Corrections and Improvements

The following corrections are included in the final Phase 7 SQL files:

1. **Q12:** Assignment periods use start-inclusive and end-exclusive date boundaries.
2. **Q17:** `session_id` is used as a deterministic tie-breaker for sessions occurring on the same date.
3. **Q19:** The Active Treatment stage and Recovery goal milestone are identified by their names rather than hard-coded lookup IDs.
4. **Q21 and Q22:** Relapse records are checked against the relevant Active Treatment period and the required 30-day condition.
5. **Q23:** The logged-in counsellor is identified using `SESSION_USER`. The query retrieves scheduled sessions from the current date through the next 30 days.
6. **Q24:** The query displays progress summaries only for programs assigned to the authenticated counsellor at some point in their assignment history.
7. **Counsellor view:** `v_counsellor_programs` uses `security_barrier = true` and filters records using `SESSION_USER`.
8. **Star schema:** The analytical star schema is provided separately and does not modify the operational database.

## 4. Execution Order in pgAdmin 4

Use PostgreSQL 18 and the project database `db_project`.

Before executing Phase 7, ensure that the Phase 6 schema and sample data have been successfully loaded.

Recommended execution order:

1. Execute `Group9_Phase7_Final_queries.sql`. Run individual queries separately in pgAdmin Query Tool to inspect their results.
2. Execute `Group9_Phase7_Final_views.sql`.
3. Test the views using statements such as `SELECT * FROM v_counsellor_programs;`.
4. Execute `Group9_Phase7_Final_indexes.sql` in the same Query Tool session. Follow the numbered steps in the SQL comments.
5. Review the available EXPLAIN outputs and screenshots in the Evidence folder.
6. Execute `Bonus_Star_Schema_PostgreSQL18.sql` separately if demonstrating the optional star-schema bonus.

**Important:** The index script creates temporary benchmark tables. Keep the same Query Tool session open while running the benchmark steps because temporary tables belong to that database session.

## 5. Index Performance Evaluation

Two permanent indexes are included in the final index script:

1. `idx_assignment_current_counsellor`  
   A partial index on `counsellor_assignment (counsellor_id, program_id)` for records where `end_date IS NULL`.

2. `idx_session_program_date`  
   A composite index on `counselling_session (program_id, session_date)`.

### Real-table tests

The script includes before-and-after EXPLAIN tests on the actual operational tables:

- `counsellor_assignment` — approximately 55 records.
- `counselling_session` — approximately 600 records.

These tests examine the effect of the indexes on the project's actual data. Because the tables are relatively small, PostgreSQL's query planner may choose sequential scans instead of index scans when it estimates that sequential access is more efficient.

The real-table tests are included in Part 1 of the index SQL script. Their execution plans should be interpreted according to the actual output produced by PostgreSQL.

### Large-data benchmark tests

The benchmark tests in Part 2 use separate temporary tables containing:

- `perf_session` — 300,000 generated session records.
- `perf_assignment` — 200,000 generated assignment records.

These temporary tables provide a larger dataset for examining query execution plans and comparing indexed and non-indexed queries.

**The benchmark tests are the primary index-performance evidence in this submission.** Four benchmark screenshots are included in the available evidence. The real-table tests remain documented in the SQL script, but their four corresponding screenshots are not included.

The benchmark tables are temporary and do not alter the actual RecoveryPath operational tables.

Execution plans and performance measurements should be interpreted using the actual PostgreSQL output. No fixed performance improvement is assumed, and no index usage is forced.

## 6. Index Evidence and Screenshot Scope

The available index evidence consists of four benchmark screenshots:

- Benchmark session query before index creation.
- Benchmark session query after index creation.
- Benchmark assignment query before index creation.
- Benchmark assignment query after index creation.

The four real-table EXPLAIN tests are present in Part 1 of `Group9_Phase7_Final_indexes.sql`. However, separate screenshots of those real-table tests are not included in the submitted evidence.

Consequently, the benchmark screenshots provide the main visual