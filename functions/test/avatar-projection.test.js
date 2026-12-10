'use strict';
const assert = require('node:assert/strict');
const {test, after} = require('node:test');
const {initializeApp, deleteApp} = require('firebase-admin/app');
const {getFirestore} = require('firebase-admin/firestore');
const {safeSelection, participantMapping, syncFriendAvatarProjection,
  AvatarProjectionDenied} = require('../avatar-projection');

const selection = {version: 1, character: 'miri', colourway: 'lilac',
  expression: 'cheeky', accessory: 'scarf'};
const cid = 'child-a_child-b';
const conversation = {friendshipId: cid, status: 'active',
  participantChildIds: ['child-a', 'child-b'],
  participantParentIds: ['parent-a', 'parent-b'], blockedByChildIds: []};
test('selection sanitizer publishes exactly the approved scalar fields', () => {
  assert.deepEqual(safeSelection(selection), selection);
  for (const bad of [null, 'owl', [], {...selection, accessCode: 'secret'},
    {...selection, version: 2}, {...selection, character: ['miri']},
    {...selection, character: 'constructor'}, {...selection, colourway: 'mint'},
    {...selection, expression: 'unknown'}, {...selection, accessory: 'unknown'}]) {
    assert.equal(safeSelection(bad), null);
  }
});
test('only active, unblocked canonical two-child conversations qualify', () => {
  assert.deepEqual(participantMapping(conversation, cid), [
    {childId: 'child-a', parentId: 'parent-a'},
    {childId: 'child-b', parentId: 'parent-b'},
  ]);
  for (const bad of [null, {...conversation, status: 'removed'},
    {...conversation, friendshipId: 'wrong'},
    {...conversation, blockedByChildIds: ['child-b']},
    {...conversation, blockedByChildIds: 'wrong'},
    {...conversation, participantChildIds: ['child-a', 'child-a']},
    {...conversation, participantParentIds: ['parent-a']},
    {...conversation, participantChildIds: ['child/a', 'child-b']}]) {
    assert.equal(participantMapping(bad, cid), null);
  }
});

const enabled = Boolean(process.env.FIRESTORE_EMULATOR_HOST);
const app = enabled ? initializeApp({projectId: 'demo-natter-avatar'}, 'avatar-projection-test') : null;
const db = enabled ? getFirestore(app) : null;
after(async () => { if (app) await deleteApp(app); });

test('server projection bootstrap, edit, revocation and relink', {skip: !enabled}, async () => {
  const convo = db.doc('conversations/' + cid);
  const view = convo.collection('avatar_views').doc('current');
  const a = db.doc('parents/parent-a/children/child-a');
  const b = db.doc('parents/parent-b/children/child-b');
  const ar = a.collection('conversation_refs').doc(cid);
  const br = b.collection('conversation_refs').doc(cid);
  await Promise.all([
    convo.set(conversation), view.delete(),
    a.set({linkedAuthUid: 'auth-a', avatarSelection: selection, accessCode: 'secret-a'}),
    b.set({linkedAuthUid: 'auth-b', accessCode: 'secret-b'}),
    ar.set({conversationId: cid, friendshipId: cid}),
    br.set({conversationId: cid, friendshipId: cid}),
  ]);
  for (const uid of ['stranger', 'parent-a']) {
    await assert.rejects(syncFriendAvatarProjection(db, cid, {viewerUid: uid}),
        AvatarProjectionDenied);
  }
  assert.equal((await view.get()).exists, false);
  await syncFriendAvatarProjection(db, cid, {viewerUid: 'auth-b'});
  assert.deepEqual((await view.get()).data(), {
    version: 1, selections: {'child-a': selection, 'child-b': null},
  });
  const changed = {...selection, accessory: 'satchel'};
  await a.update({avatarSelection: changed});
  await syncFriendAvatarProjection(db, cid);
  assert.deepEqual((await view.get()).data().selections['child-a'], changed);
  await a.update({avatarSelection: {...changed, privateData: 'never publish'}});
  await syncFriendAvatarProjection(db, cid);
  assert.equal((await view.get()).data().selections['child-a'], null);
  await a.update({avatarSelection: changed, linkedAuthUid: 'new-auth-a'});
  await assert.rejects(syncFriendAvatarProjection(db, cid, {viewerUid: 'auth-a'}),
      AvatarProjectionDenied);
  await syncFriendAvatarProjection(db, cid, {viewerUid: 'new-auth-a'});
  await convo.update({blockedByChildIds: ['child-b']});
  await assert.rejects(syncFriendAvatarProjection(db, cid, {viewerUid: 'auth-b'}),
      AvatarProjectionDenied);
  await syncFriendAvatarProjection(db, cid);
  assert.equal((await view.get()).exists, false);
  await convo.update({blockedByChildIds: []});
  await syncFriendAvatarProjection(db, cid);
  assert.equal((await view.get()).exists, true);
  await br.delete();
  await syncFriendAvatarProjection(db, cid);
  assert.equal((await view.get()).exists, false);
  await assert.rejects(syncFriendAvatarProjection(db, cid, {viewerUid: 'auth-a'}),
      AvatarProjectionDenied);
});
