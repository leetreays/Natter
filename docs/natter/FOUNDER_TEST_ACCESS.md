# Founder-only online test release — temporary access gate

## Purpose and scope

All current natter-drp accounts are fictional and founder-operated. No real families use Natter. This is not a public-launch approval. The public GitHub Pages HTML and Firebase Auth endpoints may remain reachable, and unapproved people may still create an Auth identity; the gate denies application data access and callable operations, not all authentication traffic. Existing per-resource rules continue unchanged underneath the gate, including known broader permissions that must be redesigned before real families join.

## Design

- Admin-managed Firestore document: `founder_test_access/approved`.
- Field: `uids`, an array of Firebase Auth UID strings approved by the founder.
- Every one of the 35 previously permissive client allow conditions now checks founderApproved() exactly once at its permission boundary, then retains its original predicate. The 19 existing explicit denials are unchanged. The original signedIn helper remains authentication-only; the founderApproved helper performs one allowlist lookup and requires an authenticated UID in the list. The first nested-helper implementation produced four legitimate-access failures in the 183-test rules suite; repeated evaluation is a likely contributor, not yet proven from detailed error output. The boundary-check revision awaits emulator verification. The list and all descendants deny client reads/writes, including by approved users. Missing document, missing/non-list field, absent UID: deny.
- All five callable Cloud Functions check the same document before acting, because Admin SDK bypasses Firestore rules. The five avatar/message projection triggers remain server-driven (no public callable route). In-flight operations and already cached local data are not retroactively erased by revocation.
- New child login attempts still create a fresh anonymous session. If the gate denies the claim, both child-code screens display the current UID and keep that session for a retry. Approval is made only by the founder in the Firebase console. After a successful claim the normal session lifecycle resumes. An abandoned screen or browser refresh can require another approval; this is acceptable temporary friction for founder-only testing. New parent identities need explicit approval; use existing test parents for this release.
- Never put actual approved UIDs, account credentials, access codes or secrets into GitHub or this public repo. Keep only synthetic fixtures in tests. Do not approve every historical anonymous account by default.

## Verification before deployment

From the feature branch, Node 22, Java 21:
```bash
bash tools/verify_founder_test_access.sh
```
Runs 183 existing rules tests with explicitly admitted synthetic actors so their original authorization assertions remain meaningful; avatar callable lifecycle, new founder-gate integration, eight friend approval callable tests, lint, focused Flutter onboarding/avatar tests and release compilation. The new integration test checks absent/malformed allowlist, signed-out/unknown UID denial, protection of the approval document, every callable, a legitimate pending child claim after approval and revocation. All emulator commands use demo projects. No production deployment or dependency updates beyond installing the committed lockfiles. Results pending.

## Proposed rollout (requires founder approval after tests)

1. Record the existing published rule revision and callable versions, and current main SHA. Retain prior backend code and deployment configuration. Verify the current Firebase project is natter-drp, with fictional data only; ensure no real personal data is present.
2. In the Firebase Authentication Users console identify the currently used test parent UIDs and linked anonymous child session UIDs. Compare to linkedAuthUid in synthetic child profiles. In Firestore console create founder_test_access/approved with uids as an array of precisely those strings. An empty list blocks all app data; do not apply unseeded rules to production. Only trusted project administrators manage this list. No actual UID values should be sent into chat or committed.
3. After explicit approval, deploy the five guarded callables and Firestore rules only; do not redeploy unrelated projection triggers. The guarded legacy callables will use the declared Node 22 runtime; previously deployed Node 20 exports are not identical to the candidate. This is a deliberate targeted backend deployment. A partial deployment is not a completed access restriction: check success of both rules and every callable and do not merge while any guard is missing.
4. Verify with synthetic approved and deliberately unapproved test sessions on the new private preview. Confirm existing parent/child access, failed claim with valid test code from unapproved UID, admin approval then retry with same UID, and denied access after revocation. Test on a separate browser profile to avoid cached data. Don't use real child data. Existing older web client may not support the pending UID retry; already-linked approved devices should continue working.
5. Confirm residual dependency risks, access limitations and recovery approach with founder. Review draft PR #18, obtain explicit approval to merge and publish Pages, then check the online release with synthetic accounts. If any access restriction fails, stop the release; fix or restrict the environment rather than silently removing the gate. For mistaken lockouts, correct the allowlist in console. Restoring prior permissive backend rules would remove this containment and is not a safe default recovery action. Do not treat functional passes as proof of public-launch security.

## Before external families

Replace the temporary allowlist with reviewed server-side registration, family/participant authorization, parent-controlled field boundaries and child session lifecycle. Review public Auth signup/abuse controls, rate limits, App Check enforcement, all outstanding dependency findings, legal/privacy/safeguarding gates and operational monitoring. Never rely on a hidden URL, client-only password or synthetic-data status as a security boundary.
