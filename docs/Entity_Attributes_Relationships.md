# Phase 3: Entities, Attributes and Relationships
## Rehabilitation and Recovery Management System

**Members:** Ayesha Iqbal and Urba Rashid
**DBMS:** PostgreSQL

**Notes for reading this document**
- A *program* is one stay of an individual in rehabilitation, from admission to discharge. An individual can have several programs over time, but only one active program at a time.
- Table and column names are lowercase with underscores. Every primary key is named `tablename_id`. Generated keys use the SERIAL type.
- **Periods and current records.** A record with a `start_date` and an `end_date` covers the days from `start_date` up to, but not including, `end_date`. When a record is replaced or closed, the old `end_date` equals the date the next record starts (or the discharge date). A record with an empty `end_date` is current. This applies to the current stage, the current counsellor assignment and the active treatment plan.
- The counsellor recorded on a session or a treatment plan is not forced to match the program's current assignment, so a session conducted by a covering counsellor stays valid.
- In the attribute tables, **PK** is primary key and **FK** is foreign key. "Nullable: No" means the column is NOT NULL. In a composite key, the Unique column says which columns are unique together.

---

## 1. Entities and Attributes

The data model has 15 entities: individual, program, counsellor, counsellor_assignment, stage, program_stage_history, treatment_plan, plan_goal, counselling_session, milestone_type, program_milestone, setback, discharge, substance and program_substance.

### 1.1 individual
**Description:** A person registered for rehabilitation. Personal details are stored once, even if the person is admitted several times.

| Attribute | Data type | Key | Nullable | Unique | Constraint / notes |
|---|---|---|---|---|---|
| individual_id | SERIAL | PK | No | Yes | |
| first_name | VARCHAR(50) | | No | No | Part of composite attribute *name* |
| last_name | VARCHAR(50) | | No | No | Part of composite attribute *name* |
| date_of_birth | DATE | | No | No | CHECK: between 1900-01-01 and today. Age is derived from this |
| gender | VARCHAR(10) | | No | No | CHECK: Male, Female, Other |
| cnic | VARCHAR(15) | | Yes | Yes | Sensitive. Dummy values are used |
| phone | VARCHAR(20) | | Yes | No | Sensitive |
| address_line | VARCHAR(100) | | Yes | No | Part of composite attribute *address*. Sensitive |
| city | VARCHAR(50) | | Yes | No | Part of composite attribute *address* |

### 1.2 program
**Description:** One rehabilitation stay of an individual, from admission until discharge.

| Attribute | Data type | Key | Nullable | Unique | Constraint / notes |
|---|---|---|---|---|---|
| program_id | SERIAL | PK | No | Yes | |
| individual_id | INT | FK to individual | No | No | Cannot be changed after the program is created (BR-10) |
| admission_date | DATE | | No | No | CHECK: not in the future. Cannot be changed after the program is created (BR-10) |
| referral_source | VARCHAR(20) | | Yes | No | CHECK: Self, Family, Hospital, Court, Other |
| admission_notes | TEXT | | Yes | No | Free-text remarks written at admission |
| status | VARCHAR(12) | | No | No | DEFAULT 'Active'. CHECK: Active, Discharged. Used by BR-01 and changed only as described in BR-11 |

### 1.3 counsellor
**Description:** A staff member who conducts counselling and handles a limited number of active individuals.

| Attribute | Data type | Key | Nullable | Unique | Constraint / notes |
|---|---|---|---|---|---|
| counsellor_id | SERIAL | PK | No | Yes | |
| first_name | VARCHAR(50) | | No | No | Part of composite attribute *name* |
| last_name | VARCHAR(50) | | No | No | Part of composite attribute *name* |
| license_no | VARCHAR(30) | | No | Yes | |
| phone | VARCHAR(20) | | Yes | No | |
| specialization | VARCHAR(50) | | Yes | No | |
| max_caseload | INT | | No | No | CHECK: greater than 0. Cannot be lowered below the current caseload (BR-04) |
| db_username | VARCHAR(50) | | Yes | Yes | The counsellor's database login name, used in the security design to link a database user to a counsellor |

