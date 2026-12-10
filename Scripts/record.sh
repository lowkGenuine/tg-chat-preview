#!/usr/bin/env bash
set -euo pipefail

output="$PWD/artifacts"
derived="$RUNNER_TEMP/preview-build"
video="$output/notification-chat-preview.mp4"
bundle_id=org.signalandnoise.PreviewDemo
mkdir -p "$output"

xcodebuild -version
device="$(xcrun simctl list devices available --json | jq -r '
  [.devices | to_entries[]
    | select(.key | contains(".iOS-18-5"))
    | .value[] | select(.name == "iPhone 16 Pro")]
  | last.udid // empty')"
if [[ -z "$device" ]]; then
  xcrun simctl list devices available
  exit 1
fi

defaults write com.apple.iphonesimulator ConnectHardwareKeyboard -bool NO
xcrun simctl boot "$device"
xcrun simctl bootstatus "$device" -b
xcrun simctl status_bar "$device" override --time '9:41' --dataNetwork wifi --wifiMode active --wifiBars 3 --cellularMode active --cellularBars 4 --batteryState discharging --batteryLevel 100

args=(-project Preview.xcodeproj -scheme PreviewDemo -destination "id=$device"
  -derivedDataPath "$derived" CODE_SIGNING_ALLOWED=NO -parallel-testing-enabled NO)
xcodebuild "${args[@]}" build-for-testing | tee "$output/build.log"

xcrun simctl install "$device" "$derived/Build/Products/Debug-iphonesimulator/PreviewDemo.app"
app_data="$(xcrun simctl get_app_container "$device" "$bundle_id" data)"
ready="$app_data/Documents/recording-ready"
rm -f -- "$ready"

record_pid=""
test_pid=""
cleanup() {
  if [[ -n "$record_pid" ]]; then
    kill -INT "$record_pid" 2>/dev/null || true
    wait "$record_pid" || true
  fi
  if [[ -n "$test_pid" ]]; then
    kill "$test_pid" 2>/dev/null || true
  fi
}
trap cleanup EXIT

xcodebuild "${args[@]}" test-without-building -resultBundlePath "$output/UITests.xcresult" > "$output/ui-test.log" 2>&1 &
test_pid=$!
for (( attempt=0; attempt<240; attempt++ )); do
  current_data="$(xcrun simctl get_app_container "$device" "$bundle_id" data 2>/dev/null || true)"
  if [[ -n "$current_data" && -f "$current_data/Documents/recording-ready" ]]; then break; fi
  if ! kill -0 "$test_pid" 2>/dev/null; then break; fi
  sleep 0.25
done

if [[ -z "$current_data" || ! -f "$current_data/Documents/recording-ready" ]]; then
  cat "$output/ui-test.log"
  echo "The app did not reach the recording scene." >&2
  exit 1
fi

xcrun simctl io "$device" recordVideo --codec=h264 --mask=black "$video" &
record_pid=$!
set +e
wait "$test_pid"
test_status=$?
set -e
test_pid=""
kill -INT "$record_pid" 2>/dev/null || true
wait "$record_pid" || true
record_pid=""
tail -n 100 "$output/ui-test.log"
test "$test_status" -eq 0
test -s "$video"
