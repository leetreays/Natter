import assert from 'node:assert/strict';
import {after, before, beforeEach, test} from 'node:test';
import {initializeTestEnvironment} from '@firebase/rules-unit-testing';
import {initializeApp, deleteApp} from 'firebase/app';
import {getAuth, connectAuthEmulator, createUserWithEmailAndPassword, signInAnonymously} from 'firebase/auth';
import {getFunctions, connectFunctionsEmulator, httpsCallable} from 'firebase/functions';
import {doc, deleteDoc, setDoc, updateDoc, writeBatch} from 'firebase/firestore';
import {projectId, firestore} from './discovery-emulators.js';

let env, first, second, unrelated, loggedOut, child;
const apps = [];
const admin = (fn) => env.withSecurityRulesDisabled((ctx) => fn(ctx.firestore()));
const profile = (owner, id) => 'parents/' + owner.uid + '/children/' + id;
const id = 'a_b';
const journey = {friendshipId: id, childId: 'a'};
const conversation = 'conversations/' + id;
const friendship = 'friendships/' + id;
const history = friendship + '/friendship_moments/';
const denied = (request, code = 'permission-denied') =>
  assert.rejects(request, (e) => e.code === 'functions/' + code);

async function actor(name, role = 'parent') {
  const app = initializeApp({projectId, apiKey: 'demo-key'}, name);
  apps.push(app);
  const auth = getAuth(app);
  connectAuthEmulator(auth, 'http://127.0.0.1:9099', {disableWarnings: true});
  if (role === 'parent') {
    await createUserWithEmailAndPassword(auth, name + '@example.invalid', 'synthetic-only');
  } else if (role === 'child') await signInAnonymously(auth);
  const functions = getFunctions(app, 'europe-west2');
  connectFunctionsEmulator(functions, '127.0.0.1', 5001);
  return {uid: auth.currentUser?.uid,
    list: httpsCallable(functions, 'getParentFriendships'),
    detail: httpsCallable(functions, 'getParentFriendshipJourney')};
}

function seed(db, batch, other = 'b', owner = second) {
  const key = 'a_' + other;
  const pair = {participantParentIds: [owner.uid, first.uid], participantChildIds: [other, 'a']};
  batch.set(doc(db, profile(owner, other)), {parentId: owner.uid, linkedDevice: false});
  for (const path of [profile(first, 'a'), profile(owner, other)]) {
    batch.set(doc(db, path + '/conversation_refs/' + key), {
      friendshipId: key, conversationId: key, lastMessagePreview: 'private preview', unreadCount: 3,
    });
  }
  batch.set(doc(db, 'conversations/' + key), {friendshipId: key, ...pair,
    participantNames: ['Bee', 'Aye'], status: 'active', blockedByChildIds: ['a'],
    friendshipHealth: 99, lastMessage: 'private message'});
  batch.set(doc(db, 'friendships/' + key), {childIds: pair.participantChildIds,
    parentIds: pair.participantParentIds, status: 'active', children: {a: {name: 'forged', friendCode: 'private'}},
    friendshipStage: 'strong', friendshipHealth: 99, lastFriendshipHealthReason: 'private'});
}

before(async () => {
  env = await initializeTestEnvironment({projectId, firestore});
  first = await actor('relationship-first');
  second = await actor('relationship-second');
  unrelated = await actor('relationship-unrelated');
  loggedOut = await actor('relationship-visitor', 'visitor');
  child = await actor('relationship-child', 'child');
});
after(async () => {
  await Promise.all(apps.map(deleteApp));
  if (env) await env.cleanup();
});
beforeEach(async () => {
  await env.clearFirestore();
  await admin(async (db) => {
    const batch = writeBatch(db);
    batch.set(doc(db, profile(first, 'a')), {parentId: first.uid, linkedAuthUid: child.uid, linkedDevice: true});
    batch.set(doc(db, profile(first, 's')), {parentId: first.uid});
    seed(db, batch);
    for (const [key, type, show, date] of [
      ['seed', 'friendship_started', false, 1],
      ['legacy', 'friendship_begun', true, 2],
      ['hidden', 'one_month_together', false, 3],
      ['unknown', 'raw_message', true, 4],
      ['first_repair_moment', 'first_repair_moment', true, 5],
    ]) {
      batch.set(doc(db, history + key), {type, showToParent: show, createdAt: new Date(date * 1000),
        description: 'private', title: 'private', icon: 'private', text: 'private'});
    }
    await batch.commit();
  });
});

