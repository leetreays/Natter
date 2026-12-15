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

Five coherent botanical illustrations: seed, shoot, leafy plant, sheltered tree, flourishing tree. Same soft organic silhouette language, restrained magical lighting, palette and visual world as six approved Natter creatures. No numeric levels, locks, trophies or rewards for message volume. No suggestion that repair, time apart or changing needs make a friendship a failure. Small icons remain discernible without colour alone, with accessible labels. Use consistent transparent canvas and approved 24 logical-pixel compact previews as well as large art; no clipping or competing glow. Do not introduce new avatar accessories/characters.

Keep stage imagery distinct from events. Existing registry event types: friendship_begun, friendship_growing, reconnected_friendship, one_month_together, first_repair_moment, recovering_friendship, growing_trust, consistent_kindness, there_when_it_mattered, trusted_friendship, friendship_flourishing. Legacy friendship_started from server approval also needs fallback. Prototype separate repair/reconnection, care/support and time imagery only after approving the five-stage art; avoid equating a repair event with a new stage. Preserve existing event titles/descriptions/dates and safely handle missing/unknown fields.

### Proposed delivery sequence

1. Founder review of five-stage visual language: one concept sheet, then approved individual assets with consistent canvas, transparency and recognisable small previews. No app changes in concept phase.
2. Build isolated icon lab showing all five at chat-list/header/timeline sizes against existing navy/aurora and parent surfaces. Review neutral/active treatment, accessibility, no ranking/pressure cues. Approve before integration.
3. Introduce one shared presentation mapping across child Chats, chat header, milestone celebration and child Friendship Journey; audit parent registry and relevant surfaces. Preserve existing unread, Home, block/freeze, and account-switch behavior. Do not alter user avatars or data model.
4. Refresh child Friendship Journey using existing child design primitives. Separate current relationship presentation from historical meaningful events; derive current stage consistently with Chats from an authorized conversation source rather than latest event. Handle loading/missing/error/legacy moments distinctly, without implying a reset. Verify navigation and privacy before reusing authorized friend portrait/frozen fallback. Add focused tests for non-stage latest event, consistent stage mapping, missing legacy fields and empty/error states. Any deeper progression-model redesign deferred.
5. Founder acceptance and small online integration checkpoint. Keep P1 offline/pending/rejection reliability work visible; do not displace safeguarding/public-launch gates.

### 14 December — founder Icon Lab V1 feedback and V2 proposal

Founder reviewed the working Codespaces HTML lab and selected 24 logical px for Chats icons. Chats and conversation header should use almost identical artwork to the Journey, with the magic turned down just a little. Preserve the five botanical silhouettes and overall palette; avoid inventing another icon family. V2 standalone preview reuses the same five provisional crops, defaults Chats and header to 24 px, and uses a compact-only saturation/contrast/brightness treatment (80% on the lab's comparison slider, not a relationship score). Journey uses original artwork unchanged. Artwork comparison shows both treatments at 24 px. Browser checks at 390 px viewport confirmed five compact icons, identical 24 px header treatment, unfiltered 108 px Journey hero, working comparison/reset and image loading; founder visual approval pending. The lab is a local HTML artifact, not committed app assets. Final transparent icons and Flutter integration remain outstanding.

### Current checkpoint

15 December 2026: founder reviewed V2 in Codespaces and responded “This is better. I like this.” Treat the V2 visual direction as accepted: 24 logical px Chats/header, shared five-stage artwork, slightly restrained compact treatment versus richer Journey treatment. No exact slider value explicitly confirmed; V2 default 80% is a provisional implementation reference. Next: prepare five clean transparent master assets, verify fidelity and compact legibility against accepted V2, then isolated Flutter integration with shared stage mapping. Final assets, Journey layout and event imagery not yet accepted. No application code or live app changed.


15 December — preview V1 package prepared locally. Matched five approved V2 crops to original high-resolution art, extracted transparent botanical silhouettes without regenerating them, corrected seed heart mask, and exported five 512x512 RGBA masters and five 96x96 RGBA compact variants (V2 default saturation/contrast/brightness baked in; 24 logical px render). Loose background glow/stars removed as part of extraction; in-app optical scale and final asset approval pending. Local ZIP installer validates the development branch, exact reviewed main.dart and pubspec blob hashes, unique anchors, and asset checksums before writing. Adds shared NatterFriendshipStageIcon widget, existing Chats/header mappings at 24px, and focused asset/widget tests. Legacy tile fallback and Home retained; no stage/Firestore/parent/Journey changes. Installer and assets not yet applied or committed to GitHub. Archive integrity, RGBA dimensions and edit anchors checked; Flutter execution requires Codespaces. Next: founder uploads ZIP, runs installer and focused tests, opens actual app preview and reviews before staging explicit files. No deployment.


### 15 December — in-app V1 review and targeted compact V3 refinements

Founder confirmed the new icons in Codespaces Chats and liked the set, but noted seedling's surrounding greenery makes the seed too small at 24 px, and trusted/flourishing are too similar. Agreed to retain Growing and Strong exactly; compact-only refinements first. V3 local package natter_friendship_compact_v3.zip prepared: original seed art tightly isolated with heart retained; new simpler green/gold rooted Trusted tree and broad pink/violet blossom Flourishing tree, derived from generated transparent concept artwork. All replacements 96x96 RGBA; displayed at unchanged 24 logical px. Journey masters remain unchanged pending visual approval and subsequent matching treatment. Installer verifies exact original or V3 checksums and branch before replacing three PNGs; tested on extracted V1 package for intended-only changes, repeat install, restore, and refusal of unexpected local file. Actual Flutter/in-app visual acceptance pending; no changes to GitHub app source, backend or deployment. No repeat full tests needed for this asset-only preview.


### 15 December — compact V3 accepted (5/5)

Founder submitted Friendship Icon V3 acceptance with all five checks passed: seedling recognisable at 24 logical px; trusted grounded and visually distinct; flourishing noticeably different from trusted; coherent five-icon family; matching Chats and chat header presentation. Freeze accepted compact assets (Growing/Strong unchanged from in-app V1; Seedling/Trusted/Flourishing V3). No further compact redesign unless new evidence warrants it. Next: preserve the tested local Flutter integration and all accepted asset files in GitHub, then harmonise the three larger Journey masters with approved compact designs while retaining richer lighting. Keep Growing/Strong masters unchanged unless review identifies a need. Review the child Friendship Journey redesign in context, separating current relationship stage from historical moments; event artwork follows. No claim that local asset/code changes are committed yet, no deployment, no backend changes. Avoid repeating full regression suites for artwork-only changes.


### 15 December — Journey master artwork V1 prepared

Prepared three 512x512 RGBA master replacements to match accepted compact V3. Seedling uses original high-resolution seed RGB registered to the accepted compact silhouette (alpha mask resampled); Trusted and Flourishing use the original high-resolution transparent source from the compact V3 refinement. No regenerated designs; full source lighting retained, richer in-page glow to be handled in future Journey UI. Growing and Strong masters and all five compact PNGs remain byte-for-byte unchanged. Local proof natter_journey_artwork_v1.png compares actual 24px icons with 108px/160px masters. Local natter_journey_masters_v1.zip includes --check mode verifying installed V1 source changes against baseline Git blobs and accepted V3 assets, plus replace/restore of only the three masters. Archive integrity, installer syntax, image dimensions and checksums checked; actual Codespaces execution not yet verified. Founder to commit and push accepted compact integration explicitly before installing provisional masters. Next: actual child Journey page redesign using these assets, correct current-stage source and separate event history; final visual approval in app pending. No live changes or backend edits.
