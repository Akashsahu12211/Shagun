# Deployment (work in progress)

## Private beta configuration

Use `SPRING_PROFILES_ACTIVE=staging`, a strong `JWT_SECRET`, database credentials, `OTP_DEV_CODE=123456`, and `BETA_ALLOWED_MOBILES` as a comma-separated list of Indian mobile numbers (for example `+919876543210,+919123456780`). Staging refuses to start without a valid non-empty list. Rate limiting is enabled and Swagger is disabled. Fixed OTP in any non-dev profile requires an allow-list; the prod profile continues to reject fixed OTP entirely. Do not combine `dev` with other profiles.

An allow-list is **not identity verification**: anyone who knows an allowed phone number and the fixed code can impersonate that account. Use only isolated test data, do not use real personal data, and replace the development `SmsSender` and fixed OTP before any public launch.

The deployment recipe, database backups and uploads configuration remain to be completed.
