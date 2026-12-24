# Natter — Firestore Data Model Snapshot

**Important:** This is a known historical snapshot, not a generated schema. Inspect current Firestore usage before migration or destructive changes.

## Parent / child hierarchy

Known pattern:

```text
parents/{parentId}/children/{childId}/
```

Known child subcollections have included:

```text
chats
messages
contact_requests
approved_contacts
```

## Global access-code collections

Known:

```text
child_access_codes/{code}
child_friend_codes/{code}
```

### Batch 2A development checkpoint (not deployed)

The current parent email/password flow creates the new child and both unique indexes in a single batch. Rules verify parent UID and provider, a fresh unlinked profile with an auto-ID, matching codes and identities, and server timestamps. Neither index allows client reads, replacement or deletion. A denied collision rolls back all three writes. Flutter makes at most three attempts with new code pairs and one child ID. The parent account and subsequent Quiet Hours setup remain separate steps.

New friend indexes contain only `parentId`, `childId`, `friendCode` and `createdAt`. The introduction callable checks the target profile against the exact index and ignores legacy index names. It checks the sender's current anonymous link before charging and again before creating the request. Existing valid recipients can be off-device. New requests omit both reusable code fields. Approval handles absent fields as empty strings in the established friendship shape and can still process older pending requests. Existing documents are untouched.

### Attempt retention

Only the server can read or write `parents/{parentId}/children/{childId}/friend_request_limits/current`. This path follows the child across device changes. The single document stores at most 30 server timestamps in milliseconds in `attempts` and a Firestore timestamp in `expiresAt`. It contains no codes, destinations, outcomes or message content. A separate transaction checks both rolling limits and charges each valid-format submission admitted to discovery from a verified child before target resolution. Unsuccessful lookups, self-requests, duplicates and blocked introductions still count. A refusal by either limit makes no write, so repeated refusals leave the original cooldown and `expiresAt` unchanged. Malformed input and unauthorised sessions cannot consume someone else's allowance.

The latest 30 timestamps suffice for both rolling limits. At 10 prior attempts in 15 minutes or 30 in 24 hours the server refuses discovery. Entries exactly at or beyond a window boundary no longer count. The next admitted attempt drops entries aged at least 24 hours and sets expiry to 24 hours after that attempt. **Expiry does not delete a document.** This patch configures no TTL policy or cleanup job. An idle counter can remain indefinitely, even after a parent document is deleted, since Firestore does not cascade deletes. Physical removal needs separately authorised cleanup or a TTL policy on the counter collection group. TTL deletion would be asynchronous. No read or write relies on prompt deletion.

## Conversations

Known global structure:

```text
conversations/{conversationId}
```

Known fields have included:

- `participantChildIds`
- `blockedByChildIds`
- `spikeHeat`
- `lastSpikeHeatAt`
- `lastSpikeHeatReason`

## Quiet Hours

Known child-level fields:

- `quietHoursEnabled`
- `quietStartHour`
- `quietStartMinute`
- `quietEndHour`
- `quietEndMinute`

Historical defaults were approximately 20:00–07:00.

## Friendship data

### Batch 2B.2a — accepted development checkpoint (24 December 2026; not deployed)

Both callables transact on `friend_requests/{requestId}`. A password-authenticated receiving parent must match the request and its existing child profile before seeing decision status. A pending request with an existing response is closed to further decisions. Block closes only the introduction. It requires no sender profile or relationship writes.

Approval verifies distinct children and their current parent mappings. The document ID joins sorted child IDs with an underscore. Any participant arrays must agree in requester then recipient order. Older requests may omit arrays and codes. Both names come from current child profiles. New friendship code slots remain empty. Neither child needs an active device.

Both path orders are checked for existing roots, both child references, friendship moments and conversation messages, meaningful moments, typing, read state and avatar views. The reverse request path and exact participant pairs on legacy roots are also checked. Each query retrieves at most one document ID. Any conflict prevents approval. The transaction creates both roots, both references and one child-only Seedling moment together with the request decision. No existing relationship data is rewritten.

### Batch 2B.1 — accepted development checkpoint (24 December 2026; not deployed)

The active conversation and both matching child references establish membership. The friendship mirror must agree with the positional child and parent IDs. A linked anonymous participant may query that relationship's friendship_moments and get individual meaningful_moments under its conversation. Direct friendship reads and arbitrary descendants are closed. Transitional client writes cover the existing health mirror, the caller's own block mirror and creation of recognised moment shapes. Existing conversation calculations and acknowledgement behaviour remain provisional. These checks do not prove an event happened.

The two parent callables check the password-authenticated UID and exact child separately on each call. The list compares a page of reference IDs with canonical conversation IDs, verifies both endpoints and returns up to 12 items with a continuation. A missing or inconsistent membership fails the page. Journey returns canonical display names, a stage key and only approved event types and dates. Historical events require parent visibility, a registered type, a timestamp and no conflicting identity. More than 100 visible records produces an explicit error. The approval seed remains child-only. No parent projection is persisted. Existing stage calculations, message previews, Home and avatar projections remain separate.

Development checkpoint (22 December 2026): `friend_requests/{requestId}` has a scoped read policy in the reviewed Batch 1 rules candidate: linked sending/receiving children, plus the receiving parent for pending approvals for their existing child. Client mutations remain denied; established callable workflow remains authoritative. Existing queries use both parent and child identifiers and the parent inbox additionally uses pending status. This is repository state, not evidence of live deployment.

A deliberate architectural direction was to make the friendship document the relationship-level source of truth.

Known relationship information includes concepts such as:

- participating children / child names
- friendship stage
- relationship state
- journey data
- relationship intelligence outputs

Meaningful Moments have been streamed separately in at least one historical implementation.

## Signals

Known persisted behavioural/parent insight concepts include:

- blocked word
- Quiet Hours attempt
- targeting concern
- rewrite tracking
- Protected Delivery
- behavioural summaries

## Rule for future work

Before adding a new Firestore field or collection, answer:

1. What concept owns this data?
2. Is there already a source of truth?
3. Who may read it?
4. How long should it exist?
5. Is it necessary to retain?
6. Could it expose private child conversation content indirectly?
7. Does it require rules/index changes?
