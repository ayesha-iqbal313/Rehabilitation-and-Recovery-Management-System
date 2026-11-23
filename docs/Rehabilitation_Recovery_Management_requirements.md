# Rehabilitation and Recovery Management System

**Members:** Ayesha Iqbal and Urba Rashid

# Software Requirements Specification (SRS-lite)

## 1. Introduction

### 1.1 Purpose

The purpose of the Rehabilitation and Recovery Management System is to provide an organized way to manage and monitor the rehabilitation journey of individuals recovering from substance use.

### 1.2 Scope

The project focuses on individuals' recovery journeys and the counsellors who manage their records. It covers individual registration and admission by Admission Staff, counsellor assignment and caseloads, treatment plans, rehabilitation stages, counselling sessions and attendance, recovery progress, discharge by Admission Staff, and basic program reports. A counsellor can read recovery records for programs currently or previously assigned to them, including discharged programs, but can update recovery records only while they are the current assigned counsellor and the program is active. Admission Staff have limited access to registration, admission, counsellor-assignment capacity information, and discharge operations, while an Authorized Report Viewer has read-only access to the specified summary reports.

The project does not aim to manage the general administrative operations of a rehabilitation centre.

### 1.3 Definitions

| Term | Meaning |
|---|---|
| Individual | A person undergoing a rehabilitation program. |
| Rehabilitation program | The record of an individual's rehabilitation journey from admission until discharge. |
| Counsellor | The person assigned to an individual and responsible for managing that individual's counselling and recovery records. |
| Admission Staff | A user who records new individuals' basic information and admission details and processes their discharge. |
| Authorized Report Viewer | A user who views the system's specified attendance, counsellor-caseload, and discharge-outcome summary reports. |
| Database username | The unique PostgreSQL login name associated with a counsellor. It identifies the counsellor's database session for access checks; it is not a password. |
| Treatment plan | A plan containing recovery goals and relevant dates, including its start date and review date. |
| Treatment plan revision | A revised version of an individual's treatment plan. |
| Rehabilitation stage | A stage in the individual's rehabilitation journey: assessment, detoxification, active treatment, or reintegration. |
| Milestone | An achievement recorded during rehabilitation. |
| Setback | A recorded difficulty during rehabilitation, including a relapse incident. |
| Caseload | The number of active individuals assigned to a counsellor. |

### 1.4 Intended Audience

This document is intended for the project members, the teaching assistant, and anyone reviewing or implementing the database requirements.

### 1.5 Problem Statement

Records related to individuals undergoing rehabilitation may be scattered or unorganized. This can make it difficult to track treatment plans and their revisions, monitor changes in rehabilitation stages, maintain complete counselling-session and attendance records, and review recovery goals, milestones, setbacks, and treatment outcomes. It can also be difficult to monitor counsellors' active caseloads and distribute individuals without exceeding their maximum caseload limits.

The proposed system will keep rehabilitation-related information organized so that an individual's journey can be reviewed from admission to discharge.

### 1.6 Project Objectives

- Maintain separate records for each individual and their rehabilitation program.
- Keep treatment plans and their previous versions available for review.
- Record rehabilitation-stage changes and their history.
- Maintain counselling-session and attendance records.
- Track recovery goals, milestones, and setbacks.
- Monitor counsellors' active caseloads against their maximum limits.
- Record discharge outcomes and summaries.
- Provide individual progress reviews and basic program reports.

## 2. Stakeholders and User Classes

| Stakeholder / User Class | Interaction with the system's data | Access level and restrictions |
|---|---|---|
| Individual | Provides the basic information needed for registration and admission and is the subject of the rehabilitation records. | No direct database or system login is defined. Information is entered by Admission Staff or, when specifically authorized, a counsellor. |
| Admission Staff | Registers new individuals, records their admission details, and records their discharge date, outcome, and brief summary. | Can create and update basic individual and admission information, assign a counsellor at admission, view only the counsellor caseload/capacity summary needed for that assignment, and carry out the discharge operation. Cannot view individual assignment histories or detailed recovery records. Cannot read or change treatment plans, rehabilitation-stage history, counselling sessions or attendance, recovery goals, milestones, or setbacks. Admission Staff is responsible for discharge; counsellors do not have discharge permission. |
| Counsellor | Manages treatment plans, rehabilitation stages, counselling sessions and attendance, recovery goals, milestones, and setbacks for assigned individuals. | Can read recovery-related information for programs currently or previously assigned to that counsellor, including discharged programs. Can insert or update recovery information only while the counsellor is the current assignee and the program is active. Cannot access programs never assigned to that counsellor or use another counsellor's database login. Each counsellor is mapped to a unique PostgreSQL database username stored in the Counsellor record. A counsellor may enter a new individual's registration/admission information only when specifically granted the limited intake permission described in Section 3.2; this does not grant access to other counsellors' existing records. |
| Authorized Report Viewer | Reviews overall attendance patterns, counsellor caseloads, and recorded discharge outcomes. | Read-only access to the specified summary reports through restricted report views. Cannot insert, update, or delete data and cannot directly access individual recovery records or underlying tables. The reports should show summary information rather than identifiable individual case details. |

These access boundaries are part of the project requirements. They are not a proposal to add general centre-management functions or a clinical-supervisor role. The detailed PostgreSQL users, roles, grants, and row-level restrictions will be implemented in the database security design.

**Access-rights summary**

| Data / operation | Admission Staff | Counsellor | Authorized Report Viewer |
|---|---|---|---|
| Individual registration and admission | Create and enter basic information and admission details; correct these fields when needed for the admission record. | Only if explicitly granted the limited intake permission; this does not allow access to other counsellors' existing records. | No access. |
| Counsellor assignment | Assign a counsellor at admission using the permitted caseload/capacity summary; cannot view individual recovery records or assignment history. | No assignment authority is implied by recovery-record access. | No access. |
| Discharge date, outcome, and summary | Enter the discharge information and complete the discharge operation. | No permission to perform discharge. | View only summary outcome information in the discharge report. |
| Treatment plans and plan history | No access. | Read for programs currently or previously assigned; update only for current assignments on active programs. | No access. |
| Rehabilitation-stage history | No access. | Read for programs currently or previously assigned; update only for current assignments on active programs. | No access. |
| Counselling sessions and attendance | No access. | Read historical sessions for programs previously assigned; schedule sessions and record attendance only for current assignments on active programs. | View aggregate attendance patterns only. |
| Goals, milestones, and setbacks | No access. | Read for programs currently or previously assigned; insert/update only for current assignments on active programs. | No access. |
| Individual progress summary | No access. | Read for programs currently or previously assigned; updates are limited to current assignments on active programs. | No access to individual progress summaries. |
| Program summary reports | No access to the underlying records or system-wide reports. | No access to the report viewer's system-wide summary views unless separately specified. | Read-only access to attendance, counsellor-caseload, and discharge-outcome summary reports. |

