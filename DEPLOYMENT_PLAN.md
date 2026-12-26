# Tutor Bi deployment and reliability plan

## Goal and current state
Launch a secure, maintainable tutoring application with student and tutor accounts, Reading and Listening practice, Writing submissions and feedback, assignments, and progress tracking. Preserve the approved visual direction.

The current site is a static HTML/CSS/JavaScript prototype. It uses browser-local storage, example data and placeholder actions. It has no real authentication, server-enforced authorization, shared database, reliable media hosting, or production deployment pipeline. Do not treat prototype status labels, timers, scoring, extraction, or local storage as production behavior.

## Recommended architecture
- **Web application:** a maintainable component-based application, with a shared design system and accessible responsive layouts. A TypeScript/React application is a reasonable choice; the exact framework is not required for the database design. Host the app on Vercel or a comparable managed host. Vercel’s Hobby plan is limited to personal or non-commercial use; verify the correct paid plan and terms for a tutoring business before provisioning.
- **Database and login:** Supabase-managed PostgreSQL and Supabase Auth, in separate development/test and production projects. Keep application data in relational tables and login credentials in the authentication service.
- **File storage:** private Supabase Storage buckets for audio, task images, and source documents. Store object IDs, metadata, access state, and ownership in PostgreSQL; don't store files as database fields or browser local storage.
- **Trusted operations:** server-side endpoints or Supabase Edge Functions for actions needing elevated permissions, including inviting students, publishing content, finalizing attempts, and administering user accounts. Validate every request and authorize using a verified user identity and role. Never expose a service-role key in the browser.
- **Email:** configure a suitable transactional email provider and verified sender domain for invitations and recovery; test delivery and rate limits.
- **Observability:** central error reporting and uptime checks, structured logs without credentials or essay text, and notifications to the operator when the site, database, storage, or scheduled jobs fail.

The prototype can be displayed as a private demonstration, but it is not a safe production system for student data. The scope below describes the work required to make it one.

## Data design
Use stable IDs, foreign keys, migrations, constraints, and indexes. Core entities:

1. **Profiles and roles:** user ID linked to Auth; tutor/admin or student role; student display name, phone, start date, estimated starting band, overall target, and skill targets. Only authorized staff and the relevant student can see permitted profile fields.
2. **Tests and immutable versions:** test ID, skill, title, category, status, tags and owner; separate version records, published timestamps and content snapshots. A Reading test contains three ordered tasks and a Listening test four. Writing Task 1 and Task 2 can be stored and assigned independently. Confirm support for partial tasks and full tests during product design.
3. **Task contents:** ordered sections, passages, media references, question groups, instructions, questions, accepted answers, explanations, word limits and scoring settings. Do not expose answer keys through student-readable tables or responses before the permitted review stage.
4. **Assignments and recipients:** test version, creator, deadline, recipient and status. Enforce duplicate policy on stable student/test IDs in a transaction, not only in the UI. A separate retake or assignment instance should be explicit. Preserve existing deadlines when an assignment is duplicated or edited according to agreed rules.
5. **Attempts and responses:** one record for each start/retake, version reference, authoritative timestamps, status, answers, submission and scoring outcomes. Save changes idempotently and keep a clear audit trail.
6. **Writing reviews and revisions:** criterion scores, comments tied to stable text positions/version, suggested edits, draft vs returned status, who reviewed it, version history and returned timestamps. Students see the latest returned version, not unpublished tutor drafts. Preserve original student text.
7. **Tag definitions:** skill/task-specific tag sets with stable IDs; admins can create tags and each task may have multiple tags.
8. **Media and import jobs:** private object references, source, upload time, processing status, extraction warnings and cleanup state; processing must not silently publish extracted content.

Keep source documents, answer keys and private student records inaccessible through public URLs. Back up the database and media separately; database snapshots do not by themselves restore stored files. Define a migration strategy for account deletion and retention before launch.

## Functional work before launch

