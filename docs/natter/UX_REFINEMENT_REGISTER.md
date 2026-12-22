# Natter — UI/UX refinement register

**Checkpoint:** 14 December 2026  
**Purpose:** A durable, living register for small improvements, deferred experience work and release checks. This complements ACTIVE_ROADMAP.md; it does not replace the strategic roadmap.

## Evidence and status

Compiled from the current conversation, retrieved excerpts/summaries from earlier Natter development chats (March–December 2026), and repository documents ACTIVE_ROADMAP.md, CHILD_EXPERIENCE.md, PARENT_EXPERIENCE.md, CURRENT_PRODUCT_STATE.md and CURRENT_WORK.md. Historical chat retrieval is selective, not a full verbatim audit of all 15+ conversations. No claim of exhaustive coverage. Dates below identify recovered discussion checkpoints rather than exact original chat titles where unavailable. Review the current branch before reopening historical work.

- **Open:** a specific deferred request or acknowledged issue.
- **Verify:** historical request or partial fix; subsequent acceptance/implementation is uncertain. Check current app before making changes.
- **Design review:** larger experience decision, not a small patch.
- **Accepted:** later evidence indicates the requested work was accepted; keep as regression guard, not a new task.
- Priorities are proposed: P1 next release/reliability, P2 next polish cycle, P3 later design. Public-release safety gates are separate from routine polish.

## A. Small refinements and verification queue

