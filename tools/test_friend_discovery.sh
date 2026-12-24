#!/usr/bin/env bash
# Linux only. Fail closed if a new, loopback-only network is unavailable.
set -euo pipefail
cd "$(dirname "$0")/.."
root=$PWD
mode=${1:-run}
case "$mode" in run|--check-only|--rules|--rules-check) ;; *) exit 2 ;; esac
cache=$(realpath "${FIREBASE_EMULATORS_PATH:-$HOME/.cache/firebase/emulators}")
info=./node_modules/firebase-tools/lib/emulator/downloadableEmulatorInfo.json
jar="$cache/$(node -p "require('$info').firestore.downloadPathRelativeToCacheDir")"
sha=$(node -p "require('$info').firestore.expectedChecksumSHA256")
[[ -f "$jar" && "$(sha256sum < "$jar")" == "$sha  -" ]] || {
  echo 'Missing or mismatched cached Firestore emulator' >&2
  exit 1
}
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT
mkdir "$scratch/home" "$scratch/tmp"
env -i PATH="$PATH" HOME="$scratch/home" TMPDIR="$scratch/tmp" CI=true \
  FIREBASE_EMULATORS_PATH="$cache" FIREBASE_CLI_DISABLE_USAGE=true \
  unshare -Urn bash -seu -o pipefail -- "$root" "$scratch" "$mode" <<'INSIDE'
root=$1
scratch=$2
mode=$3
ip link set lo up
[[ "$(ip -o link show | awk '{print $2}')" == lo: ]]
[[ -z "$(ip route)" && -z "$(ip -6 route show default)" && -z "$(ss -Hltn)" ]]
echo 'Private network: only lo, no external routes or existing listeners. Clean HOME and environment.'
if [[ "$mode" == --rules* ]]; then
  args=()
  [[ "$mode" != --rules-check ]] || args+=(--check-only)
  exec bash tools/test_firestore_rules.sh "${args[@]}"
fi

# Copy only the deployed JS entry point and required local modules. No project
# aliases, runtime config, credentials, dotenv files or inherited CLI login.
cd "$scratch"
mkdir functions
cp "$root"/functions/{index,friend-discovery,friend-decisions,relationship-access,projection,avatar-projection}.js functions/
cp "$root/functions/package.json" functions/
cp "$root/firestore.rules" .
ln -s "$root/functions/node_modules" functions/node_modules
cat > firebase.json <<'CONFIG'
{
  "functions": {"source": "functions"},
  "firestore": {"rules": "firestore.rules"},
  "emulators": {
    "auth": {"host":"127.0.0.1","port":9099},
    "firestore": {"host":"127.0.0.1","port":18080,"websocketPort":19150},
    "functions": {"host":"127.0.0.1","port":5001},
    "hub": {"host":"127.0.0.1","port":4400},
    "logging": {"host":"127.0.0.1","port":4500},
    "ui": {"enabled":false},
    "singleProjectMode": true
  }
}
CONFIG
export JAVA_TOOL_OPTIONS=-Djava.net.preferIPv4Stack=true
export GCLOUD_PROJECT=demo-natter-discovery GOOGLE_CLOUD_PROJECT=demo-natter-discovery
export FIREBASE_CONFIG='{"projectId":"demo-natter-discovery"}'
export FIRESTORE_EMULATOR_HOST=127.0.0.1:18080 FIREBASE_AUTH_EMULATOR_HOST=127.0.0.1:9099
export TEST_ROOT="$root" TEST_MODE="$mode"
# Validate the Admin runtime before any fixture or callable is invoked.
cat > functions/check.cjs <<'CHECK'
const assert = require('node:assert/strict');
const env = process.env;
assert.equal(env.GCLOUD_PROJECT, 'demo-natter-discovery');
assert.equal(JSON.parse(env.FIREBASE_CONFIG).projectId, env.GCLOUD_PROJECT);
assert.equal(env.FIRESTORE_EMULATOR_HOST, '127.0.0.1:18080');
assert.equal(env.FIREBASE_AUTH_EMULATOR_HOST, '127.0.0.1:9099');
assert(!env.GOOGLE_APPLICATION_CREDENTIALS && !env.FIREBASE_TOKEN);
module.exports = require('./index');
assert.equal(require('firebase-admin').app().options.projectId, env.GCLOUD_PROJECT);
CHECK
node -e "const p=require('./functions/package.json');p.main='check.cjs';require('fs').writeFileSync('functions/package.json', JSON.stringify(p))"
node functions/check.cjs
echo 'Admin SDK verified with demo-natter-discovery and explicit Auth/Firestore emulator hosts'
cat > verify.sh <<'VERIFY'
set -euo pipefail
ss -Hltn | awk '{print $4; if ($4 !~ /^127[.]0[.]0[.]1:/) exit 1}'
cd "$TEST_ROOT"
node test/discovery-emulators.js
if [[ "$TEST_MODE" == run ]]; then
  node --test --test-concurrency=1 test/approve-friend-request.callable.test.js test/create-friend-request.callable.test.js \
    test/relationship-access.callable.test.js test/avatar_friend.callable.test.js
fi
VERIFY
"$root/node_modules/.bin/firebase" emulators:exec --project "$GCLOUD_PROJECT" \
  --config firebase.json --only auth,firestore,functions --non-interactive 'bash verify.sh'
INSIDE