### Accounts and authorization
- Implement student and tutor sign-in, invitations, password recovery and session expiry. Use the hosted authentication system for password handling; staff can trigger an appropriate reset, not read existing passwords.
- Apply row-level policies and appropriate table/function grants. Verify read, insert, update and delete restrictions for unauthenticated users, students and tutors, including storage objects and answer keys. Service-role credentials stay server-side.
- Restrict administrative access; enable strong account protections, including MFA for owners/admins. Set up transactional email and test real invitation and recovery links in staging.

### Content and import
- Create/edit/preview/publish/archive tests and content. Uploaded documents are parsed into a draft only; never publish or assign automatically. Show the original and extraction warnings alongside editable proposed tasks, questions and answer keys.
- Support the intended Reading question formats and verify accepted-answer variants, word limits, matching and diagram labeling. For Listening, implement recording upload, playback, transcripts, plan/map/diagram images and section structure.
- Text PDFs and .docx can be parsed; scanned PDFs need a separate OCR service or a clear manual fallback. Preserve original uploads only according to a defined retention policy, verify media/usage rights, limit file types and sizes, and inspect uploads as appropriate.
- PDF extraction and question identification are heuristic and may reorder or omit content. Require a tutor review of passages, questions, images and answer keys before publication.

### Practice, assignments and grading
- Replace example dashboards and prototype-only buttons with database-backed data. Manage profile and target changes consistently across pages.
- Implement assign, edit, revoke and deadline rules, duplicate protection, student lists and completion status. Decisions about completed work and existing attempts must be explicit when content or deadlines change.
- Implement Reading/Listening marking for supported types, accepted alternatives, explanations and meaningful review. Validate source answer keys. Calibrate any band conversion to test type and a documented scoring policy; never represent estimates as official results.
- Implement Writing draft saving, submission, word counts, tutor marking and returned feedback. Build a robust structured text editor for comments and suggested edits: anchored ranges, overlapping edits, undo/redo, original-text preservation, versioning and student rendering. The current contenteditable mockup is not sufficient production infrastructure.
- Implement mock timing using an authoritative server start/deadline and idempotent submission. Specify reconnect, refresh, time-zone, background tab and simultaneous-device behavior; handle network loss without silently losing work. Practice mode remains untimed.
- Define how old local prototype drafts should be handled; do not silently migrate sample or browser-only data into production.

## Delivery environments and release process
- **Local:** isolated development data and disposable accounts; no real student data.
- **Staging:** separate Supabase project, private media and a review deployment with fake accounts/data. Use it for tutor acceptance tests and integrations.
- **Production:** separate Supabase project, secrets, domain and backups. Limit operator access. Never point previews or test automation at the production database.
- Use version control and a CI pipeline: install pinned dependencies, lint/type-check, run tests, build, and deploy a review environment. Apply versioned database migrations with review and rollback/forward-fix procedures.
- Hosting detail: Vercel documents that the first deployment of a new project is a production deployment. Set up a dedicated staging project or an unconnected initial project carefully; do not assume a first deployment is an isolated preview. Confirm environment-specific secrets and storage on each deployment.
- Before launch: provision the production service and domain, verify HTTPS and email, apply migrations, configure security policies and storage, set alerts and backups, and run a controlled smoke test with test accounts. Invite actual students only after acceptance and readiness checks.
- Release incrementally to a small pilot group, monitor errors and performance, then expand. Roll back application releases if needed; for database changes prefer backward-compatible migrations and a documented forward-fix strategy.

## Quality assurance

