import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {after, before, test} from 'node:test';
import {assertFails, initializeTestEnvironment} from '@firebase/rules-unit-testing';
import {deleteField, doc, getDocFromServer, runTransaction, serverTimestamp, setDoc, updateDoc} from 'firebase/firestore';

const projectId = 'demo-natter-avatar';
if (!/^(localhost|127\.0\.0\.1):\d+$/.test(process.env.FIRESTORE_EMULATOR_HOST || '')) {
  throw new Error('Local Firestore emulator required');
}
let env;
const path = 'parents/welcome-test-parent/children/welcome-test-child';
const otherPath = 'parents/welcome-test-other/children/welcome-test-other';
const promises = ['Be kind', 'Take breaks', 'Keep it text-only'];
const selection = {version: 1, character: 'brim', colourway: 'mint',
  expression: 'friendly', accessory: 'none'};
before(async () => {
  env = await initializeTestEnvironment({
    projectId, firestore: {rules: readFileSync('firestore.rules', 'utf8')},
  });
});
after(async () => { if (env) await env.cleanup(); });

test('existing rules permit private welcome checkpoints, atomic save and final completion', async () => {
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, 'founder_test_access/approved'), {
      uids: ['welcome-auth', 'welcome-other-auth'],
    });
    await setDoc(doc(db, path), {linkedAuthUid: 'welcome-auth', linkedDevice: true});
    await setDoc(doc(db, otherPath), {
      linkedAuthUid: 'welcome-other-auth', linkedDevice: true,
      avatarSelection: selection, hasCompletedChildRite: true,
    });
  });
  const db = env.authenticatedContext('welcome-auth').firestore();
  const child = doc(db, path);
  const user = doc(db, 'users/welcome-auth');
  const read = async () => (await getDocFromServer(child)).data();
  await updateDoc(child, {welcomeRiteStage: 'promises'});
  await updateDoc(child, {promises, welcomeRiteStage: 'character'});
  assert.equal((await read()).hasCompletedChildRite, undefined);
  await runTransaction(db, async (tx) => {
    const profile = (await tx.get(child)).data();
    assert.equal(profile.welcomeRiteStage, 'character');
    tx.update(child, {avatarSelection: selection, welcomeRiteStage: 'ceremony'});
  });
  assert.deepEqual((await read()).avatarSelection, selection);
  assert.equal((await read()).hasCompletedChildRite, undefined);
  await runTransaction(db, async (tx) => {
    assert.equal((await tx.get(child)).data().welcomeRiteStage, 'ceremony');
    tx.set(user, {uid: 'welcome-auth', name: 'Test', promises,
      createdAt: serverTimestamp()}, {merge: true});
    tx.update(child, {hasCompletedChildRite: true,
      riteCompletedAt: serverTimestamp(), welcomeRiteStage: deleteField()});
  });
  const profile = await read();
  assert.equal(profile.hasCompletedChildRite, true);
  assert.equal(profile.welcomeRiteStage, undefined);
  assert.deepEqual(profile.promises, promises);
  assert.deepEqual(profile.avatarSelection, selection);

  await assertFails(updateDoc(doc(db, otherPath), {welcomeRiteStage: 'character'}));
  await assertFails(getDocFromServer(doc(db, otherPath)));
  const other = env.authenticatedContext('welcome-other-auth').firestore();
  await assertFails(updateDoc(doc(other, path), {welcomeRiteStage: 'promises'}));
  await assertFails(getDocFromServer(doc(other, path)));
});