The Report Viewer receives no INSERT, UPDATE, or DELETE permission. Admission Staff receives no access to detailed recovery data or individual assignment histories. Counsellor permissions are filtered by the authenticated database login and assignment history: historical assignments permit reading, while only a current assignment to an active program permits writing.

## 3. Data Collection and Sources

### 3.1 Data to Be Recorded

The description identifies the following information as being maintained by the system:

- Individuals' basic information and admission records.
- Counsellor information, maximum caseload limits, and each counsellor's unique PostgreSQL `database_username`.
- Counsellor assignments.
- Treatment plans, including start dates, review dates, recovery goals, and previous versions.
- Current rehabilitation stages and the history of stage changes, including dates and reasons.
- Counselling-session dates, times, and attendance.
- Achieved milestones and setbacks, including relapse incidents.
- Discharge dates, outcomes, and brief summaries.

### 3.2 Data Sources

The system's information will be collected during registration and throughout the individual's rehabilitation journey. The proposed sources are:

- **Individual registration and admission form:** Basic individual information and admission details will be provided by the individual and entered by Admission Staff. If a separate Admission Staff user is unavailable, a counsellor may enter a new individual's registration and admission details only when that counsellor has been explicitly granted the limited intake permission. This permission does not allow the counsellor to open or view another counsellor's individual records.
- **Discharge record:** Admission Staff will enter the individual's discharge date, outcome, and brief summary and complete the discharge operation. Counsellors do not have permission to discharge an individual.
- **Counsellor records:** Counsellors will maintain treatment plans, recovery goals, review dates, rehabilitation-stage changes and their reasons, milestones, setbacks, and relapse incidents for individuals assigned to them.
- **Counselling schedules and attendance records:** Session dates and times will come from the counsellor's schedule, and attendance will be recorded by the counsellor assigned to that individual.
- **Counsellor information and database login mapping:** Counsellor details and maximum caseload limits will come from the centre's approved counsellor information. Each counsellor record will also contain that counsellor's unique PostgreSQL database username, used by the database to identify the logged-in counsellor and enforce assigned-record access.
- **Program reports:** The attendance, caseload, and discharge-outcome reports will be generated from the records maintained in the database and exposed to the Authorized Report Viewer as read-only summaries.

These are proposed sources for the data required by the system. The project does not assume access to an external database or confidential real-world patient records. Dummy data will be used for project demonstration and testing.

### 3.3 Survey of a Rehabilitation / Recovery Professional

A short survey will be conducted with at least one person who has professional experience in rehabilitation counselling or recovery support. The purpose is to understand the actual rehabilitation process and check whether the proposed system requirements reflect professional practice.

**Target respondent:** A rehabilitation counsellor or addiction-recovery professional.

**Survey questions:**

1. **Initial assessment:** What factors do you consider most important when assessing an individual who enters a rehabilitation program for the first time?
2. **Treatment planning:** How do you develop an individual's recovery plan, and what factors influence the recovery goals you set for them?
3. **Stage progression:** What criteria do you consider before moving an individual from one rehabilitation stage to another?
4. **Plan revisions:** Under what circumstances do you need to revise an individual's recovery plan or change their recovery goals?
5. **Progress monitoring:** How do you evaluate whether an individual is making progress toward recovery, and what indicators do you consider most meaningful?
6. **Counselling sessions:** How frequently are counselling sessions generally conducted, and what are the common reasons individuals miss or cancel their sessions?
7. **Milestones and achievements:** What achievements or behavioural changes do you consider significant milestones in an individual's recovery journey?
8. **Setbacks and relapse:** How do you handle situations where an individual experiences a setback or relapse, and how does it affect their existing recovery plan?
9. **Reintegration and discharge:** What factors help you determine whether an individual is ready for reintegration or has successfully completed a rehabilitation program?
10. **Record-management challenges:** What difficulties do you commonly face when maintaining and reviewing an individual's long-term recovery history, particularly when tracking progress, previous treatment plans, counselling sessions, and setbacks?

**Survey responses and findings:** This survey has not yet been conducted. The respondent's answers, relevant professional role, date, and any resulting requirement changes will be added after the survey is completed. No answers or findings are assumed in this document.


## 4. Functional Requirements

The priorities below are proposed to organize the requirements. They are not priorities explicitly assigned in the supplied description.

