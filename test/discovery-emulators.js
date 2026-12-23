import assert from 'node:assert/strict';
import {networkInterfaces} from 'node:os';

export const projectId = 'demo-natter-discovery';
export const firestore = {host: '127.0.0.1', port: 18080};
const env = process.env;
assert.deepEqual(Object.keys(networkInterfaces()), ['lo']);
assert.equal(env.GCLOUD_PROJECT, projectId);
assert.equal(env.GOOGLE_CLOUD_PROJECT, projectId);
assert.equal(JSON.parse(env.FIREBASE_CONFIG).projectId, projectId);
assert.equal(env.FIRESTORE_EMULATOR_HOST, '127.0.0.1:18080');
assert.equal(env.FIREBASE_AUTH_EMULATOR_HOST, '127.0.0.1:9099');
assert.equal(env.FIREBASE_EMULATOR_HUB, '127.0.0.1:4400');
assert(!env.GOOGLE_APPLICATION_CREDENTIALS && !env.FIREBASE_TOKEN);
const hub = await fetch('http://127.0.0.1:4400/emulators', {redirect: 'error'});
const services = await hub.json();
for (const [name, port] of Object.entries({auth: 9099, firestore: 18080, functions: 5001})) {
  assert.equal(services[name].host, '127.0.0.1');
  assert.equal(services[name].port, port);
  console.log('Verified', projectId, name, services[name].host, port);
}
