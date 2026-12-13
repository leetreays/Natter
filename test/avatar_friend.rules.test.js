import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {after, before, beforeEach, test} from 'node:test';
import {assertFails, assertSucceeds, initializeTestEnvironment} from '@firebase/rules-unit-testing';
import {collection, doc, getDoc, getDocs, setDoc, updateDoc, deleteDoc} from 'firebase/firestore';

let env;
const cid = 'child-a_child-b';
const conversation = 'conversations/' + cid;
const view = conversation + '/avatar_views/current';
const a = 'parents/parent-a/children/child-a';
const b = 'parents/parent-b/children/child-b';
const ref = (path) => path + '/conversation_refs/' + cid;
const selection = {version: 1, character: 'brim', colourway: 'mint',
  expression: 'friendly', accessory: 'none'};
const payload = {version: 1, selections: {'child-a': selection, 'child-b': null}};
const as = (uid) => env.authenticatedContext(uid).firestore();
const admin = (fn) => env.withSecurityRulesDisabled((ctx) => fn(ctx.firestore()));

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'natter-avatar-rules-test',
    firestore: {rules: readFileSync('firestore.rules', 'utf8')},
  });
});
after(async () => { if (env) await env.cleanup(); });
beforeEach(async () => {
  await env.clearFirestore();
  await admin(async (db) => {
    await setDoc(doc(db, 'founder_test_access/approved'), {
      uids: ['auth-a', 'auth-b', 'stranger', 'parent-a', 'parent-b', 'new-auth-a'],
    });
    await setDoc(doc(db, a), {linkedAuthUid: 'auth-a', linkedDevice: true,
      avatarSelection: selection, accessCode: 'PRIVATE-A'});
    await setDoc(doc(db, b), {linkedAuthUid: 'auth-b', linkedDevice: true,
      accessCode: 'PRIVATE-B'});
    await setDoc(doc(db, conversation), {friendshipId: cid, status: 'active',
      participantChildIds: ['child-a', 'child-b'],
      participantParentIds: ['parent-a', 'parent-b'], blockedByChildIds: []});
    for (const path of [a, b]) {
      await setDoc(doc(db, ref(path)), {conversationId: cid, friendshipId: cid});
    }
    await setDoc(doc(db, view), payload);
  });
});

test('linked participants may get only their conversation avatar view', async () => {
  for (const uid of ['auth-a', 'auth-b']) {
    const db = as(uid);
    const snap = await assertSucceeds(getDoc(doc(db, view)));
    assert.deepEqual(snap.data(), payload);
    await assertFails(getDocs(collection(db, conversation + '/avatar_views')));
    await assertFails(setDoc(doc(db, view), payload));
    await assertFails(updateDoc(doc(db, view), {version: 2}));
    await assertFails(deleteDoc(doc(db, view)));
    await assertFails(setDoc(doc(db, conversation + '/avatar_views/other'), payload));
  }
  await assertFails(getDoc(doc(as('auth-b'), a)));
  await assertFails(getDoc(doc(as('auth-a'), b)));
});

test('unrelated, parent and anonymous sessions cannot get the friend view', async () => {
  for (const uid of ['stranger', 'parent-a', 'parent-b']) {
    await assertFails(getDoc(doc(as(uid), view)));
  }
  await assertFails(getDoc(doc(env.unauthenticatedContext().firestore(), view)));
});

test('valid temporary blocks keep the same read-only view for both linked children', async () => {
  for (const blockedByChildIds of [['child-a'], ['child-b'], ['child-a', 'child-b']]) {
    await admin((db) => updateDoc(doc(db, conversation), {blockedByChildIds}));
    for (const uid of ['auth-a', 'auth-b']) {
      const db = as(uid);
      const snap = await assertSucceeds(getDoc(doc(db, view)));
      assert.deepEqual(snap.data(), payload);
      await assertFails(updateDoc(doc(db, view), {version: 2}));
      await assertFails(deleteDoc(doc(db, view)));
    }
    await assertFails(getDoc(doc(as('stranger'), view)));
    await assertFails(getDoc(doc(as('parent-a'), view)));
    await assertFails(getDoc(doc(as('auth-b'), a)));
  }
  // Malformed block state is denied, not treated as a valid temporary pause.
  for (const blockedByChildIds of [['stranger'], ['child-a', 'child-a'], 'bad']) {
    await admin((db) => updateDoc(doc(db, conversation), {blockedByChildIds}));
    await assertFails(getDoc(doc(as('auth-a'), view)));
  }
  await admin((db) => updateDoc(doc(db, conversation), {blockedByChildIds: []}));
  await assertSucceeds(getDoc(doc(as('auth-a'), view)));
});

test('membership removal, mismatched references and inactive conversation revoke access even while frozen', async () => {
  await admin((db) => updateDoc(doc(db, conversation), {blockedByChildIds: ['child-a']}));
  await admin((db) => deleteDoc(doc(db, ref(b))));
  await assertFails(getDoc(doc(as('auth-a'), view)));
  await assertFails(getDoc(doc(as('auth-b'), view)));
  await admin((db) => setDoc(doc(db, ref(b)), {conversationId: cid, friendshipId: 'wrong'}));
  await assertFails(getDoc(doc(as('auth-a'), view)));
  await admin((db) => setDoc(doc(db, ref(b)), {conversationId: cid, friendshipId: cid}));
  await admin((db) => updateDoc(doc(db, conversation), {status: 'removed'}));
  await assertFails(getDoc(doc(as('auth-a'), view)));
});

test('old linked device loses access, replacement device can read frozen view', async () => {
  await admin((db) => updateDoc(doc(db, conversation), {blockedByChildIds: ['child-b']}));
  await admin((db) => updateDoc(doc(db, a), {linkedAuthUid: 'new-auth-a'}));
  await assertFails(getDoc(doc(as('auth-a'), view)));
  await assertSucceeds(getDoc(doc(as('new-auth-a'), view)));
  await admin((db) => deleteDoc(doc(db, b)));
  await assertFails(getDoc(doc(as('new-auth-a'), view)));
});
