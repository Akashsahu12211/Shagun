# Release 1.0 progress

Base: PR #2 (`fix/emulator-verification`, commit dec7bdf), which includes the unmerged v2 work from PR #1. Integration branch: `release/1.0`. Neither PR has been merged. Workspace: `C:\dev\shagun`.

## Checklist

- [ ] Closed-beta safety: staging allow-list on OTP request and verification, production guard, tests and deployment documentation.
- [ ] B1: host archive, received gifts, WhatsApp thanks, visibility, sorting and guest message editing.
- [x] B2: notifications and sender interface (in-app; no push provider configured).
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

Closed-beta safety is implemented but the deployment documentation is incomplete. `BetaAccessGuard` enforces the allow-list on OTP request/verify outside dev when a fixed code is configured, rejects mixed dev profiles and requires a valid list in staging. Staging enables rate limiting and disables Swagger. A real staging application startup without an allow-list failed as required; a production guard Spring context test rejected the fixed OTP. Full production application startup failed earlier because production has no `SmsSender` bean, so its precise guard failure was not observed there. Release branch CI run 47084914861 passed backend, staging E2E and both Flutter versions. A fixed code plus allow-list does not authenticate the owner of an allowed phone number; it is not safe for real-user data or public launch.

In progress: B1 on branch `feature/host-tools`, based on pushed `release/1.0` at e468949. Registry archive and soft-delete actions have confirmation; delete hides the registry from the host list, prevents reopening and new guest commitments, and preserves existing guest pick history. There is no in-app restore. An event lock serializes archive/delete with new reservations/pledges. A WhatsApp thank-you button builds a prefilled message naming the guest and gift; opening WhatsApp still needs emulator verification. Guests can read and edit their own active reservation or pledge messages, with ownership and length checks and a small-screen dialog test. Host can mark the whole gift received or undo it; marking requires every unit reserved or fully funded, and while received, new picks, withdrawal and edits are rejected. Migration V4 adds `gifts.received`. Host edit screen already supported visibility changes; event updates now use the same row lock as guest commitments, and API tests check privacy transitions and access. Host gift list can be sorted locally by priority or price; sorting is a display preference, not a persisted shared order. Dev API E2E: TOTAL 138 PASSED 138 FAILED 0, including delete/reservation concurrency; backend 20 tests passed. Flutter analyze passed with one non-fatal compatibility import info and 23 tests passed, including confirmations and sorting on 320x568 at 130% font. Emulator verification and a full B1 integration review remain. Do not treat B1 as complete or merge the branch yet.

Next: emulator-check archive, soft delete, received status, WhatsApp, message editing, privacy and sorting; complete B1 integration review and beta deployment documentation. Existing MySQL on port 3306 does not accept root/root; do not reset existing user data. A test-only container `shagun-v2-test-20261203` exposes port 3308. Dev test server on port 18082 was stopped after testing.

Known prior failure: Android build at the long original path failed `:app:mergeLibDexDebug` with `Not a directory` for JNI classes; substituted S: path also caused Kotlin mixed-root cache errors. A standalone short C: copy succeeded. No current failing test has been established on this new checkout.

## B1 verification update (4 December 2026)

Feature branch `feature/host-tools` at c4e4a4d passed CI run 47322253741: backend and Flutter 3.41.5/current stable. Three consecutive isolated MySQL E2E runs each reported TOTAL 138 PASSED 138 FAILED 0; backend reported 20 tests and Flutter 23 tests passed. Analyze passed with a non-fatal Cupertino compatibility import info. Testing uses the isolated MySQL container on port 3308 and a dev server on port 18082, never the existing database on 3306.

On Android emulator, in an isolated app installation and test database, two test accounts created and opened a registry; the guest reserved a gift, changed its message, and the host saw the update. Host sorting by price, mark received and undo, close, and delete were exercised. After deletion the guest saw `This registry is closed`. Screenshots are in `docs/screens/b1-*.png`. The thank-you button launched Chrome, but WhatsApp is not installed and the actual pre-filled message was not verified. Visibility changes and their access rules passed API tests but still need an emulator walkthrough. Guest pledge message editing was API-tested, not separately verified in the emulator. Therefore B1 is not yet fully verified or merged.

