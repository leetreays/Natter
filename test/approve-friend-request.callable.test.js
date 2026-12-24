import assert from 'node:assert/strict';
import {after, before, beforeEach, describe, test} from 'node:test';

import {initializeTestEnvironment} from '@firebase/rules-unit-testing';
import {deleteApp, initializeApp} from 'firebase/app';
import {
  connectAuthEmulator,
  createUserWithEmailAndPassword,
  getAuth,
  signInAnonymously,
} from 'firebase/auth';
import {
  connectFunctionsEmulator,
  getFunctions,
  httpsCallable,
} from 'firebase/functions';
import {collection, deleteDoc, doc, getDoc, getDocs, setDoc} from 'firebase/firestore';

import {projectId, firestore} from './discovery-emulators.js';
const requestId = 'child-a_child-b';

let testEnvironment;
const apps = [];
const actors = {};

async function createActor(name, {authenticated = true, child = false} = {}) {
  const app = initializeApp({projectId, apiKey: 'demo-api-key'}, name);
  apps.push(app);

  if (authenticated) {
    const auth = getAuth(app);
    connectAuthEmulator(auth, 'http://127.0.0.1:9099', {
      disableWarnings: true,
    });
    if (child) {
      await signInAnonymously(auth);
    } else {
      await createUserWithEmailAndPassword(auth, name + '@example.invalid', 'synthetic-only');
    }
  }

  const functions = getFunctions(app, 'europe-west2');
  connectFunctionsEmulator(functions, '127.0.0.1', 5001);
  return {
    uid: authenticated ? getAuth(app).currentUser.uid : null,
    block: httpsCallable(functions, 'blockFriendRequest'),
    approve: httpsCallable(functions, 'approveFriendRequest'),
  };
}

const profile = (actor, child) => `parents/${actor.uid}/children/${child}`;
const sender = () => profile(actors.requester, 'child-a');
const receiver = () => profile(actors.recipient, 'child-b');
const put = (path, fields) => testEnvironment.withSecurityRulesDisabled(
    (ctx) => setDoc(doc(ctx.firestore(), path), fields));
const remove = (path) => testEnvironment.withSecurityRulesDisabled(
    (ctx) => deleteDoc(doc(ctx.firestore(), path)));
async function read(path) {
  let result;
  await testEnvironment.withSecurityRulesDisabled(async (ctx) => {
    result = (await getDoc(doc(ctx.firestore(), path))).data();
  });
  return result;
}

async function seedRequest(overrides = {}) {
  await testEnvironment.withSecurityRulesDisabled(async (context) => {
    await setDoc(doc(context.firestore(), `friend_requests/${requestId}`), {
      status: 'pending',
      requesterParentId: actors.requester.uid,
      requesterChildId: 'child-a',
      requesterChildName: 'Child A',
      requesterFriendCode: 'FRIEND-A',
      recipientParentId: actors.recipient.uid,
      recipientChildId: 'child-b',
      recipientChildName: 'Child B',
      recipientFriendCode: 'FRIEND-B',
      participantChildIds: ['child-a', 'child-b'],
      participantParentIds: [actors.requester.uid, actors.recipient.uid],
      ...overrides,
    });
  });
}

async function approvalArtifacts() {
  let artifacts;

  await testEnvironment.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    const [
      request,
      friendship,
      conversation,
      requesterRef,
      recipientRef,
      friendshipMoments,
    ] =
      await Promise.all([
        getDoc(doc(db, `friend_requests/${requestId}`)),
        getDoc(doc(db, `friendships/${requestId}`)),
        getDoc(doc(db, `conversations/${requestId}`)),
        getDoc(doc(
          db,
          `parents/${actors.requester.uid}/children/child-a/` +
            `conversation_refs/${requestId}`,
        )),
        getDoc(doc(
          db,
          `parents/${actors.recipient.uid}/children/child-b/` +
            `conversation_refs/${requestId}`,
        )),
        getDocs(collection(
          db,
          `friendships/${requestId}/friendship_moments`,
        )),
      ]);

    artifacts = {
      request,
      friendship,
      conversation,
      requesterRef,
      recipientRef,
      friendshipMoments,
    };
  });

  return artifacts;
}

