#!/usr/bin/env bash
set -euo pipefail

device="${1:-emulator-5554}"
package=com.example.quote_app
probe_db=databases/will_mirror_android_upgrade_probe.sqlite
probe_log="$(mktemp)"

# flutter test uninstalls its app during teardown, deleting its data and keys.
# Drive with keep-app-running preserves the installation; force-stop ends each
# process without clearing data. AndroidDevice installs the next APK with -r.
run_probe() {
  local phase="$1" attempt result
  local -a transport=(--no-dds)
  for attempt in 1 2 3; do
    adb -s "$device" shell am force-stop "$package"
    if flutter drive "${transport[@]}" --keep-app-running \
        --driver=test_driver/will_mirror_storage_driver.dart \
        --target=integration_test/will_mirror_storage_test.dart \
        --dart-define="MIRROR_UPGRADE_PHASE=$phase" -d "$device" \
        2>&1 | tee "$probe_log"; then
      return 0
    else
      result=$?
    fi

    # On API 35 the VM service occasionally disconnects between getVM and
    # getIsolate, before the paused test isolate is resumed. Retry only that
    # handshake. Never replay a started test, failed assertion or APK check.
    if [[ "$attempt" == 3 ]] ||
        ! grep -Fq 'getIsolate: (-32000) Service connection disposed' "$probe_log" ||
        grep -Eq 'Attempting to resume isolate|Connected to Flutter application|Failure Details:|EXCEPTION CAUGHT|\[E\]' "$probe_log"; then
      return "$result"
    fi
    echo "VM service disconnected before $phase started (attempt $attempt). Reconnecting through DDS." >&2
    transport=()
    timeout 30s adb -s "$device" wait-for-device
    sleep 2
  done
}

on_exit() {
  local result=$?
  rm -f "$probe_log"
  if [[ "$result" -ne 0 ]]; then
    # This emulator contains synthetic test data only. Limit diagnostics to
    # Android crash reports; never run this probe against a user's live device.
    adb -s "$device" logcat -b crash -d || true
  fi
  adb -s "$device" shell am force-stop "$package" || true
}
trap on_exit EXIT

run_probe normal
run_probe seed
# Explicitly fail if the runner removed the seeded installation/data. run-as
# executes a binary directly: `test` is only a shell builtin on some Android
# images. Use the absolute, available ls binary instead of relying on PATH or
# shell parsing, and leave the encrypted database untouched.
adb -s "$device" shell run-as "$package" /system/bin/ls "$probe_db" >/dev/null
run_probe verify
