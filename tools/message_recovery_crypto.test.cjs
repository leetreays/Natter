const assert = require('node:assert/strict');
const {test} = require('node:test');
const {webcrypto} = require('node:crypto');
const R = require('../web/message_recovery_store.js');

const A = JSON.stringify(['fixture-auth-a', 'fixture-parent-a', 'fixture-child-a']);
const B = JSON.stringify(['fixture-auth-b', 'fixture-parent-b', 'fixture-child-b']);
const message = {messageId: 'fixture-id', conversationId: 'fixture-chat',
  text: 'A fictional recovery message 🌱'};
const expiry = 1000 + R.DAY_MS;

test('scopes require exactly three valid opaque identities', () => {
  assert.equal(R.assertScope(A), A);
  for (const value of ['', '[]', '["a","b"]', '["a","b",null]',
    '["a","b","c/d"]', '["a","b","c","d"]']) {
    assert.throws(() => R.assertScope(value));
  }
});

test('recovery records contain only expected fields and reject invalid input', () => {
  assert.deepEqual(R.assertMessage({...message, extra: 'not saved'}), message);
  for (const item of [{...message, text: '  '}, {...message, text: 'a'.repeat(10001)},
    {...message, conversationId: 'x/y'}, {...message, messageId: ''}]) {
    assert.throws(() => R.assertMessage(item));
  }
});

test('AES-GCM key is non-exportable and encrypted record round-trips Unicode', async () => {
  const owner = await R.newOwner(webcrypto, A);
  assert.equal(owner.key.extractable, false);
  assert.equal(owner.key.algorithm.length, 256);
  await assert.rejects(webcrypto.subtle.exportKey('raw', owner.key));
  const row = await R.encryptMessage(webcrypto, owner, message, expiry);
  assert.deepEqual(await R.decryptMessage(webcrypto, owner, row), message);
  assert.equal(row.text, undefined);
  assert.equal(row.conversationId, undefined);
  assert.equal(Buffer.from(row.ciphertext).includes(Buffer.from(message.text)), false);
  assert.equal(row.iv.length, 12);
});

test('fresh random IV makes duplicate encrypted text produce different ciphertext', async () => {
  const owner = await R.newOwner(webcrypto, A);
  const a = await R.encryptMessage(webcrypto, owner, message, expiry);
  const b = await R.encryptMessage(webcrypto, owner, message, expiry);
  assert.notDeepEqual(a.iv, b.iv);
  assert.notDeepEqual(Buffer.from(a.ciphertext), Buffer.from(b.ciphertext));
});

test('ciphertext cannot be read with a different session scope or key', async () => {
  const owner = await R.newOwner(webcrypto, A);
  const row = await R.encryptMessage(webcrypto, owner, message, expiry);
  await assert.rejects(R.decryptMessage(webcrypto, {...owner, scope: B}, row));
  const other = await R.newOwner(webcrypto, B);
  await assert.rejects(R.decryptMessage(webcrypto, {...other, epoch: owner.epoch,
    scope: A}, row));
});

test('message ID and expiry metadata are cryptographically bound', async () => {
  const owner = await R.newOwner(webcrypto, A);
  const row = await R.encryptMessage(webcrypto, owner, message, expiry);
  await assert.rejects(R.decryptMessage(webcrypto, owner, {...row, id: 'other-id'}));
  await assert.rejects(R.decryptMessage(webcrypto, owner, {...row, expiresAt: expiry + 1}));
});

test('tampered ciphertext is rejected rather than decoded', async () => {
  const owner = await R.newOwner(webcrypto, A);
  const row = await R.encryptMessage(webcrypto, owner, message, expiry);
  const bytes = new Uint8Array(row.ciphertext);
  bytes[0] ^= 1;
  await assert.rejects(R.decryptMessage(webcrypto, owner, row));
});

test('retention expires at 24 hours and rejects malformed expiry', () => {
  assert.equal(R.DAY_MS, 24 * 60 * 60 * 1000);
  assert.equal(R.isExpired({expiresAt: expiry}, expiry - 1), false);
  assert.equal(R.isExpired({expiresAt: expiry}, expiry), true);
  assert.equal(R.isExpired({expiresAt: NaN}, 0), true);
  assert.equal(R.isExpired({}, 0), true);
});

test('no IndexedDB or cryptographic support fails instead of using plaintext', async () => {
  const store = R.createStore({indexedDB: null, crypto: webcrypto});
  await assert.rejects(store.activate(A), /unavailable/);
  await assert.rejects(store.save(A, message), /unavailable/);
});
