# Tutor Bi

This workspace contains an interactive design prototype for an IELTS tutoring application. Its login, records, grading and timers are demonstrations, not a secure multi-user service. Do not use real student data or publish it as a production application.

Read [HANDOFF_DEPLOYMENT.md](HANDOFF_DEPLOYMENT.md), [DEPLOYMENT_PLAN.md](DEPLOYMENT_PLAN.md), and [the foundation design](docs/FOUNDATION.md) before implementation or deployment. Existing browser-local prototype data is not automatically migrated.

Run the dependency-free foundation checks with Node.js 24:

```sh
node --check reading-parser.js
node --check mobile-navigation.js
node --test tests/*.test.js
```

The checks cover only a small part of the prototype. Passing them does not establish security, accessibility, correctness of scoring, or readiness for student use.
