import assert from 'node:assert/strict';
import {after, before, beforeEach, test} from 'node:test';
import {readFileSync} from 'node:fs';
import {assertFails, assertSucceeds, initializeTestEnvironment} from '@firebase/rules-unit-testing';
import {arrayRemove, arrayUnion, collection, deleteDoc, deleteField, doc, getDoc, getDocs,
  orderBy, query, runTransaction, serverTimestamp, setDoc, updateDoc, where, writeBatch,
} from 'firebase/firestore';
import {isolatedFirestore} from './isolated-firestore.js';

const projectId = 'demo-natter-relationship';
const firestore = isolatedFirestore(projectId);
const id = 'a_b';
const c = 'conversations/' + id;
const f = 'friendships/' + id;
const history = f + '/friendship_moments';
const events = c + '/meaningful_moments';
const a = 'parents/pa/children/a';
const b = 'parents/pb/children/b';
const ref = (path) => path + '/conversation_refs/' + id;
const children = ['b', 'a'];
const parents = ['pb', 'pa'];
const names = ['Bee', 'Aye'];
const type = 'friendship_begun';
const event = (extra = {}) => ({type, title: 'A new friendship', description: 'First conversation',
  importance: 10, category: 'friendship', journeyStage: 0, celebrate: true, showToParent: true,
  icon: 'sprout', colour: 'green', conversationId: id, friendshipId: id,
  participantChildIds: children, participantNames: names, createdAt: serverTimestamp(), ...extra});
const mirror = () => ({friendshipHealth: 25, friendshipStage: 'growing',
  lastFriendshipStage: 'seedling', lastFriendshipHealthReason: 'calm_message',
  lastFriendshipHealthAt: serverTimestamp(), lastStageChangedAt: serverTimestamp()});
let env;
const as = (uid, provider = 'anonymous') => env.authenticatedContext(uid, {
  firebase: {sign_in_provider: provider},
}).firestore();
const admin = (fn) => env.withSecurityRulesDisabled((ctx) => fn(ctx.firestore()));
const timeline = (db) => getDocs(query(collection(db, history), orderBy('createdAt', 'desc')));

before(async () => {
  env = await initializeTestEnvironment({projectId, firestore: {...firestore,
    rules: readFileSync('firestore.rules', 'utf8')}});
});
after(async () => { if (env) await env.cleanup(); });
beforeEach(async () => {
  await env.clearFirestore();
  await admin(async (db) => {
    const batch = writeBatch(db);
    for (const [path, uid, parentId] of [[a, 'aa', 'pa'], [b, 'bb', 'pb'],
      ['parents/pa/children/s', 'sibling', 'pa'], ['parents/pc/children/z', 'other', 'pc']]) {
      batch.set(doc(db, path), {parentId, linkedDevice: true, linkedAuthUid: uid});
    }
    for (const path of [a, b]) {
      batch.set(doc(db, ref(path)), {friendshipId: id, conversationId: id});
    }
    batch.set(doc(db, c), {participantChildIds: children, participantParentIds: parents,
      participantNames: names, friendshipId: id, status: 'active', blockedByChildIds: []});
    batch.set(doc(db, f), {childIds: children, parentIds: parents, status: 'active',
      createdAt: serverTimestamp(), blockedByChildIds: [], blockedAtByChildId: {}, friendshipStage: 'seedling'});
    batch.set(doc(db, history, 'seed'), {type: 'friendship_started', createdAt: serverTimestamp()});
    await batch.commit();
  });
});

for (const uid of ['aa', 'bb']) {
  test(uid + ' reads ordered history and missing moments, not raw records or global lists', async () => {
    const db = as(uid);
    assert.equal((await assertSucceeds(timeline(db))).size, 1);
    for (const path of [history, events]) {
      assert.equal((await assertSucceeds(getDoc(doc(db, path, type)))).exists(), false);
    }
    await assertFails(getDoc(doc(db, f)));
    await assertFails(getDocs(collection(db, events)));
    await assertFails(getDocs(query(collection(db, 'friendships'), where('childIds', 'array-contains', 'a'))));
  });
}