Next: verify visibility in the emulator, WhatsApp prefilled guest/gift text using an appropriate test setup without sending a message, and pledge message editing; perform B1 integration review and finish beta deployment documentation. Then run the required suite before pushing and merge the feature branch into `release/1.0` only after the remaining checks pass. Production remains blocked on real phone ownership verification; fixed OTP and an allow-list alone are unsafe for real users.

## B1 additional verification (4 December 2026)

The isolated Android test app successfully created a group pledge, edited its message and reopened the dialog with the updated message. The host changed registry visibility to Only me, saved it, reopened the details and saw the saved setting, then restored code visibility. API tests verify that privacy blocks guest access. Screenshots: `b1-pledge-message.png` and `b1-privacy.png`. WhatsApp was unavailable in the emulator, so the user has volunteered to check the pre-filled thank-you message on a real phone; that remains open and is not reported as passed. B1 can proceed to integration with that explicit manual follow-up. Staging smoke-test instructions have been added to `docs/DEPLOY.md`; the full production deployment and backup recipe remains open.

## Received-message consistency fix (4 December 2026)

Integration review found that the app hid message editing after a gift was marked received, but the reservation and pledge message APIs still accepted edits. Both APIs now reject such updates with `GIFT_RECEIVED` after checking ownership. Added four E2E checks; against a freshly started backend with isolated MySQL, three consecutive runs each reported TOTAL 142 PASSED 142 FAILED 0. Backend tests: 20 passed and package succeeded. Flutter analyze passed and all 23 tests passed. WhatsApp prefill remains assigned to the user for real-phone verification.

## Integration and B2 start (4 December 2026)

B1 was merged into `release/1.0` at 07fe408 and pushed. Feature CI run 47326411994 passed backend and both Flutter matrix jobs on commit 584e06a. Real-phone WhatsApp prefill verification remains assigned to the user and is not yet passed. The earlier notes saying not to integrate B1 are superseded by this explicitly deferred manual check.

B2 has started on `feature/notifications`: migration V5, notification entity/repository and a sender interface provide storage and a future push boundary. On an isolated MySQL database, all five migrations applied and the application health endpoint returned UP; backend tests and package passed. This is only the foundation: notification creation triggers, authenticated list/unread/mark APIs, mobile bell/list/navigation, integration tests and full end-to-end verification remain to be implemented. No push provider is configured.

## B2 notification implementation (4 December 2026)

On `feature/notifications`, in-app notifications are stored transactionally for guest reservations, pledges and cancellations to hosts and for host gift/event edits and closure to affected guests. The API supports paged lists, unread count, marking one or all read, with per-user ownership checks. Home and dashboard have a bell; the list supports paging and opens host guest details or a guest gift/registry. Unread count refreshes every 30 seconds while the bell is mounted; no external push is configured. Hosts cannot remove a gift with active guest picks under existing rules. Automated verification: backend 20 tests, Flutter 24 tests, analyze passed with one pre-existing info, and three consecutive API E2E runs each TOTAL 153 PASSED 153 FAILED 0. On an isolated emulator app and database, host reservation badge/list/tap and guest gift-edit notification/tap reached the expected screens. Emulator screenshots are in `docs/screens/b2-*.png`. The later 30-second badge refresh and list pagination changes were tested by analyze/widget checks, but not separately exercised on the emulator. CI on this branch and full B2 integration review remain pending. B1 WhatsApp prefill remains for the user to test on a real phone.

## B2 integration (4 December 2026)

`feature/notifications` was merged into `release/1.0` at c4c2528. Feature CI 47328417227 and release CI 47328702992 both passed the backend job and Flutter stable/3.41.5 jobs. After the merge, backend tests (20), Flutter tests (24), analyze and API E2E (153/153) passed again locally. The emulator verified host and guest notification navigation; pagination and the 30-second refresh have not been manually exercised. These are in-app notifications, not device push notifications. B1 real-phone WhatsApp prefill remains to be checked by the user. Next feature is B3 photos and secure upload.

