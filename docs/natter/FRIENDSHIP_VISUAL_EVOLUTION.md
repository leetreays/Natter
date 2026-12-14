# Friendship Journey — Visual Evolution (DX-07)

## 14 December 2026 — Phase 1 source audit and proposed design brief

Basis: founder screenshots of Chats and child Champagne Journey, UX-25/26, deployed Identity & Belonging baseline, and read-only inspection of lib/main.dart on development/next-cycle. No live account data queried, no application code changed. Visual concepts require founder approval.

### Current stage mappings

| Key | Chats and child chat header | Child Friendship Path | Parent stage registry | Proposed botanical artwork |
| --- | --- | --- | --- | --- |
| seedling | chestnut | chestnut | no dedicated entry; falls back to growing | small magical seed |
| growing | sprout | sprout | sprout | young emerging shoot |
| strong | leafy sprig | leafy sprig | tree | established leafy plant |
| trusted | tree | star | yellow heart | sheltered mature tree |
| flourishing | sparkles | sparkles | rainbow | flourishing gently illuminated tree |

The existing five keys are retained. Chats and child chat header derive their band from conversation friendshipHealth through friendshipHealthBand; thresholds currently 25, 75, 150, 300. repairMomentum is accepted by that helper but not used. Do not change thresholds or show numbers in the visual workstream.

The child FriendshipJourneyScreen uses ParentBrandScaffold and hard-coded blue cards, draws a five-symbol path from latest moment.toStage (default seedling), and uses stageEmoji(toStage) for every event. recordMeaningfulMoment stores type, title, description, icon, colour, journeyStage and other metadata but not fromStage/toStage; the separate stage advancement transaction does include fromStage/toStage. Thus an ordinary meaningful event without toStage can make the path and timeline revert visually to seedling irrespective of the current conversation band. This is a confirmed code-path weakness, not proof of the exact contents of the founder's historical account. All events currently get the generic subtitle “A new friendship level was reached”, even non-stage events.

### Design direction (proposed)

Five coherent botanical illustrations: seed, shoot, leafy plant, sheltered tree, flourishing tree. Same soft organic silhouette language, restrained magical lighting, palette and visual world as six approved Natter creatures. No numeric levels, locks, trophies or rewards for message volume. No suggestion that repair, time apart or changing needs make a friendship a failure. Small icons remain discernible without colour alone, with accessible labels. Use consistent transparent canvas and approved 32–48 logical-pixel previews as well as large art; no clipping or competing glow. Do not introduce new avatar accessories/characters.

Keep stage imagery distinct from events. Existing registry event types: friendship_begun, friendship_growing, reconnected_friendship, one_month_together, first_repair_moment, recovering_friendship, growing_trust, consistent_kindness, there_when_it_mattered, trusted_friendship, friendship_flourishing. Legacy friendship_started from server approval also needs fallback. Prototype separate repair/reconnection, care/support and time imagery only after approving the five-stage art; avoid equating a repair event with a new stage. Preserve existing event titles/descriptions/dates and safely handle missing/unknown fields.

### Proposed delivery sequence

1. Founder review of five-stage visual language: one concept sheet, then approved individual assets with consistent canvas, transparency and recognisable small previews. No app changes in concept phase.
2. Build isolated icon lab showing all five at chat-list/header/timeline sizes against existing navy/aurora and parent surfaces. Review neutral/active treatment, accessibility, no ranking/pressure cues. Approve before integration.
3. Introduce one shared presentation mapping across child Chats, chat header, milestone celebration and child Friendship Journey; audit parent registry and relevant surfaces. Preserve existing unread, Home, block/freeze, and account-switch behavior. Do not alter user avatars or data model.
4. Refresh child Friendship Journey using existing child design primitives. Separate current relationship presentation from historical meaningful events; derive current stage consistently with Chats from an authorized conversation source rather than latest event. Handle loading/missing/error/legacy moments distinctly, without implying a reset. Verify navigation and privacy before reusing authorized friend portrait/frozen fallback. Add focused tests for non-stage latest event, consistent stage mapping, missing legacy fields and empty/error states. Any deeper progression-model redesign deferred.
5. Founder acceptance and small online integration checkpoint. Keep P1 offline/pending/rejection reliability work visible; do not displace safeguarding/public-launch gates.

### Current checkpoint

Source audit complete; next deliverable proposed is a five-stage concept sheet for founder review. No assets or code implemented yet.