async function expectCallableError(call, code) {
  await assert.rejects(call, (error) => error.code === `functions/${code}`);
}

async function assertNoApprovalSideEffects() {
  const artifacts = await approvalArtifacts();
  assert.equal(artifacts.request.data().status, 'pending');
  assert.equal(artifacts.friendship.exists(), false);
  assert.equal(artifacts.conversation.exists(), false);
  assert.equal(artifacts.requesterRef.exists(), false);
  assert.equal(artifacts.recipientRef.exists(), false);
  assert.equal(artifacts.friendshipMoments.size, 0);
}

before(async () => {
  testEnvironment = await initializeTestEnvironment({projectId, firestore});
  actors.requester = await createActor('requester-parent');
  actors.recipient = await createActor('recipient-parent');
  actors.unrelated = await createActor('unrelated-parent');
  actors.child = await createActor('anonymous-child', {child: true});
  actors.unauthenticated = await createActor('unauthenticated', {
    authenticated: false,
  });
});

beforeEach(async () => {
  await testEnvironment.clearFirestore();
  await put(sender(), {parentId: actors.requester.uid, role: 'child', name: ' Sam '});
  await put(receiver(), {parentId: actors.recipient.uid, name: 'Alex', linkedDevice: false});
  await seedRequest();
});

after(async () => {
  await Promise.all(apps.map((app) => deleteApp(app)));
  await testEnvironment.cleanup();
});

describe('approveFriendRequest callable authorization', () => {
  test('the intended recipient parent can approve a pending request', async () => {
    const result = await actors.recipient.approve({requestId});
    assert.equal(result.data.friendshipId, requestId);
    assert.equal(result.data.conversationId, requestId);

    const artifacts = await approvalArtifacts();
    assert.equal(artifacts.request.data().status, 'approved');
    assert.equal(
      artifacts.request.data().respondedByParentId,
      actors.recipient.uid,
    );
    assert.equal(artifacts.friendship.exists(), true);
    assert.equal(artifacts.conversation.exists(), true);
    assert.equal(artifacts.requesterRef.exists(), true);
    assert.equal(artifacts.recipientRef.exists(), true);
    assert.equal(artifacts.friendshipMoments.size, 1);
  });

  test('the requester parent cannot approve the request', async () => {
    await expectCallableError(
      () => actors.requester.approve({requestId}),
      'permission-denied',
    );
    await assertNoApprovalSideEffects();
  });

  test('an unrelated parent cannot approve the request', async () => {
    await expectCallableError(
      () => actors.unrelated.approve({requestId}),
      'permission-denied',
    );
    await assertNoApprovalSideEffects();
  });

  test('an anonymous child cannot approve the request', async () => {
    await expectCallableError(
      () => actors.child.approve({requestId}),
      'permission-denied',
    );
    await assertNoApprovalSideEffects();
  });

  test('an unauthenticated caller cannot approve the request', async () => {
    await expectCallableError(
      () => actors.unauthenticated.approve({requestId}),
      'unauthenticated',
    );
    await assertNoApprovalSideEffects();
  });

  test('missing recipient parent identity fails closed', async () => {
    await seedRequest({recipientParentId: null});
    await expectCallableError(
      () => actors.recipient.approve({requestId}),
      'permission-denied',
    );
    await assertNoApprovalSideEffects();
  });

  test('an approved request cannot be approved again', async () => {
    await actors.recipient.approve({requestId});
    await expectCallableError(
      () => actors.recipient.approve({requestId}),
      'failed-precondition',
    );
  });

  test('only one concurrent approval can commit', async () => {
    const results = await Promise.allSettled([
      actors.recipient.approve({requestId}),
      actors.recipient.approve({requestId}),
    ]);

    const successful = results.filter((result) =>
      result.status === 'fulfilled',
    );
    const failed = results.filter((result) => result.status === 'rejected');

    assert.equal(successful.length, 1);
    assert.equal(failed.length, 1);
    assert.equal(failed[0].reason.code, 'functions/failed-precondition');

    const artifacts = await approvalArtifacts();
    assert.equal(artifacts.request.data().status, 'approved');
    assert.equal(artifacts.friendship.exists(), true);
    assert.equal(artifacts.conversation.exists(), true);
    assert.equal(artifacts.requesterRef.exists(), true);
    assert.equal(artifacts.recipientRef.exists(), true);
    assert.equal(artifacts.friendshipMoments.size, 1);
  });
});

