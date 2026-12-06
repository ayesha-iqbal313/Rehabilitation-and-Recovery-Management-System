-- =====================================================================
-- Phase 6: Physical Database (DDL)
-- Rehabilitation and Recovery Management System
-- Members: Ayesha Iqbal and Urba Rashid        DBMS: PostgreSQL 13 or later
--
-- What this script does
--   * creates the 15 tables of the Phase 5 relational schema
--   * adds primary keys, foreign keys, UNIQUE, NOT NULL, DEFAULT and CHECK
--     constraints, the exclusion constraints and the partial unique indexes
--
-- What it does NOT do (done in later phases)
--   * cross-table rules that need triggers (BR-04, BR-08, BR-10 to BR-12,
--     BR-15 to BR-17)  -> Phase 8
--   * performance indexes, views and the security roles -> Phase 7 and
--     the security design
--
-- Run order: Group9_Phase6_V1_schema.sql, then ..._sample_data.sql, then ..._verification.sql
-- =====================================================================

-- Needed by the exclusion constraints (equality on an integer column
-- combined with overlap on a date range). Trusted extension from PostgreSQL 13.
CREATE EXTENSION IF NOT EXISTS btree_gist;

-- ---------------------------------------------------------------------
-- Re-run support: drops every table of this project (children first).
-- WARNING: this deletes all project data. Remove this block if you do not
-- want the script to reset the database.
-- ---------------------------------------------------------------------
DROP TABLE IF EXISTS program_substance      CASCADE;
DROP TABLE IF EXISTS setback                CASCADE;
DROP TABLE IF EXISTS program_milestone      CASCADE;
DROP TABLE IF EXISTS counselling_session    CASCADE;
DROP TABLE IF EXISTS plan_goal              CASCADE;
DROP TABLE IF EXISTS treatment_plan         CASCADE;
DROP TABLE IF EXISTS program_stage_history  CASCADE;
DROP TABLE IF EXISTS counsellor_assignment  CASCADE;
DROP TABLE IF EXISTS discharge              CASCADE;
DROP TABLE IF EXISTS program                CASCADE;
DROP TABLE IF EXISTS substance              CASCADE;
DROP TABLE IF EXISTS milestone_type         CASCADE;
DROP TABLE IF EXISTS stage                  CASCADE;
DROP TABLE IF EXISTS counsellor             CASCADE;
DROP TABLE IF EXISTS individual             CASCADE;

-- =====================================================================
-- 1. Independent tables (no foreign keys to other tables)
-- =====================================================================

-- 1.1 individual ------------------------------------------------------
CREATE TABLE individual (
    individual_id  SERIAL       NOT NULL,
    first_name     VARCHAR(50)  NOT NULL,
    last_name      VARCHAR(50)  NOT NULL,
    date_of_birth  DATE         NOT NULL,
    gender         VARCHAR(10)  NOT NULL,
    cnic           VARCHAR(15),
    phone          VARCHAR(20),
    address_line   VARCHAR(100),
    city           VARCHAR(50),
    CONSTRAINT pk_individual        PRIMARY KEY (individual_id),
    CONSTRAINT uq_individual_cnic   UNIQUE (cnic),
    CONSTRAINT ck_individual_dob    CHECK (date_of_birth BETWEEN DATE '1900-01-01' AND CURRENT_DATE),
    CONSTRAINT ck_individual_gender CHECK (gender IN ('Male', 'Female', 'Other'))
);
COMMENT ON TABLE individual IS 'A person registered for rehabilitation. Personal data is stored once even if the person is admitted several times. Sensitive: dummy data only.';

-- 1.2 counsellor ------------------------------------------------------
CREATE TABLE counsellor (
    counsellor_id  SERIAL       NOT NULL,
    first_name     VARCHAR(50)  NOT NULL,
    last_name      VARCHAR(50)  NOT NULL,
    license_no     VARCHAR(30)  NOT NULL,
    phone          VARCHAR(20),
    specialization VARCHAR(50),
    max_caseload   INT          NOT NULL,
    db_username    VARCHAR(50)  NOT NULL,   -- FR-27 / BR-16: NOT NULL and UNIQUE
    CONSTRAINT pk_counsellor          PRIMARY KEY (counsellor_id),
    CONSTRAINT uq_counsellor_license  UNIQUE (license_no),
    CONSTRAINT uq_counsellor_dbuser   UNIQUE (db_username),
    CONSTRAINT ck_counsellor_caseload CHECK (max_caseload > 0)
);
COMMENT ON TABLE counsellor IS 'Staff member who conducts counselling. db_username is the counsellor''s PostgreSQL login name (not a password).';

