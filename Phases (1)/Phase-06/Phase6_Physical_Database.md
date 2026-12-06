# Phase 6: Physical Database (DDL) and Sample Data
## Rehabilitation and Recovery Management System

**Group:** Group 9
**Members:** Ayesha Iqbal (BCSF25M002) and Urba Rashid (BCSF25M040)
**Phase role:** Database Developer
**DBMS:** PostgreSQL 13 or later (tested on PostgreSQL 18 in pgAdmin 4; the `btree_gist` extension is needed)
**Repository:** https://github.com/ayesha-iqbal313/Rehabilitation-and-Recovery-Management-System
**Rule numbers:** `BR-xx` in this document is a rule of the Phase 3 document (BR-01 to BR-17). The business rules of the requirements document are written as "SRS BR-xx". Phase 5, section 7.2 maps one list to the other.

---

## 1. Deliverables

| File | Purpose |
|---|---|
| `Group9_Phase6_V1_schema.sql` | Creates the 15 tables of the Phase 5 schema with keys, foreign keys, NOT NULL, DEFAULT, CHECK, UNIQUE, exclusion constraints and partial unique indexes |
| `Group9_Phase6_V1_sample_data.sql` | Loads the dummy dataset (1,331 rows) with the row counts planned in the requirements document, section 5.5 |
| `Group9_Phase6_V1_verification.sql` | Checks row counts, checks data consistency, and runs 17 negative tests that must be rejected. Runs inside a transaction that is rolled back |
| `Group9_Phase6_V1.pdf` (this document) | Design notes, evidence of the runs (section 6) and the data dictionary (section 7) |

**What the project document asks for in Phase 6, and where it is covered**

| Requirement | Where it is covered |
|---|---|
| Complete DDL with PK, FK, UNIQUE, NOT NULL, CHECK and DEFAULT | `Group9_Phase6_V1_schema.sql`, described in sections 2.1 and 2.2 |
| Sample data: 30 to 50 rows in the main tables and at least 500 rows in the largest table | Section 3.1: main tables have 50 to 110 rows and `counselling_session` has 600 |
| Screenshot proof that the scripts run on a clean database without errors | Section 6 |
| Data dictionary (table, column, type, meaning, constraints) | Section 7: 15 tables and 82 columns |

**How to run** (on a new, empty database)

```
createdb rehab_recovery
psql -d rehab_recovery -f Group9_Phase6_V1_schema.sql
psql -d rehab_recovery -f Group9_Phase6_V1_sample_data.sql
psql -d rehab_recovery -f Group9_Phase6_V1_verification.sql
```

In pgAdmin 4, create the database, open its Query Tool, then open each file in the **same** Query Tool tab and press F5, in the order above. The schema script starts with `DROP TABLE IF EXISTS ... CASCADE` for every project table so it can be re-run. Remove that block if you do not want it to reset the database.

---

## 2. Physical Design

### 2.1 Tables, keys and types

Data types, nullability and defaults are exactly those of the submitted Phase 3 and the Phase 4 ERD, with one exception: `counsellor.db_username` is NOT NULL (section 2.3). The physical tables therefore match the ERD and the Phase 5 schema. Every `SERIAL` primary key is named `tablename_id`. Every constraint has an explicit name (`pk_`, `fk_`, `uq_`, `ck_`, `ex_` prefixes), so an error message points straight to the broken rule.

| Table | Primary key | Foreign keys |
|---|---|---|
| individual | individual_id | none |
| counsellor | counsellor_id | none |
| stage | stage_id | none |
| milestone_type | milestone_type_id | none |
| substance | substance_id | parent_substance_id → substance |
| program | program_id | individual_id → individual |
| discharge | program_id | program_id → program |
| counsellor_assignment | assignment_id | program_id → program; counsellor_id → counsellor |
| program_stage_history | (program_id, seq_no) | program_id → program; stage_id → stage |
| treatment_plan | plan_id | program_id → program; counsellor_id → counsellor |
| plan_goal | (plan_id, goal_no) | plan_id → treatment_plan |
| counselling_session | session_id | program_id → program; counsellor_id → counsellor |
| program_milestone | (program_id, milestone_type_id) | program_id → program; milestone_type_id → milestone_type |
| setback | setback_id | program_id → program |
| program_substance | (program_id, substance_id) | program_id → program; substance_id → substance |

