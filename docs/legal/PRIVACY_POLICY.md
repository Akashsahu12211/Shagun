# Shagun privacy policy — working draft

**Not ready for publication.** The operator must identify the business or individual responsible for Shagun, choose hosting and service providers, define and implement retention and deletion periods, and have this text reviewed for the launch jurisdiction. The supplied privacy contact is `akashsahu4252@gmail.com`. Do not present this draft as a completed privacy policy.

## Information the current app handles

- Account information: mobile number and profile name; authentication and session records, including OTP-related records and refresh-token hashes.
- Registry information: occasion, title, date, city, visibility, registry code, optional messages, gifts and product links.
- Guest activity: reservations, pledge amounts, cancellation status, optional messages, activity and notifications. Hosts can see a guest's name, mobile number and message for active commitments to their registries. Guests can see registry and gift information when access is allowed.
- Photos: registry and gift images uploaded by users. Uploaded images are re-encoded and stored by the backend. Anyone with an image's URL can access it without signing in; it can be cached by recipients and intermediaries. Do not upload sensitive photos.
- Device access: the app can use the camera to scan a registry QR code and opens the system photo picker when you choose an image. Review the deployed app and any third-party libraries for additional data access before publication.
- Technical information: application logs and request metadata needed to operate the service. Development mode logs fixed OTP messages and phone numbers; it is for isolated testing, not a public service.

The app records pledges only. It does not process a payment or transfer money. The app can open external product links and sharing apps; those services have their own policies.

## Use and sharing

The app uses this information to sign users in, operate registries, show gift availability, record reservations and pledges, provide notifications, and support service security. Registry hosts and guests receive the information described above according to the registry's visibility and their role. The final operator must document its actual hosting, storage, messaging, analytics, support and other providers and any additional uses or recipients before launch. Do not add unverified statements that data is never shared.

## Retention and deletion — incomplete

The in-app account deletion implementation is under test and the external request page has not been deployed. Some older activity and notification text contains names without a reliable link to the author; new records include actor identifiers. Uploaded-image URLs are public, and backups, logs and cached copies also need a deletion and retention policy. The operator must complete and test deletion, establish actual retention periods for primary data, backups and logs, describe any legally justified retention, and provide both an in-app and a working external request route before publication.

## Contact and changes — operator to complete

Add the operator's legal identity, effective date, applicable rights and a genuine request process after these have been established. Confirm the supplied email is monitored. Describe material changes and how users will be notified based on the deployed service. No legal commitment is asserted in this draft.
