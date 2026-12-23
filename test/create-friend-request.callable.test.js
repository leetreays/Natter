import assert from 'node:assert/strict';
import {after, before, beforeEach, test} from 'node:test';
import {initializeTestEnvironment} from '@firebase/rules-unit-testing';
import {deleteApp, initializeApp} from 'firebase/app';
import {connectAuthEmulator, createUserWithEmailAndPassword,
  getAuth, signInAnonymously} from 'firebase/auth';
import {connectFunctionsEmulator, getFunctions, httpsCallable} from 'firebase/functions';
import {collection, connectFirestoreEmulator, deleteDoc, doc, getDoc, getDocs, getFirestore,
  orderBy, query, serverTimestamp, setDoc, updateDoc, where, writeBatch} from 'firebase/firestore';
import {projectId, firestore} from './discovery-emulators.js';

const apps = [];
let env, sender, recipient, parent, replacement, visitor;
let fromPath, toPath, counter, input, reverse;
const requestId = 'child-a_child-b';
const pair = 'friend_requests/' + requestId;
const directory = 'child_friend_codes/ABC-1234';

async function actor(name, type = 'child') {
  const app = initializeApp({projectId, apiKey: 'demo-key'}, name);
  apps.push(app);
  const auth = getAuth(app);
  connectAuthEmulator(auth, 'http://127.0.0.1:9099', {disableWarnings: true});
  if (type === 'child') await signInAnonymously(auth);
  if (type === 'parent') {
    await createUserWithEmailAndPassword(auth, 'parent@example.invalid', 'synthetic-only');
  }
  const db = getFirestore(app);
  connectFirestoreEmulator(db, firestore.host, firestore.port);
  const fn = getFunctions(app, 'europe-west2');
  connectFunctionsEmulator(fn, '127.0.0.1', 5001);
  return {
    db, uid: auth.currentUser?.uid,
    send: httpsCallable(fn, 'createFriendRequest'),
    approve: httpsCallable(fn, 'approveFriendRequest'),
    block: httpsCallable(fn, 'blockFriendRequest'),
    claim: httpsCallable(fn, 'claimChildAccessCode'),
  };
}

async function admin(job) {
  let result;
  await env.withSecurityRulesDisabled(async (ctx) => {
    result = await job(ctx.firestore());
  });
  return result;
}
const read = (path) => admin(async (db) => (await getDoc(doc(db, path))).data());
const put = (path, data) => admin((db) => setDoc(doc(db, path), data));
const change = (path, data) => admin((db) => updateDoc(doc(db, path), data));
const reject = (promise, code, reason) => assert.rejects(promise, (error) => {
  assert.equal(error.code, 'functions/' + code);
  assert.equal(error.details, reason);
  if (code === 'not-found') assert.equal(error.message, 'Check the code and try again.');
  return true;
});

before(async () => {
  env = await initializeTestEnvironment({projectId, firestore});
  sender = await actor('sender');
  recipient = await actor('recipient');
  replacement = await actor('replacement');
  parent = await actor('parent', 'parent');
  visitor = await actor('visitor', 'visitor');
  fromPath = 'parents/parent-a/children/child-a';
  toPath = `parents/${parent.uid}/children/child-b`;
  counter = fromPath + '/friend_request_limits/current';
  input = {requesterParentId: 'parent-a', requesterChildId: 'child-a', targetFriendCode: 'ABC-1234'};
  reverse = {requesterParentId: parent.uid, requesterChildId: 'child-b', targetFriendCode: 'XYZ-4567'};
});

beforeEach(async () => {
  await env.clearFirestore();
  await put(fromPath, {parentId: 'parent-a', linkedDevice: true, linkedAuthUid: sender.uid,
    name: 'Sam', friendCode: 'XYZ-4567', accessCode: 'ABCD23'});
  await put('child_access_codes/ABCD23', {parentId: 'parent-a', childId: 'child-a'});
  await put(toPath, {parentId: parent.uid, linkedDevice: true, linkedAuthUid: recipient.uid,
    name: 'Alex', friendCode: 'ABC-1234'});
  await put(directory, {parentId: parent.uid, childId: 'child-b', friendCode: 'ABC-1234'});
  await put('child_friend_codes/XYZ-4567', {parentId: 'parent-a', childId: 'child-a',
    friendCode: 'XYZ-4567', childName: 'Old name'});
});
after(async () => {
  await Promise.all(apps.map(deleteApp));
  await env.cleanup();
});