const requestPath = 'friend_requests/' + requestId;
const reverseId = 'child-b_child-a';
const approve = () => actors.recipient.approve({requestId});
const decline = () => actors.recipient.block({requestId});

test('off-device recipient and legacy request use current profile names and no codes', async () => {
  await put(requestPath, {
    status: 'pending',
    requesterParentId: actors.requester.uid, requesterChildId: 'child-a',
    recipientParentId: actors.recipient.uid, recipientChildId: 'child-b',
    requesterChildName: 'Stale', recipientFriendCode: 'OLD-1234',
  });
  await approve();
  const row = await approvalArtifacts();
  const friendship = row.friendship.data();
  assert.deepEqual(row.conversation.data().participantNames, ['Sam', 'Alex']);
  assert.equal(friendship.children['child-a'].name, 'Sam');
  assert.equal(friendship.children['child-b'].name, 'Alex');
  assert.equal(friendship.children['child-b'].friendCode, '');
  assert.deepEqual(friendship.blockedByChildIds, []);
  assert.equal(friendship.friendshipStage, 'seedling');
  const seed = row.friendshipMoments.docs[0].data();
  assert.equal(seed.type, 'friendship_started');
  assert.deepEqual(seed.createdAt, friendship.createdAt);
  for (const ref of [row.requesterRef, row.recipientRef]) {
    assert.equal(ref.data().friendshipId, requestId);
    assert.equal(ref.data().conversationId, requestId);
  }
});

test('siblings with the same name can be approved in reverse lexical order', async () => {
  const parent = actors.recipient;
  await put(profile(parent, 'child-a'), {parentId: parent.uid, name: 'Alex'});
  await seedRequest({
    requesterParentId: parent.uid, requesterChildId: 'child-b', recipientChildId: 'child-a',
    participantChildIds: ['child-b', 'child-a'], participantParentIds: [parent.uid, parent.uid],
  });
  await approve();
  const row = await approvalArtifacts();
  assert.deepEqual(row.conversation.data().participantChildIds, ['child-b', 'child-a']);
  assert.deepEqual(row.conversation.data().participantParentIds, [parent.uid, parent.uid]);
  assert.deepEqual(row.conversation.data().participantNames, ['Alex', 'Alex']);
  assert.deepEqual(row.friendship.data().childIds, ['child-b', 'child-a']);
  assert.equal(row.requesterRef.exists(), false);
  assert.equal(row.recipientRef.exists(), true);
  assert.equal((await read(profile(parent, 'child-a') + '/conversation_refs/' + requestId))
      .conversationId, requestId);
});

