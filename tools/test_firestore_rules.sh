#!/usr/bin/env bash
# Linux / Codespaces. Use only the cached Firestore JAR from the locked
# firebase-tools release. No CLI project resolution, downloads or imports.
set -euo pipefail
cd "$(dirname "$0")/.."
info=node_modules/firebase-tools/lib/emulator/downloadableEmulatorInfo.json
cache=${FIREBASE_EMULATORS_PATH:-"$HOME/.cache/firebase/emulators"}
jar="$cache/$(node -p "require('./$info').firestore.downloadPathRelativeToCacheDir")"
sha=$(node -p "require('./$info').firestore.expectedChecksumSHA256")
[[ -f "$jar" && "$(sha256sum < "$jar")" == "$sha  -" ]] || {
  echo "Missing or mismatched Firestore emulator: $jar" >&2
  exit 1
}
command -v ss >/dev/null
mode=${1:-run}
[[ "$mode" == run || "$mode" == --check-only ]] || exit 2
host=127.0.0.1
port=18080

# Each suite has its own existing fixture namespace and a fresh process.
run_suite() (
  project=$1
  suite=$2
  [[ "$project" == demo-* ]]
  home=$(mktemp -d)
  isolated=(env -i PATH="$PATH" HOME="$home" GCLOUD_PROJECT="$project"
    GOOGLE_CLOUD_PROJECT="$project" FIRESTORE_EMULATOR_HOST="$host:$port")
  "${isolated[@]}" java -Duser.home="$home" -Djava.net.preferIPv4Stack=true \
    -jar "$jar" --host "$host" --port "$port" --project_id "$project" \
    --single_project_mode true --single_project_mode_error true \
    --rules firestore.rules >"$home/emulator.log" 2>&1 &
  pid=$!
  cleanup() {
    kill "$pid" 2>/dev/null || true
    wait "$pid" || true
    unlink "$home/emulator.log"
    rmdir "$home"
  }
  trap cleanup EXIT
  for _ in {1..150}; do
    grep -q 'Dev App Server is now running' "$home/emulator.log" && break
    kill -0 "$pid" 2>/dev/null || break
    sleep 0.1
  done
  # Never attach to a pre-existing service, even on loopback.
  listeners=$(ss -Hltnp | awk -v pid="pid=$pid," 'index($0,pid) {print $4}')
  if ! grep -q 'Dev App Server is now running' "$home/emulator.log" ||
     ! grep -Fxq "$host:$port" <<<"$listeners" ||
     grep -qv '^127\.0\.0\.1:' <<<"$listeners"; then
    echo 'Could not verify private Firestore emulator. Aborting.' >&2
    cat "$home/emulator.log" >&2
    exit 1
  fi
  echo "Verified $project on $host:$port (PID $pid, loopback only)"
  if [[ "$mode" == --check-only ]]; then return 0; fi
  "${isolated[@]}" node --test "$suite"
)

run_suite demo-natter-rules test/firestore.rules.test.js
run_suite demo-natter-family-messages functions/test/family-messages.rules.test.js
run_suite demo-natter-avatar-rules test/avatar_friend.rules.test.js
run_suite demo-natter-journey functions/test/journey-send-route.rules.test.js
run_suite demo-natter-relationship test/relationship.rules.test.js
