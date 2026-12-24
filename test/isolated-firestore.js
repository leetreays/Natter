import assert from 'node:assert/strict';
import {networkInterfaces} from 'node:os';

export function isolatedFirestore(projectId) {
  const env = process.env;
  assert.match(projectId, /^demo-/);
  assert.deepEqual(Object.keys(networkInterfaces()), ['lo']);
  assert.equal(env.GCLOUD_PROJECT, projectId);
  assert.equal(env.GOOGLE_CLOUD_PROJECT, projectId);
  assert.equal(env.FIRESTORE_EMULATOR_HOST, '127.0.0.1:18080');
  assert(!env.GOOGLE_APPLICATION_CREDENTIALS && !env.FIREBASE_TOKEN &&
    !env.FIREBASE_EMULATOR_HUB);
  return {host: '127.0.0.1', port: 18080};
}