### 1.4 counsellor_assignment
**Description:** Records which counsellor handles which program, and for what period. It links program and counsellor.

| Attribute | Data type | Key | Nullable | Unique | Constraint / notes |
|---|---|---|---|---|---|
| assignment_id | SERIAL | PK | No | Yes | |
| program_id | INT | FK to program | No | No | |
| counsellor_id | INT | FK to counsellor | No | No | |
| start_date | DATE | | No | No | Not before the program's admission date (BR-10) |
| end_date | DATE | | Yes | No | Empty while current. CHECK: not before start_date. Periods of one program never overlap (BR-05) |

### 1.5 stage
**Description:** The fixed list of rehabilitation stages. The same four stages apply to every individual.

| Attribute | Data type | Key | Nullable | Unique | Constraint / notes |
|---|---|---|---|---|---|
| stage_id | SERIAL | PK | No | Yes | |
| stage_name | VARCHAR(30) | | No | Yes | Assessment, Detoxification, Active Treatment, Reintegration |
| sequence_order | INT | | No | Yes | 1 to 4, used only for display order |
| description | TEXT | | Yes | No | |

### 1.6 program_stage_history
**Description:** The history of stages a program has passed through. Each row is one period spent in one stage. It links program and stage, and has its own sequence number because the same stage can appear more than once for one program, for example when a program returns to detoxification after a relapse.

| Attribute | Data type | Key | Nullable | Unique | Constraint / notes |
|---|---|---|---|---|---|
| program_id | INT | PK, FK to program | No | Unique together with seq_no | |
| seq_no | INT | PK | No | Unique together with program_id | 1, 2, 3 and so on for each program |
| stage_id | INT | FK to stage | No | No | |
| start_date | DATE | | No | No | Not before the program's admission date (BR-10) |
| end_date | DATE | | Yes | No | Empty for the current stage. CHECK: not before start_date. Periods of one program never overlap (BR-02) |
| reason | TEXT | | No | No | CHECK: not blank |

### 1.7 treatment_plan
**Description:** A treatment plan for a program. Revising a plan creates a new version, and the old version is kept.

| Attribute | Data type | Key | Nullable | Unique | Constraint / notes |
|---|---|---|---|---|---|
| plan_id | SERIAL | PK | No | Yes | |
| program_id | INT | FK to program | No | No | |
| version_no | INT | | No | No | DEFAULT 1. Unique together with program_id |
| counsellor_id | INT | FK to counsellor | No | No | The counsellor responsible for this plan version |
| start_date | DATE | | No | No | Not before the program's admission date (BR-10) |
| end_date | DATE | | Yes | No | Empty for the active version. CHECK: not before start_date. Periods of one program never overlap (BR-06) |
| review_date | DATE | | No | No | CHECK: after start_date |

### 1.8 plan_goal
**Description:** A recovery goal that belongs to one treatment plan version.

| Attribute | Data type | Key | Nullable | Unique | Constraint / notes |
|---|---|---|---|---|---|
| plan_id | INT | PK, FK to treatment_plan | No | Unique together with goal_no | |
| goal_no | INT | PK | No | Unique together with plan_id | |
| description | TEXT | | No | No | |
| target_date | DATE | | No | No | Not before the plan's start date (BR-10) |
| status | VARCHAR(10) | | No | No | DEFAULT 'Pending'. CHECK: Pending, Achieved, Missed |
| achieved_on | DATE | | Yes | No | CHECK: filled if and only if status is Achieved, and not in the future. Not before the plan's start date (BR-10) |

### 1.9 counselling_session
**Description:** A counselling session for the individual in a program, conducted by a counsellor. It starts as Scheduled and is later marked Attended, Missed or Cancelled.

