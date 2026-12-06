# Phase 5: Relational Schema and Normalization
## Rehabilitation and Recovery Management System

**Group:** Group 9
**Members:** Ayesha Iqbal (BCSF25M002) and Urba Rashid (BCSF25M040)
**Phase role:** Data Architect
**DBMS:** PostgreSQL
**Repository:** https://github.com/ayesha-iqbal313/Rehabilitation-and-Recovery-Management-System

**Notes for reading this document**
- This phase converts the Phase 4 ERD (15 entities, relationships R1 to R13) into a relational schema and shows that the schema is normalized. Entity names, attribute names, data types and constraints are those of the submitted Phase 3 and the Phase 4 ERD, with the one difference described in section 8 (`counsellor.db_username` is NOT NULL, as FR-27 requires). Phases 1 to 4 are not changed by this document. The Phase 6 DDL implements exactly the schema of section 3.
- Names follow the Phase 3 convention: lowercase with underscores. Every generated key is a SERIAL column named `tablename_id`. Link tables, the weak entity and the one-to-one table `discharge` use keys made of existing columns.
- **Notation.** `PK` is primary key, `FK` is foreign key, `UQ` is unique, and `?` after a column name means the column is nullable. A composite key is written `PK (a, b)`. `X → Y` means "X functionally determines Y": for one value of X there is exactly one value of Y.
- **Rule numbers.** `BR-xx` in this document is a database rule of the Phase 3 document (BR-01 to BR-17). The business rules of the requirements document are written as "SRS BR-xx". Section 7.2 maps one list to the other. `FR-xx` and `NFR-xx` are always requirements-document items.
- **Words.** The requirements document says a program is "marked as completed". In the database this is the program status `Discharged`. `Completed` is only one of the four discharge outcomes.

---

## 0. What the Project Document Asks for in Phase 5, and Where It Is Covered

| Requirement of the project document | Where it is covered |
|---|---|
| ERD-to-relational mapping, showing each mapping step used | Section 1 (nine steps) and section 2 (every relationship) |
| Complete relational schema with primary keys, foreign keys and referential actions | Section 3 (15 relations, 17 foreign keys) |
| Referential action chosen (CASCADE, RESTRICT, SET NULL) and why | Section 3.1 (a reason for each of the 17 keys, and the alternatives that were rejected) |
| Functional dependencies for every table | Section 4 |
| Normalization proof starting from at least two unnormalized or 1NF tables, step by step to 3NF/BCNF | Section 5: Example A (unnormalized sheet, 1NF, 2NF, 3NF, BCNF), Example B (1NF table with a partial dependency), Example C (1NF table with transitive dependencies) |
| Any intentional denormalization, with a justification | Section 6 |
| Technical minimums: at least 10 tables, at least one 1:1, 1:N and M:N relationship, 3NF/BCNF | 15 tables; R2 is 1:1, R1 is 1:N, R6 is M:N; all relations are in BCNF (section 5.5) |
| Consistency between ERD, schema, DDL and queries | Section 8 (consistency check against Phases 1 to 4 and 6) |
| Traceability of requirements to data (part of the final grade) | Section 7 |

---

## 1. ERD-to-Relational Mapping Steps

The Phase 4 ERD was converted by applying the steps below in this order. Each step names the rule, the tables it produced, and the relationships it covers.

| Step | ERD element | Rule applied | Result in this project |
|---|---|---|---|
| 1 | Strong entity | Becomes one table. The entity's key becomes the primary key. | individual, program, counsellor, stage, milestone_type, substance, treatment_plan, counselling_session, setback |
| 2 | Weak entity | Becomes a table whose primary key is the owner's key plus a partial key. The owner's key is also a foreign key. | plan_goal: PK (plan_id, goal_no), FK plan_id to treatment_plan (R4) |
| 3 | 1:1 relationship | The foreign key is placed on the side with total participation, and it is also the primary key. | R2: discharge.program_id is PK and FK |
| 4 | 1:N relationship | The foreign key is placed on the "many" side. | R1, R3, R5, R8, R9, R11 |
| 5 | M:N relationship | Becomes a link table that holds the keys of both sides plus the relationship's own attributes. | R6 counsellor_assignment, R7 program_stage_history, R10 program_milestone, R12 program_substance |
| 6 | Self-referencing relationship | A foreign key in the table that points back to the same table's primary key. | R13: substance.parent_substance_id |
| 7 | Multivalued attribute | Moved to its own table. | Substances of a program: program_substance. Counsellors of a program over time: counsellor_assignment |
| 8 | Composite attribute | Split into its atomic parts. | individual.name becomes first_name and last_name; individual.address becomes address_line and city; counsellor.name becomes first_name and last_name |
| 9 | Derived attribute | Not stored. It is calculated when needed. | age, days_in_program, current_stage, current_counsellor, current_caseload, duration, is_active, goals_achieved |

---

## 2. Mapping of Every Relationship

