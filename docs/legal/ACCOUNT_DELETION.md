# Shagun account deletion — implementation and publication draft

**Work in progress; not ready for publication.** The account deletion implementation and an external email-request page are being tested. The contact supplied for Shagun support is `akashsahu4252@gmail.com`. The web page must be deployed and its request-handling and identity-verification process operated before it can be described as a functioning external route.

## Work required before release

1. The authenticated in-app deletion flow now asks for confirmation and has automated and emulator coverage. Deploy and operate the external email-request page. Define how an external requester proves ownership without exposing their number or letting another person delete their account.
2. Revoke existing access and refresh sessions, remove or properly anonymize account identifiers and profile data, and handle OTP, audit, notification and application logs. The development fixed OTP is not proof of phone ownership and must be replaced before public use.
3. Handle hosted registries, gifts, photos, guest commitments and user-written messages without leaving orphaned data or incorrectly modifying another person's records. Document any data retained, the specific reason and actual retention period. Do not assert that historical data is erased until that is true.
4. Resolve older activity and notification text that copied display names without a user ID. When any such legacy records exist, automatic deletion is blocked and the app directs the user to support; matching a name alone can affect an unrelated person with the same name. Newer records have an actor ID, but legacy records and data written into free text require a safe, tested remediation process.
5. Address public image URLs, storage failures, caches, application logs and backups, including backup expiration or deletion-on-restore. Specify actual completion timelines only once they are operationally supported.
6. Provide the operator identity, support/privacy contact and request handling instructions. Publish the finished page at a stable public HTTPS URL; link it in the app and Play Console, and ensure it is accurate and accessible without requiring app installation.

Google Play's account-deletion requirements are described in its [User Data policy](https://support.google.com/googleplay/android-developer/answer/10144311) and [account deletion guidance](https://support.google.com/googleplay/android-developer/answer/13327111). These documents are guidance for completing the work, not evidence that Shagun currently complies.
