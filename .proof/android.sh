#!/usr/bin/env bash
set -uo pipefail
ndk="$(sed -n 's/^ndkVersion=//p' packages/mobile-core/android/core.properties)"
scripts/ci/rustup.sh target add x86_64-linux-android
sdk="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-}}"
missing=()
for pkg in "platforms;android-36" "platforms;android-37.0" "build-tools;37.0.0" "ndk;$ndk"; do
  dir="$sdk/${pkg//;//}"
  [ -f "$dir/package.xml" ] || missing+=("$pkg")
done
if [ "${#missing[@]}" -gt 0 ]; then
  { yes | "$sdk/cmdline-tools/latest/bin/sdkmanager" --licenses >/dev/null || true; }
  "$sdk/cmdline-tools/latest/bin/sdkmanager" "${missing[@]}" >/dev/null
fi
cd apps/android
run() {
  ./gradlew --no-daemon --parallel -PardiaBuildRoot="$RUNNER_TEMP/android" :app:testDebugUnitTest --tests 'com.ardia.android.core.TabsSnapshotCacheTest' > "$RUNNER_TEMP/$1.log" 2>&1
  local status=$?
  grep -E 'TabsSnapshotCacheTest|FAILED|BUILD (SUCCESSFUL|FAILED)|expected:|e: ' "$RUNNER_TEMP/$1.log" | tail -30
  echo "$1 exit=$status"
  return $status
}
run fixed
fixed=$?
sed -i 's/                spaces = change.spaces,/                spaces = cached.spaces,/' app/src/main/kotlin/com/ardia/android/core/TabsSnapshotCache.kt
git diff --stat -- app/src/main
run reverted
exit $fixed