| # | Relationship | Cardinality | Implemented as | Notes |
|---|---|---|---|---|
| R1 | individual – program | 1:N | `program.individual_id` FK to individual, NOT NULL | Total on the program side, so NOT NULL |
| R2 | program – discharge | 1:1 | `discharge.program_id` is PK and FK to program | An Active program simply has no discharge row |
| R3 | program – treatment_plan | 1:N | `treatment_plan.program_id` FK to program, NOT NULL | UNIQUE (program_id, version_no) |
| R4 | treatment_plan – plan_goal | 1:N (weak) | `plan_goal.plan_id` is part of PK and FK to treatment_plan | Goal cannot exist without its plan |
| R5 | counsellor – treatment_plan | 1:N | `treatment_plan.counsellor_id` FK to counsellor, NOT NULL | The responsible counsellor of that plan version |
| R6 | program – counsellor | M:N | Link table `counsellor_assignment` (PK `assignment_id`; FK program_id, FK counsellor_id; start_date, end_date) | A surrogate key is used because the same counsellor can be assigned to the same program in two separate periods, and because a program can have two rows with the same start date (one closed and one opened on the same day). So neither (program_id, counsellor_id) nor (program_id, start_date) is a key |
| R7 | program – stage | M:N | Link table `program_stage_history` (PK (program_id, seq_no); FK program_id, FK stage_id; dates, reason) | seq_no is needed because the same stage can appear twice in one program |
| R8 | program – counselling_session | 1:N | `counselling_session.program_id` FK to program, NOT NULL | |
| R9 | counsellor – counselling_session | 1:N | `counselling_session.counsellor_id` FK to counsellor, NOT NULL | Not forced to equal the current assignment (covering counsellor) |
| R10 | program – milestone_type | M:N | Link table `program_milestone` (PK (program_id, milestone_type_id); achieved_on, notes) | |
| R11 | program – setback | 1:N | `setback.program_id` FK to program, NOT NULL | |
| R12 | program – substance | M:N | Link table `program_substance` (PK (program_id, substance_id); is_primary) | |
| R13 | substance – substance | 1:N | `substance.parent_substance_id` FK to substance, nullable | NULL for top-level categories |

---

## 3. Relational Schema

15 relations. Columns marked `?` are nullable. Everything else is NOT NULL. Data types are those of Phase 3 and of the Phase 6 DDL.

```
individual (
    individual_id SERIAL PK,
    first_name VARCHAR(50), last_name VARCHAR(50),
    date_of_birth DATE, gender VARCHAR(10),
    cnic? VARCHAR(15) UQ, phone? VARCHAR(20),
    address_line? VARCHAR(100), city? VARCHAR(50)
)

program (
    program_id SERIAL PK,
    individual_id INT FK → individual,
    admission_date DATE, referral_source? VARCHAR(20),
    admission_notes? TEXT, status VARCHAR(12) DEFAULT 'Active'
)

counsellor (
    counsellor_id SERIAL PK,
    first_name VARCHAR(50), last_name VARCHAR(50),
    license_no VARCHAR(30) UQ, phone? VARCHAR(20), specialization? VARCHAR(50),
    max_caseload INT, db_username VARCHAR(50) UQ      -- NOT NULL (FR-27, see section 8)
)

counsellor_assignment (
    assignment_id SERIAL PK,
    program_id INT FK → program,
    counsellor_id INT FK → counsellor,
    start_date DATE, end_date? DATE
)

stage (
    stage_id SERIAL PK,
    stage_name VARCHAR(30) UQ, sequence_order INT UQ, description? TEXT
)

program_stage_history (
    PK (program_id, seq_no),
    program_id INT FK → program,
    seq_no INT,
    stage_id INT FK → stage,
    start_date DATE, end_date? DATE, reason TEXT
)

treatment_plan (
    plan_id SERIAL PK,
    program_id INT FK → program,
    version_no INT DEFAULT 1,           -- UQ (program_id, version_no)
    counsellor_id INT FK → counsellor,
    start_date DATE, end_date? DATE, review_date DATE
)

plan_goal (
    PK (plan_id, goal_no),
    plan_id INT FK → treatment_plan,
    goal_no INT,
    description TEXT, target_date DATE,
    status VARCHAR(10) DEFAULT 'Pending', achieved_on? DATE
)

counselling_session (
    session_id SERIAL PK,
    program_id INT FK → program,
    counsellor_id INT FK → counsellor,
    session_date DATE, start_time TIME, end_time TIME,
    status VARCHAR(10) DEFAULT 'Scheduled', notes? TEXT
)

milestone_type (
    milestone_type_id SERIAL PK,
    name VARCHAR(60) UQ, description? TEXT
)

program_milestone (
    PK (program_id, milestone_type_id),
    program_id INT FK → program,
    milestone_type_id INT FK → milestone_type,
    achieved_on DATE, notes? TEXT
)

setback (
    setback_id SERIAL PK,
    program_id INT FK → program,
    setback_date DATE, setback_type VARCHAR(10),
    description? TEXT, response_taken? TEXT
)

discharge (
    program_id INT PK, FK → program,
    discharge_date DATE, outcome VARCHAR(25), summary TEXT
)

substance (
    substance_id SERIAL PK,
    name VARCHAR(50) UQ,
    parent_substance_id? INT FK → substance
)

program_substance (
    PK (program_id, substance_id),
    program_id INT FK → program,
    substance_id INT FK → substance,
    is_primary BOOLEAN DEFAULT false
)
```

### 3.1 Foreign keys and referential actions

