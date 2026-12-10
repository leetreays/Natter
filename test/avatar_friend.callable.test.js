import assert from 'node:assert/strict';
import {test} from 'node:test';
import {setTimeout as delay} from 'node:timers/promises';
import {initializeTestEnvironment} from '@firebase/rules-unit-testing';
import {initializeApp, deleteApp} from 'firebase/app';
import {getAuth, connectAuthEmulator, signInAnonymously} from 'firebase/auth';
import {getFunctions, connectFunctionsEmulator, httpsCallable} from 'firebase/functions';
import {doc, setDoc, updateDoc, getDocFromServer, deleteDoc} from 'firebase/firestore';

const projectId = 'demo-natter-avatar';
const host = process.env.FIRESTORE_EMULATOR_HOST || '';
if (!/^(127\.0\.0\.1|localhost):\d+$/.test(host)) {
  throw new Error('Local Firestore emulator required');
}

test('Avatar callable HTTP transport, authorisation and automatic freeze/resume triggers',
  {timeout: 120000}, async (t) => {
    const env = await initializeTestEnvironment({projectId});
    const apps = [];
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
    const admin = (fn) => env.withSecurityRulesDisabled((ctx) => fn(ctx.firestore()));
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
    const expected = (choice) => ({
      version: 1, selections: {'avatar-smoke-a': choice, 'avatar-smoke-b': null},
    });
    async function eventually(predicate, label) {
      const until = Date.now() + 25000;
      do {
        if (await predicate()) return;
        await delay(250);
      } while (Date.now() < until);
      assert.fail('Timed out waiting for ' + label);
    }
    const matches = async (choice) => {
      const data = await read();
      try {
        assert.deepEqual(data, expected(choice));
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
      return {uid: auth.currentUser?.uid,
        refresh: httpsCallable(functions, 'refreshFriendAvatarProjection')};
    }
    const rejectCode = (call, code) =>
      assert.rejects(call, (error) => error.code === 'functions/' + code);
    try {
      const childA = await actor('avatar-smoke-a');
      const childB = await actor('avatar-smoke-b');
      const stranger = await actor('avatar-smoke-stranger');
      const signedOut = await actor('avatar-smoke-signed-out', false);
      await admin(async (db) => {
        await setDoc(doc(db, a), {linkedAuthUid: childA.uid, linkedDevice: true,
          avatarSelection: original});
        await setDoc(doc(db, b), {linkedAuthUid: childB.uid, linkedDevice: true});
        for (const p of [a, b]) {
          await setDoc(doc(db, ref(p)), {conversationId: cid, friendshipId: cid});
        }
        await setDoc(doc(db, convo), {friendshipId: cid, status: 'active',
          participantChildIds: ['avatar-smoke-a', 'avatar-smoke-b'],
          participantParentIds: ['avatar-smoke-parent-a', 'avatar-smoke-parent-b'],
          blockedByChildIds: []});
      });
      await rejectCode(() => signedOut.refresh({conversationId: cid}), 'unauthenticated');
      await rejectCode(() => stranger.refresh({conversationId: cid}), 'permission-denied');
      await rejectCode(() => childA.refresh({conversationId: 'bad/path'}), 'permission-denied');
      assert.deepEqual((await childB.refresh({conversationId: cid})).data, {ok: true});
      assert.deepEqual(await read(), expected(original));
      t.diagnostic('PASS: callable authorization and initial avatar projection');
      await admin((db) => updateDoc(doc(db, a), {avatarSelection: latest}));
      await eventually(() => matches(latest), 'automatic avatar update');
      t.diagnostic('PASS: automatic avatar update');

      await admin((db) => updateDoc(doc(db, convo), {blockedByChildIds: ['avatar-smoke-b']}));
      await admin((db) => updateDoc(doc(db, a), {avatarSelection: finalChoice}));
      assert.deepEqual((await childA.refresh({conversationId: cid})).data, {ok: true});
      assert.deepEqual((await childB.refresh({conversationId: cid})).data, {ok: true});
      await delay(1500);
      assert.deepEqual(await read(), expected(latest));
      t.diagnostic('PASS: frozen avatar unchanged after both refresh calls');

      await admin((db) => updateDoc(doc(db, convo), {blockedByChildIds: []}));
      await eventually(() => matches(finalChoice), 'automatic unblocking refresh');
      t.diagnostic('PASS: automatic unblocking refresh');
      await admin((db) => deleteDoc(doc(db, ref(b))));
      await eventually(async () => (await read()) === undefined, 'membership revocation');
      await rejectCode(() => childA.refresh({conversationId: cid}), 'permission-denied');
      t.diagnostic('PASS: membership revocation');
    } finally {
      try {
        await admin(async (db) => {
          for (const p of [ref(a), ref(b), convo, a, b, view]) {
            await deleteDoc(doc(db, p));
          }
        });
      } finally {
        await Promise.all(apps.map((app) => deleteApp(app)));
        await env.cleanup();
      }
    }
  });