| ID | Functional requirement | Priority |
|---|---|---|
| FR-01 | The system shall allow Admission Staff to register an individual and record the individual's basic information. | Must |
| FR-02 | The system shall allow Admission Staff to record an individual's admission details and create a separate rehabilitation-program record for that admission. | Must |
| FR-03 | The system shall maintain a separate rehabilitation-program record for each admission. | Must |
| FR-04 | The system shall prevent an individual from having more than one active rehabilitation program at a time. | Must |
| FR-05 | The system shall allow a previously discharged individual to be admitted again through a new rehabilitation program while retaining earlier records. | Must |
| FR-06 | The system shall maintain counsellor information, including each counsellor's maximum caseload. | Must |
| FR-07 | The system shall assign one counsellor to each active individual at a time. | Must |
| FR-08 | The system shall check a counsellor's active caseload before accepting an assignment. | Must |
| FR-09 | The system shall reject an assignment that would exceed the counsellor's maximum caseload. | Must |
| FR-10 | The system shall stop counting a discharged individual in the assigned counsellor's active caseload. | Must |
| FR-11 | The system shall allow the assigned counsellor to create an initial treatment plan with its start date, review date, and recovery goals. | Must |
| FR-12 | The system shall allow the assigned counsellor to revise treatment plans while retaining previous versions for review. | Must |
| FR-13 | The system shall record an individual's current rehabilitation stage. | Must |
| FR-14 | The system shall maintain the history of rehabilitation-stage changes, including the date and reason for each change. | Must |
| FR-15 | The system shall support the rehabilitation stages assessment, detoxification, active treatment, and reintegration. | Must |
| FR-16 | The system shall allow the assigned counsellor to schedule counselling sessions with their dates and times. | Must |
| FR-17 | The system shall allow the assigned counsellor to record session attendance as attended, missed, or cancelled. | Must |
| FR-18 | The system shall provide a list of upcoming counselling sessions for a chosen counsellor or date range. | Should |
| FR-19 | The system shall record recovery goals as part of treatment plans. | Must |
| FR-20 | The system shall allow the assigned counsellor to record achieved recovery milestones during rehabilitation. | Must |
| FR-21 | The system shall allow the assigned counsellor to record setbacks, including relapse incidents, without automatically terminating the rehabilitation program. | Must |
| FR-22 | The system shall allow Admission Staff to record an individual's discharge date, outcome, and brief discharge summary and complete the discharge operation. | Must |
| FR-23 | The system shall require a discharge outcome and brief summary before a rehabilitation program can be marked as completed. | Must |
| FR-24 | The system shall provide an individual progress summary containing treatment-plan history, rehabilitation stages, counselling attendance, milestones, and setbacks. | Should |
| FR-25 | The system shall provide basic reports on overall attendance patterns, counsellor caseloads, and recorded discharge outcomes. | Should |
| FR-26 | The system shall present recorded information to support review and shall not make treatment decisions automatically. | Must |
| FR-27 | The system shall store each counsellor's PostgreSQL login name in the Counsellor record as `database_username`, with NOT NULL and UNIQUE constraints. | Must |
| FR-28 | The system shall identify a logged-in counsellor through the counsellor's mapped database username and apply the separate read/write access rules in FR-34 and FR-35. | Must |
| FR-29 | The system shall prevent a counsellor from reading or changing recovery records for programs never assigned to them, including related treatment plans, stages, sessions, attendance, goals, milestones, and setbacks. | Must |
| FR-30 | The system shall restrict Admission Staff to registration, admission, and discharge information and the minimum program-status information needed to perform those operations. | Must |
| FR-31 | The system shall provide the Authorized Report Viewer with read-only access to the attendance, counsellor-caseload, and discharge-outcome summary reports. | Must |
| FR-32 | The system shall prevent the Authorized Report Viewer from directly reading individual recovery records or changing data in the underlying tables. | Must |
| FR-33 | The system shall allow a counsellor to enter a new individual's registration and admission details only when that counsellor has been explicitly granted the limited intake permission. | Should |
| FR-34 | The system shall allow a counsellor to read recovery records for programs currently or previously assigned to that counsellor, including discharged programs, while preventing access to programs never assigned to that counsellor. | Must |
| FR-35 | The system shall allow a counsellor to insert or update recovery information only when that counsellor is the current assignee and the associated program is active. | Must |
| FR-36 | The system shall allow Admission Staff to assign a counsellor at admission after checking the counsellor's active caseload against the maximum limit. The assignment shall be rejected if it would exceed that limit. | Must |

## 5. Data Requirements

### 5.1 Information to Be Stored

The system shall store the information identified in Section 3.1, including individual and admission information, counsellor and assignment information, treatment plans and their versions, rehabilitation-stage history, counselling sessions and attendance, milestones, setbacks, and discharge records.

### 5.2 Data Quality Rules

- Each individual shall have separate records.
- An individual shall have no more than one active rehabilitation program at a time.
- Each active individual shall have one assigned counsellor at a time.
- A counsellor's active caseload shall not exceed the counsellor's maximum caseload.
- Previous treatment-plan versions and rehabilitation stages shall remain available for review.
- Session attendance shall use the stated values: attended, missed, or cancelled.
- The rehabilitation stages shall use the stated values: assessment, detoxification, active treatment, and reintegration.
- A discharge outcome and brief summary shall be recorded before a program is marked as completed.
- A relapse shall be recorded as a setback and shall not automatically terminate the program.
- Each counsellor's database username shall be present and unique in the Counsellor record and shall correspond to that counsellor's PostgreSQL login role. The username is not a password and shall not be shared between counsellors.
- Each individual-specific recovery record shall be linked to the relevant individual/program so that counsellor read access can be checked against assignment history and write access can be checked against the current assignment and active program status.

### 5.3 Role-Based Data Access

- **Admission Staff:** may create and update individual registration and admission data, assign a counsellor at admission, view only the counsellor caseload/capacity summary needed to make the assignment, and record discharge date, outcome, and brief summary. Admission Staff cannot view individual assignment histories or access treatment plans, stage history, counselling sessions or attendance, goals, milestones, or setbacks.
- **Counsellor:** may read recovery information for programs currently or previously assigned to that counsellor, including discharged programs. Insert and update access is allowed only when the counsellor is the current assignee (`end_date IS NULL`) and the program status is `Active`. The database shall map the authenticated PostgreSQL session identity (`SESSION_USER`) to the unique username stored in the Counsellor record. The counsellor cannot supply another username to impersonate another counsellor and cannot change the username mapping. These read and write restrictions apply to the program and all linked recovery tables.
- **Authorized Report Viewer:** may read only the specified summary reports through restricted views. The viewer cannot directly query or modify underlying individual-level tables.
- **Limited intake exception:** a counsellor may receive a separate permission to create a new registration/admission record when Admission Staff is unavailable. This permission does not grant access to existing records assigned to other counsellors and does not grant discharge permission.

### 5.4 Milestone Types and the Milestone Catalog

A **milestone** is an achievement recorded during an individual's rehabilitation. It is different from a recovery goal: a goal is a target written in a treatment plan, while a milestone records an achievement that has actually occurred.

The Phase 3 design separates milestone information into two tables:

- **`milestone_type` (catalog / lookup table):** stores the reusable list of milestone categories. The planned demo dataset contains 12 initial catalog entries. Each entry has a unique name and an optional description.
- **`program_milestone` (achievement records):** stores each milestone achieved during a particular program. It refers to one catalog entry and records the achievement date and optional notes.

The 12 catalog entries below are proposed examples for the dummy dataset, not clinical standards or a claim that every individual must achieve all 12. Their suitability should be checked with the professional respondent during the survey.

| # | Proposed milestone type | Meaning |
|---|---|---|
| 1 | Initial assessment completed | The individual's initial rehabilitation assessment has been completed. |
| 2 | Recovery goals identified | Initial recovery goals have been discussed and recorded. |
| 3 | Personal triggers identified | The individual has identified personal situations or factors associated with risk or difficulty. |
| 4 | Coping strategies developed | Relevant coping strategies have been discussed and recorded. |
| 5 | Support network identified | Suitable personal or community support contacts have been identified by the individual and counsellor. |
| 6 | Consistent session attendance | The individual has achieved an agreed period of consistent counselling-session attendance. |
| 7 | Treatment-plan review completed | A planned review of the individual's treatment plan has taken place. |
| 8 | Coping strategies practised | The individual has demonstrated or reported practising an agreed coping strategy. |
| 9 | Recovery goal achieved | An agreed recovery goal has been achieved and recorded by the counsellor. |
| 10 | Relapse-prevention plan prepared | A relapse-prevention plan has been discussed and documented where appropriate. |
| 11 | Reintegration preparation completed | An agreed preparation activity for reintegration has been completed. |
| 12 | Reintegration objective achieved | An agreed reintegration-related objective has been achieved and recorded. |