The four actions considered were CASCADE (delete or update the child rows too), RESTRICT (refuse the change while child rows exist), SET NULL (clear the child's reference) and SET DEFAULT. **All 17 foreign keys use `ON DELETE RESTRICT ON UPDATE RESTRICT`.** The reasons are given for each key below. The general reasons are:

- **History is never deleted (BR-16).** The requirements document says earlier programs, plan versions and stage history must stay available for review (FR-05, FR-12, FR-14, NFR-02). CASCADE would let one `DELETE` on a parent silently erase years of history, so it was rejected for every key.
- **SET NULL is not possible for 16 of the 17 keys.** Those child columns are NOT NULL (the child row cannot exist without its parent). Only `substance.parent_substance_id` is nullable, and SET NULL was rejected there as well (see key 17).
- **ON UPDATE RESTRICT.** All referenced keys are SERIAL surrogate numbers or keys built from them, and they are never changed. CASCADE on update is therefore never needed, and RESTRICT stops an accidental change to a key that other tables point to.

| # | Child table (column) | Parent table (column) | Rel. | Child column nullable? | ON DELETE | ON UPDATE | Why this action |
|---|---|---|---|---|---|---|---|
| 1 | program (individual_id) | individual (individual_id) | R1 | No | RESTRICT | RESTRICT | An individual who has programs, including discharged ones, must not be deleted. CASCADE would erase the whole recovery history of a person who is readmitted later |
| 2 | discharge (program_id) | program (program_id) | R2 | No (PK) | RESTRICT | RESTRICT | The discharge record is part of the program's history. A program with a discharge record cannot be removed, and the record is not removed with it |
| 3 | treatment_plan (program_id) | program (program_id) | R3 | No | RESTRICT | RESTRICT | Plan versions must be retained (BR-06, FR-12, NFR-02). Deleting a program must be blocked, not remove its plans |
| 4 | plan_goal (plan_id) | treatment_plan (plan_id) | R4 | No (part of PK) | RESTRICT | RESTRICT | A weak entity usually uses CASCADE, but goals of old plan versions are history too. Because a plan version can never be deleted (BR-16), CASCADE would never be used and would only hide a mistake |
| 5 | treatment_plan (counsellor_id) | counsellor (counsellor_id) | R5 | No | RESTRICT | RESTRICT | The record of who was responsible for a plan version must stay. A counsellor who owns plans cannot be deleted |
| 6 | counsellor_assignment (program_id) | program (program_id) | R6 | No | RESTRICT | RESTRICT | Assignment history decides who may read a program later (FR-34), so it cannot disappear with the program |
| 7 | counsellor_assignment (counsellor_id) | counsellor (counsellor_id) | R6 | No | RESTRICT | RESTRICT | A counsellor with assignment history cannot be deleted. Leaving the service is recorded by ending assignments, not by deleting the counsellor |
| 8 | program_stage_history (program_id) | program (program_id) | R7 | No (part of PK) | RESTRICT | RESTRICT | Stage history must be kept with its dates and reasons (BR-02, BR-03) |
| 9 | program_stage_history (stage_id) | stage (stage_id) | R7 | No | RESTRICT | RESTRICT | A stage in use cannot be removed. Without a stage the history rows would lose their meaning |
| 10 | counselling_session (program_id) | program (program_id) | R8 | No | RESTRICT | RESTRICT | Attendance records are evidence of treatment and must not be lost with the program |
| 11 | counselling_session (counsellor_id) | counsellor (counsellor_id) | R9 | No | RESTRICT | RESTRICT | The counsellor who held a session cannot be deleted, including a covering counsellor |
| 12 | program_milestone (program_id) | program (program_id) | R10 | No (part of PK) | RESTRICT | RESTRICT | Milestones are recorded achievements and are part of the progress summary |
| 13 | program_milestone (milestone_type_id) | milestone_type (milestone_type_id) | R10 | No (part of PK) | RESTRICT | RESTRICT | A catalog entry that has been achieved cannot be deleted |
| 14 | setback (program_id) | program (program_id) | R11 | No | RESTRICT | RESTRICT | Setbacks, including relapses, are kept as history and are used in analysis |
| 15 | program_substance (program_id) | program (program_id) | R12 | No (part of PK) | RESTRICT | RESTRICT | The substances involved in a program are part of its record |
| 16 | program_substance (substance_id) | substance (substance_id) | R12 | No (part of PK) | RESTRICT | RESTRICT | A substance that is in use cannot be deleted from the reference list |
| 17 | substance (parent_substance_id) | substance (substance_id) | R13 | Yes | RESTRICT | RESTRICT | SET NULL was rejected because it would silently turn a specific substance into a top-level category and break reports by category. CASCADE was rejected because deleting a category would delete all its substances. RESTRICT forces the category to be emptied first |

17 foreign keys cover all 13 relationships: R6, R7, R10 and R12 are link tables and need two each, and the other nine relationships need one each.

**Alternative that was considered.** Using CASCADE on the weak entity (key 4) and SET NULL on key 17 would have been the textbook choices. They were rejected only because this system's central rule is that recovery history must never disappear. If a later requirement allowed removing a test program with all its records, CASCADE on keys 3, 4, 6, 8, 10, 12, 14 and 15 would be the place to change.

### 3.2 Keys and constraints carried over from Phase 3

The business-rule constraints of Phase 3 are not changed by this phase. They attach to the tables as shown below. The declarative constraints are built in Phase 6; the trigger-based rules are built in Phase 8.

| Table | Built in Phase 6 (declarative) | Built in Phase 8 (triggers) |
|---|---|---|
| individual | UQ (cnic); CHECK date_of_birth range and gender (BR-14) | BEFORE UPDATE: date_of_birth not later than the earliest admission (BR-10) |
| counsellor | UQ (license_no); NOT NULL and UQ (db_username) (FR-27, SRS BR-16); CHECK max_caseload > 0 (BR-14) | BEFORE UPDATE: max_caseload not below the current caseload (BR-04) |
| stage | UQ (stage_name), UQ (sequence_order); CHECK on the four names and on 1 to 4 | |
| milestone_type | UQ (name) | |
| substance | UQ (name); CHECK parent is not the substance itself (BR-15) | Circular hierarchy check (BR-15) |
| program | Partial unique index, one Active program per individual (BR-01); CHECK status, referral_source, admission_date not in the future (BR-14, BR-10) | BR-01 (admission after the previous discharge), BR-10, BR-11, BR-17 |
| discharge | CHECK outcome, non-blank summary, discharge_date not in the future (BR-11, BR-14, BR-10) | BR-10, BR-11 |
| counsellor_assignment | CHECK end_date not before start_date; exclusion constraint on overlapping periods (BR-05) | BR-04 (caseload), BR-10, BR-17 |
| program_stage_history | CHECK seq_no > 0, dates, non-blank reason (BR-03); exclusion constraint (BR-02) | BR-10, BR-17 |
| treatment_plan | UQ (program_id, version_no); CHECK dates and review_date (BR-07); exclusion constraint (BR-06) | BR-08, BR-10, BR-17 |
| plan_goal | CHECK goal_no > 0, status, achieved_on filled if and only if status is Achieved (BR-07) | BR-08, BR-10 |
| counselling_session | CHECK end_time > start_time, status, Attended or Missed only when not in the future (BR-09) | BR-10, BR-17 |
| program_milestone | CHECK achieved_on not in the future (BR-10) | BR-10 |
| setback | CHECK setback_date not in the future, setback_type (BR-10, BR-14) | BR-10; BR-12 by the setback procedure |
| program_substance | Partial unique index, one primary substance per program (BR-13) | BR-17 |
| all history tables | RESTRICT foreign keys | BEFORE DELETE trigger (BR-16) |

---

## 4. Functional Dependencies and Keys

For each relation, the candidate keys and the functional dependencies that follow from the business rules. Only non-trivial dependencies are listed. A *candidate key* is a column set that is unique and NOT NULL in the schema (a UNIQUE column that allows NULL is noted as such).

| Relation | Candidate keys | Functional dependencies |
|---|---|---|
| individual | individual_id; cnic (UNIQUE, NULL allowed) | individual_id → first_name, last_name, date_of_birth, gender, cnic, phone, address_line, city. For rows where cnic is present, cnic → individual_id (and so every other column) |
| program | program_id | program_id → individual_id, admission_date, referral_source, admission_notes, status |
| counsellor | counsellor_id; license_no; db_username | counsellor_id → first_name, last_name, license_no, phone, specialization, max_caseload, db_username. license_no → counsellor_id. db_username → counsellor_id |
| counsellor_assignment | assignment_id | assignment_id → program_id, counsellor_id, start_date, end_date |
| stage | stage_id; stage_name; sequence_order | stage_id → stage_name, sequence_order, description. stage_name → stage_id. sequence_order → stage_id |
| program_stage_history | (program_id, seq_no) | (program_id, seq_no) → stage_id, start_date, end_date, reason |
| treatment_plan | plan_id; (program_id, version_no) | plan_id → program_id, version_no, counsellor_id, start_date, end_date, review_date. (program_id, version_no) → plan_id |
| plan_goal | (plan_id, goal_no) | (plan_id, goal_no) → description, target_date, status, achieved_on |
| counselling_session | session_id | session_id → program_id, counsellor_id, session_date, start_time, end_time, status, notes |
| milestone_type | milestone_type_id; name | milestone_type_id → name, description. name → milestone_type_id |
| program_milestone | (program_id, milestone_type_id) | (program_id, milestone_type_id) → achieved_on, notes |
| setback | setback_id | setback_id → program_id, setback_date, setback_type, description, response_taken |
| discharge | program_id | program_id → discharge_date, outcome, summary |
| substance | substance_id; name | substance_id → name, parent_substance_id. name → substance_id |
| program_substance | (program_id, substance_id) | (program_id, substance_id) → is_primary |

**Dependencies that are deliberately NOT present.** These matter because they show the design does not hide a transitive dependency or claim a key that the database cannot guarantee.
- `program_id → counsellor_id` does **not** hold in treatment_plan or counselling_session. A plan or session can be handled by a covering counsellor who is not the program's current counsellor (Phase 3 notes). So the counsellor columns in those tables are not repeated copies of the assignment.
- `program_id → stage_id` does **not** hold. A program passes through several stages over time.
- `(program_id, start_date)` is **not** a key of counsellor_assignment, program_stage_history or treatment_plan. The overlap rules (BR-02, BR-05, BR-06) stop two periods of one program from sharing days, but a period may start and end on the same day and then covers no days. Such a row can sit next to another row with the same start date, so no constraint can promise that the pair is unique. Only `(program_id, version_no)` is guaranteed in treatment_plan, and it is declared UNIQUE.
- `counsellor_id → max_caseload` is fine inside counsellor, but would be a violation if the caseload were repeated in counsellor_assignment. It is stored only in counsellor.

---

## 5. Normalization

Three normalization examples are shown. **Example A** (sections 5.1 to 5.6) starts from an unnormalized record sheet with repeating groups and covers all tables. **Example B** and **Example C** (section 5.7) start from two separate tables that are already in 1NF and carry a partial dependency (B) and transitive dependencies (C).

### 5.1 Starting point: the unnormalized record sheet

Before the tables existed, the information about one program was kept as a single paper-style sheet. In relational terms it is one relation with repeating groups (shown in braces):

```
PROGRAM_SHEET (
    individual_id, first_name, last_name, date_of_birth, gender, cnic, phone, address,
    program_id, admission_date, referral_source, admission_notes, status,
    { substance_id, substance_name, parent_substance_name, is_primary },
    { counsellor_id, counsellor_name, license_no, db_username, counsellor_phone,
      specialization, max_caseload, assign_start, assign_end },
    { seq_no, stage_id, stage_name, sequence_order, stage_start, stage_end, reason },
    { version_no, plan_start, plan_end, review_date, plan_counsellor_id, plan_counsellor_name,
        { goal_no, goal_description, target_date, goal_status, achieved_on } },
    { session_id, session_date, start_time, end_time, session_status, notes,
      session_counsellor_id, session_counsellor_name },
    { milestone_type_id, milestone_name, milestone_description, achieved_on, notes },
    { setback_id, setback_date, setback_type, description, response_taken },
    discharge_date, outcome, summary
)
```

**Problems of this sheet (anomalies).**

| Anomaly | Example |
|---|---|
| Update | A counsellor's phone number or maximum caseload is written on every sheet where the counsellor appears. Changing it means editing many rows, and one missed row gives two different values |
| Insertion | A new counsellor, stage, substance or milestone type cannot be recorded until a program uses it |
| Deletion | Removing the only sheet that mentions a milestone type or a counsellor also removes everything known about that milestone or counsellor |
| Redundancy | The individual's name, date of birth and address are repeated on every sheet of a re-admitted individual |

### 5.2 First Normal Form (1NF)

**Rule.** Every column holds one atomic value, and there are no repeating groups.

**Changes made.**
1. The composite attributes are split into atomic columns: `name` into `first_name` and `last_name`, `address` into `address_line` and `city`.
2. Each repeating group is moved to its own relation. Each new relation carries the key of its parent so the link is not lost, and gets its own key.
3. The nested group of goals inside plans becomes its own relation, keyed by the plan key plus a goal number.

**Result of 1NF** (the key of each relation is given after `PK`):

```
PROGRAM_1NF            PK (program_id)
    individual_id, first_name, last_name, date_of_birth, gender, cnic, phone, address_line, city,
    admission_date, referral_source, admission_notes, status,
    discharge_date, outcome, summary

SUBSTANCE_1NF          PK (program_id, substance_id)
    substance_name, parent_substance_name, is_primary

ASSIGNMENT_1NF         PK (program_id, assign_start)
    counsellor_id, counsellor_name, license_no, db_username, counsellor_phone,
    specialization, max_caseload, assign_end

STAGE_HISTORY_1NF      PK (program_id, seq_no)
    stage_id, stage_name, sequence_order, stage_start, stage_end, reason

PLAN_1NF               PK (program_id, version_no)
    plan_start, plan_end, review_date, plan_counsellor_id, plan_counsellor_name

GOAL_1NF               PK (program_id, version_no, goal_no)
    goal_description, target_date, goal_status, achieved_on

SESSION_1NF            PK (session_id)
    program_id, session_date, start_time, end_time, session_status, notes,
    session_counsellor_id, session_counsellor_name

MILESTONE_1NF          PK (program_id, milestone_type_id)
    milestone_name, milestone_description, achieved_on, notes

SETBACK_1NF            PK (setback_id)
    program_id, setback_date, setback_type, description, response_taken
```

`PK (program_id, assign_start)` of ASSIGNMENT_1NF is a working key for the paper sheet, where one program starts at most one assignment per day. The database cannot rely on that: an assignment can be closed and a new one opened on the same day. For this reason the final table uses the surrogate key `assignment_id` (section 6, decision 3).

Free-text columns such as `admission_notes`, `description` and `summary` are treated as single atomic values, because the system stores and shows them as one piece of text and never searches inside them as separate facts.

### 5.3 Second Normal Form (2NF)

**Rule.** The relation is in 1NF, and no non-key column depends on only part of a composite key.

Only relations with a composite key can fail. Each was checked.

| Relation (composite key) | Partial dependency found? | Action |
|---|---|---|
| SUBSTANCE_1NF (program_id, substance_id) | **Yes.** `substance_id → substance_name, parent_substance_name`. These depend on substance_id alone | Move to a new relation `substance (substance_id, name, parent_substance_id)` |
| MILESTONE_1NF (program_id, milestone_type_id) | **Yes.** `milestone_type_id → milestone_name, milestone_description` | Move to a new relation `milestone_type (milestone_type_id, name, description)` |
| ASSIGNMENT_1NF (program_id, assign_start) | No. counsellor_id depends on the whole key. (The counsellor details depend on counsellor_id, which is a transitive problem handled in 3NF) | None at this step |
| STAGE_HISTORY_1NF (program_id, seq_no) | No partial dependency (stage details depend on stage_id, again transitive) | None at this step |
| PLAN_1NF (program_id, version_no) | No | None |
| GOAL_1NF (program_id, version_no, goal_no) | No. Goal description, target date, status and achieved date describe one goal, so they need the full key | None |

After this step `program_substance (program_id, substance_id, is_primary)` and `program_milestone (program_id, milestone_type_id, achieved_on, notes)` remain, and every non-key column in them depends on the whole composite key.

The goal relation key (program_id, version_no, goal_no) is later shortened to (plan_id, goal_no), because plan_id replaces (program_id, version_no) as the plan's identifier.

### 5.4 Third Normal Form (3NF)

**Rule.** The relation is in 2NF, and no non-key column depends on another non-key column (no transitive dependency).

| Relation | Transitive dependency found | Action |
|---|---|---|
| PROGRAM_1NF | `individual_id → first_name, last_name, date_of_birth, gender, cnic, phone, address_line, city`. The person's details depend on individual_id, which is not the key of this relation | Move to relation `individual`. `program` keeps `individual_id` as a foreign key (R1) |
| PROGRAM_1NF | `discharge_date, outcome, summary` exist only for discharged programs, and they are always filled together | Move to relation `discharge` with `program_id` as PK and FK (R2). This avoids three NULL columns in every active program and lets BR-11 and BR-16 be applied to one table |
| ASSIGNMENT_1NF | `counsellor_id → counsellor_name, license_no, db_username, phone, specialization, max_caseload` | Move to relation `counsellor`. The assignment keeps only `counsellor_id` (R6) |
| PLAN_1NF | `plan_counsellor_id → plan_counsellor_name` | Counsellor details are already in `counsellor`. The plan keeps only `counsellor_id` (R5) |
| SESSION_1NF | `session_counsellor_id → session_counsellor_name` | Same action. The session keeps only `counsellor_id` (R9) |
| STAGE_HISTORY_1NF | `stage_id → stage_name, sequence_order` | Move to relation `stage`. The history row keeps only `stage_id` (R7) |
| SUBSTANCE (from 2NF) | `parent_substance_name` depends on `parent_substance_id` | Store only `parent_substance_id`, a foreign key to the same table (R13). The parent's name is read by a self-join |
| PLAN_1NF, GOAL_1NF | The key (program_id, version_no) is replaced by `plan_id`, so the goal's key becomes (plan_id, goal_no) | Surrogate key added. (program_id, version_no) stays UNIQUE, so no information is lost |

The remaining relations (`setback`, `milestone_type`, `program_milestone`, `program_substance`, `plan_goal`) have no non-key column that determines another non-key column, so they were already in 3NF.

### 5.5 Boyce-Codd Normal Form (BCNF)

**Rule.** For every non-trivial functional dependency X → Y in a relation, X must be a superkey.

BCNF can fail only when a relation has more than one candidate key, or when a non-key column determines part of a key. All relations with extra candidate keys were checked.

| Relation | Determinants (left sides of its FDs) | Are all determinants superkeys? |
|---|---|---|
| individual | individual_id, cnic | Yes, both are unique. cnic is a candidate key for the rows where it is present |
| counsellor | counsellor_id, license_no, db_username | Yes, all three are candidate keys (all NOT NULL and UNIQUE) |
| stage | stage_id, stage_name, sequence_order | Yes, all three are candidate keys. stage_name and sequence_order determine each other and the key |
| treatment_plan | plan_id, (program_id, version_no) | Yes |
| milestone_type | milestone_type_id, name | Yes |
| substance | substance_id, name | Yes |
| program, counsellor_assignment, counselling_session, setback | The primary key only | Yes |
| program_stage_history, plan_goal, program_milestone, program_substance, discharge | The primary key only | Yes |

No relation has a determinant that is not a superkey, so **all 15 relations are in BCNF**. No further decomposition is needed.

### 5.6 Lossless join and dependency preservation

- **Lossless join.** Every decomposition above split a relation on a functional dependency whose left side became the key of the new relation and stayed in the old one as a foreign key (individual_id, counsellor_id, stage_id, substance_id, milestone_type_id, program_id for discharge, plan_id for goals). Joining the new relation back on that key returns exactly the original rows, so no information is lost and no false rows appear.
- **Dependency preservation.** Every functional dependency in section 4 has its left side as a key of one single relation, so each dependency is enforced inside one table by its PRIMARY KEY or UNIQUE constraint. No dependency needs a cross-table check, so none is lost.

---

### 5.7 Examples B and C: starting from tables that are already in 1NF

#### Example B: the plan and goal sheet (composite key, partial dependency)

A counsellor's printed plan sheet lists one row per goal. All values are atomic, so the table is in 1NF.

```
PLAN_GOAL_SHEET (
    program_id, version_no, goal_no,
    plan_start, plan_end, review_date,
    counsellor_id, counsellor_name, license_no,
    goal_description, target_date, goal_status, achieved_on
)
Primary key: (program_id, version_no, goal_no)
```

Functional dependencies:

| FD | Left side | Right side | Type |
|---|---|---|---|
| F1 | (program_id, version_no, goal_no) | goal_description, target_date, goal_status, achieved_on | Full dependency on the key |
| F2 | (program_id, version_no) | plan_start, plan_end, review_date, counsellor_id | **Partial dependency** (only part of the key) |
| F3 | counsellor_id | counsellor_name, license_no | **Transitive dependency** (a non-key column determines others) |

Problems before normalizing: the plan dates are repeated on every goal row, a review date change must be made on every goal row, and a plan with no goals yet cannot be stored.

| Step | Violation | Decomposition |
|---|---|---|
| 2NF | F2 is a partial dependency | `PLAN (program_id, version_no, plan_start, plan_end, review_date, counsellor_id, counsellor_name, license_no)` and `GOAL (program_id, version_no, goal_no, goal_description, target_date, goal_status, achieved_on)` |
| 3NF | F3 is a transitive dependency inside PLAN | `PLAN (program_id, version_no, plan_start, plan_end, review_date, counsellor_id)` and `COUNSELLOR (counsellor_id, counsellor_name, license_no)` |
| Key replacement | (program_id, version_no) is replaced by the short key `plan_id`, with UNIQUE (program_id, version_no) kept | `treatment_plan` and `plan_goal` with key (plan_id, goal_no) |
| BCNF | Every determinant is now a candidate key of its table | No further change |

#### Example C: the session attendance report (single-column key, transitive dependencies)

A report that joins everything about a session is also in 1NF. Its key is one column, so it is automatically in 2NF and only 3NF can fail.

```
SESSION_REPORT (
    session_id, program_id, individual_id, individual_name, admission_date, program_status,
    counsellor_id, counsellor_name, specialization,
    session_date, start_time, end_time, session_status
)
Primary key: (session_id)
```

| FD | Left side | Right side | Type |
|---|---|---|---|
| F1 | session_id | all other columns | Key |
| F2 | program_id | individual_id, admission_date, program_status | Transitive (program_id is not the key) |
| F3 | individual_id | individual_name | Transitive |
| F4 | counsellor_id | counsellor_name, specialization | Transitive |

Problems before normalizing: a counsellor's specialization is repeated on every session and must be updated in every row, and an individual or counsellor with no session yet cannot be stored.

| Step | Violation | Decomposition |
|---|---|---|
| 3NF (F4) | counsellor_id determines counsellor details | `COUNSELLOR (counsellor_id, first_name, last_name, specialization, ...)` |
| 3NF (F3) | individual_id determines the person's name | `INDIVIDUAL (individual_id, first_name, last_name, ...)`. The single name column is also split into first_name and last_name so each value is atomic |
| 3NF (F2) | program_id determines the program details | `PROGRAM (program_id, individual_id, admission_date, status, ...)` |
| Remaining table | Only the session's own facts and three keys are left | `COUNSELLING_SESSION (session_id, program_id, counsellor_id, session_date, start_time, end_time, status)` |
| BCNF | Every determinant is a candidate key of its table | No further change |

Examples A, B and C all end in the same tables as the final schema in section 3: `individual`, `program`, `counsellor`, `treatment_plan`, `plan_goal` and `counselling_session`, plus the link and lookup tables from Example A.

---

## 6. Controlled Redundancy and Intentional Denormalization

The schema is in BCNF, but a few deliberate choices were made. Each is listed so a reviewer can see it is intentional.

| # | Decision | Why it is kept | How consistency is protected |
|---|---|---|---|
| 1 | `program.status` can be worked out from whether a `discharge` row exists (intentional denormalization) | The partial unique index "one Active program per individual" (BR-01), caseload counting (BR-04) and most reports need a direct, indexable status column | BR-11: a program can become Discharged only when a complete discharge record exists, and cannot go back to Active. The discharge procedure runs in one transaction |
| 2 | At discharge, the open `end_date` of the current stage, assignment and plan is set to the discharge date | The Phase 3 period rule needs a closed period for history and for exclusion constraints | BR-17 trigger closes all three in the same transaction as the discharge |
| 3 | Surrogate keys `assignment_id` and `treatment_plan.plan_id` exist next to the natural key (program_id, version_no) | Foreign keys and the weak entity `plan_goal` need one short key. For assignments no natural key can be guaranteed, because a program can have two rows with the same start date (section 4) | UNIQUE on (program_id, version_no); exclusion constraints on overlapping periods (BR-05, BR-06) |
| 4 | `counsellor_id` stored in `treatment_plan` and `counselling_session` as well as in `counsellor_assignment` | It is not a duplicate. A covering counsellor can conduct a session or own a plan version, so `program_id → counsellor_id` is not a functional dependency (section 4) | Foreign keys to counsellor; reading rights are decided in the security design (Phase 8) |
| 5 | Derived values (age, duration, current stage, current counsellor, caseload, is_active, goals_achieved) are not stored | Storing them would create update anomalies when the base data changes | Calculated in queries and views |
| 6 | `discharge` is a separate table from `program` | It would be a valid 3NF column group inside program, but it is split to avoid NULL columns for active programs and to apply BR-11 and BR-16 to one table | R2 is 1:1, with `discharge.program_id` as PK and FK |
| 7 | Lookup tables (stage, milestone_type, substance) are separate | Names are stored once, so renaming a stage or milestone is one update | UNIQUE on the name columns |
| 8 | `counsellor.db_username` is a column of `counsellor`, not a separate login table | It is one-to-one with the counsellor and mandatory (FR-27). A separate table would add a join and an optional-participation problem. BCNF holds because db_username is a candidate key | NOT NULL and UNIQUE (FR-27) |

**Not done here.** No denormalized reporting tables are created in this phase. If the optional star-schema bonus is attempted, it will be a separate analytical layer built from these 15 BCNF tables in a later phase. The operational schema stays as designed above.

---

## 7. Traceability: Requirements to Relations

This extends the traceability matrix of the requirements document with the relations that hold each requirement's data.

| Requirements (Phase 2) | Relations and constraints (Phase 5) |
|---|---|
| FR-01 to FR-05; SRS BR-01, BR-02 | individual, program (R1); partial unique index for one Active program (BR-01) |
| FR-06 to FR-10, FR-36; SRS BR-03, BR-04, BR-05, BR-22 | counsellor (max_caseload), counsellor_assignment (R6); caseload trigger (BR-04) |
| FR-11, FR-12, FR-19; SRS BR-06, BR-09 | treatment_plan (R3, R5), plan_goal (R4); UNIQUE (program_id, version_no) |
| FR-13 to FR-15; SRS BR-07 | stage, program_stage_history (R7) |
| FR-16 to FR-18; SRS BR-08 | counselling_session (R8, R9); status DEFAULT 'Scheduled' |
| FR-20; SRS BR-09 | milestone_type, program_milestone (R10) |
| FR-21; SRS BR-10 | setback (R11) |
| FR-22, FR-23; SRS BR-11, BR-14 | discharge (R2); program.status |
| FR-24 to FR-26; SRS BR-12 | Read-only queries and views over all 15 relations (Phase 7) |
| FR-27, FR-28; SRS BR-16, BR-17; NFR-07 | counsellor.db_username, NOT NULL and UNIQUE (`uq_counsellor_dbuser`) |
| FR-29, FR-34, FR-35; SRS BR-18, BR-19; NFR-08, NFR-09 | `program_id` is present in every recovery table (in plan_goal through plan_id); assignment history with `start_date` and `end_date` in counsellor_assignment; used by the row-level security policies (Phase 8) |
| FR-30 to FR-33; SRS BR-13, BR-15, BR-20, BR-21; NFR-10 to NFR-12 | Security design and report views (Phases 7 and 8); no extra tables are needed |
| NFR-02 | RESTRICT foreign keys (section 3.1), BEFORE DELETE triggers (BR-16) |
| Phase 1 entities `substance`, `program_substance` (not in the FR list) | substance (R13), program_substance (R12); partial unique index (BR-13) |

### 7.2 Rule numbers: requirements document and Phase 3

The requirements document (Phase 2) has business rules SRS BR-01 to BR-22, mostly about access control. Phase 3 has its own database rules BR-01 to BR-17. The two lists use the same numbers for different rules (for example Phase 3 BR-16 is "history is never deleted", SRS BR-16 is "unique login name"). This table shows where each SRS rule is handled. Phases 5 and 6 use the Phase 3 numbers unless "SRS" is written.

| Requirements document rule | Handled in the database design by |
|---|---|
| SRS BR-01 one active program | BR-01 |
| SRS BR-02 re-admission, earlier records kept | BR-01 (a new program cannot start before the previous discharge), BR-10, BR-16 |
| SRS BR-03 exactly one assigned counsellor | BR-05 (only one current assignment). "Every active program has one" is enforced by the admission procedure (Phase 3, section 2) |
| SRS BR-04 caseload limit | BR-04 |
| SRS BR-05 discharged individual not counted | BR-05, BR-17 |
| SRS BR-06 plan versions kept | BR-06, BR-08, BR-16 |
| SRS BR-07 stage history with date and reason | BR-02, BR-03 |
| SRS BR-08 session stays scheduled until attendance is recorded | BR-09 (status DEFAULT 'Scheduled') |
| SRS BR-09 goal and milestone are different | Structure: `plan_goal` (R4) and `program_milestone` (R10); BR-07 |
| SRS BR-10 relapse does not end the program | BR-12 |
| SRS BR-11 completion needs outcome and summary | BR-11, BR-17 |
| SRS BR-12 reports do not decide treatment | No table rule. Reports are views (Phase 7) |
| SRS BR-16 unique login name per counsellor | Column `counsellor.db_username` with UNIQUE (Phase 3) and NOT NULL (FR-27, section 8). Constraint `uq_counsellor_dbuser` in Phase 6. No separate Phase 3 rule number |
| SRS BR-13, BR-14, BR-15, BR-17, BR-18, BR-19, BR-20, BR-21 (roles, intake permission, `SESSION_USER` mapping, historical read, report viewer) | Security design: roles, GRANT/REVOKE, row-level security and views (Phases 7 and 8). The data they need is in place: `counsellor.db_username` and the assignment history |
| SRS BR-22 assignment at admission with caseload check | BR-04 and the security design |

---

## 8. Consistency Check Against the Other Phases, and Change Log

The project document says the ERD, schema, DDL and queries must all match, and asks for a change log. Phases 1 to 4 were submitted earlier and are **not changed** by this document. Every difference is recorded here, in the Phase 6 change log (section 2.3) and will be listed in the final report under "changes since Phase 4, with reasons".

### 8.1 What was compared

The 82 columns of the 15 tables in the submitted Phase 3 were compared one by one with the Phase 6 DDL (column name, data type, NOT NULL, UNIQUE). The 15 entities listed in Phase 1 and the 13 relationships R1 to R13 of Phase 3 were compared with the Phase 4 ERD, this document and the DDL. The CHECK value lists (gender, referral source, program status, session status, goal status, setback type, discharge outcome) were compared with Phase 3 BR-14. Result: everything matches except the one difference in 8.2.

### 8.2 Differences from the submitted Phase 3 and Phase 4

| # | Difference | Reason |
|---|---|---|
| 1 | `counsellor.db_username` is NOT NULL (and UNIQUE) in this phase and in the Phase 6 DDL. The submitted Phase 3 table and Phase 4 ERD show it as nullable | The requirements document requires it: FR-27, SRS BR-16, NFR-07 and section 5.2 say the login name is NOT NULL and UNIQUE. The security design (`SESSION_USER` mapping) cannot work for a counsellor without a login name |
| 2 | The Phase 6 DDL adds CHECK constraints for the four stage names, `sequence_order` between 1 and 4, and `seq_no`, `version_no`, `goal_no` greater than 0 | Phase 3 describes these values in its notes. The checks only make the notes enforceable. They do not change any table or column |

### 8.3 Wording differences (no design change)

| # | Wording | Clarification |
|---|---|---|
| 1 | `database_username` (requirements document) and `db_username` (Phases 3 to 6) | The same column |
| 2 | "Marked as completed" (requirements document) and `Discharged` (program status) | The same event. `Completed` is only one of the four discharge outcomes |
| 3 | Rule numbers | Section 7.2 |
| 4 | Phase 3 says every primary key is named `tablename_id` | True for the ten SERIAL keys. The link tables, `plan_goal` and `discharge` use keys made of existing columns (section 3) |
| 5 | Phase 3 gives "Detox completed" and "30 days without use" as milestone examples | They are examples only. The sample data (Phase 6) uses the 12-entry catalog of the requirements document, section 5.4 |
| 6 | Phase 3 allows a period to start and end on the same day (`end_date` not before `start_date`) | So `(program_id, start_date)` is not claimed as a key anywhere in this document (sections 2, 4 and 6) |

### 8.4 Corrections inside this phase

| # | Correction |
|---|---|
| 1 | Data types added to the relational schema (section 3) so that it can be compared line by line with the DDL |
| 2 | The constraint table (section 3.2) now covers all 15 relations and says which phase builds each rule |
| 3 | Traceability from requirements to relations added (section 7) |

---

## 9. Summary

| Item | Result |
|---|---|
| Relations | 15 (same as the 15 ERD entities; the ERD was already designed with link tables and lookup tables, so normalization produced no new tables) |
| Primary keys | 15: 10 single-column surrogate keys, 1 key that is also a foreign key (discharge), and 4 composite keys (program_stage_history, plan_goal, program_milestone, program_substance) |
| Foreign keys | 17 (section 3.1) |
| Candidate keys other than the primary key | individual.cnic (NULL allowed), counsellor.license_no, counsellor.db_username, stage.stage_name, stage.sequence_order, milestone_type.name, substance.name, treatment_plan (program_id, version_no) |
| Highest normal form reached | BCNF for all 15 relations |
| Normalization examples | 3 (A: unnormalized sheet with repeating groups; B: 1NF table with a partial dependency; C: 1NF table with transitive dependencies) |
| Referential actions | All 17 foreign keys use RESTRICT on delete and update, with a reason for each key (section 3.1) |
| Anomalies removed | Update, insertion, deletion and redundancy anomalies of the unnormalized sheet (section 5.1) |
| Intentional denormalization | 2 controlled items (program.status, closing end_dates at discharge), both enforced by triggers; 6 further design decisions listed in section 6 |
| Differences from the submitted Phases 3 and 4 | One: `counsellor.db_username` is NOT NULL, as FR-27 requires (section 8). Phases 1 to 4 are not changed |

**Next phase.** Phase 6 turns this schema into PostgreSQL DDL (CREATE TABLE with the Phase 3 data types, keys, CHECK constraints, exclusion constraints and partial unique indexes) and adds sample data and a data dictionary. The trigger-based rules follow in Phase 8.
