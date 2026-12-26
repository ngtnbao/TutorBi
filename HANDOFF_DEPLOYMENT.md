# Tutor Bi — deployment handoff

## Purpose
Continue work in `/Users/prisq/Documents/ChatGPT/TutorBi`. The owner is an IELTS tutor building a student learning site, branded **Tutor Bi — IELTS & SAT**. They want to begin turning the visual prototype into a reliable, securely hosted application. The immediate goal is to start the deployment implementation using the plan in `DEPLOYMENT_PLAN.md`, not to assume that the prototype is already production-ready.

Read `DEPLOYMENT_PLAN.md` for the full architecture, proposed milestones, security requirements, test coverage, and launch gates. This handoff is a starting point and does not replace inspecting the current files and environment.

## What exists
The workspace currently consists of static HTML, CSS, and JavaScript. These pages are a design and interaction prototype, not a real multi-user service. Important files:

- `index.html`: student dashboard.
- `login.html`: visual-only login.
- `writing.html`: student Writing task selection; `practice.html`: writing workspace; `feedback.html`: local student feedback preview.
- `admin.html`: tutor overview; `grading.html`: essay selection; `review.html`: sample essay grading and inline-edit prototype.
- `assignments.html`: example assignment workflow and duplicate checking in browser-local data.
- `students.html`, `student-stats.html`: student directory and sample statistics.
- `tasks.html`: Tests Database; `import-reading.html`, `import-listening.html`, `import-writing.html`: import workflows.
- `reading-parser.js`: heuristic Reading text structure detection.
- `shared-layout.css`, `shared-components.css`, `mobile-navigation.js`: shared styling and mobile navigation.
- `vendor/`: locally included PDF.js and Mammoth browser libraries used by the Reading import. Check versions, licences and security updates before a production build.
- `mock.html` and `mock-confirmation.html`: demonstration variants, not production entry points.
- `WEBSITE_DRAFT.md`: earlier concept notes; newer conversation decisions and `DEPLOYMENT_PLAN.md` supersede it where they differ.

The prototype deliberately uses `localStorage`/`sessionStorage` and example data. Some flows save drafts or returned feedback only in the current browser; most other buttons are placeholders. Different origins such as a local file and a localhost server have different browser storage. Do not silently import sample records or browser-local data into production.

## Product decisions already made
- Student dashboard: test-date countdown, tutor-assigned due work, Reading and Listening practice, Writing tasks, unfinished sessions, and progress/target bands. Theme preference supports light and dark mode.
- Tutor navigation: Overview, Writing Essays Grading, Assignments, Tests Database, Students, Tuition, Settings. Analytics was removed; student statistics are accessed from the Students directory. Tuition remains a placeholder.
- Reading tests have three sections, named Task 1, Task 2 and Task 3. Listening tests have four tasks. Writing Task 1 and Task 2 are created independently; legacy prototype drafts may contain both. Confirm details of partial practice versus full-test availability before implementation.
- Writing Task 1 categories: Line graph, Bar chart, Pie graph, Table, Mixed Chart, Process, Map. Task 2 categories: Environment, Tech & Space, Work & Business, Tourism & History, Growing Up, Language, Health, Crime & Law, Globalization & Urbanization, Arts & Media. Each can have multiple optional tags; admins should be able to create task-specific custom tags.
- Assignments can target multiple students and have deadlines. A student already assigned the same task/test ID is identified and shown with the existing deadline; a retake should be an explicit separate action if added.
- Tutors need criterion-based Writing grading, text-linked comments and suggested edits, and the ability to update returned feedback. Students should see the latest returned revision. Preserve original student text and history.
- Student records include name, estimated starting band, goal band and skill-specific goals, date started, phone, and login account. Students' dashboards should reflect their current targets. Passwords must never be visible to tutors or stored in plaintext; provide a secure account recovery/reset workflow.
- User prefers a clean minimalist design, gray dark mode with green highlights, text-only Tutor Bi branding, consistent shared components, and mobile layouts. They asked to flag grammar/spelling errors in wording they suggest.

