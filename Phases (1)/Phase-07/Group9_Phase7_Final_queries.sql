-- =====================================================================
-- Phase 7: Queries (24 queries)
-- Rehabilitation and Recovery Management System
-- Group 9: Ayesha Iqbal and Urba Rashid        DBMS: PostgreSQL 18
-- Run after the Phase 6 schema and sample data are loaded.
-- =====================================================================
-- Q23 intentionally uses CURRENT_DATE so it always returns upcoming sessions.


-- ---------------------------------------------------------------------
-- A. Multi-table JOINs
-- ---------------------------------------------------------------------

-- Q1. Counsellors at or near their maximum caseload
-- Which counsellors are at or within one place of their maximum caseload? (Proposal sample question 1. Counsellors with no active program are kept by the outer joins.)
SELECT c.counsellor_id,
       c.first_name || ' ' || c.last_name AS counsellor,
       c.max_caseload,
       COUNT(p.program_id)                AS active_programs,
       c.max_caseload - COUNT(p.program_id) AS free_places
FROM counsellor c
LEFT JOIN counsellor_assignment ca
       ON ca.counsellor_id = c.counsellor_id AND ca.end_date IS NULL
LEFT JOIN program p
       ON p.program_id = ca.program_id AND p.status = 'Active'
GROUP BY c.counsellor_id, c.first_name, c.last_name, c.max_caseload
HAVING c.max_caseload - COUNT(p.program_id) <= 1
ORDER BY free_places, c.counsellor_id;

-- Q2. Active programs with current stage and current counsellor
-- For each active program, who is the individual, which stage is the program in now, and which counsellor is handling it? (Six tables; the current stage and current counsellor are the rows with an empty end_date.)
SELECT p.program_id,
       i.first_name || ' ' || i.last_name AS individual,
       p.admission_date,
       st.stage_name                      AS current_stage,
       c.first_name || ' ' || c.last_name AS current_counsellor
FROM program p
JOIN individual i             ON i.individual_id = p.individual_id
JOIN program_stage_history h  ON h.program_id = p.program_id AND h.end_date IS NULL
JOIN stage st                 ON st.stage_id = h.stage_id
JOIN counsellor_assignment ca ON ca.program_id = p.program_id AND ca.end_date IS NULL
JOIN counsellor c             ON c.counsellor_id = ca.counsellor_id
WHERE p.status = 'Active'
ORDER BY p.admission_date, p.program_id
LIMIT 10;

-- Q3. Sessions of one program with the stage in force on the session date
-- For program 31, list each session with the rehabilitation stage the program was in on that date and the counsellor who held it. (The join on dates is not an equality join: a session belongs to the stage period that contains its date.)
SELECT s.session_date, s.start_time, s.status,
       st.stage_name,
       c.first_name || ' ' || c.last_name AS conducted_by
FROM counselling_session s
JOIN program_stage_history h
      ON h.program_id = s.program_id
     AND s.session_date >= h.start_date
     AND (h.end_date IS NULL OR s.session_date < h.end_date)
JOIN stage st      ON st.stage_id = h.stage_id
JOIN counsellor c  ON c.counsellor_id = s.counsellor_id
WHERE s.program_id = 31
ORDER BY s.session_date, s.start_time
LIMIT 12;

-- Q4. Plan versions and their goals for one program
-- For program 22, which plan versions exist, who was responsible for each, and what is the state of each goal? (Shows that the earlier plan version is kept after a revision.)
SELECT p.program_id,
       i.last_name AS individual,
       t.version_no, t.start_date, t.end_date,
       c.last_name AS plan_counsellor,
       g.goal_no, g.description, g.status
FROM treatment_plan t
JOIN program p     ON p.program_id = t.program_id
JOIN individual i  ON i.individual_id = p.individual_id
JOIN counsellor c  ON c.counsellor_id = t.counsellor_id
JOIN plan_goal g   ON g.plan_id = t.plan_id
WHERE p.program_id = 22
ORDER BY t.version_no, g.goal_no;

-- Q5. Primary substance and its category (self-join)
-- What is the primary substance of each active program and which category does it belong to? (The substance table is joined to itself to reach the category.)
SELECT p.program_id,
       s.name      AS primary_substance,
       parent.name AS category
