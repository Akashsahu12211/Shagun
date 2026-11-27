# Testing Shagun

## What gets tested
| Layer | How | Where |
|---|---|---|
| Backend unit tests | `mvn test` | `backend/src/test` (gift status rules, phone normalisation, registry code generator) |
| Backend end-to-end (real MySQL + real HTTP) | `python3 scripts/e2e_test.py` | ~100 checks: OTP login, rate limits, token rotation, event/gift rules, reserve/cancel, group pledges, host permissions, dashboard numbers, SSRF guard, **concurrency (10 guests racing for one gift)** |
| Flutter | `flutter analyze` + `flutter test` | `mobile/test` |

## Requirements
JDK 21, Maven 3.9+, MySQL 8 (root / root on localhost:3306, or `docker compose up -d`), Python 3. Flutter is optional.

## Everything in one command (from the repository root)
```bash
bash scripts/run_all.sh
```
Logs and results are written to `test-results/`:
`backend-unit-tests.log`, `backend-build.log`, `backend-run.log`, `e2e.log`, `e2e_results.json`, `flutter.log`.

## Step by step
```bash
# 1. database
docker compose up -d                      # or start your own MySQL 8 (root/root)

# 2. backend unit tests
cd backend && mvn -B test

# 3. run the API (dev profile: OTP is always 123456)
mvn -B -DskipTests package
java -jar target/shagun-api-0.1.0.jar &
curl http://localhost:8080/actuator/health          # {"status":"UP"}

# 4. end-to-end tests (second terminal, repository root)
python3 scripts/e2e_test.py                          # prints PASS / FAIL per case, exit code 1 on failure

# 5. Flutter
cd mobile && flutter pub get && flutter analyze && flutter test
```

## Fresh Ubuntu machine (e.g. a cloud sandbox)
```bash
sudo apt-get update && sudo apt-get install -y openjdk-21-jdk maven mysql-server python3 curl unzip
sudo service mysql start
sudo mysql -e "ALTER USER 'root'@'localhost' IDENTIFIED WITH mysql_native_password BY 'root'; FLUSH PRIVILEGES;"
unzip shagun.zip && cd shagun && bash scripts/run_all.sh
```