-- 1.3 stage (lookup) --------------------------------------------------
CREATE TABLE stage (
    stage_id        SERIAL      NOT NULL,
    stage_name      VARCHAR(30) NOT NULL,
    sequence_order  INT         NOT NULL,
    description     TEXT,
    CONSTRAINT pk_stage          PRIMARY KEY (stage_id),
    CONSTRAINT uq_stage_name     UNIQUE (stage_name),
    CONSTRAINT uq_stage_sequence UNIQUE (sequence_order),
    CONSTRAINT ck_stage_name     CHECK (stage_name IN ('Assessment', 'Detoxification', 'Active Treatment', 'Reintegration')),
    CONSTRAINT ck_stage_sequence CHECK (sequence_order BETWEEN 1 AND 4)
);
COMMENT ON TABLE stage IS 'Fixed list of the four rehabilitation stages (FR-15).';

-- 1.4 milestone_type (lookup) -----------------------------------------
CREATE TABLE milestone_type (
    milestone_type_id SERIAL      NOT NULL,
    name              VARCHAR(60) NOT NULL,
    description       TEXT,
    CONSTRAINT pk_milestone_type      PRIMARY KEY (milestone_type_id),
    CONSTRAINT uq_milestone_type_name UNIQUE (name)
);
COMMENT ON TABLE milestone_type IS 'Catalog of milestones that can be achieved during rehabilitation (12 entries in the demo data).';

-- 1.5 substance (self-referencing hierarchy) --------------------------
CREATE TABLE substance (
    substance_id        SERIAL      NOT NULL,
    name                VARCHAR(50) NOT NULL,
    parent_substance_id INT,
    CONSTRAINT pk_substance        PRIMARY KEY (substance_id),
    CONSTRAINT uq_substance_name   UNIQUE (name),
    CONSTRAINT fk_substance_parent FOREIGN KEY (parent_substance_id)
        REFERENCES substance (substance_id) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT ck_substance_not_own_parent
        CHECK (parent_substance_id IS NULL OR parent_substance_id <> substance_id)   -- BR-15 (direct case)
);
COMMENT ON TABLE substance IS 'Substances arranged in a category hierarchy. Longer circular chains are blocked by a trigger in Phase 8 (BR-15).';

-- =====================================================================
-- 2. program and the tables that depend on it
-- =====================================================================

-- 2.1 program ---------------------------------------------------------
CREATE TABLE program (
    program_id       SERIAL      NOT NULL,
    individual_id    INT         NOT NULL,
    admission_date   DATE        NOT NULL,
    referral_source  VARCHAR(20),
    admission_notes  TEXT,
    status           VARCHAR(12) NOT NULL DEFAULT 'Active',
    CONSTRAINT pk_program            PRIMARY KEY (program_id),
    CONSTRAINT fk_program_individual FOREIGN KEY (individual_id)
        REFERENCES individual (individual_id) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT ck_program_admission  CHECK (admission_date <= CURRENT_DATE),
    CONSTRAINT ck_program_referral   CHECK (referral_source IN ('Self', 'Family', 'Hospital', 'Court', 'Other')),
    CONSTRAINT ck_program_status     CHECK (status IN ('Active', 'Discharged'))
);
-- BR-01: only one Active program per individual
CREATE UNIQUE INDEX uq_program_one_active_per_individual
    ON program (individual_id) WHERE status = 'Active';
COMMENT ON TABLE program IS 'One rehabilitation stay of an individual, from admission to discharge.';

-- 2.2 discharge (1:1 with program) ------------------------------------
CREATE TABLE discharge (
    program_id      INT         NOT NULL,
    discharge_date  DATE        NOT NULL,
    outcome         VARCHAR(25) NOT NULL,
    summary         TEXT        NOT NULL,
    CONSTRAINT pk_discharge         PRIMARY KEY (program_id),
    CONSTRAINT fk_discharge_program FOREIGN KEY (program_id)
        REFERENCES program (program_id) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT ck_discharge_date    CHECK (discharge_date <= CURRENT_DATE),
    CONSTRAINT ck_discharge_outcome CHECK (outcome IN ('Completed', 'Left Against Advice', 'Transferred', 'Referred')),
    CONSTRAINT ck_discharge_summary CHECK (btrim(summary) <> '')
);
COMMENT ON TABLE discharge IS 'The record that closes a program. At most one per program (the PK is also the FK).';