| Attribute | Data type | Key | Nullable | Unique | Constraint / notes |
|---|---|---|---|---|---|
| session_id | SERIAL | PK | No | Yes | |
| program_id | INT | FK to program | No | No | |
| counsellor_id | INT | FK to counsellor | No | No | |
| session_date | DATE | | No | No | Not before the program's admission date (BR-10) |
| start_time | TIME | | No | No | |
| end_time | TIME | | No | No | CHECK: after start_time |
| status | VARCHAR(10) | | No | No | DEFAULT 'Scheduled'. CHECK: Scheduled, Attended, Missed, Cancelled. Attended or Missed only when session_date is not in the future (BR-09) |
| notes | TEXT | | Yes | No | |

### 1.10 milestone_type
**Description:** The list of milestones that can be achieved during rehabilitation.

| Attribute | Data type | Key | Nullable | Unique | Constraint / notes |
|---|---|---|---|---|---|
| milestone_type_id | SERIAL | PK | No | Yes | |
| name | VARCHAR(60) | | No | Yes | For example Detox completed, 30 days without use |
| description | TEXT | | Yes | No | |

### 1.11 program_milestone
**Description:** A milestone achieved by a program, with the date it was achieved.

| Attribute | Data type | Key | Nullable | Unique | Constraint / notes |
|---|---|---|---|---|---|
| program_id | INT | PK, FK to program | No | Unique together with milestone_type_id | |
| milestone_type_id | INT | PK, FK to milestone_type | No | Unique together with program_id | |
| achieved_on | DATE | | No | No | CHECK: not in the future. Not before the program's admission date (BR-10) |
| notes | TEXT | | Yes | No | |

### 1.12 setback
**Description:** A setback during rehabilitation, such as a relapse. Recording one never ends the program.

| Attribute | Data type | Key | Nullable | Unique | Constraint / notes |
|---|---|---|---|---|---|
| setback_id | SERIAL | PK | No | Yes | |
| program_id | INT | FK to program | No | No | |
| setback_date | DATE | | No | No | CHECK: not in the future. Not before the program's admission date (BR-10) |
| setback_type | VARCHAR(10) | | No | No | CHECK: Relapse, Craving, Other |
| description | TEXT | | Yes | No | |
| response_taken | TEXT | | Yes | No | |

### 1.13 discharge
**Description:** The record that closes a program. A program has at most one discharge.

| Attribute | Data type | Key | Nullable | Unique | Constraint / notes |
|---|---|---|---|---|---|
| program_id | INT | PK, FK to program | No | Yes | One-to-one with program. Cannot be changed after creation (BR-11) |
| discharge_date | DATE | | No | No | CHECK: not in the future. Not before the program's admission date (BR-10). Cannot be changed after creation (BR-11) |
| outcome | VARCHAR(25) | | No | No | CHECK: Completed, Left Against Advice, Transferred, Referred |
| summary | TEXT | | No | No | CHECK: not blank |

### 1.14 substance
**Description:** The list of substances, arranged in a hierarchy. A category can contain more specific substances, for example Opioids contains Heroin.

| Attribute | Data type | Key | Nullable | Unique | Constraint / notes |
|---|---|---|---|---|---|
| substance_id | SERIAL | PK | No | Yes | |
| name | VARCHAR(50) | | No | Yes | |
| parent_substance_id | INT | FK to substance | Yes | No | Empty for top-level categories. This is the self-reference. CHECK: not equal to substance_id. Cannot point to a descendant of the same substance (BR-15) |

### 1.15 program_substance
**Description:** The substances involved in a program. One program can involve several substances.

| Attribute | Data type | Key | Nullable | Unique | Constraint / notes |
|---|---|---|---|---|---|
| program_id | INT | PK, FK to program | No | Unique together with substance_id | |
| substance_id | INT | PK, FK to substance | No | Unique together with program_id | |
| is_primary | BOOLEAN | | No | No | DEFAULT false |

---

## 2. Relationships

Each relationship is written in plain English, with cardinality and participation. Participation is *total* when every row must take part and *partial* when a row may exist without taking part.

