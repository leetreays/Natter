import assert from 'node:assert/strict';
import {test} from 'node:test';
import {setTimeout as delay} from 'node:timers/promises';
import {initializeTestEnvironment} from '@firebase/rules-unit-testing';
import {initializeApp, deleteApp} from 'firebase/app';
import {getAuth, connectAuthEmulator, signInAnonymously, signOut} from 'firebase/auth';
import {getFunctions, connectFunctionsEmulator, httpsCallable} from 'firebase/functions';
import {doc, setDoc, updateDoc, getDocFromServer, deleteDoc,
  getFirestore, connectFirestoreEmulator, onSnapshot, collection,
  serverTimestamp, Timestamp, runTransaction, arrayUnion} from 'firebase/firestore';

const projectId = 'demo-natter-avatar';
const host = process.env.FIRESTORE_EMULATOR_HOST || '';
if (!/^(127\.0\.0\.1|localhost):\d+$/.test(host)) {
  throw new Error('Local Firestore emulator required');
}

test('Avatar callable HTTP transport, authorisation and automatic freeze/resume triggers',
  {timeout: 120000}, async (t) => {
    const env = await initializeTestEnvironment({projectId});
    const apps = [];
    const subscriptions = [];
    const listenerErrors = [];
    const cid = 'avatar-smoke-a_avatar-smoke-b';
    const convo = 'conversations/' + cid;
    const view = convo + '/avatar_views/current';
    const a = 'parents/avatar-smoke-parent-a/children/avatar-smoke-a';
    const b = 'parents/avatar-smoke-parent-b/children/avatar-smoke-b';
    const ref = (p) => p + '/conversation_refs/' + cid;
    const original = {version: 1, character: 'miri', colourway: 'blush',
      expression: 'friendly', accessory: 'none'};
    const latest = {...original, colourway: 'lilac', accessory: 'scarf'};
    const finalChoice = {...latest, accessory: 'satchel'};
    const blockerOriginal = {...original, character: 'lumo', colourway: 'sapphire'};
    const blockerChanged = {...original, character: 'croft', colourway: 'earth'};
    const message = convo + '/messages/protected-smoke-message';
    const createdAt = Timestamp.now();
    const codeA = 'AVATAR-SMOKE-A';
    const codeB = 'AVATAR-SMOKE-B';
    const admin = (fn) => env.withSecurityRulesDisabled((ctx) => fn(ctx.firestore()));
    const admit = (uid) => admin((db) =>
      setDoc(doc(db, 'founder_test_access/approved'), {uids: arrayUnion(uid)}, {merge: true}));
    // withSecurityRulesDisabled resolves to void, not the callback result.
    // Capture the server snapshot before the temporary context is disposed.
    const read = async () => {
      let snapshot;
      await admin(async (db) => {
        snapshot = await getDocFromServer(doc(db, view));
      });
      assert.ok(snapshot, 'The emulator read must return a snapshot');
      return snapshot.data();
    };
    const expected = (choice, blockerChoice = blockerOriginal) => ({
      version: 1, selections: {'avatar-smoke-a': choice, 'avatar-smoke-b': blockerChoice},
    });
    async function eventually(predicate, label) {
      const until = Date.now() + 25000;
      do {
        if (await predicate()) return;
        await delay(250);
      } while (Date.now() < until);
      assert.fail('Timed out waiting for ' + label);
    }
    const matches = async (choice, blockerChoice = blockerOriginal) => {
      const data = await read();
      try {
        assert.deepEqual(data, expected(choice, blockerChoice));
        return true;
      } catch (_) {
        return false;
      }
    };
    async function actor(name, authenticated = true) {
      const app = initializeApp({projectId, apiKey: 'demo-api-key'}, name);
      apps.push(app);
      const auth = getAuth(app);
      connectAuthEmulator(auth, 'http://127.0.0.1:9099', {disableWarnings: true});
      if (authenticated) await signInAnonymously(auth);
      const functions = getFunctions(app, 'europe-west2');
      connectFunctionsEmulator(functions, '127.0.0.1', 5001);
      const db = getFirestore(app);
      const [firestoreHost, firestorePort] = host.split(':');
      connectFirestoreEmulator(db, firestoreHost, Number(firestorePort));
      return {get uid() { return auth.currentUser?.uid; }, auth, db,
        claim: httpsCallable(functions, 'claimChildAccessCode'),
        refresh: httpsCallable(functions, 'refreshFriendAvatarProjection')};
    }
    const rejectCode = (call, code) =>
      assert.rejects(call, (error) => error.code === 'functions/' + code);
    function watch(actor, label, ownPath, stops = subscriptions) {
      const state = {};
      for (const [key, reference] of [
        ['conversation', doc(actor.db, convo)],
        ['avatar', doc(actor.db, view)],
        ['refs', collection(actor.db, ownPath + '/conversation_refs')],
      ]) {
        stops.push(onSnapshot(reference, {includeMetadataChanges: true},
          (snap) => {
            if (snap.metadata.fromCache || snap.metadata.hasPendingWrites) return;
            state[key] = key === 'refs' ?
              snap.docs.find((item) => item.id === cid)?.data() : snap.data();
          },
          (error) => listenerErrors.push(label + '/' + key + ': ' + error.code),
        ));
      }
      return state;
    }
    function checkListeners() {
      assert.deepEqual(listenerErrors, [], 'Authenticated live listeners must not lose permission');
    }
    async function checkReadable(actor, ownPath, choice, blockerChoice = blockerOriginal) {
      assert.equal((await getDocFromServer(doc(actor.db, convo))).data().status, 'active');
      assert.equal((await getDocFromServer(doc(actor.db, ref(ownPath)))).data().conversationId, cid);
      assert.deepEqual((await getDocFromServer(doc(actor.db, view))).data(),
        expected(choice, blockerChoice));
      checkListeners();
    }
    async function saveChoice(actor, path, selection) {
      await runTransaction(actor.db, async (tx) => {
        const profile = await tx.get(doc(actor.db, path));
        assert.equal(profile.data().linkedAuthUid, actor.uid);
        tx.update(doc(actor.db, path), {avatarSelection: selection});
      });
    }
    try {
      const childA = await actor('avatar-smoke-a');
      const childB = await actor('avatar-smoke-b');
      const stranger = await actor('avatar-smoke-stranger');
      const signedOut = await actor('avatar-smoke-signed-out', false);
      for (const uid of [childA.uid, childB.uid, stranger.uid]) await admit(uid);
      await admin(async (db) => {
        await setDoc(doc(db, a), {linkedAuthUid: childA.uid, linkedDevice: true,
          name: 'Smoke A', parentId: 'avatar-smoke-parent-a', accessCode: codeA,
          avatarSelection: original});
        await setDoc(doc(db, b), {linkedAuthUid: childB.uid, linkedDevice: true,
          name: 'Smoke B', parentId: 'avatar-smoke-parent-b', accessCode: codeB,
          avatarSelection: blockerOriginal});
        await setDoc(doc(db, 'child_access_codes/' + codeA), {
          parentId: 'avatar-smoke-parent-a', childId: 'avatar-smoke-a',
        });
        await setDoc(doc(db, 'child_access_codes/' + codeB), {
          parentId: 'avatar-smoke-parent-b', childId: 'avatar-smoke-b',
        });
        for (const p of [a, b]) {
          await setDoc(doc(db, ref(p)), {conversationId: cid, friendshipId: cid, createdAt});
        }
        await setDoc(doc(db, convo), {friendshipId: cid, status: 'active',
          participantChildIds: ['avatar-smoke-a', 'avatar-smoke-b'],
          participantParentIds: ['avatar-smoke-parent-a', 'avatar-smoke-parent-b'],
          participantNames: ['Smoke A', 'Smoke B'], createdAt,
          blockedByChildIds: []});
      });
      await rejectCode(() => signedOut.refresh({conversationId: cid}), 'unauthenticated');
      await rejectCode(() => stranger.refresh({conversationId: cid}), 'permission-denied');
      await rejectCode(() => childA.refresh({conversationId: 'bad/path'}), 'permission-denied');
      assert.deepEqual((await childB.refresh({conversationId: cid})).data, {ok: true});
      assert.deepEqual(await read(), expected(original));
      t.diagnostic('PASS: callable authorization and initial avatar projection');
      const watchA = watch(childA, 'sender', a);
      const watchB = watch(childB, 'receiver', b);
      await eventually(() => {
        checkListeners();
        return [watchA, watchB].every((w) => w.conversation && w.avatar && w.refs);
      }, 'both authenticated chat listeners');
      await saveChoice(childA, a, latest);
      await eventually(() => matches(latest), 'automatic avatar update');
      t.diagnostic('PASS: automatic avatar update');

      // Reproduce the actual UI sequence: protected delivery first, then
      // receiver blocks, then the blocking child changes their own avatar.
      await setDoc(doc(childA.db, message), {
        text: 'Synthetic protected delivery test', senderUid: 'avatar-smoke-a',
        senderParentId: 'avatar-smoke-parent-a', senderChildName: 'Smoke A',
        createdAt: serverTimestamp(), createdAtMs: Date.now(), isFlagged: true,
        journeySendRoute: 'protected_delivery', receiverAction: '',
        receiverActionAt: null, receiverActionByChildId: null,
      });
      await eventually(() => {
        checkListeners();
        return [watchA, watchB].every((w) =>
          w.refs?.lastMessagePreview === 'Message needs review');
      }, 'protected-message preview on both chat lists');
      await checkReadable(childA, a, latest);
      await checkReadable(childB, b, latest);
      t.diagnostic('PASS: protected message leaves both avatar and chat reads available');

      await updateDoc(doc(childB.db, message), {
        receiverAction: 'blocked', receiverActionAt: serverTimestamp(),
        receiverActionByChildId: 'avatar-smoke-b',
      });
      await updateDoc(doc(childB.db, convo), {blockedByChildIds: ['avatar-smoke-b']});
      await eventually(() => {
        checkListeners();
        return [watchA, watchB].every((w) =>
          w.conversation?.blockedByChildIds?.includes('avatar-smoke-b'));
      }, 'block visible on both chat listeners');
      await checkReadable(childA, a, latest);
      await checkReadable(childB, b, latest);
      t.diagnostic('PASS: blocking alone preserves both chat and avatar reads');

      await saveChoice(childB, b, blockerChanged);
      await checkReadable(childA, a, latest);
      await checkReadable(childB, b, latest);
      await saveChoice(childA, a, finalChoice);
      assert.deepEqual((await childA.refresh({conversationId: cid})).data, {ok: true});
      assert.deepEqual((await childB.refresh({conversationId: cid})).data, {ok: true});
      await delay(1500);
      assert.deepEqual(await read(), expected(latest));
      await checkReadable(childA, a, latest);
      await checkReadable(childB, b, latest);
      for (const w of [watchA, watchB]) assert.deepEqual(w.avatar, expected(latest));
      t.diagnostic('PASS: both child avatar edits during block preserve chat access and frozen portraits');
      t.diagnostic('PASS: frozen avatar unchanged after both refresh calls');

      // Model one browser switching accounts through the actual unlink and
      // claim operations. Keep the other child's listeners alive until their
      // own logout, and explicitly reattach after each authenticated claim.
      // A profile unlink must not revoke the other child's conversation.
      subscriptions.splice(0).forEach((stop) => stop());
      const aStops = [];
      const bStops = [];
      const stopGroup = (group) => group.splice(0).forEach((stop) => stop());
      const watchTracked = (actor, label, path, group) => {
        const w = watch(actor, label, path, group);
        subscriptions.push(...group);
        return w;
      };
      const activeA = watchTracked(childA, 'sender-before-switch', a, aStops);
      const activeB = watchTracked(childB, 'receiver-before-switch', b, bStops);
      await eventually(() => {
        checkListeners();
        return [activeA, activeB].every((w) => w.conversation && w.avatar && w.refs);
      }, 'listeners ready before account switching');

      stopGroup(bStops);
      await updateDoc(doc(childB.db, b), {linkedAuthUid: null, linkedDevice: false});
      await signOut(childB.auth);
      await checkReadable(childA, a, latest);
      t.diagnostic('PASS: receiver device unlink does not revoke sender access');

      stopGroup(aStops);
      await updateDoc(doc(childA.db, a), {linkedAuthUid: null, linkedDevice: false});
      await signOut(childA.auth);
      await signInAnonymously(childB.auth);
      await admit(childB.uid);
      assert.equal((await childB.claim({accessCode: codeA})).data.childId, 'avatar-smoke-a');
      const switchedA = watchTracked(childB, 'switched-sender', a, bStops);
      await eventually(() => {
        checkListeners();
        return switchedA.conversation && switchedA.avatar && switchedA.refs;
      }, 'sender chat after same-client relink');
      await checkReadable(childB, a, latest);
      t.diagnostic('PASS: sender sees frozen avatar after switching accounts');

      stopGroup(bStops);
      await updateDoc(doc(childB.db, a), {linkedAuthUid: null, linkedDevice: false});
      await signOut(childB.auth);
      await signInAnonymously(childB.auth);
      await admit(childB.uid);
      assert.equal((await childB.claim({accessCode: codeB})).data.childId, 'avatar-smoke-b');
      const switchedB = watchTracked(childB, 'switched-receiver', b, bStops);
      await eventually(() => {
        checkListeners();
        return switchedB.conversation && switchedB.avatar && switchedB.refs;
      }, 'receiver chat after same-client relink');
      await checkReadable(childB, b, latest);
      await saveChoice(childB, b, {...blockerChanged, accessory: 'scarf'});
      await checkReadable(childB, b, latest);
      t.diagnostic('PASS: receiver can edit avatar after relink without losing chat');

      // Restore two authenticated actors for the existing resume assertions.
      await signInAnonymously(childA.auth);
      await admit(childA.uid);
      assert.equal((await childA.claim({accessCode: codeA})).data.childId, 'avatar-smoke-a');
      const resumedA = watchTracked(childA, 'relinked-sender', a, aStops);
      await checkReadable(childA, a, latest);
      t.diagnostic('PASS: sender relink after blocked edit retains chat and frozen portrait');

      await updateDoc(doc(childB.db, convo), {blockedByChildIds: []});
      const finalBlockerChoice = {...blockerChanged, accessory: 'scarf'};
      await eventually(() => matches(finalChoice, finalBlockerChoice), 'automatic unblocking refresh');
      await eventually(() => {
        checkListeners();
        return [resumedA, switchedB].every((w) =>
          w.avatar?.selections?.['avatar-smoke-a']?.accessory === 'satchel' &&
          w.avatar?.selections?.['avatar-smoke-b']?.character === 'croft' &&
          w.avatar?.selections?.['avatar-smoke-b']?.accessory === 'scarf');
      }, 'both live portraits resume');
      await checkReadable(childA, a, finalChoice, finalBlockerChoice);
      await checkReadable(childB, b, finalChoice, finalBlockerChoice);
      // Revocation intentionally denies future avatar reads, so stop the
      // continuity watchers before testing that different permission state.
      subscriptions.splice(0).forEach((stop) => stop());
      t.diagnostic('PASS: automatic unblocking refresh');
      await admin((db) => deleteDoc(doc(db, ref(b))));
      await eventually(async () => (await read()) === undefined, 'membership revocation');
      await rejectCode(() => childA.refresh({conversationId: cid}), 'permission-denied');
      t.diagnostic('PASS: membership revocation');
    } finally {
      subscriptions.splice(0).forEach((stop) => stop());
      try {
        await admin(async (db) => {
          for (const p of [message, ref(a), ref(b), convo, a, b, view,
            'child_access_codes/' + codeA, 'child_access_codes/' + codeB]) {
            await deleteDoc(doc(db, p));
          }
        });
      } finally {
        await Promise.all(apps.map((app) => deleteApp(app)));
        await env.cleanup();
      }
    }
  });