All 17 foreign keys use `ON DELETE RESTRICT ON UPDATE RESTRICT` (history is never deleted, BR-16).

The tables are created in dependency order: tables without foreign keys first, then `program`, then everything that points to `program`.

### 2.2 Where each business rule is implemented

A rule that compares columns of one row, or one table's rows with each other, is a declarative constraint and is built in this phase. A rule that has to look at another table needs a trigger and is built in Phase 8 (advanced features), as the project marks table lists triggers under Phase 8.

| Rule | Built now (Phase 6) | Left for Phase 8 |
|---|---|---|
| BR-01 one Active program per individual | Partial unique index `uq_program_one_active_per_individual` | Trigger: new admission not before the previous discharge |
| BR-02 one current stage, no overlapping stage periods | Exclusion constraint `ex_psh_no_overlap` | |
| BR-03 stage change needs a reason and valid dates | NOT NULL, `ck_psh_reason`, `ck_psh_dates` | |
| BR-04 counsellor caseload limit | | Trigger on counsellor_assignment and counsellor |
| BR-05 one current counsellor, no overlapping assignments | Exclusion constraint `ex_assignment_no_overlap` | Closing the assignment at discharge (BR-17 trigger) |
| BR-06 one active plan, unique version numbers | Exclusion constraint `ex_plan_no_overlap`, `uq_plan_program_version` | |
| BR-07 plan and goal date rules | `ck_plan_dates`, `ck_plan_review`, `ck_goal_achieved`, `ck_goal_achieved_not_future` | |
| BR-08 closed plans cannot be edited | | Triggers on treatment_plan and plan_goal |
| BR-09 session times and status | `ck_session_times`, `ck_session_status`, `ck_session_attendance_date` | |
| BR-10 no record before admission, no future events | CHECK "not in the future" on admission, setback, milestone, discharge and goal dates | Triggers for "not before admission date" and "admission_date and individual_id cannot change" |
| BR-11 discharge rules | `ck_discharge_outcome`, `ck_discharge_summary`, `ck_discharge_date` | Triggers on program and discharge |
| BR-12 a setback never ends a program | Nothing in the schema links setback to program status | Setback procedure and test case |
| BR-13 one primary substance | Partial unique index `uq_program_one_primary_substance` | |
| BR-14 allowed values and ranges | All CHECK lists (gender, referral_source, status, session status, goal status, setback_type, outcome, max_caseload, date of birth) | |
| BR-15 no circular substance hierarchy | `ck_substance_not_own_parent` | Trigger for longer cycles |
| BR-16 history is never deleted | All foreign keys use RESTRICT | BEFORE DELETE triggers on the history tables |
| BR-17 effects of discharge | | Triggers and the discharge procedure |
| FR-27 / SRS BR-16 unique, mandatory database login name | `db_username` NOT NULL and `uq_counsellor_dbuser` UNIQUE | Mapping of `SESSION_USER` to this value in the security design |

The overlap rules use `daterange(start_date, end_date, '[)')`, which matches the Phase 3 convention that a record covers the days from `start_date` up to, but not including, `end_date`. An empty `end_date` becomes an open-ended range, so an open period overlaps every later period. That is why one exclusion constraint also guarantees "only one current row".

### 2.3 Differences from the earlier phase documents (change log)

| # | Difference | Reason | What to update |
|---|---|---|---|
| 1 | `counsellor.db_username` is **NOT NULL** (and UNIQUE) | The requirements document says so in FR-27, BR-16 and NFR-07. The submitted Phase 3 attribute table and Phase 4 ERD show the column as nullable | Phases 3 and 4 are already submitted and are not changed. This DDL, Phase 5 and the data dictionary follow the requirements document. The difference is recorded here, in Phase 5 section 8, and in the final report (changes since Phase 4) |
| 2 | Extra CHECKs on `stage` (name in the four values, sequence_order 1 to 4) and positive-number CHECKs on `version_no`, `goal_no` and `seq_no` | Phase 3 describes these values in its notes and these numbers always start at 1. The checks make the notes enforceable | Nothing to update. Phase 3 already describes these values in its notes; the checks only enforce them |
| 3 | Table comments (`COMMENT ON TABLE`) | Documentation visible in `\dt+` | None |
| 4 | `(program_id, start_date)` is not a key of `counsellor_assignment`, `program_stage_history` or `treatment_plan` | A period may start and end on the same day (`end_date >= start_date`), so two rows of one program can share a start date. Only `(program_id, version_no)` is declared unique | Recorded in Phase 5 (sections 2, 4, 6 and 8.3). No change to Phase 3 |