### 5.5 Retention, Expected Volume, and Growth

**Data retention:** Earlier rehabilitation-program records must remain available when an individual is admitted again after discharge. Previous treatment-plan versions and rehabilitation-stage history must also remain available for review. Discharged program records, previous plan versions, and stage history will therefore be retained rather than automatically deleted. The project uses dummy data only. A formal retention period for a real organization is not specified by the project description and would need to be determined by that organization.

**Planned semester-project dataset:** The following is a practical target for Phases 6–9. It is a planned dummy-data volume, not an estimate of the size of a real rehabilitation service.

| Table | Planned rows | Explanation |
|---|---:|---|
| `individual` | **50** | Unique individuals |
| `program` | **55** | Includes 5 readmissions; some individuals therefore have more than one program over time |
| `counsellor` | **30** | Counsellors with individual PostgreSQL logins |
| `counsellor_assignment` | **55** | Assignment records, with history retained if an assignment changes |
| `stage` | 4 | Fixed lookup list: Assessment, Detoxification, Active Treatment, Reintegration |
| `program_stage_history` | **110** | Approximately two stage-period records per program on average |
| `treatment_plan` | **55** | Includes initial plans and some revised versions |
| `plan_goal` | **110** | Approximately two goals per plan on average |
| `counselling_session` | **600** | Largest table; provides more than the required 500 rows for testing queries and indexes |
| `milestone_type` | 12 | Fixed milestone catalog described in Section 5.4 |
| `program_milestone` | **90** | Achievement records linked to programs and catalog types |
| `setback` | **50** | Includes different setback types, including relapse |
| `discharge` | **30** | Discharge records for discharged programs; remaining programs are active |
| `substance` | 20 | Reference list of substances |
| `program_substance` | **60** | Links programs with the substances involved |

The `stage`, `milestone_type`, and `substance` tables are lookup/reference tables, so their row counts are intentionally below 30. The `program` table contains 55 rows because it includes 5 readmissions among the 50 individuals. History and relationship tables can contain more than one row per program, so their counts may exceed 50. The counselling-session table is deliberately the largest table and contains 600 rows, meeting the requirement of at least 500 rows in the largest table. These are target counts for the dummy dataset.

**Estimated database size:** Based on the planned dummy dataset, short text fields, and ordinary database indexes, the complete demonstration database is expected to require approximately **5–20 MB**. This is a rough planning estimate; the actual size will depend on the generated records, text lengths, indexes, and PostgreSQL storage overhead. The database size will be checked after the sample data is loaded.

**Indexing and performance check:** Indexes will be added only where they support the project's actual joins, filters, or ordering. Candidate indexes include a partial index on `counsellor_assignment(counsellor_id, program_id) WHERE end_date IS NULL` for current-assignment/caseload checks, and a composite index on `counselling_session(program_id, session_date)` for retrieving a program's sessions by date. Primary-key, unique, and foreign-key-related indexes already provided by PostgreSQL constraints will be checked before creating additional indexes to avoid duplicates. The same representative queries will be tested before and after the candidate indexes using `EXPLAIN (ANALYZE, BUFFERS)`. With the planned sample size, PostgreSQL may choose a sequential scan and the measured time difference may be small or not evident; no fixed performance improvement is promised. A separate enlarged test dataset is not required for the project demonstration.


## 6. Business Rules

| ID | Business rule | Related functional requirements |
|---|---|---|
| BR-01 | An individual can have only one active rehabilitation program at a time. | FR-03, FR-04 |
| BR-02 | A previously discharged individual may be admitted again as a new rehabilitation program, and earlier records must remain available. | FR-05 |
| BR-03 | Each active individual must have exactly one assigned counsellor at a time. | FR-07 |
| BR-04 | A counsellor cannot be assigned more active individuals than their maximum caseload. | FR-08, FR-09 |
| BR-05 | A discharged individual no longer counts towards the assigned counsellor's active caseload. | FR-10 |
| BR-06 | Previous treatment-plan versions must be retained when a plan is revised. | FR-11, FR-12 |
| BR-07 | The system must retain the history of rehabilitation-stage changes, including the date and reason for each change. | FR-13, FR-14, FR-15 |
| BR-08 | A counselling session remains scheduled until its attendance is recorded as attended, missed, or cancelled. | FR-16, FR-17 |
| BR-09 | A recovery goal is a target set in a treatment plan, while a milestone is an achievement recorded during rehabilitation. | FR-19, FR-20 |
| BR-10 | Recording a relapse or setback does not automatically terminate an individual's rehabilitation program. | FR-21 |
| BR-11 | A program cannot be marked as completed unless a discharge outcome and brief summary have been recorded. Admission Staff is responsible for recording the discharge information and completing the discharge operation. | FR-22, FR-23 |
| BR-12 | Reports and progress summaries present recorded information; the system does not make treatment decisions automatically. | FR-24, FR-25, FR-26 |
| BR-13 | Admission Staff may create an individual's registration and admission record. If Admission Staff is unavailable, only a counsellor explicitly granted the limited intake permission may perform this entry. That permission does not provide access to any other counsellor's existing individual records. | FR-01, FR-02, FR-33 |
| BR-14 | Only Admission Staff may record the discharge date, outcome, and brief summary and mark the program as completed. Counsellors cannot perform the discharge operation. | FR-22, FR-23 |
| BR-15 | Admission Staff access is limited to individual registration, admission, and the minimum program information and discharge fields required to complete a discharge. Admission Staff cannot read or modify treatment plans, rehabilitation-stage history, counselling sessions or attendance, goals, milestones, or setbacks. | FR-30 |
| BR-16 | Every counsellor must have a distinct PostgreSQL database login username stored in the Counsellor record. The `database_username` value must be NOT NULL and UNIQUE and must map to that counsellor's actual PostgreSQL login. No two counsellors may share a database login. | FR-27, FR-28 |
| BR-17 | A counsellor's database access must be determined from PostgreSQL's authenticated `SESSION_USER` value mapped to that counsellor record, not from a username supplied in a query or form. | FR-28, FR-29 |
| BR-18 | A counsellor may read recovery information for a program if the program has been assigned to that counsellor at any time. The historical-read rule also applies to linked plans, stage history, sessions, attendance, goals, milestones, and setbacks. | FR-28, FR-29, FR-34 |
| BR-19 | A counsellor cannot read programs never assigned to them or change the database-username mapping used for access control. A counsellor cannot insert or update recovery records unless they are the current assignee and the program is active. | FR-27, FR-29, FR-35 |
| BR-20 | The Authorized Report Viewer may read only the specified summary reports and cannot insert, update, or delete records or directly access the underlying individual-level tables. | FR-31, FR-32 |
| BR-21 | The report views shall provide summary information for attendance patterns, counsellor caseloads, and discharge outcomes without exposing detailed individual recovery records. | FR-25, FR-31, FR-32 |
| BR-22 | Admission Staff assigns a counsellor at admission. The database must check the counsellor's active caseload and reject an assignment that would exceed `max_caseload`. Admission Staff may view the permitted capacity summary but not individual recovery records or assignment history. | FR-07, FR-08, FR-09, FR-36 |