### Automated checks
- **Unit:** answer normalization, alternative answers, word limits, question-type behavior, scoring, bands/estimates, validation and deadlines including time zones and daylight-saving transitions. Include known examples and edge cases.
- **Integration:** authentication, role policies, private storage, draft/publish versions, import processing, assignment uniqueness under simultaneous requests, autosave, submission and feedback revisions. Tests should prove one student cannot view or modify another's data.
- **End to end:** tutor creates and publishes a test, assigns it, student completes it, tutor reviews writing, returns and updates feedback, student sees the returned revision. Cover reset-password and expired-invite cases.
- **Timer and failure scenarios:** reload, tab sleep, multiple devices, disconnect, retry, concurrent submission and time expiry. Verify only one final submission and no data loss. Tests run against a controllable clock and isolated data.
- **Media/import:** invalid, large, corrupt and unsupported files; missing audio; scanned PDFs; multi-page question layouts; malformed answer keys. Ensure extraction failures are surfaced and files are not published automatically.
- **Accessibility and responsive UI:** keyboard and focus order, screen-reader labels, text contrast, dialogs, touch targets, 320/390/768/desktop widths, light/dark themes, long names and translated text. Automated checks support, but don't replace, manual use.
- **Browser and performance:** current supported Chrome, Safari and Firefox on desktop and mobile; audio playback and document upload on iOS/Android. Measure key page loads and exercise saves using representative media and a modest launch load rather than guessing at capacity.

### Human acceptance
- Tutor reviews imported examples for Reading and Listening, grades an essay, changes returned feedback, assigns tests and checks completion.
- A small set of consenting pilot students complete core flows on their own devices. Use test data until privacy and account processes are ready.
- Confirm academic/General Training scope, timing rules, scoring assumptions, content permissions, support contact and retention policy before final sign-off.

## Reliability, backups and operations
- Target for initial planning: restore service within **4 hours** after a major failure and lose no more than **24 hours** of database changes. These are proposed targets, not guarantees: validate the actual backup, storage and hosting plan against them before launch. Tighten if business needs require it.
- Arrange automated database backups and a separate backup/versioning strategy for storage files. Test restore into an isolated environment on a schedule, including sample audio/images and database-to-object references. Record results and alert on backup failure.
- Monitor site availability, error rate, failed logins, failed imports/uploads, database usage, storage, email delivery and expiring certificates/domain. Avoid logging private responses and credentials. Create a runbook with escalation contacts and restore steps.
- Protect environments and operator accounts with least privilege and MFA; review and rotate secrets when needed. Keep dependencies pinned and patched, use HTTPS, and establish an incident response and disclosure process.
- Decide retention/deletion for student accounts, responses, feedback and source uploads, plus a backup-expiry policy. Provide a privacy notice and support process appropriate to where students are located.

## Proposed milestones and release gates
1. **Foundation:** repository, shared components, CI, staging and production architecture, database schema, migrations, roles and secure storage policies. Gate: authorization and restore design reviewed; no real student data in staging.
2. **Core learning:** student accounts, profiles, Reading/Listening content and attempts, assignments, and reliable submission/timing. Gate: core automated and end-to-end tests pass in staging.
3. **Writing and feedback:** submissions, scoring, comments/suggestions and returned revisions. Gate: tutor and student acceptance tests, including concurrent edits and data recovery, pass.
4. **Import and administration:** draft workflow, upload validation, review tools, student administration and publication. Gate: representative real-format documents and media reviewed; no silent data loss or accidental publishing.
5. **Pilot and launch:** backup restoration drill, security checks, accessibility and browser review, monitoring, domain/email setup and a small pilot. Gate: launch checklist complete and known issues accepted.

## Decisions needed before provisioning
- Which domain, hosting accounts, region and preferred owner should be used?
- Expected number of students, simultaneous test takers, audio storage and monthly budget?
- Academic or General Training, and which Reading/Listening question formats must be ready on day one?
- Are student accounts invited by the tutor, and should students edit their own profiles and targets?
- Exact rules for deadlines, reattempts, timers, grading, feedback notifications, retention and deletion?
- What source materials and audio are authorized for use?
- Should the first release include SAT content and tuition features, or leave them for later?

## References
- Supabase production checklist: https://supabase.com/docs/guides/deployment/going-into-prod
- Supabase row-level security: https://supabase.com/docs/guides/database/postgres/row-level-security
- Supabase pricing: https://supabase.com/pricing
- Supabase database backup limitations: https://supabase.com/docs/guides/platform/backups
- Vercel terms and Hobby plan restrictions: https://vercel.com/legal/terms
- Vercel deployment environments: https://vercel.com/docs/deployments/environments