## B3 photo implementation in progress (4 December 2026)

On `feature/photos`, authenticated uploads accept JPEG/PNG/WebP up to 3 MiB, verify file signatures and decoded dimensions, re-encode to metadata-free PNG at up to 1200 pixels, limit concurrent decoding and restrict successful uploads per account/day. Random local filenames, owned attachment checks, public cached file URLs, a 2-day orphan grace period and a nightly cleanup are implemented. `UPLOAD_DIRECTORY` is configurable; the local Compose full profile supplies a named persistent volume. Registry cover and gift photo selection use the Android photo picker with client-side resizing/quality, and the images appear in existing gift views, registry header and share card with emoji fallback. Upload URLs are public to anyone who knows them; do not store sensitive photos. This is not a claim of public-launch readiness.

Validation: 28 backend tests passed (including metadata, format, dimension and cleanup tests); Flutter analyze passed with one pre-existing info and 26 Flutter tests passed, including small-screen photo forms. Three E2E runs each reported TOTAL 164 PASSED 164 FAILED 0, including upload size, daily limits, ownership and cover/gift access. Compose configuration validates. Android emulator build with the new picker is still running and real gallery selection, upload/display, release-branch integration and GitHub CI are not yet verified. Next: finish emulator testing, verify the cleanup and storage behaviour in integration, inspect CI on both Flutter versions, fix failures and merge only after verification. B1 WhatsApp prefill still awaits the user's phone test.

## B3 emulator and verification update (4 December 2026)

The Android emulator using an isolated test app and database selected a photo from the system gallery, saved it as a registry cover, displayed it on the wishlist and share card, and selected and saved a gift photo that appeared in the host gift list. Screenshots: `docs/screens/b3-*.png`. Backend package passed 29 tests; Flutter passed 26 tests, including small-screen photo forms at 200% text scale. CI run 47381142994 passed backend and both Flutter versions for commit 65e4b76; later changes require a new CI run. The cleanup logic has unit coverage, but its scheduled execution against a real database has not yet been verified. The phone WhatsApp prefill check remains with the user. B3 remains in progress pending current CI and integration verification.
After rebuilding with the decoder fix, three consecutive API E2E runs each passed 164/164. Flutter analyze with --no-fatal-infos exited successfully; plain flutter analyze exits 1 because of an existing unnecessary-import info in app_theme.dart.

## QR card download (4 December 2026)

On `feature/photos`, the share screen now offers an Android save dialog for a 900x1200 PNG registry card with Shagun branding, event details, the QR and registry code. Emulator test: saved the file to Downloads, opened it, and OpenCV decoded `shagun://r/photo-demo-3abv` from the saved image. This confirms the encoded value only; B4 deep-link handling remains to be implemented and verified. Example: `docs/screens/qr-card-example.png`. Flutter 29 tests passed, including PNG generation, save/cancel and 320dp/200% text layout. Android debug build passed. Flutter analyze --no-fatal-infos passed with the pre-existing app_theme.dart unnecessary import info. iOS saving is not implemented. B3's database-backed cleanup integration check and release integration remain open; WhatsApp verification remains with the user.

## B3 cleanup database verification (4 December 2026)

A dedicated MySQL integration test now invokes the real transactional cleanup service and verifies that an old unreferenced upload and file are removed, while a recent upload and images referenced by an event cover or gift remain. It only accepts a database explicitly named `shagun_cleanup_it`, uses a temporary storage directory, and runs in CI separately from unit tests. The test passed against isolated MySQL 8.4. This exercises the cleanup method directly, not the 03:45 scheduler trigger itself. Backend unit tests: 29 passed; Flutter tests: 29 passed; analyze with --no-fatal-infos passed with the pre-existing import info. Feature-branch CI and release integration remain pending. QR card download is Android only and B4 deep-link handling is still open. WhatsApp prefill remains for the user's phone test.

## B3 integration (4 December 2026)

