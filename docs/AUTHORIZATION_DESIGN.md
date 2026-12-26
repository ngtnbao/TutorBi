# Authorization boundaries

This file records the implemented invitation/profile slice and the remaining design requirements. The legacy prototype pages still have no login or access control and must not be used with real student data.

## Identity and trust

Supabase Auth supplies the authenticated user ID. The private `app_private.workspace_memberships` record assigns the role; the browser cannot create or change it. `public.current_workspace_context` is a security-invoker view whose underlying RLS lets each user read only their own membership. Profile RLS lets a student read their own profile and a tutor read profiles only in a workspace where their private membership has role `tutor`. Only the tutor policy can update profiles. Column grants prevent browser role changes, workspace reassignment, and email edits. The `register_invited_student` RPC is granted only to `service_role`; the Edge Function checks the caller's membership before invoking Auth Admin invitation and that RPC. The function keeps the secret key server-side.

## Initial access matrix

All rows below assume active membership in the relevant workspace. “Tutor” means an authorized tutor in that workspace, not a user-selected role. Students are invited by the tutor; student self-signup is not part of the first release. Only tutors may change target bands. The implemented rows are marked below.

| Resource or operation | Anonymous | Student | Tutor |
| --- | --- | --- | --- |
| Membership and roles | Deny | Read own membership through a security-invoker view; no role changes (implemented) | Read own membership; changes only through trusted admin operations |
| Student profile and targets | Deny | Read own profile; target edits denied (implemented) | Read and update authorized student profiles and target bands (implemented) |
| Student invitation | Deny | Cannot invite or create accounts | Edge Function verifies tutor membership, then invites through Auth Admin and registers role/profile server-side (implemented; email/redirect setup pending) |
| Draft test content and source files | Deny | Deny | Read and edit authorized workspace drafts |
| Published student-facing content | Deny | Read only content available to that student | Manage authorized workspace content through validated publishing operations |
| Answer keys and marking configuration | Deny | Deny direct access; any later review must return only explicitly permitted information | Manage authorized workspace keys |
| Assignments | Deny | Read own assignments | Create and manage authorized recipients through a transaction enforcing the duplicate policy |
| Attempts and responses | Deny | Read and save only own permitted attempts; finalize through a validated operation | Read authorized students' work; no silent edits to original submitted text |
| Review drafts | Deny | Deny | Read and edit authorized drafts |
| Returned review revisions | Deny | Read the latest returned revision of own work | Read and create authorized revisions, preserving history |
| Private media | Deny | Read only objects tied to permitted content, with time-limited access where applicable | Access only objects tied to authorized workspace resources |

No generic student insert, update, or delete permission is implied by read access. Authenticated users receive no profile insert/delete grant; update columns are granted, but the RLS update policy admits tutors only. The browser app keeps Auth sessions in `sessionStorage`. Application operations must validate record relationships, state transitions and server-side deadlines, not merely row ownership. A signed media URL, if used, is a bearer credential until expiration and must be short-lived and excluded from logs; policy tests must also verify direct object API access. Decide revocation behavior before selecting a delivery approach.

## Minimum executable tests before staging

The current `supabase/tests/student_profile_authorization.sql` and `student_profile_isolation_fixtures.sql` use synthetic accounts and roll back their data. They verify grants, student self-read, no student target updates, tutor same-workspace target updates, and cross-workspace isolation. They do not replace browser-level invite acceptance tests. Continue using ordinary authenticated clients as well as direct database/API access where available; never use an elevated service credential for assertions that are meant to test a browser role.

1. Exercise select, insert, update and delete for each exposed table, view, function and storage path. Verify denied operations fail or reveal no rows, and verify allowed operations actually succeed.
2. Attempt cross-student and cross-workspace reads and writes using substituted IDs, including assignment recipients, attempt responses, feedback and storage object names.
3. Attempt self-promotion, forged roles and workspace IDs, unpublished content and review access, direct answer-key access, and access after membership revocation.
4. Check that draft-to-published and review-return transitions require a permitted tutor, that students cannot change submitted original text, and that simultaneous duplicate assignments cannot both succeed.
5. Confirm object listing, download and upload restrictions independently from table policies. Test expired or revoked access according to the chosen media delivery design.
6. Test that a failure during a multi-step privileged operation leaves no partially authorized result. Check that errors and logs do not disclose keys, tokens, private answers or essay text.

Run the suite against each migration in CI and in isolated staging. Require review of grants, policy behavior, function security and restore procedures before using real data. Exact policies and test implementations depend on the final schema and the chosen Supabase version.