| # | Relationship in plain English | Cardinality | Participation |
|---|---|---|---|
| R1 | One individual has many programs over time; a program belongs to exactly one individual. | 1:N | individual: partial. program: total |
| R2 | A program has at most one discharge; a discharge belongs to exactly one program. | 1:1 | program: partial (an active program has no discharge). discharge: total |
| R3 | One program has many treatment plan versions; a plan version belongs to exactly one program. | 1:N | program: partial. treatment_plan: total |
| R4 | One treatment plan version has many goals; a goal belongs to exactly one plan version and cannot exist without it (plan_goal is a weak entity). | 1:N | treatment_plan: partial. plan_goal: total |
| R5 | One counsellor is responsible for many treatment plans; a plan has exactly one responsible counsellor. | 1:N | counsellor: partial. treatment_plan: total |
| R6 | A program is handled by one or more counsellors over time, and a counsellor handles many programs. This is stored in counsellor_assignment. | M:N | program: total. counsellor: partial |
| R7 | A program passes through one or more stages, and a stage is used by many programs. This is stored in program_stage_history. | M:N | program: total. stage: partial |
| R8 | One program has many counselling sessions; a session belongs to exactly one program. | 1:N | program: partial. counselling_session: total |
| R9 | One counsellor conducts many sessions; a session is conducted by exactly one counsellor. | 1:N | counsellor: partial. counselling_session: total |
| R10 | A program can achieve many milestones, and a milestone type can be achieved by many programs. This is stored in program_milestone. | M:N | Both partial |
| R11 | One program has many setbacks; a setback belongs to exactly one program. | 1:N | program: partial. setback: total |
| R12 | A program can involve many substances, and a substance can appear in many programs. This is stored in program_substance. | M:N | Both partial |
| R13 | One substance category contains many substances; a substance has at most one parent category (self-referencing hierarchy). | 1:N | Both partial |

**How participation is enforced.** Total participation on the "many" side, for example every session belongs to a program, is enforced by a NOT NULL foreign key. Total participation on the "one" side, for example every program has a counsellor and a first stage, cannot be written as a table constraint, so the admission procedure enforces it.

---

## 3. Weak Entities, Composite, Multivalued and Derived Attributes

### Weak entity
| Weak entity | Depends on | Identified by |
|---|---|---|
| plan_goal | treatment_plan | plan_id + goal_no |

program_stage_history is an associative entity, the link between program and stage. It is identified by program_id + seq_no.

### Composite attributes
| Entity | Composite attribute | Parts |
|---|---|---|
| individual | name | first_name, last_name |
| individual | address | address_line, city |
| counsellor | name | first_name, last_name |

### Multivalued attributes
| Entity | Attribute | How it is stored |
|---|---|---|
| program | Substances involved | Separate table program_substance |
| program | Counsellors over time | Separate table counsellor_assignment |

### Derived attributes (calculated when needed, not stored)
| Entity | Derived attribute | Calculated from |
|---|---|---|
| individual | age | date_of_birth and today's date |
| program | days_in_program | admission_date and today's date (or the discharge date) |
| program | current_stage | the program_stage_history row with no end_date |
| program | current_counsellor | the counsellor_assignment row with no end_date |
| counsellor | current_caseload | count of the counsellor's current assignments (no end_date) that belong to programs with status Active |
| counselling_session | duration | end_time minus start_time |
| treatment_plan | is_active | end_date is empty |
| treatment_plan | goals_achieved | count of goals with status Achieved |

---

## 4. Business Rules

Every rule is enforced by the database, not only by an application.

### 4.1 Rules and enforcement

