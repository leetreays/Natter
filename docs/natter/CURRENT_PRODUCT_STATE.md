# Natter — Current Product State

**Checkpoint basis:** consolidated project context through August 2026.

This document describes the latest known state from the ChatGPT Natter project. The repository itself is authoritative for exact implementation details.

## December 2026 release checkpoints

- 24 December — Batch 2B.2a founder-approved development integration after 517/517 scoped Codex tests and independent patch review. Not deployed. The existing Approve and Block buttons use mutually exclusive parent decisions. Conflicting relationship data prevents creation and stays untouched. Established friendship blocking, history and derived outcomes are unchanged.

- 24 December — Batch 2B.1 founder-approved development integration after 483/483 scoped Codex tests and independent patch review. Parent relationship views use content-free callable responses and registry wording. Child history uses canonical membership checks. No change to live release status or derived-outcome calculations.

- 23 December — Batch 2A founder-approved development integration after Codex 423/423 scoped automated tests and independent revised-patch review. New introductions use private code resolution, per-child limits and atomic provisioning. Existing approvals and valid codes remain supported. No deployment, migration or live verification; isolated device acceptance and wider regression pending.

- Security continuation (22 December; development branch only, not deployed): Batch 1 request-read authorisation and scoped isolated rules testing integrated after founder approval, Codex 185/185 focused tests (161 existing core, 15 new, 9 Home) and independent patch/source review. No Flutter or Functions changes. Related child participants retain scoped request access; receiving parent sees pending approvals; request mutations remain callable-only. Broader security, isolated device acceptance and full regression remain pending. Live baseline unchanged.
- Identity & Belonging (PR #18, 13 December): six optional characters, 162 variants, child identity integration, approved/frozen friend portraits, and personalised welcome ceremony deployed to online fictional-account development app; founder confirmed visuals. 14/14 whole-app acceptance and 391 distinct automated checks recorded for that candidate.
- Friendship & Connection (PR #19, 17 December): five botanical stage illustrations with compact/full variants, shared Chats/header stage art, modern child Journey deriving current band from conversation data, centred event timeline and eight meaningful-moment illustrations deployed. Founder accepted 19/19 creative checks (repair/kindness via actual-asset comparison), alignment and online visuals; full Flutter suite and release build succeeded. Parent visual harmonisation remains a separate follow-up.
- Messaging Reliability V1.3 (PR #20, 22 December): founder accepted six real-device user-facing checks, including repeated interruption and reconnection, truthful offline history, true-tab closure recovery and one final exactly-once receipt; confirmed sign-out/re-entry/account preservation in preceding refinement. Scoped encrypted local outbox, explicit recovery after closure, no automatic replay by app recovery process. Single-device timing limitation; founder subsequently reported full Flutter regression and release build succeeded, and Node recovery crypto 9/9 independently reverified. Release packaging excludes the standalone lab from the web source directory; founder confirmed final packaging check and approved fictional-account integration. PR #20 merged, GitHub Pages run 51097090631 succeeded. Founder reported the online development app tested and working well; wider safety/isolation/rejection verification pending. No Firebase deployment.
- These are development milestones, not public-launch approval. Existing security, safeguarding, compliance and messaging reliability work remain outstanding; no new backend deployment for either web integration.

## Foundation / infrastructure — largely implemented

Known completed or mostly completed work includes:

- parent/child account structure;
- child device linking;
- Firestore-backed conversations;
- friend requests and approvals;
- persistent message history;
- conversation restoration;
- Quiet Hours architecture;
- parent insight architecture;
- Firestore signal persistence;
- real-time parent signal streaming;
- child-specific signal isolation;
- Protected Delivery tracking;
- rewrite tracking;
- blocked-word tracking;
- Firestore-backed behavioural summaries.

## Child experience — implemented / substantial progress

Known:

- messaging;
- coaching;
- Protected Delivery;
- Quiet Hours;
- Behaviour Engine;
- Friendship Health inputs;
- Repair Momentum;
- Meaningful Moments;
- Outcome Engine.

## Parent experience — implemented / substantial progress

Known:

- Parent Dashboard;
- Digital Readiness Report;
- Rules & Quiet Time;
- Parent Insights;
- Friendships;
- Friendship Journey.

## Parent Insights — major progress

Known connections to Firestore include:

- Recent Signals;
- Patterns;
- Support Ideas;
- At a Glance;
- Weekly Summaries;
- donut visualisation.

Signal persistence survives resets/reloads in the known implementation.

Past work also addressed duplicate insight behaviour and misleading signal wording.

## Friendship Engine — implemented / substantial progress

Known completed components:

- Friendship Health;
- Repair Momentum;
- Outcome Engine;
- Meaningful Moments;
- Meaningful Moments Registry;
- Journey Stages;
- Conversation Milestones;
- Parent Friendship Journey architecture.

## Parent Friendship Journey — completed five-commit visual/structural pass

Implemented sequence:

1. Relationship identity
2. Current Relationship
3. Journey So Far
4. Looking Ahead / Coming Up
5. Privacy Promise

Final known section order:

- Relationship identity
- Current Relationship
- Journey So Far
- Coming Up
- Privacy Promise

Known header language:

**Built through kindness, repair and trust.**

Privacy language:

**Your child's conversations remain private.**

**You understand relationships, not messages.**

## Kindness Engine

v1 is substantially implemented.

Known recent addition: all-caps detection.

Next planned evolution is richer pattern detection, smarter intervention choice and repair-aware nudges.

## Brand

Current preferred direction:

- original shield concept remains primary;
- white N / shield speech-bubble identity;
- navy is a core brand colour;
- symbolism should remain subtle;
- three coloured dots may represent core promises / Connect-Protect-Grow;
- third dot was explicitly explored in green.

Core palette known historically:

- Blue `#3DA6F3`
- Green `#A4D35A`
- Yellow `#FBC02D`
- Pink `#FF5DA2`
- Navy `#06112E`

## Website

Domain:

**getnatter.co.uk**

A holding page was successfully deployed and domain routing verified in August 2026.

Browser tab title was changed to **Natter.**

The full site concept remains a scroll narrative moving from darkness/dusk toward daylight, introducing the product through Connect · Protect · Grow.

## Legal / compliance

This is an active due-diligence workstream rather than a completed capability.

Key areas include:

- ownership/IP;
- brand protection;
- privacy;
- children's data;
- safeguarding;
- terms/policies;
- UK regulatory obligations;
- website disclosures;
- data-processing governance.

## Important note

This export does not claim every feature above is production-ready. It records the latest known development checkpoint and product decisions. Verify code, Firebase rules, deployed environments and tests before making release claims.
