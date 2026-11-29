# Phase 1: Group Formation and Project Proposal

## Rehabilitation and Recovery Management System

| Item | Details |
|---|---|
| Group name | Group 9 |
| Members | Ayesha Iqbal (BCSF25M002) and Urba Rashid (BCSF25M040) |
| Assigned roles | Ayesha Iqbal: [Project Manager,Data Architect]. Urba Rashid: [Requirements Analyst,Database Developer].|
| GitHub repository | https://github.com/ayesha-iqbal313/Rehabilitation-and-Recovery-Management-System (both members added as contributors, TA added) |
| DBMS | PostgreSQL |
| Optional AI-built application track | No |

## Project Title

Rehabilitation and Recovery Management System

## Problem Statement

Records of individuals recovering from substance use are often scattered across forms and files. Treatment plan revisions overwrite older versions, rehabilitation stage changes are not dated or explained, counselling attendance is incomplete, and relapses and achievements are not kept in one history. Counsellors can also be given more individuals than their caseload allows. This project builds a relational database that follows each individual's recovery journey from admission to discharge, keeps every plan version and stage change, enforces counsellor caseload and discharge rules inside the database, and answers questions about progress, attendance and outcomes. It is not a general rehabilitation centre management system.

## Stakeholders

| Stakeholder | How they use the data |
|---|---|
| Individuals | The people in rehabilitation. Their recovery journey is the subject of the records. |
| Admission staff | Register individuals, record admission and discharge, and assign a counsellor. |
| Counsellors | Manage treatment plans, stages, sessions, attendance, goals, milestones and setbacks for their assigned individuals. |
| Authorized report viewer | Reads summary reports on attendance, counsellor caseloads and discharge outcomes. |

## Why This Topic Is Important and Unique

- **Real problem:** individuals in rehabilitation and the counsellors who support them need complete, consistent and reviewable recovery records.
- **Not a banned topic:** it is not generic hospital, clinic or centre management. It has no billing, rooms or inventory, and focuses on the individual's journey, plan versions, stage history, relapses and counsellor caseload.
- **Rich data and rules:** 15 entities, a many-to-many relationship, a one-to-many with a dependent (weak) entity, a self-referencing substance hierarchy, and more than 8 business rules enforced by the database.
- **Analytical value:** the data supports questions on attendance, relapse, caseload and outcomes, not only record lookup.

## Three Sample Questions the Database Should Answer

1. Which counsellors are at or near their maximum caseload?
2. What is the attendance rate for each counsellor and each rehabilitation stage?
3. How many individuals recorded a relapse within 30 days of entering Active Treatment, and how did their programs end?

## Initial List of Entities (15)

individual, program, counsellor, counsellor_assignment, stage, program_stage_history, treatment_plan, plan_goal, counselling_session, milestone_type, program_milestone, setback, discharge, substance, program_substance.

## Application Track

Optional AI-assisted application track: No. The database remains the main focus, and the database design is the group's own work.
