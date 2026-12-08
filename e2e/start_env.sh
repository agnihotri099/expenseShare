#!/usr/bin/env bash
# Starts the local Firebase emulators + Android emulator (no production access: demo project, blocked DNS).
set -euo pipefail
cd "$(dirname "$0")/.."
LOGS=${E2E_LOGS:-e2e/results/logs}; mkdir -p "$LOGS"
export ANDROID_HOME=${ANDROID_HOME:-/usr/lib/android-sdk}
# Bound the emulators' memory: Firestore emulator + AVD + 100 SDK clients must fit together on a 16 GB box.
export JAVA_TOOL_OPTIONS="-Xmx1400m"
sed -i 's/^hw.ramSize=.*/hw.ramSize=2048/' "$HOME/.android/avd/e2e_pixel.avd/config.ini" 2>/dev/null || true
if ! curl -s localhost:8080 >/dev/null; then
  # firebase-tools 13.x: v14+ requires JDK 21, this machine has 17
  setsid nohup npx -y firebase-tools@13.35.1 emulators:start --config firebase.e2e.json --project demo-e2e --only auth,firestore > "$LOGS/firebase-emulators.log" 2>&1 < /dev/null &
  for i in $(seq 1 60); do curl -s localhost:8080 >/dev/null && break; sleep 2; done
fi
if [ -n "${FIREBASE_ONLY:-}" ]; then echo "firebase emulators ready"; exit 0; fi
if ! adb devices | grep -q emulator-; then
  setsid nohup "$ANDROID_HOME/emulator/emulator" -avd e2e_pixel -no-window -no-audio -no-boot-anim -gpu swiftshader_indirect -no-snapshot -dns-server 127.0.0.1 > "$LOGS/android-emulator.log" 2>&1 < /dev/null &
  adb wait-for-device
  for i in $(seq 1 90); do [ "$(adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = 1 ] && break; sleep 4; done
fi
echo "env ready: $(adb devices | grep emulator-)"
# Production Cloud Functions are called by hostname (IdentifierFunctionsClient). Route every DNS lookup from the
# emulator to a local sink that answers NXDOMAIN, so the app can never reach a Google host (and fails fast).
pgrep -f e2e/fake_dns.py >/dev/null || (setsid nohup python3 e2e/fake_dns.py >"$LOGS/fake-dns.log" 2>&1 < /dev/null &)
E="adb -s emulator-5554"
$E root >/dev/null 2>&1 || true; sleep 2; $E wait-for-device
$E shell "iptables -t nat -F OUTPUT; iptables -t nat -A OUTPUT -p udp --dport 53 -j DNAT --to-destination 10.0.2.2:5354"
echo "DNS sink active"
