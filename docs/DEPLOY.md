# Deployment (work in progress)

## Android release signing and API URL

Release builds require an explicit HTTPS `API_BASE_URL`, a registry link host and an upload signing key. Debug builds can still use a local HTTP backend. Generate and securely back up your own upload key before publishing; do not use a test or debug key for Play Store releases. Copy `mobile/android/key.properties.example` to `mobile/android/key.properties` and fill it with the local key path, alias and passwords. Keep the file and the keystore private and out of Git. The `storeFile` path in this example is relative to `mobile/android/app`.

From `mobile/`, use the HTTPS endpoint of the actual deployed backend:

```powershell
flutter build appbundle --release --dart-define=API_BASE_URL=https://your-domain.example/api/v1 --dart-define=SHARE_LINK_HOST=links.example
flutter build apk --release --dart-define=API_BASE_URL=https://your-domain.example/api/v1 --dart-define=SHARE_LINK_HOST=links.example
```

The example domains are placeholders, not working services. Set the link host to the same host used in the backend's `SHARE_BASE_URL`; domain ownership and Android association must be configured as described in `docs/APP_LINKS.md`. The release build rejects missing or duplicate link hosts, missing, duplicate or non-HTTPS API URLs, and refuses to fall back to the Android debug signing key. Build-time URL validation and Android network policy prevent ordinary cleartext requests in release builds; verify the installed release against your real HTTPS endpoint. Upload-key management, Play App Signing, real OTP delivery and production deployment still require setup before public launch.

## Private beta configuration

Use `SPRING_PROFILES_ACTIVE=staging`, a strong `JWT_SECRET`, database credentials, `OTP_DEV_CODE=123456`, and `BETA_ALLOWED_MOBILES` as a comma-separated list of Indian mobile numbers (for example `+919876543210,+919123456780`). Staging refuses to start without a valid non-empty list. Rate limiting is enabled and Swagger is disabled. Fixed OTP in any non-dev profile requires an allow-list; the prod profile continues to reject fixed OTP entirely. Do not combine `dev` with other profiles.

An allow-list is **not identity verification**: anyone who knows an allowed phone number and the fixed code can impersonate that account. Use only isolated test data, do not use real personal data, and replace the development `SmsSender` and fixed OTP before any public launch.

The deployment recipe, database backups and uploads configuration remain to be completed.

### Photo storage

`UPLOAD_DIRECTORY` selects a writable persistent directory for processed images (default `./uploads` relative to the backend working directory). `UPLOAD_DAILY_LIMIT` sets the number of successful uploads per account per UTC day (default 30). The local full Docker Compose profile uses the `shagun-upload-data` volume at `/app/uploads`. Preserve and back up this volume together with the database; deleting or replacing either without the other can leave broken image links. Image URLs under `/files/` are publicly readable to anyone who has the URL and are cached for up to a year; avoid storing sensitive photos. Unused tracked uploads older than two days are removed by a nightly job, in batches of up to 100. Local disk is per server; a multi-instance deployment needs shared persistent storage or a different `FileStorage` implementation.

Account deletion removes access to uploaded image URLs immediately and puts the corresponding stored filenames in `pending_file_deletions`. A scheduled worker retries physical file removal every minute, in batches of 100; monitor this queue and the application logs for failures. Keep the queue, database and persistent image storage available across restarts. Backups, CDN and third-party caches are separate copies and need their own documented retention and deletion-on-restore procedures. Test and configure those procedures before accepting real user data.

The in-app deletion path currently refuses automatic deletion when any legacy activity or notification lacks an actor ID, to avoid misidentifying people with the same name. It directs the user to `akashsahu4252@gmail.com` for assistance; an operator must establish a reliable identity-verification and legacy-data remediation procedure. Publish `docs/site/account-deletion.html`, `privacy.html` and `terms.html` on an operator-controlled HTTPS site after reviewing them against actual providers and retention. A local file or an unmonitored email address is not a functioning public request route.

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

