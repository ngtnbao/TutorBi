# Tutor Bi

Tutor Bi is an IELTS tutoring app in development. The original HTML pages remain a design prototype and must not be used with real student data. The first secure app slice is in `web/`: Supabase sign-in, tutor-only student invitations, and tutor-controlled overall and skill target bands.

The app is wired to the separate TutorBi Development Supabase project. Its database migrations and invitation Edge Function are applied there. The current GitHub Pages deployment remains a holding page; `web/` is intentionally not published yet. No tutor or student accounts or profile records have been created.

Before enabling the app for use, provision the initial tutor membership, allow the exact app URL in Supabase Auth redirect settings, configure reliable invitation and recovery email delivery, then run the account-based role isolation and invite acceptance checks. The `sb_publishable_...` key in `web/config.js` is public by design. Never add a Supabase secret key or service credential to browser code or Git.

To run the app locally, start a static server from the repository root:

```sh
python3 -m http.server 8000 --directory web
```

Then open [http://localhost:8000](http://localhost:8000). Keep that terminal running. Opening `web/index.html` as a `file://` URL will not run the sign-in flow.

Read [HANDOFF_DEPLOYMENT.md](HANDOFF_DEPLOYMENT.md), [DEPLOYMENT_PLAN.md](DEPLOYMENT_PLAN.md), and [the foundation design](docs/FOUNDATION.md) before implementation or deployment. Existing browser-local prototype data is not automatically migrated.

Run the dependency-free foundation checks with Node.js 24:

```sh
node --check reading-parser.js
node --check mobile-navigation.js
node --check web/app.js
node --test tests/*.test.js
```

The checks cover only a small part of the prototype. Passing them does not establish security, accessibility, correctness of scoring, or readiness for student use.