FROM program p
JOIN program_substance ps ON ps.program_id = p.program_id AND ps.is_primary
JOIN substance s          ON s.substance_id = ps.substance_id
LEFT JOIN substance parent ON parent.substance_id = s.parent_substance_id
WHERE p.status = 'Active'
ORDER BY p.program_id
LIMIT 10;

-- Q6. Programs that have no treatment plan yet (outer join)
-- Which programs have no treatment plan recorded yet? (LEFT JOIN with a test for NULL on the right side.)
SELECT p.program_id, p.admission_date, p.status
FROM program p
LEFT JOIN treatment_plan t ON t.program_id = p.program_id
WHERE t.plan_id IS NULL
ORDER BY p.admission_date, p.program_id;

-- ---------------------------------------------------------------------
-- B. GROUP BY and HAVING
-- ---------------------------------------------------------------------

-- Q7. Attendance rate for each counsellor
-- What is the attendance rate of each counsellor's sessions, counting only sessions that were attended or missed, for counsellors with at least 15 such sessions? (Proposal sample question 2, counsellor part.)
SELECT c.counsellor_id,
       c.first_name || ' ' || c.last_name AS counsellor,
       COUNT(*) FILTER (WHERE s.status = 'Attended') AS attended,
       COUNT(*) FILTER (WHERE s.status = 'Missed')   AS missed,
       ROUND(100.0 * COUNT(*) FILTER (WHERE s.status = 'Attended') / COUNT(*), 1) AS attendance_rate_pct
FROM counselling_session s
JOIN counsellor c ON c.counsellor_id = s.counsellor_id
WHERE s.status IN ('Attended', 'Missed')
GROUP BY c.counsellor_id, c.first_name, c.last_name
HAVING COUNT(*) >= 15
ORDER BY attendance_rate_pct DESC, c.counsellor_id
LIMIT 10;

-- Q8. Attendance rate for each rehabilitation stage
-- What is the attendance rate in each rehabilitation stage? (Proposal sample question 2, stage part. The stage is the one in force on the session date.)
SELECT st.sequence_order, st.stage_name,
       COUNT(*) FILTER (WHERE s.status = 'Attended') AS attended,
       COUNT(*) FILTER (WHERE s.status = 'Missed')   AS missed,
       ROUND(100.0 * COUNT(*) FILTER (WHERE s.status = 'Attended') / COUNT(*), 1) AS attendance_rate_pct
FROM counselling_session s
JOIN program_stage_history h
      ON h.program_id = s.program_id
     AND s.session_date >= h.start_date
     AND (h.end_date IS NULL OR s.session_date < h.end_date)
JOIN stage st ON st.stage_id = h.stage_id
WHERE s.status IN ('Attended', 'Missed')
GROUP BY st.sequence_order, st.stage_name
HAVING COUNT(*) >= 10
ORDER BY st.sequence_order;

-- Q9. Programs with repeated setbacks
-- Which programs recorded two or more setbacks, and how many of them were relapses?
SELECT p.program_id,
       i.first_name || ' ' || i.last_name AS individual,
       COUNT(*) AS setbacks,
       COUNT(*) FILTER (WHERE b.setback_type = 'Relapse') AS relapses
FROM setback b
JOIN program p    ON p.program_id = b.program_id
JOIN individual i ON i.individual_id = p.individual_id
GROUP BY p.program_id, i.first_name, i.last_name
HAVING COUNT(*) >= 2
ORDER BY setbacks DESC, relapses DESC, p.program_id
LIMIT 10;

-- Q10. Discharge outcomes and length of stay
-- How did discharged programs end, and how long did each kind of outcome last on average? (Outcomes with at least 3 programs.)
SELECT d.outcome,
       COUNT(*) AS programs,
       ROUND(AVG((d.discharge_date - p.admission_date)), 1) AS avg_days,
       MIN((d.discharge_date - p.admission_date)) AS shortest_days,
       MAX((d.discharge_date - p.admission_date)) AS longest_days
FROM discharge d
JOIN program p ON p.program_id = d.program_id
GROUP BY d.outcome
HAVING COUNT(*) >= 3
ORDER BY programs DESC, d.outcome;

