-- =====================================================================
-- Phase 7: Views (4 views)
-- Rehabilitation and Recovery Management System
-- Group 9: Ayesha Iqbal and Urba Rashid        DBMS: PostgreSQL 18
-- Run after the Phase 6 schema and sample data are loaded.
-- =====================================================================
-- v_counsellor_programs applies a SESSION_USER row filter. Phase 8 must still
-- create the roles, grants, and RLS/write policies. The counsellor role gets
-- v_counsellor_programs; Admission Staff gets v_counsellor_capacity; the
-- Authorized Report Viewer gets the three summary views.
-- The views are owned by the database owner, so people who can read a view do not
-- need any permission on the tables underneath it.


-- v_counsellor_programs
-- Security (row-level restriction by login) and reporting
CREATE OR REPLACE VIEW v_counsellor_programs WITH (security_barrier = true) AS
SELECT p.program_id,
       i.individual_id,
       i.first_name || ' ' || i.last_name AS individual_name,
       p.admission_date,
       p.status                           AS program_status,
       ca.start_date                      AS assigned_from,
       ca.end_date                        AS assigned_until,
       CASE WHEN ca.end_date IS NULL AND p.status = 'Active'
            THEN 'Read and write' ELSE 'Read only' END AS access_level,
       (SELECT st.stage_name
        FROM program_stage_history h
        JOIN stage st ON st.stage_id = h.stage_id
        WHERE h.program_id = p.program_id AND h.end_date IS NULL) AS current_stage,
       (SELECT COUNT(*) FROM counselling_session s
        WHERE s.program_id = p.program_id AND s.status = 'Attended') AS sessions_attended,
       (SELECT COUNT(*) FROM plan_goal g
        JOIN treatment_plan t ON t.plan_id = g.plan_id
        WHERE t.program_id = p.program_id AND g.status = 'Achieved')  AS goals_achieved,
       (SELECT COUNT(*) FROM setback b
        WHERE b.program_id = p.program_id)                            AS setbacks
FROM counsellor c
JOIN counsellor_assignment ca ON ca.counsellor_id = c.counsellor_id
JOIN program p                ON p.program_id = ca.program_id
JOIN individual i             ON i.individual_id = p.individual_id
WHERE c.db_username = SESSION_USER;

-- v_counsellor_capacity
-- Reporting and restricted access (Admission Staff and Authorized Report Viewer)
CREATE OR REPLACE VIEW v_counsellor_capacity AS
SELECT c.counsellor_id,
       c.first_name || ' ' || c.last_name AS counsellor_name,
       c.specialization,
       c.max_caseload,
       COUNT(p.program_id)                  AS active_caseload,
       c.max_caseload - COUNT(p.program_id) AS free_places
FROM counsellor c
LEFT JOIN counsellor_assignment ca
       ON ca.counsellor_id = c.counsellor_id AND ca.end_date IS NULL
LEFT JOIN program p
       ON p.program_id = ca.program_id AND p.status = 'Active'
GROUP BY c.counsellor_id, c.first_name, c.last_name, c.specialization, c.max_caseload;

-- v_report_attendance
-- Reporting (aggregate only, for the Authorized Report Viewer)
CREATE OR REPLACE VIEW v_report_attendance AS
SELECT c.counsellor_id,
       c.first_name || ' ' || c.last_name AS counsellor_name,
       st.stage_name,
       COUNT(*) FILTER (WHERE s.status = 'Attended') AS sessions_attended,
       COUNT(*) FILTER (WHERE s.status = 'Missed')   AS sessions_missed,
       ROUND(100.0 * COUNT(*) FILTER (WHERE s.status = 'Attended') / COUNT(*), 1) AS attendance_rate_pct
FROM counselling_session s
JOIN counsellor c ON c.counsellor_id = s.counsellor_id
JOIN program_stage_history h
      ON h.program_id = s.program_id
     AND s.session_date >= h.start_date
     AND (h.end_date IS NULL OR s.session_date < h.end_date)
JOIN stage st ON st.stage_id = h.stage_id
WHERE s.status IN ('Attended', 'Missed')
GROUP BY c.counsellor_id, c.first_name, c.last_name, st.stage_id, st.stage_name;

-- v_report_discharge_outcomes
-- Reporting (aggregate only, for the Authorized Report Viewer)
CREATE OR REPLACE VIEW v_report_discharge_outcomes AS
SELECT d.outcome,
       COUNT(*)                                      AS discharges,
       ROUND(AVG((d.discharge_date - p.admission_date)), 1) AS avg_days_in_program,
       MIN((d.discharge_date - p.admission_date)) AS shortest_days,
       MAX((d.discharge_date - p.admission_date)) AS longest_days
FROM discharge d
JOIN program p ON p.program_id = d.program_id
GROUP BY d.outcome;

COMMENT ON VIEW v_counsellor_programs IS
'Row-filtered counsellor view: returns only programs assigned to SESSION_USER now or historically. access_level is descriptive; Phase 8 grants and RLS enforce permissions.';
COMMENT ON VIEW v_counsellor_capacity IS
'Limited counsellor-capacity summary for Admission Staff and Authorized Report Viewer.';
COMMENT ON VIEW v_report_attendance IS
'Aggregate attendance report by counsellor and stage; no individual or program identifiers.';
COMMENT ON VIEW v_report_discharge_outcomes IS
'Aggregate discharge-outcome report; no individual or program identifiers.';


SELECT * FROM v_counsellor_programs;

SELECT * FROM v_counsellor_capacity;

SELECT * FROM v_report_attendance;

SELECT * FROM v_report_discharge_outcomes;