## 7. Non-Functional Requirements

| ID | Non-functional requirement |
|---|---|
| NFR-01 | The system shall keep rehabilitation-related information organized so that an individual's records can be reviewed together by a counsellor who is currently or was previously assigned to that program. Write access remains limited to the current counsellor while the program is active. |
| NFR-02 | The system shall preserve previous treatment-plan versions and rehabilitation-stage history for later review. |
| NFR-03 | The system shall maintain consistency in active-program, counsellor-caseload, session-attendance, and discharge records according to the business rules. |
| NFR-04 | The project demonstration and testing shall use dummy data, not real patient information. |
| NFR-05 | The project shall not require a graphical application or user interface. It will be demonstrated through SQL scripts, queries, and views. |
| NFR-06 | The system shall not require connections to external systems. |
| NFR-07 | Each counsellor shall use an individual PostgreSQL database login. The Counsellor record shall store that login name in a NOT NULL, UNIQUE database-username field. Passwords shall not be stored in the Counsellor table. |
| NFR-08 | Counsellor authorization shall be enforced at the database level, not merely by hiding records in an interface. The database shall use the authenticated PostgreSQL session identity (`SESSION_USER`) to identify the counsellor and apply separate historical-read and current-assignment write permissions. |
| NFR-09 | The historical-read and current-assignment write restrictions shall cover all linked individual-specific data, including treatment plans and revisions, rehabilitation-stage history, counselling sessions and attendance, goals, milestones, and setbacks. Direct access paths shall not bypass these restrictions. |
| NFR-10 | Admission Staff shall have only the database permissions needed to register individuals, record admissions, assign counsellors using a limited caseload/capacity summary, and perform discharges. Admission Staff shall not have access to counsellors' detailed recovery records or individual assignment histories. |
| NFR-11 | The Authorized Report Viewer shall have read-only access to restricted summary views for attendance patterns, counsellor caseloads, and discharge outcomes. The viewer shall not have direct access to underlying individual-level tables or permission to modify data. |
| NFR-12 | The limited intake permission may be granted to a counsellor only when required. It shall permit registration/admission entry only and shall not override the counsellor's restriction against viewing programs never assigned to them or grant discharge permission. |
| NFR-13 | The caseload limit shall be enforced inside the database for every new or changed counsellor assignment. The check shall count active assignments for active programs and shall remain correct when two assignment transactions occur concurrently. Assignment transactions shall perform the lock, count, and assignment change in the same transaction using PostgreSQL READ COMMITTED isolation so the count statement after the lock sees the latest committed assignments. If a stricter isolation level is used, serialization failures must be handled by retrying the transaction. |
| NFR-14 | Candidate indexes shall be selected based on the database's actual query filters, joins, and ordering. Their effect shall be evaluated using `EXPLAIN (ANALYZE, BUFFERS)` before and after index creation on the planned sample dataset; no fixed speed improvement is required. |

**Database security and assignment implementation:** Use PostgreSQL Row-Level Security (RLS) policies to separate SELECT access from INSERT/UPDATE access. A counsellor's historical assignment grants SELECT access to the program and its linked recovery records, even after reassignment or discharge. INSERT/UPDATE policies must additionally require a current assignment (`counsellor_assignment.end_date IS NULL`) and an active program. Apply equivalent restrictions to every linked recovery table. Map the counsellor using `SESSION_USER`; this is important because `current_user` changes to the function owner inside a `SECURITY DEFINER` function.

The caseload check shall be implemented in a database trigger or controlled assignment function. It shall use a restricted `SECURITY DEFINER` function so the count can be performed without granting Admission Staff permission to read all assignments. The function shall use a fixed `search_path`, have execution permission restricted to the required database role(s), and perform only the assignment validation and related operation. Before counting, it shall lock the target counsellor row with `SELECT ... FOR UPDATE`. It shall then count assignments for that counsellor where `end_date IS NULL` and the linked program is active, compare the count with `max_caseload`, and reject an assignment that would exceed the limit. The lock, count, and assignment change must occur in the same transaction. This serializes simultaneous assignment checks for the same counsellor. Admission Staff may see a limited capacity summary, but not the underlying individual assignment history or recovery records.
## 8. Use Cases

### 8.1 Use Case Diagram

The counsellor is the main user for recovery-related records and can read programs previously or currently assigned to them, while write access is limited to their current active assignments. Admission Staff handles registration, counsellor assignment at admission, and discharge. The Authorized Report Viewer has read-only access to the specified summary reports. A counsellor can perform intake only when separately granted the limited intake permission.

```mermaid
flowchart LR
    A[Admission Staff]
    C[Counsellor]
    R[Authorized Report Viewer]
    UC1([Register individual and record admission])
    UC2([Assign counsellor and monitor caseload])
    UC3([Create or revise treatment plan])
    UC4([Record rehabilitation-stage change])
    UC5([Schedule session and record attendance])
    UC6([Record goals, milestones and setbacks])
    UC7([Record discharge])
    UC8([Review individual progress])
    UC9([Review program reports])

    A --- UC1
    A --- UC7
    A --- UC2
    C --- UC3
    C --- UC4
    C --- UC5
    C --- UC6
    C --- UC8
    R --- UC9
```

A counsellor may also perform UC-01 only when specifically granted the limited intake permission. This exception does not give that counsellor access to individuals assigned to other counsellors.

### 8.2 Detailed Use Cases

#### UC-01: Register and Admit an Individual