### 2.4 Not in this phase

- **Indexes for speed.** Primary keys, UNIQUE constraints, the two partial unique indexes and the exclusion constraints already create indexes. PostgreSQL does not index foreign-key columns by itself, so the candidate indexes named in the requirements (section 5.5) and the `EXPLAIN (ANALYZE, BUFFERS)` comparison belong to Phase 7 (queries, views and indexes), where the real queries exist.
- **Roles and permissions** (Admission Staff, Counsellor, Authorized Report Viewer) belong to the security design.

---

## 3. Sample Data

All data is invented (NFR-04): names, CNICs, phone numbers and addresses are dummy values. The file uses explicit keys so foreign keys are readable, and moves each sequence forward at the end with `setval`, so later `INSERT` statements without a key work.

### 3.1 Row counts

| Table | Rows | Table | Rows |
|---|---:|---|---:|
| individual | 50 | treatment_plan | 55 |
| program | 55 | plan_goal | 110 |
| counsellor | 30 | counselling_session | 600 |
| counsellor_assignment | 55 | milestone_type | 12 |
| stage | 4 | program_milestone | 90 |
| program_stage_history | 110 | setback | 50 |
| substance | 20 | discharge | 30 |
| program_substance | 60 | | |

These match the planned dataset in the requirements document. `counselling_session` is the largest table with 600 rows, which meets the "at least 500 rows in the largest table" requirement.

### 3.2 What the data contains

| Area | Content |
|---|---|
| Individuals and programs | 50 individuals and 55 programs. Five individuals were admitted twice. Their first program is discharged and the second is active. 30 programs are Discharged and 25 are Active |
| Counsellors | 30 counsellors with `counsellor_01` to `counsellor_30` as database usernames. Six counsellors (ids 1 to 6) are exactly at their maximum caseload; the others have free places. No counsellor is above the limit |
| Stages | Every program has two stage periods. The four combinations used are Assessment to Detoxification (16 programs), Assessment to Active Treatment (7), Detoxification to Active Treatment (20) and Active Treatment to Reintegration (12) |
| Treatment plans | 55 plan versions: 50 programs have an initial plan and 5 of them (programs 22, 28, 33, 36 and 39) also have a revised version. Five very recent active programs (46 to 50) have no plan yet. Each plan has two goals (61 Achieved, 23 Missed, 26 Pending) |
| Sessions | 550 past sessions (385 Attended, 80 Missed, 85 Cancelled) and 50 Scheduled sessions in the future for the 25 active programs. About 8% of sessions were conducted by a covering counsellor, which is allowed by the Phase 3 design |
| Milestones | 90 achievements using the 12-entry catalog of the requirements document. The two reintegration milestones appear only for programs that reached the Reintegration stage |
| Setbacks | 50 setbacks (27 Relapse, 15 Craving, 8 Other). Twelve relapses fall within 30 days of the start of Active Treatment, so sample question 3 of the proposal returns results |
| Discharges | 30 discharges: 14 Completed, 9 Left Against Advice, 4 Transferred, 3 Referred, each with a summary |
| Substances | A hierarchy of 6 categories (Opioids, Stimulants, Depressants, Cannabinoids, Hallucinogens, Inhalants) and 14 specific substances. Every program has exactly one primary substance, and 5 programs have a second one |

### 3.3 Rules the data already respects

The data is valid for the Phase 8 triggers as well as for the Phase 6 constraints:

- one Active program per individual, and a re-admission starts after the previous discharge
- every Discharged program has a discharge row, and its last stage, assignment and plan end on the discharge date
- discharged programs have no Scheduled session, and Scheduled sessions exist only for active programs and only in the future
- nothing is dated before the program's admission date, a goal's dates are not before its plan starts, and nobody is admitted before their date of birth
- closed plan versions have no Pending goals
- no counsellor has two sessions at the same date and hour, and no program has two sessions on the same day

**Two things to know when loading.**
1. The CHECK constraints compare with `CURRENT_DATE`. Past events in the file are dated up to 4 December 2026 and Scheduled sessions start on 7 December 2026, so the file loads on 5 December 2026 or later. Loading it earlier would fail the "not in the future" checks.
2. Rows are inserted directly with their final status (for example `Discharged`). The Phase 8 status and discharge triggers would reject that during a bulk load, so **create the triggers after loading this file**.