| ID | Area | Requested refinement / acceptance outcome | Status | Priority | Origin |
|---|---|---|---|---|---|
| UX-01 | Chats | Distinguish whole-list loading from a single chat reconnecting. Keep existing full-list loading card; for partial recovery use discreet list-level progress below confirmed chats. No friendship-specific block cue. | Open | P2 | 13 Dec, Recovery V2 acceptance |
| UX-02 | Sending | Clearly communicate offline/pending/acknowledged/failed delivery using actual write state. Avoid draft plus pending bubble appearing duplicated; preserve unsent text and exactly-once delivery. V1.3 founder functional acceptance (22 Dec), including recovery after closure and one final receipt; full regression/build and wider timing/isolation/rejection verification outstanding. | Verify | P1 | 11 Nov; GitHub issue #17 |
| UX-03 | Sending | Friendly feedback and recovery for genuine server rejection; test no lost drafts and no duplicate send. Coordinate with UX-02. | Open | P1 | 11 Nov, PR #16 follow-up |
| UX-04 | Chats | Verify live conversation ordering when a message arrives, not only after reopening; preserve unread state and Home position. | Verify | P2 | 9 Oct; one-device/Quiet Hours constraint |
| UX-05 | Chats | Verify long names in pending/new-friend cards, compact Connect-blue notice, and empty/pending-state layout on small screens. | Verify | P2 | 7–11 Oct |
| UX-06 | Chats | Review touch feedback, restrained glass treatment and a consistent aurora background across child Chats, Chat and Journey screens; do not introduce a second competing visual system. | Verify | P2 | 5–11 Oct |
| UX-07 | Chat | Review uncommon conversation states: protected delivery, blocked/unavailable conversation, pause, empty conversation and transitions. Wording should remain calm and non-accusatory. | Verify | P2 | 9 Jul; 11 Oct |
| UX-08 | Chat | Review subtle in-chat new-message glow/animation; distinguish from chat-list unread badges already accepted. Avoid flicker or distracting animation. | Verify | P3 | 24–28 Apr |
| UX-09 | Chat | Review understated chat-header polish, performance-tested; preserve the existing navigation/actions. | Verify | P3 | 7 May |
| UX-10 | Add Friend | Verify suggestion chips are readable, tappable and insert friend codes rather than names if this historical suggestion feature still exists. Established children must retain Add Friend access. | Verify | P2 | 18 Mar; 5 Oct |
| UX-11 | Child profile | Verify glass identity card, symmetrical promise rows, compact tappable code with copy icon/hint, identity/code/exit control consistency. Much of this was implemented in October; do not rebuild if present. | Verify | P2 | 11, 25 Oct |
| UX-12 | Child promises | Verify promise-emblem glow, restrained branded card/selection/seal styles and consistency with newer child screens. Earlier black/yellow-heavy design was deferred for polish; avoid regressing accepted Promise UI. | Verify | P2 | 5 May; 11 Oct |
| UX-13 | Child navigation | Retest Android predictive-back across nested Profile → Friendships → Friendship Journey. Explicit back and single swipe historically worked; multi-level edge swipe crashed. Later back-navigation work exists, so check rather than assume still broken. | Verify | P1 | 9 Jul; later back-navigation fixes |
| UX-14 | Child Journey | Review tree/timeline legibility, typography, spacing, existing artwork and brand continuity; keep Communication blue, Reflection yellow, Friendship green, Digital Habits pink where applicable. | Verify | P2 | 9 Jul; 11, 25 Oct |
| UX-15 | Parent Friendships | Dynamic relationship-stage subtitles/status instead of generic/static wording; use existing relationship evidence, not message volume. | Verify | P2 | 9 Jul |
| UX-16 | Parent Friendship Journey | Typography/font-size consistency and spacing/hierarchy across identity, current relationship, timeline, Looking Ahead and privacy promise. Structural pass already done; inspect before changing. | Verify | P2 | 9 Jul; ACTIVE_ROADMAP |
| UX-17 | Parent Friendship Journey | Dynamic Looking Ahead/Coming Up content relevant to actual stage; check current implementation before extending. | Verify | P2 | 9 Jul |
| UX-18 | Parent device access | Verify warm device reset/relink wording and modal appearance after September redesign (opaque Journey-style background, not confusing transparency). | Verify | P2 | 21–22 Sep |
| UX-19 | Parent dashboard | Audit older Family wording, relationship-status summaries, redundant Next steps and email tone; later card redesign is accepted, not to be undone. | Verify | P3 | 5 May |
| UX-20 | Parent controls | Verify non-Quiet-Hours privileges/filters/approvals apply per child rather than all siblings. Quiet Hours per-child already accepted. Treat any cross-child exposure as a release blocker. | Verify | P1 | 7 May; 9 Nov |
| UX-21 | Avatar integration | Verify live parent family-card portrait changes on a separately authenticated device/session, without refresh. | Open | P1 | 10 Dec |
| UX-22 | Avatar integration | Confirm simultaneous approved-friend live portrait update, and freeze/resume from independent authenticated devices; single-device and emulator checks already accepted. | Open | P1 | 10–13 Dec |
| UX-23 | Friendship moments | Verify genuine milestone appears persistently, sparkles/indicator clear on the intended child's acknowledgement, independent acknowledgements work. Do not recreate the implemented feature. | Verify | P2 | 3 Nov |
| UX-24 | Offline/loading | Review first-load and reconnect states following server-confirmed membership gating; never show another account's cached data or claim a failed/partial read means no friends. | Open | P1 | 13 Dec |
| UX-25 | Friendship visual language | Replace legacy emoji-style friendship stage/path/timeline illustrations with bespoke Natter artwork consistent with the six accepted creatures (soft organic shapes, restrained glow, consistent silhouettes and palette). Audit existing stage and milestone mappings first; retain relationship-growth metaphor where appropriate, use distinct event imagery for repair/reconnection, keep symbols recognisable at chat-list scale and support accessible labels. Reuse a consistent asset mapping across child Chats, friendship headers/path/timeline and relevant parent surfaces. No changes to stage thresholds, message-volume rewards, visible scores, or avatar identity; no implication that pauses or setbacks erase relationship growth. | Open — grouped with UX-26 under DX-07 | P2 (high visual priority) | 14 Dec founder screenshots: child Chats legacy sprout/tree/sparkles alongside new character portraits; Champagne Journey older chestnut/sprout/leaf/star/sparkles path |
| UX-26 | Child Friendship Journey | Refresh the historical friendship detail page to align with accepted child Chats, Profile and Welcome design: existing navy/aurora background treatment, consistent header/back navigation, typography, spacing, rounded glass cards and restrained accents, coherent identity header with approved/frozen friend avatar or safe fallback where appropriate. Redesign path and timeline together with UX-25; preserve existing event history, dates, privacy, navigation and actual relationship state. Screenshot also shows generic “A new friendship level was reached” under repair/reconnection and an apparent mismatch between chat-list sprout, highlighted first path icon and latest kindness milestone; investigate state/event semantics before changing labels or logic; screenshot alone cannot establish a data defect. | Open — grouped with UX-25 under DX-07 | P2 (high visual priority) | 14 Dec founder screenshots: child Champagne Journey bright blue background, opaque blue cards, dated path and timeline |

