#!/usr/bin/env bash
set -uo pipefail
scripts/ci/rustup.sh target add aarch64-apple-ios aarch64-apple-ios-sim
scripts/mobile/build-core.sh --force || exit 1
device="$(xcrun simctl list devices available -j | python3 -I -c 'import json,sys; d=json.load(sys.stdin)["devices"]; print(next(x["udid"] for k,v in d.items() if "iOS" in k for x in v if x["name"].startswith("iPhone")))')"
cd apps/iphone/ArdiaRuntime
run() {
  xcodebuild test -scheme ArdiaRuntime SWIFT_SUPPRESS_WARNINGS=NO -destination "id=$device" -derivedDataPath "$RUNNER_TEMP/runtime" > "$RUNNER_TEMP/$1.log" 2>&1
  local status=$?
  grep -E 'Space|error:|Test run with|TEST (SUCCEEDED|FAILED)|✘' "$RUNNER_TEMP/$1.log" | grep -v '^\s*$' | tail -40
  echo "$1 exit=$status"
  return $status
}
run fixed
fixed=$?
sed -i '' 's/spaces: change.spaces$/spaces: cached.spaces/' Sources/ArdiaRuntime/CoreRuntime.swift
sed -i '' 's/followSpace(of: change.selectedId ?? change.reopenedIds.last)/_ = change/' Sources/ArdiaRuntime/LiveDeckSource.swift
git diff --stat -- Sources
run reverted
exit $fixed