`feature/photos` has been merged into `release/1.0`. Feature CI 47388018163 passed backend, its dedicated MySQL photo-cleanup integration test, and both Flutter versions. Locally, 29 backend unit tests, the cleanup integration test, 29 Flutter tests and three consecutive API E2E runs (164/164 each) passed. The cleanup method was invoked directly; the nightly scheduler trigger itself was not timed. Android emulator verified gallery cover/gift upload and QR-card saving; the saved QR decoded to the test registry URI. Android QR card saving is implemented; iOS is not. Release branch CI is pending. Next: B4 deep links (including making QR links open the app), then remaining launch phases. WhatsApp prefill remains for the user to test on a real phone. Public launch still requires real phone ownership verification; the fixed OTP is not safe for real users.

## B5 account controls in progress (4 December 2026)

B4 feature CI 47390935984 passed backend and both Flutter versions; B4 remains on its own branch pending Android HTTPS/domain verification and is not in release/1.0. On `feature/account-controls`, a `POST /me/logout-all` increments a database-backed token version and revokes refresh sessions. JWT authentication checks the user version for every authenticated request, and token issuance/rotation and global logout serialize on the user row. Legacy tokens without a version are treated as version zero, preserving sessions until a global logout. Profile has a confirmation before logging out on all devices. Locally, 30 backend tests, 30 Flutter tests and three E2E runs (168/168 each) passed; the API checks two sessions, re-login, and a logout/refresh race. Flutter analyze --no-fatal-infos reports one pre-existing import info. This feature has not yet been Android-emulator tested; CI is pending.

Account deletion and legal pages are NOT implemented. An audit found activity records store actor names without user IDs and notification text embeds user names; historical rows cannot be reliably attributed by name. Design and verify privacy-safe treatment of historical copies, user messages, hosted registries, photos and other people's gifts before exposing a deletion action. Do not describe simple user-row anonymization as complete deletion. B4 verified HTTPS/domain and B1 phone WhatsApp check remain open; fixed OTP is not safe for public launch.

## B5 session and attribution verification (5 December 2026)

In an isolated emulator and MySQL test account, the Profile > Log out on all devices confirmation returned to the login screen; the test user's token version advanced to 1 in the database. Feature CI 47392568002 passed the prior logout implementation. New migration V9 records actor user IDs on newly created activities and notifications, including host actions, without trying to guess ownership of old records. A real MySQL test verifies two people with the same display name remain distinguishable and notification sender and recipient are separate; cleanup and attribution integration tests both passed. In an isolated E2E database, 37 new activities and 59 new notifications each had a non-null actor ID. On this revision 32 backend unit tests and 30 Flutter tests passed; three API E2E runs each passed 168/168; Android debug build passed. GitHub CI for the attribution change is pending.

Account deletion remains unimplemented: legacy activity and notification rows contain unlinked names and cannot be reliably attributed by matching display names. Deletion of photos, personal messages and hosted-event content, plus legal text and effects on other users' commitments, also require implementation and verification. Do not claim deletion is ready. B4's external HTTPS association remains unverified and WhatsApp prefill still needs the user's phone test. The current fixed OTP is not safe for public launch.

## B5 legal and deletion draft (5 December 2026)

Added clearly labeled unpublished working drafts in `docs/legal/` for the privacy policy, terms and account-deletion process. They describe the current app's data and known gaps without claiming that account deletion exists or inventing an operator, contact, retention schedule or service providers. Google Play's published policy requires both in-app and external account-deletion request paths and associated data deletion, with accurate disclosures for any legitimate retention. Drafts are not linked in the app or published because they are incomplete. Operator identity/contact, actual deployment/providers, retention and the implemented deletion flow require completion and review before launch.

Account deletion is not implemented. Legacy activity/notification copies lack reliable actor IDs; account deletion must cover those, free-text content, photos, logs, backups and other users' commitments without falsely claiming erasure or misidentifying another user. B4 HTTPS domain association and the user's WhatsApp phone test remain open; the fixed OTP must be replaced before public use. Feature CI 47490431213 passed backend and both Flutter versions for the prior attribution changes.

## B5 deletion preflight in progress (5 December 2026)

