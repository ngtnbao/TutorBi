# IELTS learning website — first draft

## Purpose
A calm, easy-to-use learning space where students can practice for IELTS, take full tests, submit writing, and see their tutor's feedback. The working name “Northstar IELTS” is a placeholder.

## Student experience
- **Dashboard:** Continue recent work, see upcoming tasks, recent results, and a simple progress summary.
- **Reading:** Browse exercises by skill, difficulty, or test type. Read a passage alongside questions, submit answers, and review results and explanations. Offer timed full tests.
- **Listening:** Play recordings alongside questions, submit answers, and review results, explanations, and transcripts where available. Offer timed full tests.
- **Writing:** Choose Task 1 or Task 2, view a prompt, draft or paste an essay, and submit it. See submission status, tutor comments, a suggested band and feedback against IELTS writing criteria.
- **Progress:** View past attempts, scores, tutor feedback, and trends over time. Clearly distinguish practice scores and estimated writing bands from official IELTS results.
- **Account:** Log in, manage profile and password, and access only the student's own work.

## Tutor / admin experience
- Secure admin sign-in and a separate administration area.
- Create and edit reading passages, listening audio, questions, answer keys, explanations, writing prompts, and full tests; save drafts before publishing.
- View students and attempts; review submitted essays, add criterion-specific comments and an estimated band, and return feedback to the student.
- Track submission status and basic student progress. Manage accounts and reset access using a secure recovery flow.

## Suggested structure
Dashboard · Reading · Listening · Writing · Full tests · My progress · Account. The admin area contains Content, Students, Submissions, and Settings.

## Design direction
A warm, minimalist interface: off-white backgrounds, forest green accents, soft neutral cards, generous spacing, and clear typography. Show one primary action at a time, readable question layouts, visible timers when relevant, and responsive layouts for phones and computers. Include keyboard access, accessible labels, and sufficient color contrast in the finished product.

## Data and implementation outline
Core records: users and roles, exercise and test content, questions and answer keys, attempts and answers, writing submissions, and tutor feedback. Store listening recordings in appropriate media storage. Use server-side authorization so students can access only their own work and admins can manage content. Protect passwords using an established authentication service or library, and plan backups, privacy notices, and retention/deletion controls. Exact technology can be chosen after hosting, budget, and expected student numbers are known.

## Scope for a first release
1. Student and admin accounts with role-based access.
2. Reading and listening exercises with answer checking and attempt history.
3. Writing submissions and tutor grading with feedback.
4. Basic full tests, timing, and a student dashboard.
5. Admin tools to manage learning content and review work.

## Questions to settle before development
- Academic, General Training, or both? Which question formats should launch first?
- Should writing be graded by the tutor only, assisted by AI, or both? All predicted bands should be presented as estimates.
- Do students need self-registration, or will the tutor invite them? Will access be free or paid?
- Will content and listening recordings be supplied by the tutor, and what permissions apply to their use?
- What feedback, deadlines, test timing rules, and reporting are needed?

## Visual prototype
Open `index.html` in a browser. It shows a sample student dashboard with illustrative data; its navigation is demonstrative and it does not include live accounts, a database, real exercises, or grading.