-- ---------------------------------------------------------------------
-- C. Subqueries
-- ---------------------------------------------------------------------

-- Q11. Individuals admitted more than once (subquery with IN)
-- Which individuals have been admitted more than once, and how did each of their programs stand?
SELECT i.individual_id,
       i.first_name || ' ' || i.last_name AS individual,
       p.program_id, p.admission_date, p.status
FROM individual i
JOIN program p ON p.individual_id = i.individual_id
WHERE i.individual_id IN (SELECT individual_id
                          FROM program
                          GROUP BY individual_id
                          HAVING COUNT(*) > 1)
ORDER BY i.individual_id, p.admission_date;

-- Q12. Sessions held by a covering counsellor (correlated NOT EXISTS)
-- Which sessions were held by a counsellor who was not the program's assigned counsellor on that date? (The inner query is evaluated for every session.)
SELECT s.session_id, s.program_id, s.session_date,
       c.first_name || ' ' || c.last_name AS conducted_by,
       s.status
FROM counselling_session s
JOIN counsellor c ON c.counsellor_id = s.counsellor_id
WHERE NOT EXISTS (SELECT 1
                  FROM counsellor_assignment ca
                  WHERE ca.program_id    = s.program_id
                    AND ca.counsellor_id = s.counsellor_id
                    AND s.session_date  >= ca.start_date
                    AND (ca.end_date IS NULL OR s.session_date < ca.end_date))
ORDER BY s.session_date, s.session_id
LIMIT 10;

-- Q13. Programs with more setbacks than the average (correlated scalar subquery)
-- Which programs have more setbacks than the average program that has any setback?
SELECT p.program_id, p.status,
       (SELECT COUNT(*) FROM setback b WHERE b.program_id = p.program_id) AS setbacks
FROM program p
WHERE (SELECT COUNT(*) FROM setback b WHERE b.program_id = p.program_id)
      > (SELECT AVG(n)
         FROM (SELECT COUNT(*) AS n FROM setback GROUP BY program_id) x)
ORDER BY setbacks DESC, p.program_id;

-- Q14. Plans in which every goal was achieved (double NOT EXISTS)
-- In which treatment-plan versions was every goal achieved?
SELECT t.plan_id, t.program_id, t.version_no
FROM treatment_plan t
WHERE EXISTS (SELECT 1 FROM plan_goal g WHERE g.plan_id = t.plan_id)
  AND NOT EXISTS (SELECT 1 FROM plan_goal g
                  WHERE g.plan_id = t.plan_id AND g.status <> 'Achieved')
ORDER BY t.program_id, t.version_no
LIMIT 10;

-- ---------------------------------------------------------------------
-- D. Window functions and CTEs
-- ---------------------------------------------------------------------

-- Q15. Substance hierarchy with full path (recursive CTE)
-- What does the substance hierarchy look like from category down to substance, and how many programs list each entry? (Recursive CTE over the self-referencing table.)
WITH RECURSIVE tree AS (
    SELECT substance_id,
           name,
           1 AS depth,
           CAST(name AS TEXT) AS path,
           ARRAY[substance_id] AS visited_ids
    FROM substance
    WHERE parent_substance_id IS NULL

    UNION ALL

    SELECT s.substance_id,
           s.name,
           t.depth + 1,
           t.path || ' > ' || s.name,
           t.visited_ids || s.substance_id
    FROM substance s
    JOIN tree t ON s.parent_substance_id = t.substance_id
    WHERE NOT s.substance_id = ANY(t.visited_ids)
)
SELECT tree.depth, tree.path, COUNT(ps.program_id) AS programs_using
FROM tree
LEFT JOIN program_substance ps ON ps.substance_id = tree.substance_id
GROUP BY tree.depth, tree.path
ORDER BY tree.path
LIMIT 14;