---

## 4. Verification

`Group9_Phase6_V1_verification.sql` has four parts.

| Part | What it does | Expected result |
|---|---|---|
| A | Compares each table's row count with the planned count | Every row says OK |
| B | 17 consistency queries for the rules that need triggers later: caseload limit, status and discharge agree, discharged programs fully closed, no dates before admission, one primary substance, no circular hierarchy, and so on | Every `violations` value is 0 |
| C | 17 negative tests, each trying one bad statement: second active program, overlapping assignment, stage and plan, repeated plan version, session ending before it starts, future Attended session, Achieved goal without date, second primary substance, own-parent substance, invalid gender, missing foreign key, delete of a referenced row, blank stage reason, `max_caseload` 0, duplicate `db_username`, invalid discharge outcome | Seventeen `NOTICE: PASS ...` lines and no `FAIL` |
| D | Prints the database size (the requirements estimate 5 to 20 MB) | A size in that range |

Because the script ends with `ROLLBACK`, it can be run any number of times without changing the data.

**How the files were checked.** The sample data was generated with a script (fixed random seed, so it is reproducible) and then checked by a separate program against every rule in section 3.3 and all CHECK, UNIQUE, foreign-key and overlap rules of the schema: no problems were found. The three scripts were then run by the group on PostgreSQL 18 in pgAdmin 4. The schema and the data loaded without errors, and the Part C output is shown in section 6 (Figure 3).

---

## 5. Hand-over to the Next Phases

| Phase | Uses from Phase 6 |
|---|---|
| Phase 7: queries, views and indexes | The loaded tables and data. Add the foreign-key and partial indexes after a before/after `EXPLAIN (ANALYZE, BUFFERS)` test |
| Phase 8: procedures, triggers, transactions | The "Left for Phase 8" column of section 2.2. Create the triggers after loading the sample data |
| Phase 9: application layer and testing | Part C of the verification script as the starting point for the constraint test cases |

---

## 6. Evidence That the Scripts Run Without Errors

The figures were taken in pgAdmin 4 on PostgreSQL 18, in database `phase1`. Each script was opened in the same Query Tool tab and run with F5, in the order schema, data, verification. The schema script starts by dropping any earlier copy of the project tables, so it gives the same result on an empty database and on a database from a previous run. The editor tabs in the figures show the original file names (`Phase6_01_schema.sql` and so on); the files were later renamed to the `Group9_Phase6_V1_...` names, and only the file-name text inside the header comments changed.

![Figure 1. Schema script run](screenshots/fig1_schema.png)

**Figure 1. Schema script (`Group9_Phase6_V1_schema.sql`).** The Messages tab ends with `COMMENT` and "Query returned successfully", with no error.

![Figure 2. Sample data script run](screenshots/fig2_data.png)

**Figure 2. Sample data script (`Group9_Phase6_V1_sample_data.sql`).** The Messages tab ends with `COMMIT` and no error.

![Figure 3. Verification script output (Part C)](screenshots/fig3_verification.png)

**Figure 3. Verification script, Part C (negative tests).** All 17 bad statements (C1 to C17) are rejected and the script prints PASS for each. The script ends with ROLLBACK, so no data changes.

![Figure 4. Part A row counts](screenshots/fig4_partA.png)

**Figure 4. Verification script, Part A (row counts).** The Data Output grid shows OK for all 15 tables.

![Figure 5. Part B consistency checks](screenshots/fig5_partB.png)

**Figure 5. Verification script, Part B (consistency checks).** The Data Output grid shows 0 for every `violations` value.

---

## 7. Data Dictionary

Each table is listed with its purpose, every column with its data type and meaning, and its constraints. PK is primary key and FK is foreign key. All foreign keys use ON DELETE RESTRICT and ON UPDATE RESTRICT. "Today" in a CHECK means the date on which the row is inserted (`CURRENT_DATE`).

### D.1 `individual`

**Purpose:** A person registered for rehabilitation. Personal data is stored once even if the person is admitted again. Dummy data only.

