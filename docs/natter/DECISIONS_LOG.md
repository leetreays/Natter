# Natter — Decisions Log

This is a curated decision record, not a transcript.

## 24 December 2026 — Batch 2B.2a approval and relationship identity, development integration

The founder authorised implementation against `0a2e3d1` for independent review. The first valid committed parent decision wins. Establish the receiving parent and child before revealing status. Approval requires a consistent pair, current profile names and empty relationship paths. Preserve conflicts without automatic repair. The receiving parent can still decline an ineligible introduction. Keep same-family introductions, off-device recipients and the existing approval experience. This decision covers pending requests only. The founder accepts the exact reviewed implementation for development integration. Codex reported 517/517 scoped tests; independent review checked the patch and source/syntax, not a fresh test run. No deployment or migration authorised. Next is separately approved Batch 2B.2b.

## 24 December 2026 — Batch 2B.1 relationship privacy, development integration

Both participating parents may see content-free insight for their own selected child after approval. Pending approvals stay with the receiving parent. Parent screens refresh on entry, return, resume and successful approval. A valid temporary block preserves history and Quiet Freeze. Missing or inconsistent membership makes access unavailable. The UI offers retry after a failed read. Existing relationship signals remain provisional pending separately approved work. The founder approves the reviewed candidate for development integration only. Codex reported 483/483 scoped automated tests; independent review verified the exact patch and syntax, not a fresh test run. No release or migration authorised; next is read-only Batch 2B.2 assessment.

## 23 December 2026 — Friend discovery, Batch 2A development integration

The founder approved implementation against `02b7a02`. Keep the familiar three letters and four digits, generate new codes independently of names, and honour valid older codes. Only sending a request can return a new friend's name. Distinct siblings and temporarily unlinked recipients remain eligible. Preserve pending direction, receiving-parent approval and existing decisions. Give the same feedback for a blocked introduction and an unavailable code. Leave existing participant access under Batch 1 intact.

Apply provisional rolling limits of 10 submissions per 15 minutes and 30 per 24 hours to each requesting child across devices. See FIRESTORE_DATA_MODEL.md for counting, expiry and retention. Founder approves integrating the revised candidate after 423/423 Codex tests and independent patch review. Limiter refusals do not extend the cooldown. No historical migration or release approval.

---

## 22 December 2026 — Request privacy, development candidate

**Decision:** Founder approves the reviewed Batch 1 development integration. Current linked sending/receiving children can read only requests in which they participate; receiving parents have pending approval visibility for their own existing child. No additional sending-parent visibility; mutations stay in the existing authorised callable workflow. Preserve the current approval model and child/parent privacy promise. This does not settle future relationship lifecycle or multi-family consent policy.

**Consequences:** Retain three existing application queries; verify both permitted and denied operations in isolated synthetic emulators. No live backend release until separately approved with evidence. See CURRENT_WORK.md for scope and test provenance.

---

## 21 December 2026 — Narrow message recovery store

**Decision:** Founder approves a temporary, encrypted, browser-local recovery store for submitted messages whose server acknowledgement has not been confirmed, with provisional 24-hour retention and explicit review/retry after app closure. This is not blanket conversation caching, automatic resend, or a new source of message truth.

**Consequences:** Verify browser storage and key isolation with fictional fixtures first; activation must follow authoritative child ownership and cleanup must be tied to sign-out/switch. Reconcile the original message ID against Firestore before retry, retain existing guidance/block/Quiet Hours. No plaintext storage fallback; expiry is enforced when the browser store is accessed (not a guaranteed wall-clock deletion while closed). Same-origin scripts/device access remain risks; external family launch requires security/privacy review. See MESSAGE_RECOVERY.md.

---

## 2026 — Product principles consolidated

### Decision
Natter is a friendship-learning product, not a parental surveillance product.

### Consequences
- Children own their conversations.
- Parents understand relationships, not messages.
- Parent insights should operate at relationship/pattern level.
- Child message content should not be casually surfaced.

---

## 2026 — Connect · Protect · Grow adopted as core expression

### Decision
Use:

**Connect · Protect · Grow**

as a concise expression of Natter's purpose.

### Meaning
- Connect — belonging and friendship
- Protect — safety and reassurance
- Grow — communication maturity and independence

---

## 2026 — Digital Rite of Passage defined as platform graduation

### Decision
The Digital Rite of Passage is a child-level/end-of-platform graduation concept.

### Rejected interpretation
It is **not** a stage completed separately for every friendship.

### Reason
The feature is intended to demonstrate that Natter can be outgrown and is therefore aligned with trust rather than lock-in.

---

## 2026 — Relationship-level source of truth

### Decision
Move toward the friendship document as the single relationship-level source of truth.

### Reason
Avoid duplicated derived relationship state across the app and make parent/child experiences consume consistent relationship intelligence.

---

## 2026 — Parent Friendship Journey structure

### Decision
Use the following section sequence:

1. Relationship identity
2. Current Relationship
3. Journey So Far
4. Coming Up
5. Privacy Promise

### Key language
- "Built through kindness, repair and trust."
- "Your child's conversations remain private."
- "You understand relationships, not messages."

---

## 2026 — Original shield remains primary logo direction

### Decision
Retain the original N/shield concept as the preferred primary brand direction.

### Design constraints
- thinner/refined outline;
- balanced N strokes;
- subtle symbolism;
- navy remains important;
- three-dot meaning may be introduced without overpowering the mark.

---

## 2026 — Website as dusk-to-dawn narrative

### Decision
The main website should use a continuous visual journey from darkness toward daylight rather than a conventional feature-grid landing page.

### Reason
It communicates discovery, reassurance and growth in a way aligned with the Natter brand.

---

## 2026 — Holding page used during website build

### Decision
Route public site traffic to a branded holding page while the full narrative site is unfinished.

### State
Custom domain and redirect were confirmed working in August 2026.

---

## 2026 — Coaching/repair over punishment where safe

### Decision
The Kindness Engine should prefer coaching, rewrite and repair opportunities before blocking when risk allows.

### Constraint
Safeguarding needs can override the coaching ladder.