for (const action of ['approve', 'block']) {
  test(action + ' hides request existence and status from non-recipients', async () => {
    const hidden = (call) => assert.rejects(call, (error) => {
      assert.equal(error.code, 'functions/permission-denied');
      assert.equal(error.message, 'Request unavailable.');
      assert.equal(error.details, undefined);
      return true;
    });
    for (const actor of [actors.unrelated, actors.requester, actors.child]) {
      await hidden(actor[action]({requestId}));
      await hidden(actor[action]({requestId: 'absent_id'}));
    }
    for (const status of ['approved', 'blocked']) {
      await seedRequest({status});
      await hidden(actors.unrelated[action]({requestId}));
      await hidden(actors.requester[action]({requestId}));
    }
    await expectCallableError(() => actors.unauthenticated[action]({requestId}), 'unauthenticated');
    await put(profile(actors.child, 'child-b'), {parentId: actors.child.uid, name: 'Alex'});
    await seedRequest({recipientParentId: actors.child.uid,
      participantParentIds: [actors.requester.uid, actors.child.uid]});
    await hidden(actors.child[action]({requestId}));
    await assertNoApprovalSideEffects();
  });

  test(action + ' requires the exact current receiving profile before reporting status', async () => {
    await remove(receiver());
    await expectCallableError(() => actors.recipient[action]({requestId}), 'permission-denied');
    await assertNoApprovalSideEffects();
    await put(receiver(), {parentId: actors.unrelated.uid, name: 'Alex'});
    await seedRequest({status: 'approved'});
    await expectCallableError(() => actors.recipient[action]({requestId}), 'permission-denied');
  });

  test(action + ' rejects malformed paths and identifiers without coercion', async () => {
    for (const bad of ['', ' ' + requestId, [requestId], 10, 'a/b/c', 'x'.repeat(258)]) {
      await expectCallableError(() => actors.recipient[action]({requestId: bad}), 'invalid-argument');
    }
    await seedRequest({recipientChildId: 'x/y/z'});
    await expectCallableError(() => actors.recipient[action]({requestId}), 'permission-denied');
    await assertNoApprovalSideEffects();
  });
}

test('inconsistent scalar or positional identities cannot be approved', async () => {
  for (const override of [
    {requesterChildId: 'child-b'}, {requesterChildId: 'another'},
    {requesterChildId: 'child-a '}, {requesterParentId: 'a/b/c'},
    {requesterParentId: null}, {participantChildIds: ['child-b', 'child-a']},
    {participantChildIds: null}, {participantParentIds: [actors.recipient.uid]},
    {participantParentIds: [actors.recipient.uid, actors.requester.uid]},
  ]) {
    await seedRequest(override);
    await expectCallableError(approve, 'failed-precondition');
    await assertNoApprovalSideEffects();
  }
  const wrongId = 'child-a_child-c';
  await put('friend_requests/' + wrongId, await read(requestPath));
  await expectCallableError(() => actors.recipient.approve({requestId: wrongId}), 'failed-precondition');
  await assertNoApprovalSideEffects();
});

test('ineligible requester or invalid name fails approval but the recipient can decline', async () => {
  for (const fields of [
    {parentId: actors.unrelated.uid, name: 'Sam'},
    {parentId: actors.requester.uid, childId: 'child-b', name: 'Sam'},
    {parentId: actors.requester.uid, role: 'parent', name: 'Sam'},
    {parentId: actors.requester.uid, name: '  '},
    {parentId: actors.requester.uid, name: 'x'.repeat(257)},
  ]) {
    await put(sender(), fields);
    await expectCallableError(approve, 'failed-precondition');
    await assertNoApprovalSideEffects();
  }
  await remove(sender());
  await expectCallableError(approve, 'failed-precondition');
  await assertNoApprovalSideEffects();
  assert.deepEqual((await decline()).data, {ok: true});
  assert.equal((await read(requestPath)).status, 'blocked');
});

test('neither decision replaces a prior response on a contradictory pending record', async () => {
  await seedRequest({respondedByParentId: actors.recipient.uid});
  const before = await read(requestPath);
  for (const call of [approve, decline]) await expectCallableError(call, 'failed-precondition');
  assert.deepEqual(await read(requestPath), before);
  await assertNoApprovalSideEffects();
});

