# Proposed authorization boundaries

This is a design for review, not implemented security. The prototype has no working login or access control. The first implementation should default to denying access and add only the permissions required by an approved workflow.

## Identity and trust

Supabase Auth supplies the authenticated user ID. A server-managed membership record assigns a role; the browser cannot create or change that role. A tutor may access only students and content within their authorized workspace. The initial model should include a workspace ID even if there is only one tutor, so ownership is explicit rather than inferred from a global role. Privileged operations verify the user and workspace membership server-side; a service credential bypasses database policies and must exist only in trusted server environments. Never authorize from editable profile metadata or client-submitted role fields.

## Initial access matrix

All rows below assume active membership in the relevant workspace. “Tutor” means an authorized tutor in that workspace, not any account with a tutor label. Students are invited by the tutor; student self-signup is not part of the first release. Only tutors may change target bands. Neither rule is implemented yet.

| Resource or operation | Anonymous | Student | Tutor |
| --- | --- | --- | --- |
| Membership and roles | Deny | Read own minimal membership; no role changes | Read relevant memberships; changes only through a trusted administrative operation |
| Student profile and targets | Deny | Read own permitted fields; no target-band changes | Read and update authorized students' permitted fields, including target bands |
| Draft test content and source files | Deny | Deny | Read and edit authorized workspace drafts |
| Published student-facing content | Deny | Read only content available to that student | Manage authorized workspace content through validated publishing operations |
| Answer keys and marking configuration | Deny | Deny direct access; any later review must return only explicitly permitted information | Manage authorized workspace keys |
| Assignments | Deny | Read own assignments | Create and manage authorized recipients through a transaction enforcing the duplicate policy |
| Attempts and responses | Deny | Read and save only own permitted attempts; finalize through a validated operation | Read authorized students' work; no silent edits to original submitted text |
| Review drafts | Deny | Deny | Read and edit authorized drafts |
| Returned review revisions | Deny | Read the latest returned revision of own work | Read and create authorized revisions, preserving history |
| Private media | Deny | Read only objects tied to permitted content, with time-limited access where applicable | Access only objects tied to authorized workspace resources |

No generic student insert, update, or delete permission is implied by read access. Application operations must validate record relationships, state transitions and server-side deadlines, not merely row ownership. A signed media URL, if used, is a bearer credential until expiration and must be short-lived and excluded from logs; policy tests must also verify direct object API access. Decide revocation behavior before selecting a delivery approach.

## Minimum executable tests before staging

Use a disposable Supabase-compatible environment with fictional accounts: anonymous, two students in one workspace, a tutor there, and a tutor and student in another workspace. Run using ordinary authenticated clients as well as direct database/API access where available; never use an elevated service credential for the assertions being tested.

1. Exercise select, insert, update and delete for each exposed table, view, function and storage path. Verify denied operations fail or reveal no rows, and verify allowed operations actually succeed.
2. Attempt cross-student and cross-workspace reads and writes using substituted IDs, including assignment recipients, attempt responses, feedback and storage object names.
3. Attempt self-promotion, forged roles and workspace IDs, unpublished content and review access, direct answer-key access, and access after membership revocation.
4. Check that draft-to-published and review-return transitions require a permitted tutor, that students cannot change submitted original text, and that simultaneous duplicate assignments cannot both succeed.
5. Confirm object listing, download and upload restrictions independently from table policies. Test expired or revoked access according to the chosen media delivery design.
6. Test that a failure during a multi-step privileged operation leaves no partially authorized result. Check that errors and logs do not disclose keys, tokens, private answers or essay text.

Run the suite against each migration in CI and in isolated staging. Require review of grants, policy behavior, function security and restore procedures before using real data. Exact policies and test implementations depend on the final schema and the chosen Supabase version.
