# Deployment (work in progress)

## Private beta configuration

Use `SPRING_PROFILES_ACTIVE=staging`, a strong `JWT_SECRET`, database credentials, `OTP_DEV_CODE=123456`, and `BETA_ALLOWED_MOBILES` as a comma-separated list of Indian mobile numbers (for example `+919876543210,+919123456780`). Staging refuses to start without a valid non-empty list. Rate limiting is enabled and Swagger is disabled. Fixed OTP in any non-dev profile requires an allow-list; the prod profile continues to reject fixed OTP entirely. Do not combine `dev` with other profiles.

An allow-list is **not identity verification**: anyone who knows an allowed phone number and the fixed code can impersonate that account. Use only isolated test data, do not use real personal data, and replace the development `SmsSender` and fixed OTP before any public launch.

The deployment recipe, database backups and uploads configuration remain to be completed.

### Local staging smoke test (PowerShell)

Use an isolated MySQL database and test accounts only. Do not run these commands against an existing production database. Set `DB_URL` to its JDBC URL and `DB_USER`/`DB_PASSWORD` to the account created for that database. Set a strong, unique `JWT_SECRET` through your secret manager; do not commit it or paste it into logs.

```powershell
$env:SPRING_PROFILES_ACTIVE = 'staging'
$env:OTP_DEV_CODE = '123456'
$env:BETA_ALLOWED_MOBILES = '<test-mobile-1>,<test-mobile-2>'
$env:DB_URL = 'jdbc:mysql://127.0.0.1:3308/shagun_staging?createDatabaseIfNotExist=true&useSSL=false&allowPublicKeyRetrieval=true&serverTimezone=UTC'
$env:DB_USER = '<database-user>'
$env:DB_PASSWORD = '<database-password>'
$env:JWT_SECRET = '<strong-random-secret>'
cd backend
mvn -B -DskipTests package
java -jar target/shagun-api-0.1.0.jar
```

Confirm `/actuator/health` is UP, Swagger is unavailable, an unlisted number gets a 403 on both OTP request and verification, and a listed test number can sign in. To exercise the automated staging checks, run `python scripts/e2e_test.py http://localhost:8080/api/v1` with `BETA_E2E=1`, `BETA_TEST_ALLOWED_MOBILE` set to a listed number and `BETA_TEST_DENIED_MOBILE` to an unlisted number. Keep access to the staging server restricted to the test team. Back up the database before applying migrations or deploying an update; the full deployment and recovery recipe remains future work.