Added an internal, read-only `DeletionPreflight` service. It counts known account-linked records and separately reports all historical activity/notification rows with no actor ID, without guessing ownership or changing data. Counts are partial: free text, logs, caches, backups and external systems are not covered, so the result must never be treated as proof of deletion. It is not exposed in the app or API. A dedicated MySQL integration test checks linked versus legacy rows, equal display names and that the read does not change records; CI runs it with the existing database integration tests. The preceding legal drafts remain unpublished.

Deletion itself, the user-visible confirmation, external request route, removal/anonymization rules and verified treatment of legacy names, free text, photos, backups and other users' commitments are still unimplemented. Do not report account deletion or Play compliance as complete. The user has volunteered to test WhatsApp prefill; B4 domain/HTTPS association remains open. Fixed OTP must be replaced before real-user or public launch.

## B5 attributed data cleanup building block (5 December 2026)

Added an internal `AttributedDataScrubber` that requires a caller-managed transaction and locks the target user. It removes activities reliably attributed to that user, notifications authored by or addressed to that user, and clears that user's reservation/pledge messages while retaining the commitments and amounts. There is no API or UI that invokes it. The dedicated MySQL integration test verifies that two users sharing a name remain distinct, the other user's messages and commitments remain intact, unattributed legacy rows remain untouched, and all changes roll back together on failure. Five MySQL integration tests, 32 backend unit tests and 30 Flutter tests passed; three API E2E runs each passed 168/168. CI for this change is pending.

This building block is not account deletion. It does not remove or anonymize the account, revoke sessions, handle old unattributed rows, hosted content, uploaded images, arbitrary free text, logs, backups or external requests. Concurrent in-flight writes must be serialized against the complete deletion operation; the user-row lock here alone is not proof of that. Implement and verify these remaining parts, real phone ownership verification and the external request route before exposing a deletion control or claiming compliance. B4 HTTPS association and the user's WhatsApp prefill test remain open.

## B5 account deletion implementation (5 December 2026)

On `feature/account-controls`, Profile offers confirmed account deletion, logout on all devices and in-app privacy, terms and deletion-help pages; login links to the privacy policy and terms. Deletion revokes sessions, removes identifiers, clears attributable activity and messages, closes hosted registries, and queues uploaded files for retryable removal. Other people's commitments and amounts remain. When any historical activity or notification lacks an actor ID, deletion returns a support-required error instead of guessing whose data to erase. The provided support email is in the help text and unpublished external pages under `docs/site/`.

Validation: 33 backend unit tests, seven MySQL integration tests, 34 Flutter tests and three consecutive API E2E runs (178/178 each) passed; Flutter analyze passed with one existing informational warning. The Android emulator verified deletion of an isolated test account and return to login; logout-all and the privacy page were also exercised. Concurrent account deletion, uploads, reservations and OTP requests are covered by the API tests. GitHub CI for this revision is pending.

This is not public-launch completion: the external pages are not hosted, legal text and retention/backup handling need review and operation, and legacy records need a safe support process. The development OTP does not verify phone ownership. B4 HTTPS domain association remains unverified; the user will test WhatsApp prefill on a real phone. Do not claim all requests can be automatically fulfilled or that backups and cached photos are immediately erased.

## B5 profile arrangement (5 December 2026)

The Profile page now groups account details, privacy information, session controls and account deletion under separate headings. The deletion option is last and retains its confirmation; legal options have distinct icons. Flutter analyze succeeds with one existing informational warning, all 34 Flutter tests passed and three API runs passed 178/178. The user will handle suitable manual launch tasks later; this does not remove the external account-deletion, legacy-data and OTP launch dependencies described above. B6 localization has not yet been implemented.

## B5 cleanup test refinement (5 December 2026)

The cleanup integration test now models a reservation on one gift and group pledges on a separate gift, matching actual app rules. It confirms the unrelated user's messages and both gifts' commitment totals survive, unattributed historical rows are left untouched, and rollback restores every change. Feature CI 47498966425 passed for the preceding commit; the refined test passed locally along with 32 backend tests, five MySQL integration tests, 30 Flutter tests and three 168/168 E2E runs. CI for this documentation/test-only follow-up is pending. Actual account deletion and all previously documented gaps remain open; the scrubber has no API or UI.
