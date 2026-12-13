import assert from 'node:assert/strict';
import {test} from 'node:test';
import {assertFails, assertSucceeds, initializeTestEnvironment} from '@firebase/rules-unit-testing';
import {initializeApp, deleteApp} from 'firebase/app';
import {getAuth, connectAuthEmulator, signInAnonymously} from 'firebase/auth';
import {getFunctions, connectFunctionsEmulator, httpsCallable} from 'firebase/functions';
import {doc, collection, getDocFromServer, getDocsFromServer, setDoc, updateDoc,
  deleteDoc, getFirestore, connectFirestoreEmulator} from 'firebase/firestore';

const projectId = 'demo-natter-avatar';
const host = process.env.FIRESTORE_EMULATOR_HOST || '';
if (!/^(127\.0\.0\.1|localhost):\d+$/.test(host)) {
  throw new Error('Local Firestore emulator required');
}

test('founder-only gate denies unknown, revoked and signed-out accounts and admits a pending child', {timeout: 120000}, async () => {
  const env = await initializeTestEnvironment({projectId});
  const apps = [];
  const admin = (fn) => env.withSecurityRulesDisabled((ctx) => fn(ctx.firestore()));
  const approvalPath = 'founder_test_access/approved';
  const code = 'FOUNDER-TEST-SYNTHETIC';
  const friendPath = 'friendships/founder-test-friendship';
  const momentPath = friendPath + '/friendship_moments/test';
  const codePath = 'child_friend_codes/founder-test-friend';
  const requestPath = 'friend_requests/founder-test-request';
  const childPath = 'parents/founder-test-parent/children/founder-test-child';
  const callableNames = ['claimChildAccessCode', 'createFriendRequest',
    'approveFriendRequest', 'blockFriendRequest', 'refreshFriendAvatarProjection'];

  async function actor(name, signedIn = true) {
    const app = initializeApp({projectId, apiKey: 'demo-api-key'}, name);
    apps.push(app);
    const auth = getAuth(app);
    connectAuthEmulator(auth, 'http://127.0.0.1:9099', {disableWarnings: true});
    if (signedIn) await signInAnonymously(auth);
    const db = getFirestore(app);
    const [hostname, port] = host.split(':');
    connectFirestoreEmulator(db, hostname, Number(port));
    const functions = getFunctions(app, 'europe-west2');
    connectFunctionsEmulator(functions, '127.0.0.1', 5001);
    return {uid: auth.currentUser?.uid, db,
      call: (name, data = {}) => httpsCallable(functions, name)(data)};
  }
  const setApprovals = (uids) => admin((db) =>
    setDoc(doc(db, approvalPath), {uids}));
  const read = (actor, path) => getDocFromServer(doc(actor.db, path));
  async function assertGateDenied(actor, name, data = {}) {
    await assert.rejects(() => actor.call(name, data), (error) =>
      error.code === 'functions/permission-denied' &&
      error.details?.reason === 'founder-test-access-required');
  }

  try {
    const approved = await actor('founder-access-approved');
    const pending = await actor('founder-access-pending');
    const outsider = await actor('founder-access-outsider');
    const signedOut = await actor('founder-access-signed-out', false);
    await admin(async (db) => {
      await deleteDoc(doc(db, approvalPath));
      for (const uid of [approved.uid, pending.uid, outsider.uid]) {
        await setDoc(doc(db, 'users/' + uid), {uid});
        await setDoc(doc(db, 'parents/' + uid), {role: 'parent'});
      }
      await setDoc(doc(db, friendPath), {status: 'active'});
      await setDoc(doc(db, momentPath), {type: 'test'});
      await setDoc(doc(db, codePath), {childName: 'Fictional'});
      await setDoc(doc(db, requestPath), {status: 'pending'});
      await setDoc(doc(db, childPath), {
        parentId: 'founder-test-parent', accessCode: code,
        name: 'Fictional', linkedAuthUid: null, linkedDevice: false,
      });
      await setDoc(doc(db, 'child_access_codes/' + code), {
        parentId: 'founder-test-parent', childId: 'founder-test-child',
      });
    });

    // Missing and malformed config must fail closed, including callable access.
    await assertFails(read(approved, 'users/' + approved.uid));
    await assertGateDenied(approved, 'claimChildAccessCode', {accessCode: code});
    await setApprovals('not-an-array');
    await assertFails(read(approved, 'users/' + approved.uid));
    await assertGateDenied(approved, 'claimChildAccessCode', {accessCode: code});

    await setApprovals([approved.uid]);
    await assertSucceeds(read(approved, 'users/' + approved.uid));
    await assertSucceeds(read(approved, friendPath));
    await assertSucceeds(setDoc(doc(approved.db, 'users/' + approved.uid), {uid: approved.uid}));
    for (const path of ['users/' + outsider.uid, 'parents/' + outsider.uid,
      friendPath, momentPath, codePath, requestPath]) {
      await assertFails(read(outsider, path));
    }
    await assertFails(getDocsFromServer(collection(outsider.db, 'friendships')));
    for (const path of [friendPath, momentPath, codePath, 'users/' + outsider.uid]) {
      await assertFails(setDoc(doc(outsider.db, path), {tampered: true}));
    }
    for (const user of [approved, outsider]) {
      await assertFails(read(user, approvalPath));
      await assertFails(setDoc(doc(user.db, approvalPath), {uids: [user.uid]}));
      await assertFails(updateDoc(doc(user.db, approvalPath), {uids: [user.uid]}));
      await assertFails(deleteDoc(doc(user.db, approvalPath)));
      await assertFails(getDocsFromServer(collection(user.db, 'founder_test_access')));
    }
    for (const name of callableNames) {
      await assertGateDenied(outsider, name, {accessCode: code});
      await assert.rejects(() => signedOut.call(name), (error) =>
        error.code === 'functions/unauthenticated');
    }
    await assertFails(read(signedOut, friendPath));

    // A pending child cannot claim even a valid code until the founder
    // explicitly approves this exact UID. Retrying with that UID succeeds.
    await assertGateDenied(pending, 'claimChildAccessCode', {accessCode: code});
    await setApprovals([approved.uid, pending.uid]);
    const claimed = await pending.call('claimChildAccessCode', {accessCode: code});
    assert.equal(claimed.data.childId, 'founder-test-child');
    const profile = await assertSucceeds(read(pending, childPath));
    assert.equal(profile.data().linkedAuthUid, pending.uid);

    // Revoking the UID denies subsequent server reads and callable requests
    // without changing the child's linked profile or trusting cached tokens.
    await setApprovals([approved.uid]);
    await assertFails(read(pending, childPath));
    await assertGateDenied(pending, 'claimChildAccessCode', {accessCode: code});
    await assertSucceeds(read(approved, 'users/' + approved.uid));
    await admin((db) => deleteDoc(doc(db, approvalPath)));
    await assertFails(read(approved, 'users/' + approved.uid));
    await assertGateDenied(approved, 'approveFriendRequest', {requestId: 'founder-test-request'});
  } finally {
    await Promise.all(apps.map((app) => deleteApp(app)));
    await env.cleanup();
  }
});