- **Actor:** Admission Staff
- **Precondition:** The individual does not already have an active rehabilitation program.
- **Main flow:**
  1. The individual provides the basic information required for registration.
  2. Admission Staff enters the individual's basic information.
  3. Admission Staff records the admission details.
  4. The system creates a separate rehabilitation-program record for the admission.
- **Alternate flows:** If the individual already has an active rehabilitation program, the system rejects the duplicate active program. If Admission Staff is unavailable, a counsellor may carry out this intake entry only if the counsellor has been explicitly granted the limited intake permission.
- **Postcondition:** The individual's new rehabilitation program is recorded. The intake permission does not allow the counsellor to view another counsellor's existing records.

#### UC-02: Assign a Counsellor

- **Actor:** Admission Staff.
- **Precondition:** An individual has an active rehabilitation program that requires a counsellor assignment.
- **Main flow:**
  1. Admission Staff selects a counsellor for the individual.
  2. The system displays only the selected counsellor's current caseload and maximum capacity, not the counsellor's individual assignment list.
  3. The database checks the counsellor's active assignments against `max_caseload`.
  4. If capacity is available, the assignment is recorded and becomes part of the assignment history.
- **Alternate flow:** If the counsellor has reached the maximum caseload, the database rejects the assignment. If an existing assignment is being replaced, the previous assignment is closed and the new assignment is inserted in one transaction; if the new assignment fails, the original assignment remains unchanged.
- **Postcondition:** The active program has one current counsellor assignment. The assigned counsellor can read the program and its recovery history and can update recovery information while the program remains active.

#### UC-03: Create or Revise a Treatment Plan

- **Actor:** Counsellor
- **Precondition:** The individual has an active rehabilitation program currently assigned to the logged-in counsellor.
- **Main flow:**
  1. The counsellor creates a treatment plan with recovery goals, a start date, and a review date.
  2. If the plan is revised, the system retains the previous version.
- **Alternate flow:** Not specified in the supplied description.
- **Postcondition:** The treatment plan is recorded, and previous versions remain available if a revision is made.

#### UC-04: Schedule a Counselling Session and Record Attendance

- **Actor:** Counsellor
- **Precondition:** The individual has an active rehabilitation program currently assigned to the logged-in counsellor.
- **Main flow:**
  1. The counsellor schedules a session with its date and time.
  2. The session remains scheduled until attendance is recorded.
  3. The counsellor records attendance as attended, missed, or cancelled.
- **Alternate flow:** If the session has not yet taken place or attendance has not been recorded, it remains listed as scheduled.
- **Postcondition:** The session and its attendance status are recorded.

#### UC-05: Record a Setback or Relapse

- **Actor:** Counsellor
- **Precondition:** The individual has an active rehabilitation program currently assigned to the logged-in counsellor.
- **Main flow:**
  1. The counsellor records the setback or relapse incident.
  2. The system adds it to the individual's rehabilitation history.
- **Alternate flow:** A relapse does not automatically terminate the rehabilitation program.
- **Postcondition:** The setback is recorded and the program remains active unless it is separately discharged.

#### UC-06: Discharge an Individual

- **Actor:** Admission Staff
- **Precondition:** The individual has an active rehabilitation program.
- **Main flow:**
  1. Admission Staff locates the active program using the minimum identity and program-status information permitted for this task.
  2. Admission Staff records the discharge date.
  3. Admission Staff records the discharge outcome and a brief summary.
  4. The system checks that the required discharge outcome and summary are present and marks the program as completed.
- **Alternate flow:** If the discharge outcome or summary is missing, the system rejects completion of the program.
- **Postcondition:** The discharge information is recorded, the program is completed, and the individual no longer counts towards the assigned counsellor's active caseload. Admission Staff does not gain access to the individual's treatment plans, session history, or other recovery records.

#### UC-07: Review Program Reports

- **Actor:** Authorized Report Viewer
- **Precondition:** Attendance, counsellor-caseload, or discharge information has been recorded.
- **Main flow:**
  1. The report viewer selects the required report.
  2. The system displays summary information about attendance patterns, counsellor caseloads, or discharge outcomes through read-only report views.
- **Alternate flow:** If no matching records are available, the report displays no results.
- **Postcondition:** The report viewer has viewed the selected summary report. No individual-level recovery records are exposed or changed, and the viewer cannot access the underlying tables directly.

### 8.3 Other Use Cases Identified

- View upcoming counselling sessions for a chosen counsellor or date range.
- Review an individual's treatment-plan history, stages, attendance, milestones, and setbacks. A counsellor may read this history if the program is currently or was previously assigned to them; updates remain limited to current assignments for active programs.
- Review overall attendance patterns, counsellor caseloads, and discharge outcomes.
- Record a rehabilitation-stage change while retaining the previous stage in the history.
- Record an achieved recovery milestone.

## 9. Assumptions, Constraints and Risks

### 9.1 Assumptions

- An individual may have only one active rehabilitation program at a time.
- A previously discharged individual may be admitted again through a new program.
- Each active individual has one assigned counsellor at a time.
- The rehabilitation stages are assessment, detoxification, active treatment, and reintegration.
- Recovery goals are part of treatment plans, while milestones are recorded achievements.
- A relapse is a setback and does not automatically end a rehabilitation program.
- Reports support review but do not make treatment decisions automatically.

### 9.2 Constraints

- The project focuses on individuals and counsellors. It does not cover general rehabilitation-centre administration.
- Admission Staff is responsible for registering new individuals, recording admission information, assigning a counsellor at admission, and performing discharge. Admission Staff may view only the selected counsellor's current caseload and maximum capacity for assignment purposes; access to individual assignment history and recovery details is prohibited.
- Counsellors may read recovery records for programs currently or previously assigned to them, including discharged programs. They may insert or update recovery information only for programs currently assigned to them while those programs are active. Each counsellor must use an individual PostgreSQL login mapped to the unique, NOT NULL `database_username` field in the Counsellor record. Shared counsellor logins are not allowed. The database must use the authenticated `SESSION_USER` value for this mapping, not a username supplied by the user.
- The counsellor access restriction must be enforced by the database for the program and all linked recovery data, not merely by hiding information in an interface. Historical assignment permits reading; only a current assignment to an active program permits writing. Counsellor logins must not be table owners, superusers, or roles with `BYPASSRLS` if RLS is used.
- A counsellor may be granted intake permission only as a limited exception when Admission Staff is unavailable. This permission does not grant access to another counsellor's individuals and does not grant discharge permission.
- The Authorized Report Viewer is limited to read-only summary report views for attendance patterns, counsellor caseloads, and discharge outcomes. The viewer cannot access the underlying individual-level tables or modify records.
- The project does not include medical diagnosis, medicine prescription, or medical treatment.
- Post-discharge follow-ups and feedback collection are outside the project scope.
- A graphical application or user interface is not included.
- Connections to external systems are not included.
- Dummy data will be used for demonstration and testing.