for (const uid of ['pa', 'pb', 'sibling', 'other', 'pc', 'unlinked', null]) {
  test('private reads and transitional writes denied for ' + (uid || 'signed out'), async () => {
    const db = uid ? as(uid, uid.startsWith('p') ? 'password' : 'anonymous') :
      env.unauthenticatedContext().firestore();
    await assertFails(getDoc(doc(db, f)));
    await assertFails(timeline(db));
    await assertFails(getDocs(query(collection(db, history), where('showToParent', '==', true))));
    await assertFails(updateDoc(doc(db, f), mirror()));
    for (const path of [history, events]) {
      await assertFails(getDoc(doc(db, path, 'seed')));
      await assertFails(setDoc(doc(db, path, type), event()));
    }
  });
}

test('self block and unblock mirrors preserve the other child and frozen history', async () => {
  for (const [uid, child] of [['aa', 'a'], ['bb', 'b']]) {
    const db = as(uid);
    await assertSucceeds(updateDoc(doc(db, c), {blockedByChildIds: arrayUnion(child)}));
    await assertSucceeds(updateDoc(doc(db, f), {blockedByChildIds: arrayUnion(child),
      ['blockedAtByChildId.' + child]: serverTimestamp()}));
    await assertSucceeds(timeline(db));
  }
  const db = as('aa');
  await assertFails(updateDoc(doc(db, f), {blockedByChildIds: [], 'blockedAtByChildId.b': deleteField()}));
  await assertFails(updateDoc(doc(db, f), {'blockedAtByChildId.b': serverTimestamp()}));
  await assertSucceeds(updateDoc(doc(db, c), {blockedByChildIds: arrayRemove('a')}));
  await assertSucceeds(updateDoc(doc(db, f), {blockedByChildIds: arrayRemove('a'),
    'blockedAtByChildId.a': deleteField()}));
  await assertSucceeds(timeline(db));
});

test('Flutter transaction records both stage milestones and separate mirror', async () => {
  const db = as('bb');
  const growth = 'friendship_growing';
  const notice = {stage: 'growing', previousStage: 'seedling', version: 1,
    reachedAt: serverTimestamp(), acknowledgedByChildIds: []};
  await assertSucceeds(runTransaction(db, async (tx) => {
    await tx.get(doc(db, c));
    for (const path of [events, history]) await tx.get(doc(db, path, growth));
    tx.set(doc(db, c), {...mirror(), friendshipMoment: notice,
      friendshipMomentHistoryRecordedVersion: 1}, {merge: true});
    for (const path of [events, history]) tx.set(doc(db, path, growth),
        event({type: growth, fromStage: 'seedling', toStage: 'growing'}));
  }));
  await assertSucceeds(setDoc(doc(db, f), mirror(), {merge: true}));
  await assertFails(updateDoc(doc(db, f), {...mirror(), friendshipHealth: 900}));
  await assertSucceeds(updateDoc(doc(db, c), {'friendshipMoment.acknowledgedByChildIds': arrayUnion('b')}));
});

test('ordinary dual collection batch works, no overwrites or extraneous fields', async () => {
  const db = as('aa');
  const batch = writeBatch(db);
  for (const path of [events, history]) batch.set(doc(db, path, type), event(), {merge: true});
  await assertSucceeds(batch.commit());
  for (const path of [events, history]) {
    await assertFails(updateDoc(doc(db, path, type), {title: 'changed'}));
    await assertFails(deleteDoc(doc(db, path, type)));
    await assertFails(setDoc(doc(db, path, 'unknown'), event({type: 'unknown'})));
    for (const extra of [{friendshipId: 'other'}, {participantChildIds: ['a', 's']},
      {showToParent: false}, {privateText: 'extra'}, {createdAt: new Date(0)}]) {
      await assertFails(setDoc(doc(db, path, 'consistent_kindness'),
          event({type: 'consistent_kindness', ...extra})));
    }
  }
});