## B. Larger experience decisions (separate from quick polish)

| ID | Workstream | Scope | Status | Origin |
|---|---|---|---|---|
| DX-01 | First-time child experience | Optional character creator between promises and welcoming ceremony. Preserve name/promises, saved choices, safe interruption/resume, existing accounts and skip path. No character requirement to message. | Accepted (10/10) | 13 Dec |
| DX-02 | Welcome ceremony | Bring the child's name, character and promises together; no score/reward for appearance. Distinct from eventual graduation. | Accepted (7/7) | 13 Dec |
| DX-03 | Personal boundaries | Independent child-initiated Take some space / block option, not restricted to receiving an unkind message. Keep ambiguity for the other child, provide safe unblocking, no pressure. | Design review | 13 Dec |
| DX-04 | Message pacing | Reassess the disabled-send/slow-conversation design against the smoother messaging experience; retain intentional safety pauses, avoid accidental latency and flicker. | Design review | 10–11 Nov |
| DX-05 | Kindness Engine | Review current v1.5 (context, exclusion, pressure, repeated targeting, escalation, nudges, repair) before adding further interventions; later context-aware moderation. | Design review | 8 May; 9 Jul; 10 Nov |
| DX-06 | Communication coaching | Age-appropriate literacy/punctuation/grammar support and varied gentle kindness rewrites without interrupting normal chats. | Design review | 28 Apr |
| DX-07 | Child/parent Friendship Journey — Visual Evolution | High-priority next child-facing design workstream: UX-25 bespoke stage/milestone icon family and UX-26 child Friendship Journey visual refresh, coordinated with UX-06/UX-14 and parent UX-16. First audit current symbol/label/state mapping, then approve visual language at large and small sizes, then refresh journey page and apply shared assets consistently. Keep underlying friendship evidence, thresholds and progression logic unchanged for initial visual release; any semantic or state discrepancy needs separate verification. Later richer timeline, meaningful relationship evidence, future milestones and repair/confidence recognition. No visible behaviour scores or competitive progression. | Design review — proposed next visual cycle | 9 Jul; 10 Nov; 14 Dec founder screenshots; roadmap |
| DX-08 | Parent Insights | Sender/receiver insight distinctions, privacy-preserving severity/wording, helpful support ideas and weekly summaries; avoid exposing message content. | Design review | 8 Jun; roadmap |
| DX-09 | Graduation / readiness | Define meaningful platform-level Digital Rite of Passage readiness and graduation ceremony, parent communication and transition beyond Natter. Not a per-friendship stage or a messaging-volume reward. | Design review | 10 Nov; ACTIVE_ROADMAP |
| DX-10 | Trusted grown-up contact | Home text messaging implemented and accepted, including Quiet Hours exemption. Calling was discussed as a future possibility, not an agreed immediate feature; evaluate safety/privacy first. | Design review | 25 Oct; 9 Nov |
| DX-11 | School Circle | Historical work exists but broader rollout/design is deferred until identity verification, adoption and privacy model are ready. | Design review | 9 Jul; roadmap |
| DX-12 | Non-gamified progression | Review legacy quests/levels/stats/badges and Daily Sparks against the accepted child-owned, growth-oriented product philosophy. Distinguish meaningful recognition from engagement rewards. | Design review | 25 Oct; roadmap |

## C. Accepted work — do not reopen without new evidence

