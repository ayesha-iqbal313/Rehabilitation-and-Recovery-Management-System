-- =====================================================================
-- Phase 6: Verification script
-- Rehabilitation and Recovery Management System
--
-- Run with:  psql -d <database> -f Group9_Phase6_V1_verification.sql
-- Everything runs inside one transaction that is rolled back at the end, so
-- the negative tests leave no data behind.
--
-- Part A  row counts against the planned dataset
-- Part B  data-consistency checks (every "violations" value should be 0)
-- Part C  negative tests: each bad INSERT/DELETE must be rejected
--         (the script prints PASS or FAIL as a NOTICE for each test)
-- Part D  database size
-- =====================================================================

BEGIN;

-- ---------------------------------------------------------------------
-- Part A: row counts
-- ---------------------------------------------------------------------
SELECT t.table_name, t.planned, t.actual,
       CASE WHEN t.planned = t.actual THEN 'OK' ELSE 'DIFFERENT' END AS result
FROM (
    SELECT 'individual' AS table_name, 50 AS planned, (SELECT count(*) FROM individual) AS actual
    UNION ALL SELECT 'program',               55,  (SELECT count(*) FROM program)
    UNION ALL SELECT 'counsellor',            30,  (SELECT count(*) FROM counsellor)
    UNION ALL SELECT 'counsellor_assignment', 55,  (SELECT count(*) FROM counsellor_assignment)
    UNION ALL SELECT 'stage',                  4,  (SELECT count(*) FROM stage)
    UNION ALL SELECT 'program_stage_history', 110, (SELECT count(*) FROM program_stage_history)
    UNION ALL SELECT 'treatment_plan',        55,  (SELECT count(*) FROM treatment_plan)
    UNION ALL SELECT 'plan_goal',             110, (SELECT count(*) FROM plan_goal)
    UNION ALL SELECT 'counselling_session',   600, (SELECT count(*) FROM counselling_session)
    UNION ALL SELECT 'milestone_type',         12, (SELECT count(*) FROM milestone_type)
    UNION ALL SELECT 'program_milestone',      90, (SELECT count(*) FROM program_milestone)
    UNION ALL SELECT 'setback',                50, (SELECT count(*) FROM setback)
    UNION ALL SELECT 'discharge',              30, (SELECT count(*) FROM discharge)
    UNION ALL SELECT 'substance',              20, (SELECT count(*) FROM substance)
    UNION ALL SELECT 'program_substance',      60, (SELECT count(*) FROM program_substance)
) t
ORDER BY t.planned DESC, t.table_name;