for (const side of ['a', 'b']) {
  test('exact safe response for endpoint ' + side + ' including temporary block and offline peer', async () => {
    const actor = side === 'a' ? first : second;
    const args = {childId: side};
    assert.deepEqual((await actor.list(args)).data, {items: [{friendshipId: id,
      friendName: side === 'a' ? 'Bee' : 'Aye', stage: 'strong'}], next: null});
    assert.deepEqual((await actor.detail({...args, friendshipId: id})).data, {
      names: ['Bee', 'Aye'], stage: 'strong', moments: [
        {type: 'first_repair_moment', dateMs: 5000}, {type: 'friendship_begun', dateMs: 2000},
      ],
    });
  });
}

test('each callable rejects strangers, forged ownership, signed-out and anonymous sessions', async () => {
  for (const actor of [child, unrelated, second, loggedOut]) {
    const code = actor === loggedOut ? 'unauthenticated' : 'permission-denied';
    await denied(actor.list({childId: 'a', parentId: first.uid}), code);
    await denied(actor.detail({...journey, parentId: first.uid}), code);
  }
  await denied(first.detail({...journey, childId: 's'}));
  await denied(first.detail({...journey, friendshipId: 'a_x'}));
  await denied(first.detail({...journey, friendshipId: 'a_b/other/x'}));
  await denied(first.list({childId: 'a/sub/doc'}));
  await denied(first.list({childId: 'a', after: 'invalid/path'}));
  assert.deepEqual((await first.list({childId: 's'})).data, {items: [], next: null});
});

test('same parent, two distinct approved siblings', async () => {
  await admin(async (db) => {
    const batch = writeBatch(db);
    seed(db, batch, 's', first);
    await batch.commit();
  });
  assert.equal((await first.list({childId: 's'})).data.items.length, 1);
  assert.equal((await first.detail({childId: 's', friendshipId: 'a_s'})).data.stage, 'strong');
});

test('multiple pages cover all relationships once, including final short page', async () => {
  await admin(async (db) => {
    const batch = writeBatch(db);
    for (let i = 0; i < 13; i++) seed(db, batch, 'x' + i);
    await batch.commit();
  });
  const result = (await first.list({childId: 'a'})).data;
  assert.equal(result.items.length, 12);
  assert.equal(result.next, result.items.at(-1).friendshipId);
  const last = (await first.list({childId: 'a', after: result.next})).data;
  assert.equal(last.next, null);
  assert.equal(new Set([...result.items, ...last.items].map((row) => row.friendshipId)).size, 14);
});

test('overflow fails explicitly instead of returning partial history', async () => {
  await admin(async (db) => {
    const batch = writeBatch(db);
    for (let i = 0; i < 101; i++) batch.set(doc(db, history + 'm' + i),
        {showToParent: true, type: 'friendship_begun', createdAt: new Date(2000)});
    await batch.commit();
  });
  await denied(first.detail(journey), 'resource-exhausted');
});

test('contradictory historical identity is unavailable', async () => {
  await admin((db) => updateDoc(doc(db, history + 'legacy'), {conversationId: 'a_wrong'}));
  await denied(first.detail(journey));
});

for (const [label, path, change] of [
  ['own reference missing', () => profile(first, 'a') + '/conversation_refs/' + id],
  ['peer reference mismatch', () => profile(second, 'b') + '/conversation_refs/' + id, {conversationId: 'wrong'}],
  ['missing peer', () => profile(second, 'b')],
  ['missing selected child', () => profile(first, 'a')],
  ['missing conversation', () => conversation],
  ['inactive conversation', () => conversation, {status: 'inactive'}],
  ['invalid block state', () => conversation, {blockedByChildIds: ['s']}],
  ['misaligned parent mapping', () => conversation, {participantParentIds: ['x', 'y']}],
  ['mismatched friendship', () => friendship, {childIds: ['a', 's']}],
  ['unknown stage', () => friendship, {friendshipStage: 'private'}],
]) {
  test('both endpoints reject ' + label, async () => {
    await admin((db) => change ? updateDoc(doc(db, path()), change) : deleteDoc(doc(db, path())));
    await denied(first.list({childId: 'a'}));
    await denied(first.detail(journey));
  });
}