-- 2.3 counsellor_assignment (link table, R6) --------------------------
CREATE TABLE counsellor_assignment (
    assignment_id  SERIAL NOT NULL,
    program_id     INT    NOT NULL,
    counsellor_id  INT    NOT NULL,
    start_date     DATE   NOT NULL,
    end_date       DATE,                         -- NULL while current
    CONSTRAINT pk_counsellor_assignment PRIMARY KEY (assignment_id),
    CONSTRAINT fk_assignment_program    FOREIGN KEY (program_id)
        REFERENCES program (program_id)       ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_assignment_counsellor FOREIGN KEY (counsellor_id)
        REFERENCES counsellor (counsellor_id) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT ck_assignment_dates      CHECK (end_date IS NULL OR end_date >= start_date),
    -- BR-05: periods of one program never overlap (so only one current counsellor)
    CONSTRAINT ex_assignment_no_overlap
        EXCLUDE USING gist (program_id WITH =, (daterange(start_date, end_date, '[)')) WITH &&)
);
COMMENT ON TABLE counsellor_assignment IS 'Which counsellor handles which program, and for what period. end_date IS NULL means current.';

-- 2.4 program_stage_history (link table, R7) --------------------------
CREATE TABLE program_stage_history (
    program_id  INT  NOT NULL,
    seq_no      INT  NOT NULL,
    stage_id    INT  NOT NULL,
    start_date  DATE NOT NULL,
    end_date    DATE,                            -- NULL for the current stage
    reason      TEXT NOT NULL,
    CONSTRAINT pk_program_stage_history PRIMARY KEY (program_id, seq_no),
    CONSTRAINT fk_psh_program           FOREIGN KEY (program_id)
        REFERENCES program (program_id) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_psh_stage             FOREIGN KEY (stage_id)
        REFERENCES stage (stage_id)     ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT ck_psh_seq               CHECK (seq_no > 0),
    CONSTRAINT ck_psh_dates             CHECK (end_date IS NULL OR end_date >= start_date),   -- BR-03
    CONSTRAINT ck_psh_reason            CHECK (btrim(reason) <> ''),                          -- BR-03
    -- BR-02: stage periods of one program never overlap (so only one current stage)
    CONSTRAINT ex_psh_no_overlap
        EXCLUDE USING gist (program_id WITH =, (daterange(start_date, end_date, '[)')) WITH &&)
);
COMMENT ON TABLE program_stage_history IS 'History of stages a program has passed through. Each row is one period in one stage.';

-- 2.5 treatment_plan --------------------------------------------------
CREATE TABLE treatment_plan (
    plan_id        SERIAL NOT NULL,
    program_id     INT    NOT NULL,
    version_no     INT    NOT NULL DEFAULT 1,
    counsellor_id  INT    NOT NULL,
    start_date     DATE   NOT NULL,
    end_date       DATE,                         -- NULL for the active version
    review_date    DATE   NOT NULL,
    CONSTRAINT pk_treatment_plan      PRIMARY KEY (plan_id),
    CONSTRAINT uq_plan_program_version UNIQUE (program_id, version_no),                      -- BR-06
    CONSTRAINT fk_plan_program        FOREIGN KEY (program_id)
        REFERENCES program (program_id)       ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_plan_counsellor     FOREIGN KEY (counsellor_id)
        REFERENCES counsellor (counsellor_id) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT ck_plan_version        CHECK (version_no > 0),
    CONSTRAINT ck_plan_dates          CHECK (end_date IS NULL OR end_date >= start_date),     -- BR-07
    CONSTRAINT ck_plan_review         CHECK (review_date > start_date),                       -- BR-07
    -- BR-06: plan periods of one program never overlap (so only one active plan)
    CONSTRAINT ex_plan_no_overlap
        EXCLUDE USING gist (program_id WITH =, (daterange(start_date, end_date, '[)')) WITH &&)
);
COMMENT ON TABLE treatment_plan IS 'A treatment plan for a program. A revision creates a new version and the old one is kept.';