| ID | Business rule | How the database enforces it |
|---|---|---|
| BR-01 | An individual can have only one active program at a time, and a new program cannot start before the individual's previous program was discharged. | Partial unique index on program(individual_id) where status = 'Active'. BEFORE INSERT trigger on program that rejects an admission_date earlier than the discharge date of the individual's previous program |
| BR-02 | A program has only one current stage, and the stage periods of one program never overlap. | Exclusion constraint on program_stage_history that forbids two rows with the same program_id and overlapping periods (uses the btree_gist extension). An open period overlaps every later period, so this also guarantees one current stage |
| BR-03 | Every stage change must have a reason and a start date, and a stage cannot end before it starts. | NOT NULL on reason and start_date; CHECK that the reason is not blank; CHECK that end_date is empty or not before start_date |
| BR-04 | A counsellor cannot be assigned more active individuals than their maximum caseload. This holds when an assignment is created, moved to another counsellor or reopened, and the maximum cannot be lowered below the current caseload. | BEFORE INSERT OR UPDATE trigger on counsellor_assignment. It runs when the row is current (end_date empty) and is new, has a changed counsellor_id or program_id, or was reopened. It locks the counsellor's row (SELECT ... FOR UPDATE), counts the counsellor's other current assignments that belong to programs with status 'Active', and rejects the change when the count has reached max_caseload. The same trigger rejects a current assignment for a program that is not Active. BEFORE UPDATE trigger on counsellor that rejects a lower max_caseload when the current caseload is higher. The row lock prevents two simultaneous assignments from both taking the last free place |
| BR-05 | A program has only one current counsellor, and the assignment periods of one program never overlap. A discharged program no longer counts towards any caseload. | Exclusion constraint on counsellor_assignment that forbids overlapping periods for the same program_id (btree_gist). The assignment is closed at discharge by the BR-17 trigger, and BR-04 counts only Active programs |
| BR-06 | A program has only one active treatment plan, the plan periods of one program never overlap, and plan version numbers cannot repeat within a program. | Exclusion constraint on treatment_plan that forbids overlapping periods for the same program_id (btree_gist); UNIQUE (program_id, version_no) |
| BR-07 | A treatment plan's review date must be after its start date and it cannot end before it starts. A goal has an achieved date if and only if its status is Achieved. | CHECK constraints on treatment_plan and plan_goal |
| BR-08 | A closed treatment plan version (one with an end date) and its goals cannot be edited, added to or deleted. Closing the active plan by setting its end date is allowed. | BEFORE UPDATE and DELETE trigger on treatment_plan that rejects rows whose end_date is not empty; BEFORE INSERT, UPDATE and DELETE trigger on plan_goal that rejects changes when the parent plan has an end date |
| BR-09 | A session must end after it starts, its status must be Scheduled, Attended, Missed or Cancelled, and a session cannot be marked Attended or Missed before its date. | CHECK constraints on counselling_session: end_time > start_time; status in the allowed list; status is Scheduled or Cancelled, or session_date is not in the future |
| BR-10 | No record of a program can be dated before the program's admission date. A program cannot be admitted before the individual's date of birth, its admission date and individual cannot be changed after it is created, and events (admission, setback, milestone, goal achievement, discharge) cannot be dated in the future. | BEFORE INSERT OR UPDATE triggers that reject a date earlier than the program's admission_date on program_stage_history (start_date), counsellor_assignment (start_date), treatment_plan (start_date), counselling_session (session_date), setback (setback_date), program_milestone (achieved_on) and discharge (discharge_date); BEFORE INSERT OR UPDATE trigger on plan_goal that rejects a target_date or achieved_on earlier than the plan's start_date; BEFORE INSERT OR UPDATE trigger on program that rejects an admission_date earlier than the individual's date_of_birth and rejects any change to admission_date or individual_id; BEFORE UPDATE trigger on individual that rejects a date_of_birth later than the individual's earliest admission_date; CHECK constraints (not later than today) on admission_date, setback_date, achieved_on, discharge_date and goal achieved_on |
| BR-11 | A new program always starts as Active. A program can be changed to Discharged only if its discharge record exists, with a discharge date, an outcome and a non-blank summary, and a Discharged program cannot be changed back. A discharge record can be created only for an Active program, its program and date cannot be changed afterwards, and it cannot be deleted. | NOT NULL and CHECK constraints on discharge (allowed outcomes, non-blank summary); BEFORE INSERT trigger on program that rejects any status other than 'Active'; BEFORE UPDATE trigger on program that rejects a change to 'Discharged' when no discharge record exists and rejects any change away from 'Discharged'; BEFORE INSERT trigger on discharge that requires the program to be 'Active'; BEFORE UPDATE trigger on discharge that rejects a change to program_id or discharge_date; BEFORE DELETE trigger on discharge (BR-16) |
| BR-12 | Recording or changing a setback, including a relapse, does not end or change the program. | BR-11 allows a program to become Discharged only when a complete discharge record exists, and a setback creates no discharge record. The setback procedure only inserts into setback, and no trigger on setback updates program. A test case verifies this |
| BR-13 | A program has at most one primary substance. | Partial unique index on program_substance(program_id) where is_primary is true |
| BR-14 | Values must be within their allowed lists and ranges: gender, referral source, program status, session status, goal status, setback type, discharge outcome, maximum caseload and date of birth. The date and time ordering checks remain in their own tables (BR-03, BR-07, BR-09). | CHECK constraints: gender in (Male, Female, Other); referral_source in (Self, Family, Hospital, Court, Other); program status in (Active, Discharged); session status in (Scheduled, Attended, Missed, Cancelled); goal status in (Pending, Achieved, Missed); setback_type in (Relapse, Craving, Other); discharge outcome in (Completed, Left Against Advice, Transferred, Referred); max_caseload > 0; date_of_birth between 1900-01-01 and today |
| BR-15 | A substance cannot be its own parent and cannot be placed under one of its own descendants. | CHECK constraint on substance that parent_substance_id is empty or different from substance_id (prevents direct self-parenting). BEFORE INSERT OR UPDATE trigger on substance that follows the new parent's chain of ancestors (recursive query) and rejects the change if the substance appears in it (prevents longer circular relationships) |
| BR-16 | History is never deleted. A row that is still referenced cannot be deleted, and the history tables listed in section 4.3 cannot be deleted at all. | Foreign keys reject deletion of referenced rows (RESTRICT); one BEFORE DELETE trigger function that rejects the delete is attached to the history tables in section 4.3 |
| BR-17 | When a program becomes Discharged, its current stage, current counsellor assignment and active treatment plan are closed with the discharge date as the end date, and Scheduled sessions dated after the discharge date are changed to Cancelled. A discharge is rejected if the discharge date is earlier than the start date of the current stage, assignment or plan, or if any session dated on or before the discharge date is still Scheduled. A Discharged program cannot receive a new current stage, assignment or plan, a new Scheduled session, or any change to its substance list. | BEFORE UPDATE trigger on program that runs when the status changes to 'Discharged': it performs the three checks, closes the stage, assignment and plan, and cancels the later Scheduled sessions. BEFORE INSERT OR UPDATE triggers on program_stage_history, counsellor_assignment and treatment_plan that reject a current row (end_date empty) when the program is not Active; BEFORE INSERT OR UPDATE trigger on counselling_session that rejects a Scheduled session when the program is not Active; BEFORE INSERT, UPDATE and DELETE trigger on program_substance that rejects the change when the program is not Active. The discharge procedure runs all steps in one transaction |