### 9.3 Risks

The following are potential risks identified from the proposed system design. The mitigations are planned controls, not claims that these problems have already occurred.

| Risk | Possible effect on the project/system | Proposed mitigation |
|---|---|---|
| Unauthorized access caused by an incorrect counsellor-login mapping or incomplete database access policies. | A counsellor could see or modify recovery records belonging to another counsellor's individuals. | Give each counsellor a separate PostgreSQL login, enforce the username mapping and assigned-individual restriction in the database, and test both permitted and denied access for multiple counsellors. |
| Missing or incorrect registration, admission, or discharge information. | Individual/program status may be incorrect, and a discharge may be incomplete or affect caseload reports incorrectly. | Require essential fields, apply suitable data-type and CHECK/FK constraints, and prevent program completion unless the discharge outcome and brief summary are recorded. |
| Incorrect counsellor assignment or assignment beyond the maximum caseload. | Individuals may be assigned to a counsellor who has no capacity, or access restrictions may be applied to the wrong counsellor. | Check the active caseload when assigning a counsellor, enforce the maximum-caseload rule in the database, and test assignment at and above the limit. |
| Accidental loss or corruption of project data or SQL scripts. | Sample records, schema work, or project progress may be lost. | Keep project documents and SQL scripts in the shared GitHub repository. Test schema or data changes in a separate PostgreSQL test database before applying approved changes to the main database. Create a manual PostgreSQL backup with `pg_dump` before major changes and before the final demonstration, and verify that a backup can be restored to a separate database. |
| Requirements may not fully reflect real admission, counselling, and discharge practices. | The database may omit required information or assign responsibilities incorrectly. | Conduct the proposed interview/survey with a relevant person, compare the findings with the requirements, and update the SRS, ERD, and schema when justified. Use dummy data for the project demonstration. |

## 10. Traceability Matrix

This matrix links every functional requirement, business rule, and non-functional requirement to its related data area and planned verification. The data-area references use the approved Phase 3 table names where applicable, including `individual`, `program`, `counsellor`, `counsellor_assignment`, `treatment_plan`, `program_stage_history`, `counselling_session`, `program_milestone`, `setback`, and `discharge`. The `TC`, `Q`, and `V` identifiers are planned test, query, and view references to be detailed in the later implementation phases.