test('new request uses verified identities, minimal response and no code copies through approval', async () => {
  const result = await sender.send({...input, targetFriendCode: ' abc-1234 ',
    recipientParentId: 'forged', requesterChildName: 'forged', status: 'approved'});
  assert.deepEqual(result.data, {ok: true, recipientChildName: 'Alex'});
  const row = await read(pair);
  assert.equal(row.status, 'pending');
  assert.equal(row.requesterChildName, 'Sam');
  assert.equal(row.recipientChildName, 'Alex');
  assert.equal(row.recipientParentId, parent.uid);
  assert.deepEqual(row.participantChildIds, ['child-a', 'child-b']);
  assert.deepEqual(row.participantParentIds, ['parent-a', parent.uid]);
  assert(!('requesterFriendCode' in row || 'recipientFriendCode' in row));
  assert.doesNotMatch(JSON.stringify(row), /ABC-1234|XYZ-4567/);
  assert.equal(await read('conversations/' + requestId), undefined);
  await parent.approve({requestId});
  const friendship = await read('friendships/' + requestId);
  assert.equal(friendship.children['child-a'].friendCode, '');
  assert.equal(friendship.children['child-b'].friendCode, '');
  const approved = await read(pair);
  assert.equal(approved.status, 'approved');
  await reject(sender.send(input), 'already-exists', 'connected');
  assert.deepEqual(await read(pair), approved);
  assert.deepEqual(await read('friendships/' + requestId), friendship);
});

test('legacy code and stale index name resolve the live name even for an unlinked recipient', async () => {
  await change(fromPath, {linkedDevice: false, linkedAuthUid: null});
  assert.deepEqual((await recipient.send(reverse)).data, {ok: true, recipientChildName: 'Sam'});
  assert.equal((await read(pair)).recipientParentId, 'parent-a');
});

test('distinct siblings with matching names can be introduced', async () => {
  await put('parents/parent-a/children/child-b', {parentId: 'parent-a', name: 'Sam', friendCode: 'ABC-1234'});
  await change(directory, {parentId: 'parent-a'});
  assert.equal((await sender.send(input)).data.recipientChildName, 'Sam');
  assert.deepEqual((await read(pair)).participantParentIds, ['parent-a', 'parent-a']);
});

test('unauthorised, malformed and stale callers cannot charge another child or send', async () => {
  await reject(visitor.send(input), 'unauthenticated');
  for (const actor of [parent, replacement, recipient]) {
    await reject(actor.send(input), 'permission-denied');
  }
  await reject(sender.send({...input, requesterChildId: 'a/b/c'}), 'permission-denied');
  await reject(sender.send({...input, requesterParentId: 'other'}), 'permission-denied');
  for (const targetFriendCode of ['AAA-123', 'ABC/1234', ['ABC-1234'], 1234, '']) {
    await reject(sender.send({...input, targetFriendCode}), 'invalid-argument');
  }
  await change(fromPath, {linkedDevice: false});
  await reject(sender.send(input), 'permission-denied');
  assert.equal(await read(counter), undefined);
  assert.equal(await read(pair), undefined);
});

test('self, unknown, mismatched and orphaned targets are charged without creating a request', async () => {
  await reject(sender.send({...input, targetFriendCode: 'XYZ-4567'}), 'failed-precondition', 'self');
  await reject(sender.send({...input, targetFriendCode: 'QQQ-5555'}), 'not-found');
  await change(directory, {friendCode: 'XYZ-9999'});
  await reject(sender.send(input), 'not-found');
  await change(directory, {friendCode: 'ABC-1234'});
  await change(toPath, {friendCode: 'XYZ-9999'});
  await reject(sender.send(input), 'not-found');
  await change(toPath, {friendCode: 'ABC-1234', parentId: 'wrong'});
  await reject(sender.send(input), 'not-found');
  await admin((db) => deleteDoc(doc(db, toPath)));
  await reject(sender.send(input), 'not-found');
  assert.equal((await read(counter)).attempts.length, 6);
  assert.equal(await read(pair), undefined);
});