### 4.2 Rule coverage on INSERT, UPDATE and DELETE

| Rule | On INSERT | On UPDATE | On DELETE |
|---|---|---|---|
| BR-01 | Index and trigger | Index; admission_date and individual_id are locked by BR-10; status changes are limited by BR-11 | Not possible (program is never deleted, BR-16) |
| BR-02 | Exclusion constraint | Exclusion constraint | Not possible (BR-16) |
| BR-03 | NOT NULL and CHECK | NOT NULL and CHECK | Not possible (BR-16) |
| BR-04 | Trigger | Trigger (counsellor, program or end date changed; max_caseload lowered) | Not possible (BR-16) |
| BR-05 | Exclusion constraint | Exclusion constraint | Not possible (BR-16) |
| BR-06 | Exclusion constraint and UNIQUE | Exclusion constraint and UNIQUE | Not possible (BR-16) |
| BR-07 | CHECK | CHECK | Plans: not possible (BR-16). Goals: only for the active plan (BR-08) |
| BR-08 | Trigger on plan_goal | Trigger on both tables | Trigger on both tables |
| BR-09 | CHECK | CHECK | Not possible (BR-16) |
| BR-10 | Triggers and CHECK | Triggers and CHECK | Not applicable |
| BR-11 | Triggers and CHECK | Triggers and CHECK | Discharge record cannot be deleted (BR-16) |
| BR-12 | Setback procedure | No trigger on setback changes program | Not possible (BR-16) |
| BR-13 | Partial unique index | Partial unique index | Allowed only while the program is Active (BR-17) |
| BR-14 | CHECK | CHECK | Not applicable |
| BR-15 | CHECK and trigger | CHECK and trigger | Foreign key rejects deleting a substance that has child substances |
| BR-16 | Not applicable | Not applicable | Foreign keys and trigger |
| BR-17 | Triggers (new current rows rejected) | Trigger on program status; triggers on current rows | Substance list: rejected when the program is Discharged |