| Requirement ID | Entity / data area | Planned query, view, or verification |
|---|---|---|
| FR-01 | Individual | TC-01 — Admission Staff registers an individual successfully. |
| FR-02 | Individual; Rehabilitation Program | TC-01 — Required admission details are recorded and a program is created. |
| FR-03 | Rehabilitation Program | TC-01, TC-03 — Separate program record is created for each admission. |
| FR-04 | Individual; Rehabilitation Program | TC-02 — A second active program for the same individual is rejected. |
| FR-05 | Individual; Rehabilitation Program | TC-03 — Readmission creates a new program and retains the earlier discharged program. |
| FR-06 | Counsellor | TC-04 — Counsellor information and maximum caseload are stored. |
| FR-07 | Counsellor; Counsellor Assignment; Rehabilitation Program | TC-05 — An active individual is assigned to one counsellor. |
| FR-08 | Counsellor; Counsellor Assignment; Rehabilitation Program | TC-06 — Active caseload is checked before assignment. |
| FR-09 | Counsellor; Counsellor Assignment | TC-07 — Assignment is rejected when it would exceed the maximum caseload. |
| FR-10 | Rehabilitation Program; Counsellor Assignment | TC-08 — A discharged individual is no longer counted in the counsellor's active caseload. |
| FR-11 | Treatment Plan; Recovery Goal | TC-09 — Assigned counsellor creates a plan with goals and dates. |
| FR-12 | Treatment Plan Version | TC-10 — Revising a plan retains the previous version. |
| FR-13 | Rehabilitation Stage | TC-11 — Current stage is recorded for the active program. |
| FR-14 | Rehabilitation Stage History | TC-12 — Stage changes retain date and reason. |
| FR-15 | Rehabilitation Stage | TC-13 — Only the four specified stage values are accepted. |
| FR-16 | Counselling Session | TC-14 — Assigned counsellor schedules a session with date and time. |
| FR-17 | Counselling Session; Attendance | TC-15 — Attendance accepts attended, missed, or cancelled. |
| FR-18 | Counselling Session; Counsellor | Q-01 — Upcoming-session query filters by counsellor or date range. |
| FR-19 | Recovery Goal; Treatment Plan | TC-09 — Recovery goals are stored as part of a treatment plan. |
| FR-20 | Milestone | TC-16 — Assigned counsellor records an achieved milestone. |
| FR-21 | Setback / Relapse | TC-17 — A relapse is recorded as a setback and does not automatically end the program. |
| FR-22 | Rehabilitation Program; Discharge Record | TC-18 — Admission Staff records discharge date, outcome, and summary. |
| FR-23 | Rehabilitation Program; Discharge Record | TC-19 — Completion is rejected when outcome or summary is missing. |
| FR-24 | Treatment Plan; Stage History; Session/Attendance; Milestone; Setback | Q-02 — Individual progress query combines the specified history for an authorized counsellor. |
| FR-25 | Session/Attendance; Counsellor Assignment; Discharge Record | V-01/Q-03 — Attendance summary; V-02/Q-04 — Caseload summary; V-03/Q-05 — Discharge-outcome summary. |
| FR-26 | Business Rules; Progress and Report Queries | TC-20 — Reports display recorded information and do not make treatment decisions. |
| FR-27 | Counsellor | TC-21 — `database_username` is required and unique. |
| FR-28 | `counsellor`; PostgreSQL Login; `counsellor_assignment` | TC-22 — Authenticated `SESSION_USER` maps to the correct counsellor record and is used consistently inside security functions. |
| FR-29 | `program`; `treatment_plan`; `program_stage_history`; `counselling_session`; `plan_goal`; `program_milestone`; `setback` | TC-23, TC-29, TC-30 — Counsellor is denied programs never assigned to them; historical read and current active-program write rules are tested separately. |
| FR-30 | Admission Staff Permissions; Individual; Rehabilitation Program; Discharge Record | TC-24 — Admission Staff can perform admission/discharge tasks but cannot read recovery details. |
| FR-31 | Attendance Summary View; Caseload Summary View; Discharge Summary View | TC-25 — Report Viewer can read the approved summary views. |
| FR-32 | Report Views; Underlying Individual-Level Data | TC-26 — Report Viewer is denied direct access to underlying tables and all data modification. |
| FR-33 | `individual`; `program`; Limited Intake Permission | TC-27 — Intake permission allows new admission entry only and does not reveal programs never assigned to the counsellor or allow discharge. |
| FR-34 | `counsellor_assignment`; `program`; linked recovery tables | TC-29 — A counsellor can read a program and linked recovery history after reassignment or discharge if that program was previously assigned to them; a counsellor never assigned to it is denied. |
| FR-35 | `counsellor_assignment`; `program`; linked recovery tables | TC-30 — A previously assigned counsellor cannot insert or update recovery records after reassignment or discharge; the current counsellor can update only while the program is active. |
| FR-36 | `counsellor`; `counsellor_assignment`; `program` | TC-06, TC-07, TC-31 — Admission Staff can see capacity summary only; database trigger/function rejects over-limit assignment and concurrent attempts cannot exceed `max_caseload`. |
| BR-01 | Individual; Rehabilitation Program | TC-02 — Only one active program is permitted per individual. |
| BR-02 | Individual; Rehabilitation Program | TC-03 — Readmission retains the prior program history. |
| BR-03 | Counsellor Assignment; Rehabilitation Program | TC-05 — Each active individual has exactly one current counsellor assignment. |
| BR-04 | Counsellor; Counsellor Assignment | TC-07 — Maximum active caseload cannot be exceeded. |
| BR-05 | Rehabilitation Program; Counsellor Assignment | TC-08 — Discharged individuals are excluded from active caseload. |
| BR-06 | Treatment Plan Version | TC-10 — Previous plan versions remain available after revision. |
| BR-07 | Rehabilitation Stage History | TC-12 — Previous stages, dates, and reasons are retained. |
| BR-08 | Counselling Session; Attendance | TC-15 — Session remains scheduled until attendance is set to one of the permitted values. |
| BR-09 | Recovery Goal; Milestone | TC-09, TC-16 — A goal is a plan target and a milestone is an achievement. |
| BR-10 | Setback / Relapse; Rehabilitation Program | TC-17 — Relapse does not automatically terminate the program. |
| BR-11 | Rehabilitation Program; Discharge Record | TC-19 — Program completion requires discharge outcome and summary. |
| BR-12 | Individual Progress; Summary Reports | Q-02 to Q-05 — Outputs show recorded information only. |
| BR-13 | Individual; Rehabilitation Program; Intake Permission | TC-01, TC-27 — Admission Staff or an explicitly authorized counsellor can enter a new admission. |
| BR-14 | Discharge Record; Admission Staff Permission | TC-18, TC-24 — Only Admission Staff can perform discharge. |
| BR-15 | Admission Staff Permissions | TC-24 — Admission Staff cannot access plans, stages, sessions, attendance, goals, milestones, or setbacks. |
| BR-16 | Counsellor; PostgreSQL Login | TC-21 — Each counsellor has a distinct mapped login; the mapping is NOT NULL and UNIQUE. |
| BR-17 | Counsellor; PostgreSQL Session Identity | TC-22 — Access is determined from authenticated `SESSION_USER`, not a supplied value. |
| BR-18 | All Individual-Specific Recovery Data | TC-23, TC-29 — Historical assignment permits read access to linked recovery data, including after reassignment or discharge. |
| BR-19 | Counsellor; PostgreSQL Login Mapping | TC-28 — Counsellor cannot view other counsellors' records or change the protected login mapping. |
| BR-20 | Report Viewer; Summary Views; Underlying Tables | TC-26 — Report Viewer has read-only access to the permitted views only. |
| BR-21 | Attendance; Caseload; Discharge Summary Views | TC-25 — Summary reports do not expose detailed individual recovery records. |
| BR-22 | `counsellor`; `counsellor_assignment`; `program` | TC-31 — Admission Staff assigns counsellor at admission using limited capacity information; the database validates the limit transactionally. |
| NFR-01 | Individual; Program; Linked Recovery Data | Q-02 — A counsellor with a current or historical assignment can review the permitted program history; write access remains limited to the current assignment on an active program. |
| NFR-02 | Treatment Plan Version; Rehabilitation Stage History | TC-10, TC-12 — Historical versions and stage changes remain available. |
| NFR-03 | Program; Assignment; Session/Attendance; Discharge | TC-06 to TC-08, TC-15, TC-19 — Integrity rules are checked for assignments, attendance, and discharge. |
| NFR-04 | Dummy Demonstration Dataset | Data-load review — Confirm project scripts use dummy data rather than real patient information. |
| NFR-05 | SQL Scripts; Queries; Views | Demo check — Verify the database workflow can be demonstrated using SQL scripts, queries, and views. |
| NFR-06 | Project Scope / External Connections | Scope review — Confirm no external-system connection is required. |
| NFR-07 | Counsellor; PostgreSQL Login Mapping | TC-21 — Counsellor login mapping is unique and no password is stored in the Counsellor record. |
| NFR-08 | `counsellor`; `counsellor_assignment`; Database Access Policies | TC-22, TC-23, TC-29, TC-30 — Database access uses authenticated identity, historical assignment for reading, and current assignment plus active program for writing. |
| NFR-09 | All linked recovery tables | TC-23, TC-29, TC-30 — All linked recovery records apply the same historical-read and current-assignment write restrictions. |
| NFR-10 | Admission Staff Permissions; Admission and Discharge Data | TC-24 — Admission Staff is restricted to the approved registration, admission, and discharge operations. |
| NFR-11 | Attendance; Caseload; Discharge Summary Views | TC-25, TC-26 — Report Viewer can read only approved summary views and cannot access or modify base records. |
| NFR-12 | Limited Intake Permission; `individual`; `program` | TC-27 — Limited intake permission does not confer access to programs never assigned to the counsellor or discharge permission. |
| NFR-13 | `counsellor`; `counsellor_assignment`; `program` | TC-31 — Trigger/function locks the counsellor row, counts active assignments for active programs, and rejects over-limit or concurrent over-limit assignments. |
| NFR-14 | `counsellor_assignment`; `counselling_session`; representative project queries | TC-32 — Compare representative query plans and timings using `EXPLAIN (ANALYZE, BUFFERS)` before and after candidate indexes; record the observed plan without promising a speedup. |