const conflicts = {
  friendship: () => 'friendships/' + requestId,
  conversation: () => 'conversations/' + requestId,
  'sender reference': () => sender() + '/conversation_refs/' + requestId,
  'recipient reference': () => receiver() + '/conversation_refs/' + requestId,
  'reverse request': () => 'friend_requests/' + reverseId,
  'reverse friendship': () => 'friendships/' + reverseId,
  'reverse reference': () => receiver() + '/conversation_refs/' + reverseId,
  'reverse history': () => 'conversations/' + reverseId + '/messages/old',
  'orphan seed': () => 'friendships/' + requestId + '/friendship_moments/auto-id',
  'legacy conversation': () => 'conversations/legacy',
  'legacy friendship': () => 'friendships/legacy',
};
for (const name of ['messages', 'meaningful_moments', 'avatar_views', 'typing', 'read_state']) {
  conflicts['orphan ' + name] = () => 'conversations/' + requestId + '/' + name + '/old';
}

for (const [label, path] of Object.entries(conflicts)) {
  test(label + ' prevents approval and is untouched by declining', async () => {
    const evidence = {blockedByChildIds: ['child-b'], marker: 'preserve'};
    if (label === 'legacy conversation') evidence.participantChildIds = ['child-b', 'child-a'];
    if (label === 'legacy friendship') evidence.childIds = ['child-a', 'child-b'];
    await put(path(), evidence);
    const original = await read(requestPath);
    await expectCallableError(approve, 'failed-precondition');
    assert.deepEqual(await read(requestPath), original);
    assert.deepEqual(await read(path()), evidence);
    await decline();
    assert.deepEqual(await read(path()), evidence);
    const row = await approvalArtifacts();
    assert.equal(row.request.data().status, 'blocked');
    for (const snap of [row.conversation, row.friendship, row.requesterRef, row.recipientRef]) {
      assert.equal(snap.exists(), snap.ref.path === path());
    }
    assert.equal(row.friendshipMoments.size, label === 'orphan seed' ? 1 : 0);
  });
}

test('a late request decision never resets an active relationship or its history', async () => {
  await approve();
  const original = await approvalArtifacts();
  await expectCallableError(decline, 'failed-precondition');
  assert.deepEqual(await read(requestPath), original.request.data());
  await seedRequest();
  await expectCallableError(approve, 'failed-precondition');
  await decline();
  const after = await approvalArtifacts();
  for (const key of ['friendship', 'conversation', 'requesterRef', 'recipientRef']) {
    assert.deepEqual(after[key].data(), original[key].data());
  }
  assert.equal(after.friendshipMoments.size, 1);
  assert.equal(after.friendshipMoments.docs[0].id, original.friendshipMoments.docs[0].id);
});

for (const calls of [[decline, decline], [approve, decline], [decline, approve]]) {
  test('first committed decision wins for ' + calls.map((fn) => fn.name).join(' vs '), async () => {
    const results = await Promise.allSettled(calls.map((call) => call()));
    const winners = results.filter((r) => r.status === 'fulfilled');
    const losers = results.filter((r) => r.status === 'rejected');
    assert.equal(winners.length, 1);
    assert.equal(losers.length, 1);
    assert.equal(losers[0].reason.code, 'functions/failed-precondition');
    assert.equal(losers[0].reason.details, 'closed');
    const approved = calls[results.indexOf(winners[0])] === approve;
    const row = await approvalArtifacts();
    assert.equal(row.request.data().status, approved ? 'approved' : 'blocked');
    assert.equal(row.request.data().respondedByParentId, actors.recipient.uid);
    assert.ok(row.request.data().respondedAt);
    for (const snap of [row.conversation, row.friendship, row.requesterRef, row.recipientRef]) {
      assert.equal(snap.exists(), approved);
    }
    assert.equal(row.friendshipMoments.size, approved ? 1 : 0);
    await expectCallableError(approve, 'failed-precondition');
    await expectCallableError(decline, 'failed-precondition');
    assert.deepEqual(await read(requestPath), row.request.data());
  });
}