| Column | Data type | Meaning | Constraints |
|---|---|---|---|
| `individual_id` | SERIAL | Surrogate identifier of the individual. | PK, NOT NULL, auto-numbered |
| `first_name` | VARCHAR(50) | Given name. | NOT NULL |
| `last_name` | VARCHAR(50) | Family name. | NOT NULL |
| `date_of_birth` | DATE | Date of birth. Age is calculated from it and is not stored. | NOT NULL; CHECK between 1900-01-01 and today |
| `gender` | VARCHAR(10) | Gender as recorded at registration. | NOT NULL; CHECK in ('Male','Female','Other') |
| `cnic` | VARCHAR(15) | National identity card number (dummy values in the sample data). | NULL allowed; UNIQUE |
| `phone` | VARCHAR(20) | Contact phone number. | NULL allowed |
| `address_line` | VARCHAR(100) | Street address (house, street, area). | NULL allowed |
| `city` | VARCHAR(50) | City of residence. | NULL allowed |

**Table-level rule:** Unique index on cnic (NULLs allowed more than once).

### D.2 `counsellor`

**Purpose:** A counsellor who conducts sessions and owns treatment plans. Each counsellor has a personal PostgreSQL login.

| Column | Data type | Meaning | Constraints |
|---|---|---|---|
| `counsellor_id` | SERIAL | Surrogate identifier of the counsellor. | PK, NOT NULL, auto-numbered |
| `first_name` | VARCHAR(50) | Given name. | NOT NULL |
| `last_name` | VARCHAR(50) | Family name. | NOT NULL |
| `license_no` | VARCHAR(30) | Professional licence number. | NOT NULL; UNIQUE |
| `phone` | VARCHAR(20) | Contact phone number. | NULL allowed |
| `specialization` | VARCHAR(50) | Area of counselling expertise. | NULL allowed |
| `max_caseload` | INT | Largest number of Active programs the counsellor may handle at one time (BR-04). | NOT NULL; CHECK > 0 |
| `db_username` | VARCHAR(50) | The counsellor's PostgreSQL login name, used to identify them through SESSION_USER. It is a name, not a password. Called `database_username` in the requirements document (FR-27, SRS BR-16). | NOT NULL; UNIQUE |

### D.3 `stage`

**Purpose:** Fixed list of the four rehabilitation stages (FR-15).

| Column | Data type | Meaning | Constraints |
|---|---|---|---|
| `stage_id` | SERIAL | Identifier of the stage. | PK, NOT NULL, auto-numbered |
| `stage_name` | VARCHAR(30) | Name of the stage. | NOT NULL; UNIQUE; CHECK in ('Assessment','Detoxification','Active Treatment','Reintegration') |
| `sequence_order` | INT | Normal order of the stage in a recovery journey (1 to 4). | NOT NULL; UNIQUE; CHECK between 1 and 4 |
| `description` | TEXT | What happens in this stage. | NULL allowed |

### D.4 `milestone_type`

**Purpose:** Catalog of milestones that can be achieved during rehabilitation (12 entries in the sample data).

| Column | Data type | Meaning | Constraints |
|---|---|---|---|
| `milestone_type_id` | SERIAL | Identifier of the milestone type. | PK, NOT NULL, auto-numbered |
| `name` | VARCHAR(60) | Name of the milestone, for example 'Recovery goal achieved'. | NOT NULL; UNIQUE |
| `description` | TEXT | Meaning of the milestone. | NULL allowed |

### D.5 `substance`

**Purpose:** Substances arranged as a category hierarchy (for example Opioids with Heroin and Opium under it). Self-referencing table (R13).

| Column | Data type | Meaning | Constraints |
|---|---|---|---|
| `substance_id` | SERIAL | Identifier of the substance or category. | PK, NOT NULL, auto-numbered |
| `name` | VARCHAR(50) | Name of the substance or category. | NOT NULL; UNIQUE |
| `parent_substance_id` | INT | The category this substance belongs to. NULL for top-level categories. | NULL allowed; FK to substance(substance_id), RESTRICT; CHECK not equal to substance_id |

### D.6 `program`

**Purpose:** One rehabilitation stay of an individual, from admission to discharge. A readmission is a new program.

