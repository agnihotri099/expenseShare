#!/usr/bin/env bash
# Full pipeline: env → UI suite (idle) → 100-user stress + UI suite under load → scaling runs → edge cases → report.
set -uo pipefail
cd "$(dirname "$0")/.."
R=e2e/results; mkdir -p $R/logs
e2e/start_env.sh
# Each test group runs in its own app process (fresh Dart VM / Firebase state), like a user relaunching the app.
drive() { # $1 label, $2 reseed-per-group (1|0)
  for g in A B C D E; do
    [ "$2" = 1 ] && ( cd e2e/load && node seed.mjs >/dev/null 2>&1 )
    E2E_LABEL=$1-$g flutter drive --driver=test_driver/integration_test.dart --target=integration_test/app_e2e_test.dart \
      --dart-define=E2E_ONLY=$g -d emulator-5554 > $R/logs/drive-$1-$g.log 2>&1
  done
}
( cd e2e/load && npm ci --no-audit --no-fund >/dev/null 2>&1 || npm install --no-audit --no-fund >/dev/null )
rm -rf $R/screenshots $R/ui-results-*.json $R/scale-*.json
echo "== UI suite, idle backend"; drive idle 1
echo "== UI suite WHILE 100 users run"
( cd e2e/load && node seed.mjs && NO_CLEAR=1 OUT=../results/load-results.json node stress.mjs > ../results/logs/stress.log 2>&1 ) &
STRESS=$!; sleep 25; drive load 0; wait $STRESS
echo "== scaling runs"
for n in 10 50; do ( cd e2e/load && USERS=$n OUT=../results/scale-$n.json node stress.mjs > ../results/logs/scale-$n.log 2>&1 ); done
echo "== edge cases"; ( cd e2e/load && node edge.mjs > ../results/logs/edge.log 2>&1 )
node e2e/report/generate_report.mjs
