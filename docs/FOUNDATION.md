# Foundation design and delivery status

## Status

The static prototype remains intact. The initial commit has been pushed to the public GitHub repository, and its foundation checks passed on GitHub Actions. A standalone holding page is published through the manually triggered GitHub Pages workflow under `site/`; the prototype is not part of that deployment artifact. A separate Tutor Bi development project exists in Singapore. Its internal workspace foundation migration has been applied and recorded; no storage policies or application authentication have been configured. The first milestone is underway, not complete.

## Environment boundaries

Use separate development, staging, and production Supabase projects. Local and staging environments use disposable accounts and fictional data only. Never connect a preview or automated test to production. GitHub Pages is public and must not be treated as private staging. Staging must have restricted access; it must not depend on obscurity or the prototype login. No secrets, real student data, local browser storage, or production exports belong in version control or test fixtures.

## Initial data model

The implementation should link profiles to Supabase Auth user IDs. A profile has an explicitly assigned student or tutor role; users must not be able to choose or update their own role. Student attributes and targets should be separate from privileged account administration. Content should use stable test IDs and immutable published versions; answer keys must be isolated from student-readable content. Assignments link a student and a specific published version, with uniqueness and retakes enforced transactionally. Attempts, original responses, review drafts and returned revisions need distinct records and audit timestamps. Private media records reference storage objects rather than public URLs. See the deployment plan for the complete model and unresolved product rules.

## Authorization and migration gate

Before applying a migration, write and review explicit grants and row-level policies for every exposed table, view, function, and storage bucket. Deny access by default; test anonymous, student A, student B, and tutor operations, including cross-student writes, role escalation, unpublished reviews, answer keys, and object access. Privileged operations must validate identity and role server-side. Never trust client-provided roles or expose service-role credentials. Migrations must be versioned, tested against a disposable database, reviewed, and accompanied by a forward-fix and restore procedure. No policy or schema in this document is an implementation or a security guarantee.

The proposed access matrix and test cases are in [AUTHORIZATION_DESIGN.md](AUTHORIZATION_DESIGN.md). These are design requirements awaiting implementation and review, not existing protections.

The first migration creates an internal-only workspace registry with no access for anonymous or authenticated browser roles. It does not implement login, workspace provisioning, student access or any application feature. Supabase recorded it as version `20261226181247` in the development project. The accompanying SQL checks passed against that project and rolled back their fictional test data. They verify denial of workspace reads, inserts, updates and deletes for both browser roles, plus membership reads and privilege checks; they do not yet verify isolation among individual students or tutors. The development project is for fictional data only; future migrations should use a migration-aware workflow.

The automatic RLS event-trigger function is not an application endpoint: its execute privilege is revoked from PUBLIC and browser roles. A rollback-only check verifies the function is inaccessible to those roles and that creating a public table still enables RLS. The security advisor's remaining no-policy notices are intentional while the private workspace tables deny all browser access.

The `index_memberships_user_id` migration is applied to development as version `20261226203530`. It covers the membership user foreign key; the performance advisor reports it as unused while the development tables are empty. Reassess usage after representative activity rather than removing a newly created index on that basis.

## Recovery design

Select database backup frequency and retention after choosing a provider plan. Back up private storage objects separately, including metadata needed to reconnect them to database records. Exercise database and media restoration together in an isolated environment and record actual recovery time and data loss. The proposed four-hour recovery and 24-hour data-loss targets are unvalidated planning targets.

## Next steps

1. Choose and scaffold the application stack with pinned dependencies, accessible shared components, and a reproducible build. Extend CI to lint, type-check, test, and build that application.
2. Implement tutor-only invitations and tutor-controlled target bands, as selected by the owner. Design the trusted invitation workflow, email delivery, and recovery process before enabling accounts. Implement role-isolation tests in a disposable environment before provisioning staging.
3. Review access and recovery designs, configure isolated staging with fake data, and prove the required tests and restore process before calling the foundation milestone complete.