| Column | Data type | Meaning | Constraints |
|---|---|---|---|
| `program_id` | SERIAL | Identifier of the program. | PK, NOT NULL, auto-numbered |
| `individual_id` | INT | The individual admitted. | NOT NULL; FK to individual(individual_id), RESTRICT |
| `admission_date` | DATE | Date of admission. | NOT NULL; CHECK not in the future |
| `referral_source` | VARCHAR(20) | How the individual came to the service. | NULL allowed; CHECK in ('Self','Family','Hospital','Court','Other') |
| `admission_notes` | TEXT | Free-text notes taken at admission. | NULL allowed |
| `status` | VARCHAR(12) | Whether the program is running or finished. | NOT NULL; DEFAULT 'Active'; CHECK in ('Active','Discharged') |

**Table-level rule:** Partial unique index uq_program_one_active_per_individual on (individual_id) WHERE status = 'Active' (BR-01).

### D.7 `discharge`

**Purpose:** The record that closes a program. At most one per program (1:1, R2).

| Column | Data type | Meaning | Constraints |
|---|---|---|---|
| `program_id` | INT | The program being closed. It is both the key and the link to program. | PK, NOT NULL; FK to program(program_id), RESTRICT |
| `discharge_date` | DATE | Date of discharge. | NOT NULL; CHECK not in the future |
| `outcome` | VARCHAR(25) | How the program ended. | NOT NULL; CHECK in ('Completed','Left Against Advice','Transferred','Referred') |
| `summary` | TEXT | Brief discharge summary, required before the program can be marked completed (FR-23, BR-11). | NOT NULL; CHECK not blank |

### D.8 `counsellor_assignment`

**Purpose:** Which counsellor handles which program, and for what period (R6). History is kept when the counsellor changes.

| Column | Data type | Meaning | Constraints |
|---|---|---|---|
| `assignment_id` | SERIAL | Identifier of the assignment. | PK, NOT NULL, auto-numbered |
| `program_id` | INT | The program being handled. | NOT NULL; FK to program(program_id), RESTRICT |
| `counsellor_id` | INT | The counsellor handling it. | NOT NULL; FK to counsellor(counsellor_id), RESTRICT |
| `start_date` | DATE | First day of the assignment. | NOT NULL |
| `end_date` | DATE | Day the assignment ended, which is also the day the next one starts. The period does not include this day. NULL means the assignment is current. | NULL allowed; CHECK end_date >= start_date |

**Table-level rule:** Exclusion constraint ex_assignment_no_overlap: periods of one program cannot overlap (BR-05).

### D.9 `program_stage_history`

**Purpose:** History of the stages a program has passed through (R7). One row is one period in one stage.

| Column | Data type | Meaning | Constraints |
|---|---|---|---|
| `program_id` | INT | The program. | PK (part), NOT NULL; FK to program(program_id), RESTRICT |
| `seq_no` | INT | Order of this period within the program (1, 2, 3, ...). The same stage can appear twice. | PK (part), NOT NULL; CHECK > 0 |
| `stage_id` | INT | The stage the program was in. | NOT NULL; FK to stage(stage_id), RESTRICT |
| `start_date` | DATE | First day in this stage. | NOT NULL |
| `end_date` | DATE | Day the stage ended, which is also the day the next stage starts. The period does not include this day. NULL for the current stage. | NULL allowed; CHECK end_date >= start_date |
| `reason` | TEXT | Why the stage changed (BR-03). | NOT NULL; CHECK not blank |

**Table-level rule:** Exclusion constraint ex_psh_no_overlap: stage periods of one program cannot overlap (BR-02).

### D.10 `treatment_plan`

**Purpose:** A treatment plan for a program (R3). A revision creates a new version and the old version is kept (BR-06).

| Column | Data type | Meaning | Constraints |
|---|---|---|---|
| `plan_id` | SERIAL | Identifier of the plan version. | PK, NOT NULL, auto-numbered |
| `program_id` | INT | The program the plan belongs to. | NOT NULL; FK to program(program_id), RESTRICT |
| `version_no` | INT | Version number of the plan within the program. | NOT NULL; DEFAULT 1; CHECK > 0; UNIQUE with program_id |
| `counsellor_id` | INT | The counsellor responsible for this version. | NOT NULL; FK to counsellor(counsellor_id), RESTRICT |
| `start_date` | DATE | First day this version applies. | NOT NULL |
| `end_date` | DATE | Day this version ended, which is also the day the next version starts. The period does not include this day. NULL for the active version. | NULL allowed; CHECK end_date >= start_date |
| `review_date` | DATE | Planned date to review the plan. | NOT NULL; CHECK > start_date |

