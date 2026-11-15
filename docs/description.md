Rehabilitation Recovery Management System 

Members: Ayesha Iqbal and Urba Rashid


##1. What Project Aims to Achieve

The aim of the Rehabilitation and Recovery Management System is to provide an organized system for managing and monitoring the rehabilitation journey of individuals recovering from substance use.

The project focuses on the individual's recovery journey rather than the general operations of a rehabilitation centre. It aims to help rehabilitation centre staff maintain individual records, manage treatment plans, monitor rehabilitation progress and review treatment outcomes. It will bring important rehabilitation-related information together in one system, making it easier for staff to track each individual's journey from admission to discharge.

##2. What Problems It Will Solve

The system aims to address the following problems:

-Scattered or unorganized records of individuals undergoing rehabilitation.

-Difficulty tracking treatment plans and their revisions.

-Difficulty monitoring changes in rehabilitation stages.

-Incomplete or inconsistent counselling session and attendance records.

-Difficulty keeping track of recovery goals, milestones and setbacks.

-Difficulty reviewing an individual's overall rehabilitation progress.

-Uneven distribution of individuals among counsellors when their active caseload limits are not monitored.

-Difficulty reviewing attendance patterns and treatment outcomes.

##3. What the System Will Do and How It Will Behave

##3.1 Functionality

The system will provide the following functionality:

-Individual Registration: Register individuals and maintain their basic information and admission records.

-Counsellor Management: Maintain counsellor information, assign one counsellor to each individual, and monitor each counsellor's active caseload against their maximum limit.

-Treatment Plan Management: Create treatment plans containing recovery goals and relevant dates (start date and review date). Allow revisions while retaining previous plan versions.

-Rehabilitation Stage Management: Record the current rehabilitation stage and maintain the history of stage changes, including the date and reason for each change. The stages are assessment, detoxification, active treatment and reintegration.

-Counselling Session Management: Schedule counselling sessions, record their dates and times, and maintain attendance. A session is marked as scheduled until its attendance is recorded as attended, missed or cancelled.

-Upcoming Session List: Provide a list of upcoming counselling sessions for a chosen counsellor or date range.

-Recovery Progress Tracking: Record recovery goals, achieved milestones and setbacks, including relapse incidents.

-Discharge Management: Record discharge dates, outcomes and brief discharge summaries.

-Individual Progress Review: Provide a progress summary for one individual showing their treatment plan history, rehabilitation stages, counselling attendance, milestones and setbacks together.

-Program Review: Provide basic reports showing overall attendance patterns, counsellor caseloads and recorded discharge outcomes.

##3.2 Behaviour and rules

-The system will maintain separate records for each individual.

-An individual is considered active from admission until their discharge is recorded.

-Each individual can have only one active rehabilitation program and one current rehabilitation stage at a time. A previously discharged individual can be admitted again as a new program.

-Each active individual has one assigned counsellor at a time.

-Previous treatment plans and rehabilitation stages will remain available for review.

-A counsellor cannot be assigned more active individuals than their defined maximum caseload. 

-Discharged individuals no longer count towards the counsellor's active caseload.

-A recovery goal is a target set in a treatment plan. A milestone is an achievement recorded during rehabilitation.

-Recording a relapse will not automatically terminate an individual's rehabilitation program.

-A discharge outcome and a brief summary must be recorded before a program can be marked as completed.

-Reports and lists present recorded information to support staff in reviewing progress. The system will not make treatment decisions automatically.

##4. What Scenarios and Situations It Will Handle

-New Admission: Registering an individual entering the rehabilitation centre.

-Duplicate Active Program: Rejecting the admission of an individual who already has an active rehabilitation program.

-Re-admission: Admitting a previously discharged individual as a new program while their earlier records remain available.

-Counsellor Assignment: Assigning a counsellor after checking their available caseload capacity.

-Maximum Caseload Reached: Rejecting a new assignment when a counsellor has reached their maximum caseload.

-Caseload Availability: Allowing a new assignment when an existing individual of that counsellor is discharged.

-Treatment Plan Creation: Creating an initial treatment plan for an individual.

-Treatment Plan Revision: Revising a treatment plan while retaining its previous version.

-Stage Progression: Recording an individual's movement from one rehabilitation stage to another, while keeping the earlier stages in the history.

-Attended Session: Recording attendance when an individual attends a counselling session.

-Missed Session: Recording an individual's absence from a scheduled session.

-Upcoming Sessions: Listing scheduled counselling sessions that have not yet taken place for a chosen counsellor or date range.

-Recovery Milestone: Recording an achieved milestone.

-Relapse or Setback: Recording a setback without automatically ending the rehabilitation program. 

-The program stays active and the setback appears in the individual's history.

-Individual Progress Review: Reviewing an individual's treatment plans, rehabilitation stages, attendance, milestones and setbacks together.

-Discharge: Recording an individual's discharge date, outcome and a brief summary explaining the discharge.

-Incomplete Discharge: Rejecting the completion of a program when no discharge outcome or summary has been recorded.

-Program Review: Producing reports to review overall attendance patterns, counsellor caseloads and discharge outcomes.
##5. What Is Included and Excluded from the Project Scope

##Included: The project covers individual registration, counsellor assignment and caseload management, treatment plans, rehabilitation stages, counselling sessions and attendance, recovery milestones and setbacks, discharge records and summaries, a list of upcoming sessions, individual progress reviews and basic program reports.

##Excluded: The project does not cover the administrative management of the rehabilitation centre, medical diagnosis or treatment, or activities beyond the individual's rehabilitation program, such as post-discharge follow-ups and feedback collection. It also does not include a graphical application or user interface, or connections to exteranal systems. The system will most likely  be demonstrated through SQL scripts, queries and views.

##6. What the System Will NOT Do or Support

The system will not:

-Diagnose medical or psychological conditions or prescribe medicines.

-Replace professional counsellors or healthcare providers.

-Automatically determine whether an individual has recovered.

-Automatically approve or reject discharge based on predicted recovery.

-Treat relapse as an automatic failure or termination of rehabilitation.

-Predict future relapses or guarantee recovery outcomes.

-Make medical decisions based on attendance or progress reports.

-Send automatic SMS, email or on-screen notifications.

-Use real patient information for project demonstrations or testing.

 #Dummy data will be used for demonstration in the project.