test('pending direction survives repeats, reversal and both directions of a parent block', async () => {
  await sender.send(input);
  const first = await read(pair);
  await reject(sender.send(input), 'already-exists', 'pending');
  await reject(recipient.send(reverse), 'already-exists', 'pending');
  assert.deepEqual(await read(pair), first);
  await parent.block({requestId});
  const blocked = await read(pair);
  assert.equal(blocked.status, 'blocked');
  await reject(sender.send(input), 'not-found');
  await reject(recipient.send(reverse), 'not-found');
  assert.deepEqual(await read(pair), blocked);
  assert.equal((await read(counter)).attempts.length, 3);
  assert.equal((await read(toPath + '/friend_request_limits/current')).attempts.length, 2);
});

test('existing relationship or ambiguous state cannot be overwritten', async () => {
  await put('friendships/' + requestId, {status: 'active'});
  await reject(sender.send(input), 'not-found');
  await admin((db) => deleteDoc(doc(db, 'friendships/' + requestId)));
  await put('conversations/' + requestId, {blockedByChildIds: ['child-b']});
  await reject(sender.send(input), 'not-found');
  assert.equal(await read(pair), undefined);
  await put(pair, {status: 'legacy'});
  await reject(sender.send(input), 'not-found');
  assert.deepEqual(await read(pair), {status: 'legacy'});
});

test('simultaneous opposite requests commit exactly one direction', async () => {
  const results = await Promise.allSettled([sender.send(input), recipient.send(reverse)]);
  assert.equal(results.filter((r) => r.status === 'fulfilled').length, 1);
  assert.equal(results.find((r) => r.status === 'rejected').reason.details, 'pending');
  const row = await read(pair);
  assert.equal(row.status, 'pending');
  assert.equal(row.requesterChildId, results[0].status === 'fulfilled' ? 'child-a' : 'child-b');
});

test('10 in 15 minutes across device changes, concurrent attempts and rejected attempts', async () => {
  const miss = {...input, targetFriendCode: 'XXX-1000'};
  for (let i = 0; i < 9; i++) await reject(sender.send(miss), 'not-found');
  await change(fromPath, {linkedAuthUid: null, linkedDevice: false});
  const claim = await replacement.claim({accessCode: 'ABCD23'});
  assert.equal(claim.data.friendCode, 'XYZ-4567');
  await reject(sender.send(input), 'permission-denied');
  const results = await Promise.allSettled([replacement.send(input), replacement.send(input)]);
  assert.equal(results.filter((r) => r.status === 'fulfilled').length, 1);
  assert.equal(results.find((r) => r.status === 'rejected').reason.code, 'functions/resource-exhausted');
  const beforeRetry = await read(counter);
  await reject(replacement.send(miss), 'resource-exhausted');
  const state = await read(counter);
  assert.deepEqual(Object.keys(state).sort(), ['attempts', 'expiresAt']);
  assert.deepEqual(state, beforeRetry);
  assert.equal(state.attempts.length, 10);
  assert(state.attempts.every(Number.isFinite));
  assert.equal(state.expiresAt.toMillis(), Math.floor(state.attempts.at(-1)) + 86400000);
  await reject(recipient.send(reverse), 'already-exists', 'pending');
});

test('30 per rolling day, expired entries pruned, bounded even when throttled', async () => {
  const now = Date.now();
  const old = Array.from({length: 29}, (_, i) => now - (30 - i) * 3600000 / 2);
  await put(counter, {attempts: [now - 90000000, ...old]});
  await sender.send(input);
  const beforeRetries = await read(counter);
  await reject(sender.send(input), 'resource-exhausted');
  await reject(sender.send(input), 'resource-exhausted');
  const state = await read(counter);
  assert.equal(state.attempts.length, 30);
  assert.deepEqual(state, beforeRetries);
  assert.deepEqual(state.attempts.slice(0, 29), old);
  await put(counter, {attempts: Array(30).fill(now - 90000000)});
  await reject(sender.send(input), 'already-exists', 'pending');
  assert.equal((await read(counter)).attempts.length, 1);
});

