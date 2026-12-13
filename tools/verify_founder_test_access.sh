#!/usr/bin/env bash
# Targeted final release checks. No real Firebase project or deployment.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
log="${1:-/tmp/natter-founder-access.log}"
run() {
  printf '\n--- %s ---\n' "$1"
  shift
  if "$@" >>"$log" 2>&1; then
    echo "PASS"
  else
    echo "FAILED — last 45 lines of $log"
    tail -n 30 "$log"
    printf '\nFailed test names (if any):\n'
    grep -E '^[[:space:]]*not ok [0-9]+ - ' "$log" | tail -n 15 || true
    exit 1
  fi
}
: >"$log"
if [[ "$(node -p 'process.versions.node.split(".")[0]')" != 22 ]]; then
  echo "Select Node 22 with nvm use 22 first."
  exit 1
fi
# Use the installed Java 21 runtime in our Codespace, if present.
if [[ -d /usr/lib/jvm/java-21-openjdk-amd64 ]]; then
  export JAVA_HOME=/usr/lib/jvm/java-21-openjdk-amd64
  export PATH="$JAVA_HOME/bin:$PATH"
fi
node -v
java -version
# Reuse the already-installed, regression-tested trial dependencies only
# after the caller has compared all four manifests with the candidate.
if [[ "${NATTER_REUSE_INSTALLED:-0}" == 1 ]]; then
  run "Check existing root dependencies" npm ls --depth=0
  run "Check existing Functions dependencies" npm --prefix functions ls --depth=0
  run "Check installed Firebase CLI" ./node_modules/.bin/firebase --version
else
  run "Install committed root tooling" npm ci --no-audit --no-fund --prefer-offline
  run "Install committed Functions dependencies" npm --prefix functions ci --no-audit --no-fund --prefer-offline
fi
run "Functions lint" npm --prefix functions run lint
run "Existing Firestore permissions (183 tests)" ./node_modules/.bin/firebase emulators:exec --project demo-natter-avatar --only firestore "node --test --test-concurrency=1 test/firestore.rules.test.js test/avatar_friend.rules.test.js test/welcome_rite.rules.test.js functions/test/family-messages.rules.test.js functions/test/journey-send-route.rules.test.js"
run "Founder-only restriction and avatar lifecycle" ./node_modules/.bin/firebase emulators:exec --project demo-natter-avatar --only auth,firestore,functions "node --test --test-concurrency=1 test/avatar_friend.callable.test.js test/founder_access.callable.test.js"
run "Friend approval integration (8 tests)" ./node_modules/.bin/firebase emulators:exec --project demo-natter-approval --only auth,firestore,functions "node --test test/approve-friend-request.callable.test.js"
run "Flutter dependencies" flutter pub get
run "Relevant child identity and welcome tests" flutter test test/welcome_rite_progress_test.dart test/avatar_account_flow_test.dart test/avatar_creator_test.dart
run "Release web compilation (no publishing)" flutter build web --release --base-href /Natter/
echo
grep -E '^# (tests|pass|fail|skipped) [0-9]+|Script exited|All tests passed|Built build/web' "$log" | tail -n 25 || true
echo "FOUNDER ACCESS RELEASE CHECK PASSED"
echo "Full log: $log"
