# Release 1.0 progress

Base: PR #2 (`fix/emulator-verification`, commit dec7bdf), which includes the unmerged v2 work from PR #1. Integration branch: `release/1.0`. Neither PR has been merged. Workspace: `C:\dev\shagun`.

## Checklist

- [ ] Closed-beta safety: staging allow-list on OTP request and verification, production guard, tests and deployment documentation.
- [ ] B1: host archive, received gifts, WhatsApp thanks, visibility, sorting and guest message editing.
- [ ] B2: notifications and sender interface.
- [ ] B3: secure image upload, processing, storage and UI.
- [ ] B4: Android deep links, post-login routing and hosting documentation/site.
- [ ] B5: account deletion, logout everywhere, profile and legal pages.
- [ ] B6: complete Hindi/English localization and layout tests.
- [ ] B7: screen polish, accessibility, refresh and offline handling.
- [ ] Android release signing/configuration, branded assets, APK and AAB builds.
- [ ] Global Flutter errors; backend logging, validation, hardened container and backup notes.
- [ ] Deployment and launch documentation, load test and performance pass.
- [ ] Complete backend, Flutter and three consecutive E2E runs; both Flutter CI versions green.
- [ ] Emulator verification for all flows, release APK and at least 25 screenshots.
- [ ] Update README and open release PR with results and remaining user actions.

## Current status

PR #2's last recorded CI passed backend and Flutter 3.41.5/current stable. Its Android debug build succeeded from a short C: path, but host/guest and small-screen emulator flows were not completed and PR #2 remains draft. The user has stated PRs #1 and #2 are verified; the actual prior emulator limitations are retained here for accurate handover.

In progress: closed-beta safety. `BetaAccessGuard` enforces the allow-list on OTP request/verify outside dev when a fixed code is configured, rejects mixed dev profiles and requires a valid list in staging. Staging enables rate limiting and disables Swagger. Backend `mvn test`: 20 passed; isolated staging E2E (`BETA_E2E=1`, API port 18081, disposable schema `shagun_beta_check` on Docker MySQL port 3308): TOTAL 4 PASSED 4 FAILED 0. Dev E2E on port 18082: TOTAL 101 PASSED 101 FAILED 0; Flutter 3.41.5 analyze passed with one non-fatal compatibility import info and 17 tests passed. A real staging application startup without an allow-list failed as required; a production guard Spring context test rejected the fixed OTP. A full production application startup failed earlier because production has no `SmsSender` bean, so its precise guard failure was not observed there. CI includes the staging checks and now runs on release/1.0 pushes, but has not yet run on this commit. `docs/DEPLOY.md` is incomplete. A fixed code plus allow-list does not authenticate the owner of an allowed phone number, so this is not safe for real-user data or public launch.

Next: push release/1.0 and verify its CI, then complete beta documentation before ticking the first item. Then implement B1 on its feature branch. Existing MySQL on port 3306 does not accept root/root; do not reset existing user data. A test-only container `shagun-v2-test-20261203` exposes port 3308; staging and dev test servers on ports 18081 and 18082 have been stopped.

Known prior failure: Android build at the long original path failed `:app:mergeLibDexDebug` with `Not a directory` for JNI classes; substituted S: path also caused Kotlin mixed-root cache errors. A standalone short C: copy succeeded. No current failing test has been established on this new checkout.
