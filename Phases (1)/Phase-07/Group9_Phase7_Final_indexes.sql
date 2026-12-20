-- =====================================================================
-- Phase 7: Indexes and EXPLAIN evidence
-- Rehabilitation and Recovery Management System
-- Group 9: Ayesha Iqbal and Urba Rashid        Target: PostgreSQL 18 in pgAdmin 4
--
-- Two indexes are tested, the two candidate indexes named in the requirements
-- document (section 5.5):
--   idx_assignment_current_counsellor  partial index on counsellor_assignment
--   idx_session_program_date           composite index on counselling_session
--
-- HOW TO USE (pgAdmin 4): pgAdmin shows only the LAST result of a script, so run
-- each numbered STEP separately: select it, press F5, and take a screenshot of
-- the Data Output (EXPLAIN output) where the step says SCREENSHOT.
-- Run all steps in the SAME Query Tool tab (the test tables are temporary and
-- belong to that session).
-- =====================================================================


-- =====================================================================
-- PART 1. Test on the real tables (600 sessions, 55 assignments)
-- With so few rows PostgreSQL may keep a sequential scan, so the time
-- difference can be small. Part 2 repeats the test on larger data.
-- =====================================================================

-- STEP 1.0  Start without the indexes
DROP INDEX IF EXISTS idx_assignment_current_counsellor;
DROP INDEX IF EXISTS idx_session_program_date;
ANALYZE counsellor_assignment;
ANALYZE counselling_session;

-- STEP 1.1  BEFORE, index 1: current-caseload check used by the caseload rule
-- SCREENSHOT REAL 1.
--           (the query that the BR-04 trigger and the caseload report run)
EXPLAIN (ANALYZE, BUFFERS)
SELECT c.counsellor_id,
       COUNT(p.program_id) AS active_programs
FROM counsellor c
LEFT JOIN counsellor_assignment ca
       ON ca.counsellor_id = c.counsellor_id
      AND ca.end_date IS NULL
LEFT JOIN program p
       ON p.program_id = ca.program_id
      AND p.status = 'Active'
WHERE c.counsellor_id = 5
GROUP BY c.counsellor_id;

-- STEP 1.2  BEFORE, index 2: all sessions of one program in date order
-- SCREENSHOT REAL 2.
EXPLAIN (ANALYZE, BUFFERS)
SELECT session_id, session_date, status
FROM counselling_session
WHERE program_id = 31
ORDER BY session_date;

-- STEP 1.3  Create the two indexes (these stay in the final database)
CREATE INDEX idx_assignment_current_counsellor
    ON counsellor_assignment (counsellor_id, program_id)
    WHERE end_date IS NULL;

CREATE INDEX idx_session_program_date
    ON counselling_session (program_id, session_date);

ANALYZE counsellor_assignment;
ANALYZE counselling_session;

-- STEP 1.4  AFTER, index 1 (same query as step 1.1)
-- SCREENSHOT REAL 3.
EXPLAIN (ANALYZE, BUFFERS)
SELECT c.counsellor_id,
       COUNT(p.program_id) AS active_programs
FROM counsellor c
LEFT JOIN counsellor_assignment ca
       ON ca.counsellor_id = c.counsellor_id
      AND ca.end_date IS NULL
LEFT JOIN program p
       ON p.program_id = ca.program_id
      AND p.status = 'Active'
WHERE c.counsellor_id = 5
GROUP BY c.counsellor_id;

-- STEP 1.5  AFTER, index 2 (same query as step 1.2)
-- SCREENSHOT REAL 4.
EXPLAIN (ANALYZE, BUFFERS)
SELECT session_id, session_date, status
FROM counselling_session
WHERE program_id = 31
ORDER BY session_date;


-- =====================================================================
-- PART 2. The same two indexes on larger test data (main evidence)
-- Temporary copies are filled with generated rows. They exist only in this
-- session and never touch the real tables.
--   perf_session     300,000 sessions over 5,000 programs
--   perf_assignment  200,000 assignments over 2,000 counsellors, about 2.4% still open
-- =====================================================================

-- STEP 2.0  Build and analyse the test tables
DROP TABLE IF EXISTS pg_temp.perf_session;
DROP TABLE IF EXISTS pg_temp.perf_assignment;
CREATE TEMP TABLE perf_session AS
SELECT g                                   AS session_id,
       1 + (g % 5000)                      AS program_id,
       1 + (g % 30)                        AS counsellor_id,
       DATE '2025-01-01' + (g % 700)       AS session_date,
       TIME '09:00'                        AS start_time,
       TIME '10:00'                        AS end_time,
       CAST('Attended' AS VARCHAR(10))     AS status
FROM generate_series(1, 300000) AS g;

CREATE TEMP TABLE perf_assignment AS
SELECT g                                   AS assignment_id,
       g                                   AS program_id,
       1 + (g % 2000)                      AS counsellor_id,
       DATE '2024-01-01' + (g % 700)       AS start_date,
       CASE WHEN g % 41 = 0 THEN NULL
            ELSE DATE '2024-01-01' + (g % 700) + 30 END AS end_date
FROM generate_series(1, 200000) AS g;

ANALYZE perf_session;
ANALYZE perf_assignment;

-- STEP 2.1  SCREENSHOT. BEFORE, index 2 (sessions of one program in date order)
EXPLAIN (ANALYZE, BUFFERS)
SELECT session_id, session_date, status
FROM perf_session
WHERE program_id = 31
ORDER BY session_date;

-- STEP 2.2  Create the same index on the test table
CREATE INDEX idx_perf_session_program_date
    ON perf_session (program_id, session_date);
ANALYZE perf_session;

-- STEP 2.3  SCREENSHOT. AFTER, index 2 (same query as step 2.1)
EXPLAIN (ANALYZE, BUFFERS)
SELECT session_id, session_date, status
FROM perf_session
WHERE program_id = 31
ORDER BY session_date;

-- STEP 2.4  SCREENSHOT. BEFORE, index 1 (current assignments of one counsellor)
EXPLAIN (ANALYZE, BUFFERS)
SELECT COUNT(*)
FROM perf_assignment
WHERE counsellor_id = 41 AND end_date IS NULL;

-- STEP 2.5  Create the same partial index on the test table
CREATE INDEX idx_perf_assignment_current
    ON perf_assignment (counsellor_id, program_id)
    WHERE end_date IS NULL;
ANALYZE perf_assignment;

-- STEP 2.6  SCREENSHOT. AFTER, index 1 (same query as step 2.4)
EXPLAIN (ANALYZE, BUFFERS)
SELECT COUNT(*)
FROM perf_assignment
WHERE counsellor_id = 41 AND end_date IS NULL;

-- STEP 2.7  Clean up the temporary tables
DROP TABLE perf_session;
DROP TABLE perf_assignment;

-- STEP 2.8  Verify the two permanent indexes on the real project tables.
SELECT indexname, indexdef
FROM pg_indexes
WHERE schemaname = 'public'
  AND indexname IN (
      'idx_assignment_current_counsellor',
      'idx_session_program_date'
  )
ORDER BY indexname;