-- Q16. Counsellors ranked by attended sessions (window function)
-- How do counsellors rank by number of attended sessions, and what share of all attended sessions does each hold?
WITH att AS (
    SELECT c.counsellor_id,
           c.first_name || ' ' || c.last_name AS counsellor,
           COUNT(*) AS attended
    FROM counselling_session s
    JOIN counsellor c ON c.counsellor_id = s.counsellor_id
    WHERE s.status = 'Attended'
    GROUP BY c.counsellor_id, c.first_name, c.last_name
)
SELECT RANK() OVER (ORDER BY attended DESC) AS rank_no,
       counsellor, attended,
       ROUND(100.0 * attended / SUM(attended) OVER (), 1) AS share_pct
FROM att
ORDER BY rank_no, counsellor
LIMIT 10;

-- Q17. Gap between consecutive attended sessions (LAG)
-- For programs with at least 5 gaps between attended sessions, what is the average and the longest gap in days? (LAG looks at the previous attended session of the same program.)
WITH att AS (
    SELECT program_id, session_id, session_date,
           LAG(session_date) OVER (PARTITION BY program_id ORDER BY session_date, session_id) AS prev_date
    FROM counselling_session
    WHERE status = 'Attended'
)
SELECT program_id,
       COUNT(*) AS gaps,
       ROUND(AVG((session_date - prev_date)), 1) AS avg_gap_days,
       MAX((session_date - prev_date))           AS longest_gap_days
FROM att
WHERE prev_date IS NOT NULL
GROUP BY program_id
HAVING COUNT(*) >= 5
ORDER BY avg_gap_days DESC, program_id
LIMIT 8;

-- ---------------------------------------------------------------------
-- E. Set operations
-- ---------------------------------------------------------------------

-- Q18. Relapse and left against advice (INTERSECT)
-- Which programs recorded a relapse and also ended with the outcome 'Left Against Advice'?
SELECT program_id FROM setback   WHERE setback_type = 'Relapse'
INTERSECT
SELECT program_id FROM discharge WHERE outcome = 'Left Against Advice'
ORDER BY program_id;

-- Q19. Active Treatment reached but no recovery-goal milestone (EXCEPT)
-- Which programs reached the Active Treatment stage but have never recorded the milestone 'Recovery goal achieved'?
SELECT h.program_id
FROM program_stage_history h
JOIN stage st ON st.stage_id = h.stage_id
WHERE st.stage_name = 'Active Treatment'
EXCEPT
SELECT pm.program_id
FROM program_milestone pm
JOIN milestone_type mt ON mt.milestone_type_id = pm.milestone_type_id
WHERE mt.name = 'Recovery goal achieved'
ORDER BY program_id
LIMIT 12;

-- Q20. One timeline of everything that happened in a program (UNION ALL)
-- What happened in program 31, in date order: stage changes, sessions, setbacks and milestones? (Four result sets combined with UNION ALL.)
SELECT event_date, event_type, detail
FROM (
    SELECT h.start_date AS event_date, 'Stage change' AS event_type,
           CAST(st.stage_name || ': ' || h.reason AS TEXT) AS detail, 1 AS sort_order
    FROM program_stage_history h
    JOIN stage st ON st.stage_id = h.stage_id
    WHERE h.program_id = 31
    UNION ALL
    SELECT s.session_date, 'Session', CAST(s.status AS TEXT), 2
    FROM counselling_session s
    WHERE s.program_id = 31
    UNION ALL
    SELECT b.setback_date, 'Setback',
           CAST(b.setback_type || ': ' || COALESCE(b.description, '') AS TEXT), 3
    FROM setback b
    WHERE b.program_id = 31
    UNION ALL
    SELECT m.achieved_on, 'Milestone', CAST(mt.name AS TEXT), 4
    FROM program_milestone m
    JOIN milestone_type mt ON mt.milestone_type_id = m.milestone_type_id
    WHERE m.program_id = 31
) e
ORDER BY event_date, sort_order, detail
LIMIT 15;

-- ---------------------------------------------------------------------
-- F. Questions from the project proposal and the requirements document
-- ---------------------------------------------------------------------

-- Q21. Relapse within 30 days of entering Active Treatment: how did programs end?
-- How many individuals recorded a relapse within 30 days of entering Active Treatment, and how did their programs end? (Proposal sample question 3.)
SELECT COALESCE(d.outcome, 'Still active') AS program_outcome,
       COUNT(DISTINCT p.individual_id)     AS individuals