- Welcome character invitation and personalised ceremony (10/10 and 7/7 accepted); shield fallback remains for no character, Enter Natter completes onboarding.
- Avatar artwork: Brim, Zeev, Lumo, Pixl, Miri, Croft; 162 combinations, accepted visual tests; approved native creator style and six-character grid without scrolling on the tested phone.
- Child identity persistence and friend portraits; Quiet Freeze Recovery V2: seven of seven live acceptance checks. Last shared portrait remains during blocking; latest portrait resumes after unblock.
- Parent family-card names, separate actions and solid top-right blue unread badge: accepted November (PR #15).
- Family Connections/Home messaging and unread badges: accepted parent/child flow; trusted grown-up messaging remains available during Quiet Hours.
- Per-child Quiet Hours persistence/gating; reciprocal approved contacts.
- Child message send responsiveness, input clearing and flicker improvements: PR #16; offline/rejection cases tracked separately.
- Friend-code copy action; revised loader branding and three-colour sparkles; do not assume every device size or performance case is verified.
- October child Journey colour-role changes and profile compact/glass treatment were implemented; remaining verification listed above.

## D. Historical online test release review — Identity & Belonging

**Outcome:** PR #18 merged and Pages deployment succeeded 13 December; founder confirmed new features online. The review checklist below is retained as historical context, not a pending repeat test plan. The founder-only gate was deferred and archived; public-launch security remains outstanding. See CURRENT_WORK.md for current status.

DX-01 (10/10) and DX-02 (7/7) accepted by founder on 13 December 2026. Scope frozen; begin release review. Do not delay the controlled online build for the entire UX register. No merge or deployment has been performed at this checkpoint.

Repository comparison on 13 Dec before this documentation change: feature/child-avatar-identity was 168 commits ahead and 0 behind main, with 216 changed files reported. Recheck at release. .github/workflows/deploy.yml builds Flutter release web with base href /Natter/ and publishes GitHub Pages on pushes to main (also manual dispatch). A branch preview from Codespaces is not this deployment.

Release gates:
- [ ] Verify working tree and explicitly preserve local/untracked assets; confirm manifest references are all committed and usable in a clean checkout (162 variations).
- [x] Verify creator onboarding/skip/resume and existing-account regressions, including welcome ceremony; no unnecessary onboarding replay. Founder acceptance 10/10 and 7/7 on 13 December 2026. Retest on final release candidate if code changes.
- [ ] Run full Flutter tests, clean release web build, backend/Firestore tests, callable integration suite and lint against final commit.
- [ ] Review real-device child/parent/friend/Quiet Freeze, messaging, unread counts, Quiet Hours, account switching, navigation and offline/rejection behavior. Record outstanding tests rather than claiming success.
- [ ] Review unresolved intermittent permission-denied cause and safe bounded recovery; decide whether acceptable for controlled test deployment. Review offline effect of server-confirmed gating and simultaneous live-update checks.
- [ ] Audit deployed Firebase rules/functions compatibility with old and new clients, eight residual moderate production dependency findings, development dependency concerns and runtime maintenance. No broad Firebase redeploy solely for a web merge.
- [ ] Confirm Pages target and release access model: online test build is not public-launch approval. Existing Pages URL may be publicly accessible; use only authorised test accounts/data. If broader access cannot be safely controlled, use a separate restricted test deployment.
- [ ] Record current main SHA and known-good backend config/recovery plan; inspect PR diff, resolve conflicts, require user approval before merge. Merge to main triggers Pages workflow. Verify workflow success and actual online app at intended version; smoke test with controlled accounts.
- [ ] Record release outcome, then branch subsequent work from updated main; retain backlog. No public launch until safety/security/legal/privacy readiness independently reviewed.

## E. Register maintenance

When a refinement is mentioned, add a stable ID, origin, acceptance criterion and status here (or link an existing issue). Review at each release checkpoint; mark accepted items with evidence rather than delete history. Larger product features stay in ACTIVE_ROADMAP.md. Use CURRENT_WORK.md for the immediate task. Do not treat an unverified historical request as a current bug; inspect first. This register should be linked from ACTIVE_ROADMAP.md.
