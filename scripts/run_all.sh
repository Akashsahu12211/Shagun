#!/usr/bin/env bash
# One-shot test run: MySQL -> backend unit tests -> build -> start API -> E2E API tests -> Flutter analyze/tests.
# Usage: bash scripts/run_all.sh        (run from the repository root)
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$ROOT/test-results"
mkdir -p "$OUT"
cd "$ROOT"

echo "=== 1. MySQL ==="
if (echo > /dev/tcp/127.0.0.1/3306) 2>/dev/null; then
  echo "MySQL already listening on 3306"
elif command -v docker >/dev/null 2>&1; then
  docker compose up -d && echo "waiting for MySQL..." && for i in $(seq 1 40); do (echo > /dev/tcp/127.0.0.1/3306) 2>/dev/null && break; sleep 2; done
else
  echo "No MySQL on :3306 and no docker. Install MySQL 8 (user root / password root) and re-run."; exit 2
fi

if [ "${RESET_DB:-0}" = "1" ] && command -v mysql >/dev/null 2>&1; then
  mysql -uroot -proot -e "DROP DATABASE IF EXISTS shagun" 2>/dev/null && echo "database reset"
fi
pkill -f shagun-api-0.1.0.jar >/dev/null 2>&1 || true

echo "=== 2. Backend unit tests (mvn test) ==="
(cd backend && mvn -B test) > "$OUT/backend-unit-tests.log" 2>&1; echo "exit=$?"; tail -n 25 "$OUT/backend-unit-tests.log"

echo "=== 3. Build + start backend ==="
(cd backend && mvn -B -DskipTests package) > "$OUT/backend-build.log" 2>&1 || { echo "BUILD FAILED"; tail -n 60 "$OUT/backend-build.log"; exit 1; }
(cd backend && java -jar target/shagun-api-0.1.0.jar > "$OUT/backend-run.log" 2>&1 &) 
for i in $(seq 1 60); do curl -fs http://localhost:8080/actuator/health >/dev/null 2>&1 && break; sleep 2; done
curl -fs http://localhost:8080/actuator/health || { echo "BACKEND DID NOT START"; tail -n 80 "$OUT/backend-run.log"; exit 1; }
echo

echo "=== 4. End-to-end API tests ==="
python3 scripts/e2e_test.py 2>&1 | tee "$OUT/e2e.log"
E2E=${PIPESTATUS[0]}

pkill -f shagun-api-0.1.0.jar >/dev/null 2>&1 || true

echo "=== 5. Flutter (analyze + unit tests) ==="
FLUTTER=0
if command -v flutter >/dev/null 2>&1; then
  (cd mobile && flutter pub get && flutter analyze --no-fatal-infos --no-fatal-warnings && flutter test) 2>&1 | tee "$OUT/flutter.log"
  FLUTTER=${PIPESTATUS[0]}
  echo "flutter exit=$FLUTTER"
else
  echo "flutter not installed - skipped"
fi

echo "=== DONE. Logs are in test-results/ (e2e exit code: $E2E) ==="
if (( E2E != 0 )); then exit "$E2E"; fi
exit "$FLUTTER"