FROM setback b
JOIN program_stage_history h ON h.program_id = b.program_id
JOIN stage st                 ON st.stage_id = h.stage_id
JOIN program p                ON p.program_id = b.program_id
LEFT JOIN discharge d        ON d.program_id = b.program_id
WHERE b.setback_type = 'Relapse'
  AND st.stage_name = 'Active Treatment'
  AND b.setback_date >= h.start_date
  AND (h.end_date IS NULL OR b.setback_date < h.end_date)
  AND (b.setback_date - h.start_date) <= 30
GROUP BY COALESCE(d.outcome, 'Still active')
ORDER BY individuals DESC, program_outcome;

-- Q22. Detail behind the previous question
-- Which relapses fall within 30 days of the start of Active Treatment, how many days after entry did each happen, and how did the program end?
SELECT p.program_id, p.individual_id,
       h.start_date AS active_treatment_start,
       b.setback_date AS relapse_date,
       (b.setback_date - h.start_date) AS days_after_entry,
       COALESCE(d.outcome, 'Still active') AS program_outcome
FROM setback b
JOIN program_stage_history h ON h.program_id = b.program_id
JOIN stage st                 ON st.stage_id = h.stage_id
JOIN program p                ON p.program_id = b.program_id
LEFT JOIN discharge d        ON d.program_id = b.program_id
WHERE b.setback_type = 'Relapse'
  AND st.stage_name = 'Active Treatment'
  AND b.setback_date >= h.start_date
  AND (h.end_date IS NULL OR b.setback_date < h.end_date)
  AND (b.setback_date - h.start_date) <= 30
ORDER BY days_after_entry, p.program_id;

-- Q23. Upcoming sessions of one counsellor in a date range
-- Which sessions are scheduled for the logged-in counsellor from today
-- through the next 30 days, with the individual and the day and time?

SELECT s.session_date,
       s.start_time,
       s.end_time,
       s.program_id,
       i.first_name || ' ' || i.last_name AS individual
FROM counselling_session s
JOIN counsellor c
    ON c.counsellor_id = s.counsellor_id
JOIN program p
    ON p.program_id = s.program_id
JOIN individual i
    ON i.individual_id = p.individual_id
WHERE c.db_username = SESSION_USER
  AND s.status = 'Scheduled'
  AND s.session_date >= CURRENT_DATE
  AND s.session_date < CURRENT_DATE + INTERVAL '31 days'
ORDER BY s.session_date, s.start_time;

-- Q24. Individual progress summary for several programs
-- For programs 31 to 35 that have been assigned to the authenticated
-- counsellor at any time, what is the progress summary?

SELECT p.program_id,
       i.first_name || ' ' || i.last_name AS individual,

       (SELECT COUNT(*)
        FROM treatment_plan t
        WHERE t.program_id = p.program_id) AS plan_versions,

       (SELECT COUNT(*)
        FROM program_stage_history h
        WHERE h.program_id = p.program_id) AS stages_recorded,

       (SELECT COUNT(*)
        FROM counselling_session s
        WHERE s.program_id = p.program_id
          AND s.status = 'Attended') AS sessions_attended,

       (SELECT COUNT(*)
        FROM counselling_session s
        WHERE s.program_id = p.program_id
          AND s.status = 'Missed') AS sessions_missed,

       (SELECT COUNT(*)
        FROM program_milestone m
        WHERE m.program_id = p.program_id) AS milestones,

       (SELECT COUNT(*)
        FROM plan_goal g
        JOIN treatment_plan t
            ON t.plan_id = g.plan_id
        WHERE t.program_id = p.program_id
          AND g.status = 'Achieved') AS goals_achieved,

       (SELECT COUNT(*)
        FROM setback b
        WHERE b.program_id = p.program_id) AS setbacks

FROM program p
JOIN individual i
    ON i.individual_id = p.individual_id

WHERE p.program_id BETWEEN 31 AND 35
  AND EXISTS (
      SELECT 1
      FROM counsellor c
      JOIN counsellor_assignment ca
          ON ca.counsellor_id = c.counsellor_id
      WHERE c.db_username = SESSION_USER
        AND ca.program_id = p.program_id
  )

ORDER BY p.program_id;
