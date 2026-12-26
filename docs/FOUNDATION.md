# Foundation design and delivery status

## Status

The original static prototype remains intact. The public GitHub repository's Pages workflow now publishes the authenticated app in `web/` from `main`. The separate Tutor Bi development project is in Singapore. Migrations `20261226203959` through `20261226205323` add student profiles and target bands, tutor-scoped profile policies, a self-only workspace view, and a trusted student-registration RPC. The `invite-student` Edge Function is active in development and requires a valid user JWT. The initial tutor account and workspace have been created, and the tutor and a test student have signed in locally. Supabase Auth allows the live Pages URL and localhost for redirects. The foundation milestone remains in deployment verification until Pages completes and the live app is checked.

## Environment boundaries

Use separate development, staging, and production Supabase projects. Local and staging environments use disposable accounts and fictional data only. Never connect a preview or automated test to production. GitHub Pages is public and must not be treated as private staging. Staging must have restricted access; it must not depend on obscurity or the prototype login. No secrets, real student data, local browser storage, or production exports belong in version control or test fixtures.

## Initial data model

Student profiles link to Supabase Auth user IDs. Roles remain in the private workspace membership table and cannot be selected or updated by browser users. The app stores an overall target and optional skill targets in half-band steps. Content, assignments, attempts, reviews, and media remain future work as detailed in the deployment plan.

## Authorization and migration status

The current profile and invitation schema has explicit grants and RLS policies. SQL fixtures using synthetic Auth identities verified that one student sees only their own profile, cannot change targets, and that a tutor can change profiles only in their own workspace. The tests roll back all rows. The invitation function checks the caller's membership through a self-only view before using a server secret; the profile registration RPC is executable only by `service_role`. These checks cover this slice only, not every future resource or real email delivery. See [AUTHORIZATION_DESIGN.md](AUTHORIZATION_DESIGN.md) for the matrix and remaining requirements.

The initial migrations create an internal workspace registry. Workspaces remain inaccessible to browser roles. The security-invoker workspace view and membership RLS expose only the signed-in user's own membership. The existing foundation SQL checks and new profile isolation fixtures passed against the development project and rolled back their fictional data.

The automatic RLS event-trigger function remains inaccessible to browser roles. The security advisor's remaining no-policy notice is on `app_private.workspaces`, which has no browser grants and remains intentionally deny-by-default. Performance notices report unused indexes while development data is empty.

The `index_memberships_user_id` migration is applied as version `20261226203530`. Its index and the profile workspace index may report unused while tables are empty. Reassess them after representative activity rather than removing them based on an empty development project.

## Recovery design

Select database backup frequency and retention after choosing a provider plan. Back up private storage objects separately, including metadata needed to reconnect them to database records. Exercise database and media restoration together in an isolated environment and record actual recovery time and data loss. The proposed four-hour recovery and 24-hour data-loss targets are unvalidated planning targets.

## Next steps

1. Publish the app through GitHub Pages and confirm the deployment is live.
2. Configure a reliable invitation email sender/template and verify live invitation and password recovery with disposable accounts.
3. Address partial invitation failures: Auth may send an email before profile registration fails. Provide a recovery process before inviting students.
4. Continue with isolated staging, test-runner integration for SQL fixtures, and the remaining recovery, content, and privacy work before using real student data.