## Important limitations and risks
- **No authentication or authorization exists.** Student and tutor views are not protected. Do not host this prototype with real student data or represent it as launch-ready.
- **No shared backend exists.** Example records and browser-local drafts are not canonical. Student statistics and sample results are illustrative.
- Reading document extraction can process text-based PDFs and `.docx` locally; structure detection is heuristic, can omit/reorder text, and requires review. Scanned PDFs require OCR. Diagrams and answer keys require manual verification. Only import material the tutor is authorized to distribute.
- Listening and Writing document upload controls are placeholders. Browser-local audio/image size limits are prototype limits, not production requirements.
- The Writing suggestion editor is a hand-built `contenteditable` prototype; it does not provide reliable Google Docs-level track changes, anchoring, conflict handling, or audit history. Choose a robust structured editor and test it before use.
- Mock timers are client-side demonstrations. The server must enforce authoritative deadlines and prevent duplicate finalization, while handling reconnects and preserving drafts.
- Score calculations are estimates. The prototype uses a three-skill average for a dashboard estimate, not an official four-skill IELTS overall score. Task-level Writing criterion rounding was not verified against an official source; confirm before implementing or presenting it as official. Validate Reading/Listening scoring separately by test type.
- Some visual prototypes contain stale example names, IDs, and counts and are not connected to one another. Their behavior must not be mistaken for finalized specifications.
- The CSS uses `html { zoom: 1.2 }`; this is a prototype visual choice and should be replaced or evaluated carefully during a production responsive/accessibility rebuild.
- On the previous environment, invoking `git` failed with an Xcode command-line tools error; repository status was not verified. Inspect the environment and existing changes before modifying version control. Do not assume a Git repository or clean worktree.

## Architecture recommendation
- **PostgreSQL via Supabase** for students, tests, versioned content, assignments, attempts, feedback and tags; Supabase Auth for login and private Supabase Storage for Listening audio and images.
- **TypeScript/React** with a shared design system is a reasonable implementation direction, with a managed web host such as Vercel. This is a recommendation, not an already-provisioned stack.
- All exposed data and storage require server-enforced role-based access and appropriate row-level policies. Keep answer keys and admin operations private. Service-role secrets must never be bundled into browser code. Use trusted server-side operations for privileged actions.
- Use separate development/staging and production projects, isolated storage and credentials, migrations under version control, private staging data, backups and monitored recovery. Supabase database backups do not include Storage objects; plan and test file recovery independently.
- Vercel documents that the first deployment of a new project targets production, so use a separate staging project or otherwise verify environment setup before exposure. Vercel Hobby is restricted to personal/non-commercial use; check current terms and the correct paid plan for the tutoring business.

## Quality gates
See `DEPLOYMENT_PLAN.md` for the detailed matrix. At minimum, before real student use:

1. Role isolation tests: anonymous, tutor, student A and student B cannot read/write data outside their intended permissions; verify answer keys and private files separately.
2. Integration and end-to-end tests for creating and publishing content, assigning, duplicate checks, taking tests, saving and submission, grading, returning and revising feedback.
3. Timer/concurrency/offline/retry tests; versioned tests and grading revisions; validated marking and scoring for every supported question type.
4. Import tests with representative authorized documents, corrupt files, scanned PDFs and missing answer keys. A human must review extracted content before publication.
5. Responsive and accessibility checks, browser/audio compatibility, security review, monitoring, backup/restore test including media, and pilot acceptance.

Suggested RTO of four hours and database RPO of 24 hours in the plan are preliminary targets, not guarantees; validate and agree them before buying services.

## Suggested next steps for the new session
1. Read `DEPLOYMENT_PLAN.md` and inspect the workspace, tools, repository state and package/runtime constraints. Preserve the approved design and user data.
2. Ask only for decisions that block a specific next step. Important unresolved choices: production owner/accounts, domain, region, expected student and concurrency counts, budget, Academic vs General Training, and which features must be in the first launch. SAT and Tuition scope are undecided.
3. Do authorized, reversible preparation locally: decide and document the implementation skeleton, data model and migration plan; identify the production path for authentication, database, storage and tests. Implement the first useful milestone if the user's new-session request authorizes it.
4. Set up a separate staging environment and use fake data. Never reuse production credentials in a preview. No accounts, hosting projects, credentials, domain records or paid services were configured in this session.
5. Before any external publishing or billing commitment, complete the local work and present the concrete result for the required approval. Do not ask the user to paste passwords or service-role secrets into chat; use the service's secure login or environment-variable workflow.
6. Track the actual work completed, test results, and remaining launch blockers. Do not call a prototype deployment a production launch.

## Relevant references
- Supabase production readiness: https://supabase.com/docs/guides/deployment/going-into-prod
- Supabase row-level security: https://supabase.com/docs/guides/database/postgres/row-level-security
- Supabase backups and Storage limitation: https://supabase.com/docs/guides/platform/backups
- Vercel deployment environments: https://vercel.com/docs/deployments/environments
- Vercel terms: https://vercel.com/legal/terms