-- ---------------------------------------------------------------------
-- Part B: consistency checks that a table constraint cannot express.
-- These are the rules the Phase 8 triggers will enforce; the sample data
-- must already satisfy them. Each value should be 0.
-- ---------------------------------------------------------------------
SELECT check_name, violations
FROM (
    -- BR-04: counsellor above max_caseload (Active programs only)
    SELECT 'BR-04 counsellor above max_caseload' AS check_name, count(*) AS violations
    FROM (
        SELECT c.counsellor_id
        FROM counsellor c
        JOIN counsellor_assignment ca ON ca.counsellor_id = c.counsellor_id AND ca.end_date IS NULL
        JOIN program p ON p.program_id = ca.program_id AND p.status = 'Active'
        GROUP BY c.counsellor_id, c.max_caseload
        HAVING count(*) > c.max_caseload
    ) x
    UNION ALL
    -- BR-11: status and discharge record agree
    SELECT 'BR-11 Discharged program without discharge row', count(*)
    FROM program p LEFT JOIN discharge d ON d.program_id = p.program_id
    WHERE p.status = 'Discharged' AND d.program_id IS NULL
    UNION ALL
    SELECT 'BR-11 Active program that has a discharge row', count(*)
    FROM program p JOIN discharge d ON d.program_id = p.program_id
    WHERE p.status = 'Active'
    UNION ALL
    -- BR-17: discharged programs are fully closed
    SELECT 'BR-17 discharged program with an open stage', count(*)
    FROM program p JOIN program_stage_history h ON h.program_id = p.program_id
    WHERE p.status = 'Discharged' AND h.end_date IS NULL
    UNION ALL
    SELECT 'BR-17 discharged program with an open assignment', count(*)
    FROM program p JOIN counsellor_assignment a ON a.program_id = p.program_id
    WHERE p.status = 'Discharged' AND a.end_date IS NULL
    UNION ALL
    SELECT 'BR-17 discharged program with an open plan', count(*)
    FROM program p JOIN treatment_plan t ON t.program_id = p.program_id
    WHERE p.status = 'Discharged' AND t.end_date IS NULL
    UNION ALL
    SELECT 'BR-17 discharged program with a Scheduled session', count(*)
    FROM program p JOIN counselling_session s ON s.program_id = p.program_id
    WHERE p.status = 'Discharged' AND s.status = 'Scheduled'
    UNION ALL
    SELECT 'BR-17 last periods not closed on the discharge date', count(*)
    FROM discharge d
    WHERE NOT EXISTS (SELECT 1 FROM counsellor_assignment a WHERE a.program_id = d.program_id AND a.end_date = d.discharge_date)
       OR NOT EXISTS (SELECT 1 FROM program_stage_history h WHERE h.program_id = d.program_id AND h.end_date = d.discharge_date)
       OR NOT EXISTS (SELECT 1 FROM treatment_plan t WHERE t.program_id = d.program_id AND t.end_date = d.discharge_date)
    UNION ALL
    -- Each Active program has exactly one current stage and one current assignment
    SELECT 'Active program without exactly one current stage', count(*)
    FROM program p
    WHERE p.status = 'Active'
      AND (SELECT count(*) FROM program_stage_history h WHERE h.program_id = p.program_id AND h.end_date IS NULL) <> 1
    UNION ALL
    SELECT 'Active program without exactly one current counsellor', count(*)
    FROM program p
    WHERE p.status = 'Active'
      AND (SELECT count(*) FROM counsellor_assignment a WHERE a.program_id = p.program_id AND a.end_date IS NULL) <> 1
    UNION ALL
    -- BR-01 re-admission: a new program starts on or after the previous discharge
    SELECT 'BR-01 admission before previous discharge', count(*)
    FROM program p2
    JOIN program p1 ON p1.individual_id = p2.individual_id AND p1.admission_date < p2.admission_date
    JOIN discharge d ON d.program_id = p1.program_id
    WHERE d.discharge_date > p2.admission_date
    UNION ALL
    -- BR-10: nothing dated before the admission date
    SELECT 'BR-10 record dated before admission', count(*)
    FROM (
        SELECT 1 FROM program_stage_history h JOIN program p USING (program_id) WHERE h.start_date < p.admission_date
        UNION ALL SELECT 1 FROM counsellor_assignment a JOIN program p USING (program_id) WHERE a.start_date < p.admission_date
        UNION ALL SELECT 1 FROM treatment_plan t JOIN program p USING (program_id) WHERE t.start_date < p.admission_date
        UNION ALL SELECT 1 FROM counselling_session s JOIN program p USING (program_id) WHERE s.session_date < p.admission_date
        UNION ALL SELECT 1 FROM setback b JOIN program p USING (program_id) WHERE b.setback_date < p.admission_date
        UNION ALL SELECT 1 FROM program_milestone m JOIN program p USING (program_id) WHERE m.achieved_on < p.admission_date
        UNION ALL SELECT 1 FROM discharge d JOIN program p USING (program_id) WHERE d.discharge_date < p.admission_date
    ) y
    UNION ALL
    SELECT 'BR-10 goal dated before its plan starts', count(*)
    FROM plan_goal g JOIN treatment_plan t USING (plan_id)
    WHERE g.target_date < t.start_date OR g.achieved_on < t.start_date
    UNION ALL
    SELECT 'BR-10 admission before date of birth', count(*)
    FROM program p JOIN individual i USING (individual_id)
    WHERE p.admission_date < i.date_of_birth
    UNION ALL
    -- BR-08: closed plans keep no Pending goals
    SELECT 'BR-08 Pending goal on a closed plan', count(*)
    FROM plan_goal g JOIN treatment_plan t USING (plan_id)
    WHERE t.end_date IS NOT NULL AND g.status = 'Pending'
    UNION ALL
    -- BR-13: exactly one primary substance per program in the sample data
    SELECT 'BR-13 program without exactly one primary substance', count(*)
    FROM program p
    WHERE (SELECT count(*) FROM program_substance s WHERE s.program_id = p.program_id AND s.is_primary) <> 1
    UNION ALL
    -- BR-15: no circular substance hierarchy (walks up to 10 levels)
    SELECT 'BR-15 substance that is its own ancestor', count(*)
    FROM (
        WITH RECURSIVE up AS (
            SELECT substance_id AS start_id, parent_substance_id AS anc, 1 AS depth FROM substance
            UNION ALL
            SELECT up.start_id, s.parent_substance_id, up.depth + 1
            FROM up JOIN substance s ON s.substance_id = up.anc
            WHERE up.depth < 10
        )
        SELECT DISTINCT start_id FROM up WHERE anc = start_id
    ) z
) checks
ORDER BY check_name;

-- ---------------------------------------------------------------------
-- Part C: negative tests (each statement below must be REJECTED)
-- ---------------------------------------------------------------------