### 4.3 Delete policy by table

| Table | Can rows be deleted? | How it is enforced |
|---|---|---|
| individual | Only if the individual has no programs | Foreign key rejects deletion while referenced |
| program | Never | BEFORE DELETE trigger |
| counsellor | Only if the counsellor has no assignments, plans or sessions | Foreign key rejects deletion while referenced |
| counsellor_assignment | Never | BEFORE DELETE trigger |
| stage | Only if no stage history refers to it | Foreign key rejects deletion while referenced |
| program_stage_history | Never | BEFORE DELETE trigger |
| treatment_plan | Never | BEFORE DELETE trigger (BR-08 and BR-16) |
| plan_goal | Only goals of the active plan | BR-08 trigger rejects deletion for closed plans |
| counselling_session | Never. A session entered by mistake is set to Cancelled | BEFORE DELETE trigger |
| milestone_type | Only if no program milestone refers to it | Foreign key rejects deletion while referenced |
| program_milestone | Never | BEFORE DELETE trigger |
| setback | Never | BEFORE DELETE trigger |
| discharge | Never | BEFORE DELETE trigger (BR-11 and BR-16) |
| substance | Only if it has no child substances and no program uses it | Foreign keys reject deletion while referenced |
| program_substance | Only while the program is Active | BR-17 trigger |

Mistakes in a recorded setback, milestone or session are corrected by updating the row, and the update checks of BR-07 to BR-10 still apply.

---

## 5. Scenario Coverage

| Scenario | Related entities | Related business rules |
|---|---|---|
| New Admission | individual, program, program_substance, program_stage_history, counsellor_assignment | BR-01, BR-02, BR-03, BR-04, BR-05, BR-10, BR-13, BR-14 |
| Duplicate Active Program | individual, program | BR-01 |
| Re-admission | individual, program, discharge | BR-01, BR-10, BR-11 |
| Counsellor Assignment | counsellor, counsellor_assignment, program | BR-04, BR-05, BR-17 |
| Maximum Caseload Reached | counsellor, counsellor_assignment | BR-04, BR-14 |
| Caseload Availability | counsellor, counsellor_assignment, program, discharge | BR-04, BR-05, BR-11, BR-17 |
| Treatment Plan Creation | treatment_plan, plan_goal, counsellor | BR-06, BR-07, BR-10, BR-17 |
| Treatment Plan Revision | treatment_plan, plan_goal | BR-06, BR-07, BR-08 |
| Stage Progression | stage, program_stage_history | BR-02, BR-03, BR-10, BR-17 |
| Attended Session | counselling_session | BR-09, BR-10, BR-14 |
| Missed Session | counselling_session | BR-09, BR-10, BR-14 |
| Upcoming Sessions | counselling_session, counsellor, program | BR-09, BR-17 |
| Recovery Milestone | milestone_type, program_milestone | BR-10, BR-16 |
| Relapse or Setback | setback, program | BR-10, BR-12, BR-14 |
| Individual Progress Review | program, program_stage_history, treatment_plan, plan_goal, counselling_session, program_milestone, setback | BR-08, BR-16 |
| Discharge | discharge, program, program_stage_history, counsellor_assignment, treatment_plan, counselling_session | BR-05, BR-10, BR-11, BR-17 |
| Incomplete Discharge | discharge, program | BR-11, BR-17 |
| Program Review | counselling_session, counsellor, counsellor_assignment, discharge | BR-04, BR-09, BR-11 |