test('linked child cannot replace identity, approval, record or arbitrary descendants', async () => {
  const db = as('aa');
  await assertFails(updateDoc(doc(db, f), {status: 'active'}));
  for (const patch of [{childIds: ['a', 's']}, {parentIds: ['pa', 'pa']},
    {status: 'approved'}, {children: {}}, {createdAt: deleteField()}, {extra: 1}]) {
    await assertFails(updateDoc(doc(db, f), patch));
  }
  await assertFails(deleteDoc(doc(db, f)));
  await assertFails(setDoc(doc(db, 'friendships/a_s'), {childIds: ['a', 's']}));
  await assertFails(setDoc(doc(db, f + '/unknown/x'), {value: 1}));
  await assertFails(getDoc(doc(db, f + '/unknown/x')));
});

test('device reset, stale link, wrong provider and relink', async () => {
  const db = as('aa');
  await assertFails(timeline(as('aa', 'password')));
  await admin((d) => updateDoc(doc(d, a), {linkedDevice: false}));
  await assertFails(timeline(db));
  await admin((d) => updateDoc(doc(d, a), {linkedDevice: true, linkedAuthUid: 'replacement'}));
  await assertFails(timeline(db));
  await assertFails(setDoc(doc(db, events, type), event()));
  await assertSucceeds(timeline(as('replacement')));
});

for (const [label, path, patch] of [
  ['own ref missing', ref(a), null], ['peer ref mismatched', ref(b), {friendshipId: 'other'}],
  ['missing peer', b, null], ['inactive', c, {status: 'closed'}],
  ['wrong parent order', c, {participantParentIds: ['pa', 'pb']}],
  ['forged friendship', f, {childIds: ['a', 's']}],
  ['invalid block', c, {blockedByChildIds: ['s']}],
  ['missing conversation', c, null],
]) {
  test('fail closed for ' + label, async () => {
    await admin((db) => patch ? updateDoc(doc(db, path), patch) : deleteDoc(doc(db, path)));
    const db = as('aa');
    await assertFails(timeline(db));
    await assertFails(getDoc(doc(db, events, type)));
    await assertFails(setDoc(doc(db, history, type), event()));
  });
}

test('two actual sibling participants share history, another sibling does not', async () => {
  await admin(async (db) => {
    const sibling = 'parents/pa/children/b';
    await setDoc(doc(db, sibling), {parentId: 'pa', linkedAuthUid: 'ab', linkedDevice: true});
    await setDoc(doc(db, ref(sibling)), {friendshipId: id, conversationId: id});
    await updateDoc(doc(db, c), {participantParentIds: ['pa', 'pa']});
    await updateDoc(doc(db, f), {parentIds: ['pa', 'pa']});
  });
  await assertSucceeds(timeline(as('aa')));
  await assertSucceeds(timeline(as('ab')));
  await assertFails(timeline(as('sibling')));
  await assertFails(timeline(as('bb')));
});

test('recording a missing stage mirror preserves original notice date', async () => {
  const reachedAt = new Date(5000);
  const growth = 'friendship_growing';
  const notice = {stage: 'growing', previousStage: 'seedling', reachedAt,
    acknowledgedByChildIds: ['b'], version: 1};
  await admin((db) => updateDoc(doc(db, c), {friendshipMoment: notice}));
  const db = as('aa');
  const data = event({type: growth, fromStage: 'seedling', toStage: 'growing'});
  await assertFails(setDoc(doc(db, history, growth), {...data, createdAt: new Date(1000)}));
  await assertSucceeds(setDoc(doc(db, history, growth), {...data, createdAt: reachedAt}));
  assert.equal((await getDoc(doc(db, history, growth))).get('createdAt').toMillis(), 5000);
});

test('ordinary transaction tolerates an already existing history record', async () => {
  const db = as('aa');
  const prior = new Date(1000);
  await admin((d) => setDoc(doc(d, history, type), event({createdAt: prior})));
  await assertSucceeds(runTransaction(db, async (tx) => {
    const original = doc(db, events, type);
    const copy = doc(db, history, type);
    if ((await tx.get(original)).exists) return;
    const existing = await tx.get(copy);
    tx.set(original, event());
    if (!existing.exists) tx.set(copy, event());
  }));
  assert.equal((await getDoc(doc(db, history, type))).get('createdAt').toMillis(), 1000);
});