-- C1  BR-01: second Active program for the same individual (unique index)
DO $$
DECLARE v_ind INT;
BEGIN
    SELECT individual_id INTO v_ind FROM program WHERE status = 'Active' LIMIT 1;
    INSERT INTO program (individual_id, admission_date, status) VALUES (v_ind, CURRENT_DATE, 'Active');
    RAISE NOTICE 'FAIL C1: second Active program was accepted';
EXCEPTION WHEN unique_violation THEN
    RAISE NOTICE 'PASS C1: second Active program rejected (BR-01)';
END $$;

-- C2  BR-05: overlapping counsellor assignment (exclusion constraint)
DO $$
BEGIN
    INSERT INTO counsellor_assignment (program_id, counsellor_id, start_date)
    SELECT program_id, counsellor_id, CURRENT_DATE - 1
    FROM counsellor_assignment WHERE end_date IS NULL LIMIT 1;
    RAISE NOTICE 'FAIL C2: overlapping assignment was accepted';
EXCEPTION WHEN exclusion_violation THEN
    RAISE NOTICE 'PASS C2: overlapping assignment rejected (BR-05)';
END $$;

-- C3  BR-02: overlapping stage period
DO $$
BEGIN
    INSERT INTO program_stage_history (program_id, seq_no, stage_id, start_date, reason)
    SELECT program_id, 99, 1, CURRENT_DATE - 1, 'Overlap test'
    FROM program_stage_history WHERE end_date IS NULL LIMIT 1;
    RAISE NOTICE 'FAIL C3: overlapping stage was accepted';
EXCEPTION WHEN exclusion_violation THEN
    RAISE NOTICE 'PASS C3: overlapping stage rejected (BR-02)';
END $$;

-- C4  BR-06: overlapping treatment plan
DO $$
BEGIN
    INSERT INTO treatment_plan (program_id, version_no, counsellor_id, start_date, review_date)
    SELECT program_id, 99, counsellor_id, CURRENT_DATE - 1, CURRENT_DATE + 30
    FROM treatment_plan WHERE end_date IS NULL LIMIT 1;
    RAISE NOTICE 'FAIL C4: overlapping plan was accepted';
EXCEPTION WHEN exclusion_violation THEN
    RAISE NOTICE 'PASS C4: overlapping plan rejected (BR-06)';
END $$;

-- C5  BR-06: repeated plan version number
DO $$
BEGIN
    INSERT INTO treatment_plan (program_id, version_no, counsellor_id, start_date, end_date, review_date)
    SELECT program_id, version_no, counsellor_id, DATE '2000-01-01', DATE '2000-01-10', DATE '2000-01-20'
    FROM treatment_plan LIMIT 1;
    RAISE NOTICE 'FAIL C5: duplicate plan version was accepted';
EXCEPTION WHEN unique_violation THEN
    RAISE NOTICE 'PASS C5: duplicate plan version rejected (BR-06)';
END $$;

-- C6  BR-09: session that ends before it starts
DO $$
BEGIN
    INSERT INTO counselling_session (program_id, counsellor_id, session_date, start_time, end_time)
    SELECT program_id, counsellor_id, CURRENT_DATE + 10, TIME '11:00', TIME '10:00'
    FROM counsellor_assignment WHERE end_date IS NULL LIMIT 1;
    RAISE NOTICE 'FAIL C6: session with end before start was accepted';
EXCEPTION WHEN check_violation THEN
    RAISE NOTICE 'PASS C6: session end before start rejected (BR-09)';
END $$;

-- C7  BR-09: Attended session in the future
DO $$
BEGIN
    INSERT INTO counselling_session (program_id, counsellor_id, session_date, start_time, end_time, status)
    SELECT program_id, counsellor_id, CURRENT_DATE + 30, TIME '10:00', TIME '11:00', 'Attended'
    FROM counsellor_assignment WHERE end_date IS NULL LIMIT 1;
    RAISE NOTICE 'FAIL C7: future Attended session was accepted';
EXCEPTION WHEN check_violation THEN
    RAISE NOTICE 'PASS C7: future Attended session rejected (BR-09)';
END $$;

-- C8  BR-07: goal marked Achieved without an achieved date
DO $$
BEGIN
    INSERT INTO plan_goal (plan_id, goal_no, description, target_date, status)
    SELECT plan_id, 99, 'Test goal', CURRENT_DATE + 30, 'Achieved' FROM treatment_plan LIMIT 1;
    RAISE NOTICE 'FAIL C8: Achieved goal without date was accepted';
EXCEPTION WHEN check_violation THEN
    RAISE NOTICE 'PASS C8: Achieved goal without date rejected (BR-07)';
END $$;