for (const [limit, windowMs, spacing] of [
  [10, 15 * 60000, 60000],
  [30, 24 * 3600000, 1800000],
]) {
  test(`refusals at the ${limit}-attempt cap leave the original cooldown and expiry intact`, async () => {
    const now = Date.now();
    const attempts = Array.from({length: limit}, (_, i) => now - (limit - i) * spacing);
    await put(counter, {attempts, expiresAt: new Date(attempts.at(-1) + 86400000)});
    const full = await read(counter);
    await Promise.all([sender.send(input), sender.send(input)].map(
      (attempt) => reject(attempt, 'resource-exhausted')));
    assert.deepEqual(await read(counter), full);
    assert.equal(await read(pair), undefined);

    // Model the oldest original charge crossing its boundary without sleeping.
    // No refused retry should take the newly available slot.
    const aged = [...(await read(counter)).attempts];
    aged[0] = now - windowMs - 1000;
    await change(counter, {attempts: aged});
    await sender.send(input);
    const reopened = await read(counter);
    assert.deepEqual(reopened.attempts.slice(0, -1), limit === 10 ? aged : aged.slice(1));
    assert.equal(reopened.expiresAt.toMillis(), reopened.attempts.at(-1) + 86400000);
    assert.equal((await read(pair)).status, 'pending');
    await reject(sender.send(input), 'resource-exhausted');
    assert.deepEqual(await read(counter), reopened);
  });
}

test('real emulator parent batch, claim, introduction, three Batch 1 queries and approval', async () => {
  const db = parent.db;
  const parentId = parent.uid;
  const profile = doc(collection(db, 'parents', parentId, 'children'));
  const childId = profile.id;
  const createdAt = serverTimestamp();
  const friendCode = 'QRS-4567';
  const accessCode = 'BBCC55';
  const fields = {parentId, childId, friendCode, createdAt};
  const batch = writeBatch(db);
  batch.set(profile, {parentId, name: 'Casey', role: 'child', avatar: 'owl',
    linkedDevice: false, linkedAuthUid: null, friendCode, accessCode, createdAt});
  batch.set(doc(db, 'child_access_codes', accessCode), {...fields, childName: 'Casey', avatar: 'owl'});
  batch.set(doc(db, 'child_friend_codes', friendCode), fields);
  await batch.commit();
  const claimed = (await replacement.claim({accessCode})).data;
  assert.equal(claimed.childId, childId);
  assert.equal(claimed.friendCode, friendCode);
  const result = await sender.send({...input, targetFriendCode: claimed.friendCode});
  assert.deepEqual(result.data, {ok: true, recipientChildName: 'Casey'});
  const requestId = ['child-a', childId].sort().join('_');
  const inbox = (db) => query(collection(db, 'friend_requests'),
    where('recipientParentId', '==', parentId), where('recipientChildId', '==', childId));
  const outbox = query(collection(sender.db, 'friend_requests'),
    where('requesterParentId', '==', 'parent-a'), where('requesterChildId', '==', 'child-a'));
  const approvals = query(inbox(db), where('status', '==', 'pending'), orderBy('createdAt', 'desc'));
  for (const q of [outbox, inbox(replacement.db), approvals]) {
    assert.deepEqual((await getDocs(q)).docs.map((s) => s.id), [requestId]);
  }
  await parent.approve({requestId});
  assert.equal((await getDocs(approvals)).empty, true);
  assert.equal((await read('friend_requests/' + requestId)).status, 'approved');
  assert.equal((await read(profile.path + '/conversation_refs/' + requestId)).conversationId, requestId);
});

test('expired quarter-hour charges still count for the day and only one concurrent slot remains', async () => {
  const now = Date.now();
  await put(counter, {attempts: [...Array(19).fill(now - 7200000), ...Array(10).fill(now - 960000)]});
  const miss = {...input, targetFriendCode: 'ZZZ-1000'};
  const results = await Promise.allSettled([sender.send(miss), sender.send(miss)]);
  assert.deepEqual(results.map((r) => r.reason.code).sort(),
    ['functions/not-found', 'functions/resource-exhausted']);
  assert.equal((await read(counter)).attempts.length, 30);
  assert.equal(await read(pair), undefined);
});