**Table-level rule:** UNIQUE (program_id, version_no). Exclusion constraint ex_plan_no_overlap: plan periods of one program cannot overlap.

### D.11 `plan_goal`

**Purpose:** A recovery goal that belongs to one plan version. Weak entity of treatment_plan (R4).

| Column | Data type | Meaning | Constraints |
|---|---|---|---|
| `plan_id` | INT | The plan version the goal belongs to. | PK (part), NOT NULL; FK to treatment_plan(plan_id), RESTRICT |
| `goal_no` | INT | Number of the goal within the plan (1, 2, 3, ...). | PK (part), NOT NULL; CHECK > 0 |
| `description` | TEXT | The goal to be reached. | NOT NULL |
| `target_date` | DATE | Date by which the goal should be reached. | NOT NULL |
| `status` | VARCHAR(10) | Progress of the goal. | NOT NULL; DEFAULT 'Pending'; CHECK in ('Pending','Achieved','Missed') |
| `achieved_on` | DATE | Date the goal was achieved. | NULL allowed; CHECK filled exactly when status = 'Achieved'; CHECK not in the future |

### D.12 `counselling_session`

**Purpose:** A counselling session for the individual in a program, held by a counsellor (R8, R9). It starts as Scheduled.

| Column | Data type | Meaning | Constraints |
|---|---|---|---|
| `session_id` | SERIAL | Identifier of the session. | PK, NOT NULL, auto-numbered |
| `program_id` | INT | The program the session belongs to. | NOT NULL; FK to program(program_id), RESTRICT |
| `counsellor_id` | INT | The counsellor who held or will hold the session (may be a covering counsellor). | NOT NULL; FK to counsellor(counsellor_id), RESTRICT |
| `session_date` | DATE | Day of the session. | NOT NULL |
| `start_time` | TIME | Start time. | NOT NULL |
| `end_time` | TIME | End time. | NOT NULL; CHECK end_time > start_time |
| `status` | VARCHAR(10) | Session state. Attended and Missed are recorded only for sessions that are not in the future. | NOT NULL; DEFAULT 'Scheduled'; CHECK in ('Scheduled','Attended','Missed','Cancelled'); CHECK Attended or Missed only when session_date <= today |
| `notes` | TEXT | Counsellor's notes on the session. | NULL allowed |

### D.13 `program_milestone`

**Purpose:** A milestone achieved during a program, with its date (R10).

| Column | Data type | Meaning | Constraints |
|---|---|---|---|
| `program_id` | INT | The program. | PK (part), NOT NULL; FK to program(program_id), RESTRICT |
| `milestone_type_id` | INT | The milestone achieved. | PK (part), NOT NULL; FK to milestone_type(milestone_type_id), RESTRICT |
| `achieved_on` | DATE | Date the milestone was achieved. | NOT NULL; CHECK not in the future |
| `notes` | TEXT | Optional notes. | NULL allowed |

### D.14 `setback`

**Purpose:** A setback during rehabilitation, such as a relapse (R11). Recording one never ends the program (BR-12).

| Column | Data type | Meaning | Constraints |
|---|---|---|---|
| `setback_id` | SERIAL | Identifier of the setback. | PK, NOT NULL, auto-numbered |
| `program_id` | INT | The program in which it happened. | NOT NULL; FK to program(program_id), RESTRICT |
| `setback_date` | DATE | Date of the setback. | NOT NULL; CHECK not in the future |
| `setback_type` | VARCHAR(10) | Kind of setback. | NOT NULL; CHECK in ('Relapse','Craving','Other') |
| `description` | TEXT | What happened. | NULL allowed |
| `response_taken` | TEXT | What the counsellor did in response. | NULL allowed |

### D.15 `program_substance`

**Purpose:** The substances involved in a program (R12). At most one is marked primary.

| Column | Data type | Meaning | Constraints |
|---|---|---|---|
| `program_id` | INT | The program. | PK (part), NOT NULL; FK to program(program_id), RESTRICT |
| `substance_id` | INT | The substance involved. | PK (part), NOT NULL; FK to substance(substance_id), RESTRICT |
| `is_primary` | BOOLEAN | True for the main substance of the program. | NOT NULL; DEFAULT false |

**Table-level rule:** Partial unique index uq_program_one_primary_substance on (program_id) WHERE is_primary (BR-13).