-- 2.6 plan_goal (weak entity of treatment_plan) -----------------------
CREATE TABLE plan_goal (
    plan_id      INT         NOT NULL,
    goal_no      INT         NOT NULL,
    description  TEXT        NOT NULL,
    target_date  DATE        NOT NULL,
    status       VARCHAR(10) NOT NULL DEFAULT 'Pending',
    achieved_on  DATE,
    CONSTRAINT pk_plan_goal      PRIMARY KEY (plan_id, goal_no),
    CONSTRAINT fk_goal_plan      FOREIGN KEY (plan_id)
        REFERENCES treatment_plan (plan_id) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT ck_goal_no        CHECK (goal_no > 0),
    CONSTRAINT ck_goal_status    CHECK (status IN ('Pending', 'Achieved', 'Missed')),
    -- BR-07: achieved_on is filled if and only if the status is Achieved, and is not in the future
    CONSTRAINT ck_goal_achieved  CHECK ((status = 'Achieved') = (achieved_on IS NOT NULL)),
    CONSTRAINT ck_goal_achieved_not_future CHECK (achieved_on IS NULL OR achieved_on <= CURRENT_DATE)
);
COMMENT ON TABLE plan_goal IS 'A recovery goal that belongs to one treatment plan version (weak entity).';

-- 2.7 counselling_session ---------------------------------------------
CREATE TABLE counselling_session (
    session_id     SERIAL      NOT NULL,
    program_id     INT         NOT NULL,
    counsellor_id  INT         NOT NULL,
    session_date   DATE        NOT NULL,
    start_time     TIME        NOT NULL,
    end_time       TIME        NOT NULL,
    status         VARCHAR(10) NOT NULL DEFAULT 'Scheduled',
    notes          TEXT,
    CONSTRAINT pk_counselling_session PRIMARY KEY (session_id),
    CONSTRAINT fk_session_program     FOREIGN KEY (program_id)
        REFERENCES program (program_id)       ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_session_counsellor  FOREIGN KEY (counsellor_id)
        REFERENCES counsellor (counsellor_id) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT ck_session_times       CHECK (end_time > start_time),                          -- BR-09
    CONSTRAINT ck_session_status      CHECK (status IN ('Scheduled', 'Attended', 'Missed', 'Cancelled')),
    -- BR-09: Attended or Missed only when the session date is not in the future
    CONSTRAINT ck_session_attendance_date
        CHECK (status IN ('Scheduled', 'Cancelled') OR session_date <= CURRENT_DATE)
);
COMMENT ON TABLE counselling_session IS 'A counselling session for the individual in a program, conducted by a counsellor. Starts as Scheduled.';

-- 2.8 program_milestone (link table, R10) -----------------------------
CREATE TABLE program_milestone (
    program_id         INT  NOT NULL,
    milestone_type_id  INT  NOT NULL,
    achieved_on        DATE NOT NULL,
    notes              TEXT,
    CONSTRAINT pk_program_milestone  PRIMARY KEY (program_id, milestone_type_id),
    CONSTRAINT fk_pm_program         FOREIGN KEY (program_id)
        REFERENCES program (program_id)               ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_pm_milestone_type  FOREIGN KEY (milestone_type_id)
        REFERENCES milestone_type (milestone_type_id) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT ck_pm_achieved        CHECK (achieved_on <= CURRENT_DATE)
);
COMMENT ON TABLE program_milestone IS 'A milestone achieved by a program, with the date it was achieved.';

-- 2.9 setback ---------------------------------------------------------
CREATE TABLE setback (
    setback_id      SERIAL      NOT NULL,
    program_id      INT         NOT NULL,
    setback_date    DATE        NOT NULL,
    setback_type    VARCHAR(10) NOT NULL,
    description     TEXT,
    response_taken  TEXT,
    CONSTRAINT pk_setback         PRIMARY KEY (setback_id),
    CONSTRAINT fk_setback_program FOREIGN KEY (program_id)
        REFERENCES program (program_id) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT ck_setback_date    CHECK (setback_date <= CURRENT_DATE),
    CONSTRAINT ck_setback_type    CHECK (setback_type IN ('Relapse', 'Craving', 'Other'))
);
COMMENT ON TABLE setback IS 'A setback during rehabilitation such as a relapse. Recording one never ends the program (BR-12).';

-- 2.10 program_substance (link table, R12) -----------------------------
CREATE TABLE program_substance (
    program_id    INT     NOT NULL,
    substance_id  INT     NOT NULL,
    is_primary    BOOLEAN NOT NULL DEFAULT false,
    CONSTRAINT pk_program_substance PRIMARY KEY (program_id, substance_id),
    CONSTRAINT fk_ps_program        FOREIGN KEY (program_id)
        REFERENCES program (program_id)     ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_ps_substance      FOREIGN KEY (substance_id)
        REFERENCES substance (substance_id) ON DELETE RESTRICT ON UPDATE RESTRICT
);
-- BR-13: at most one primary substance per program
CREATE UNIQUE INDEX uq_program_one_primary_substance
    ON program_substance (program_id) WHERE is_primary;
COMMENT ON TABLE program_substance IS 'The substances involved in a program. At most one is primary.';