-- C9  BR-13: second primary substance for a program
DO $$
DECLARE v_prog INT; v_sub INT;
BEGIN
    SELECT program_id INTO v_prog FROM program_substance WHERE is_primary LIMIT 1;
    SELECT substance_id INTO v_sub FROM substance
    WHERE substance_id NOT IN (SELECT substance_id FROM program_substance WHERE program_id = v_prog) LIMIT 1;
    INSERT INTO program_substance (program_id, substance_id, is_primary) VALUES (v_prog, v_sub, true);
    RAISE NOTICE 'FAIL C9: second primary substance was accepted';
EXCEPTION WHEN unique_violation THEN
    RAISE NOTICE 'PASS C9: second primary substance rejected (BR-13)';
END $$;

-- C10  BR-15: substance as its own parent
DO $$
BEGIN
    UPDATE substance SET parent_substance_id = substance_id WHERE substance_id = 7;
    RAISE NOTICE 'FAIL C10: self-parent was accepted';
EXCEPTION WHEN check_violation THEN
    RAISE NOTICE 'PASS C10: substance as its own parent rejected (BR-15)';
END $$;

-- C11  BR-14: value outside the allowed list
DO $$
BEGIN
    INSERT INTO individual (first_name, last_name, date_of_birth, gender)
    VALUES ('Test', 'Person', DATE '1990-01-01', 'Unknown');
    RAISE NOTICE 'FAIL C11: invalid gender was accepted';
EXCEPTION WHEN check_violation THEN
    RAISE NOTICE 'PASS C11: invalid gender rejected (BR-14)';
END $$;

-- C12  Foreign key: program for a missing individual
DO $$
BEGIN
    INSERT INTO program (individual_id, admission_date) VALUES (999999, CURRENT_DATE);
    RAISE NOTICE 'FAIL C12: program with missing individual was accepted';
EXCEPTION WHEN foreign_key_violation THEN
    RAISE NOTICE 'PASS C12: program with missing individual rejected (foreign key)';
END $$;

-- C13  BR-16: deleting a row that is still referenced
DO $$
BEGIN
    DELETE FROM individual WHERE individual_id = 1;
    RAISE NOTICE 'FAIL C13: referenced individual was deleted';
EXCEPTION WHEN foreign_key_violation OR restrict_violation THEN
    RAISE NOTICE 'PASS C13: referenced individual cannot be deleted (BR-16, RESTRICT)';
END $$;

-- C14  BR-03: stage change without a reason
DO $$
BEGIN
    INSERT INTO program_stage_history (program_id, seq_no, stage_id, start_date, end_date, reason)
    SELECT program_id, 98, 1, DATE '2000-01-01', DATE '2000-01-02', '   '
    FROM program LIMIT 1;
    RAISE NOTICE 'FAIL C14: blank stage reason was accepted';
EXCEPTION WHEN check_violation THEN
    RAISE NOTICE 'PASS C14: blank stage reason rejected (BR-03)';
END $$;

-- C15  BR-14: maximum caseload must be positive
DO $$
BEGIN
    INSERT INTO counsellor (first_name, last_name, license_no, max_caseload, db_username)
    VALUES ('Test', 'Counsellor', 'PCC-TEST-0001', 0, 'counsellor_test');
    RAISE NOTICE 'FAIL C15: max_caseload 0 was accepted';
EXCEPTION WHEN check_violation THEN
    RAISE NOTICE 'PASS C15: max_caseload 0 rejected (BR-14)';
END $$;

-- C16  FR-27: duplicate database username
DO $$
BEGIN
    INSERT INTO counsellor (first_name, last_name, license_no, max_caseload, db_username)
    VALUES ('Test', 'Counsellor', 'PCC-TEST-0002', 3, 'counsellor_01');
    RAISE NOTICE 'FAIL C16: duplicate db_username was accepted';
EXCEPTION WHEN unique_violation THEN
    RAISE NOTICE 'PASS C16: duplicate db_username rejected (BR-16 of the requirements)';
END $$;

-- C17  BR-11: discharge with an invalid outcome
DO $$
BEGIN
    INSERT INTO discharge (program_id, discharge_date, outcome, summary)
    SELECT program_id, CURRENT_DATE, 'Unknown', 'Test'
    FROM program WHERE status = 'Active' LIMIT 1;
    RAISE NOTICE 'FAIL C17: invalid discharge outcome was accepted';
EXCEPTION WHEN check_violation THEN
    RAISE NOTICE 'PASS C17: invalid discharge outcome rejected (BR-11)';
END $$;

-- ---------------------------------------------------------------------
-- Part D: database size (the requirements estimate 5 to 20 MB)
-- ---------------------------------------------------------------------
SELECT pg_size_pretty(pg_database_size(current_database())) AS database_size;

ROLLBACK;
