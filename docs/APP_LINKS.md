# Registry links and Android App Links

Shagun accepts old `shagun://r/<code>` links and configured HTTPS links at `/r/<code>`. The backend generates an HTTPS share link and encodes the same link in new QR cards; the registry code remains in the message as a fallback. These links are not public until you control the chosen HTTPS host and publish the landing page and Android association file. `shagun.app` is only the current default; ownership and availability have not been established.

The public information pages are hosted separately at the GitHub Pages project site: [privacy policy](https://akashsahu12211.github.io/Shagun/privacy.html), [account deletion](https://akashsahu12211.github.io/Shagun/account-deletion.html), and [terms](https://akashsahu12211.github.io/Shagun/terms.html). The `gh-pages` branch contains only the public information pages; update it when these pages change. This project-subpath site does not provide the host-root Android association file needed for App Links and must not be used as `SHARE_BASE_URL`.

## Configure a host you control

1. Choose an HTTPS host. For free GitHub Pages hosting, a user site lives at `https://<username>.github.io`; it is a different hostname from a custom domain. Enable Pages for the source branch of the `<username>.github.io` repository. Copy the contents of `docs/site/`, including hidden `.nojekyll` and `.well-known`, to the **root** of that site and publish it. `404.html` handles direct `/r/<code>` requests on GitHub Pages. Do not put the site in a project subpath: Android App Links and `/.well-known/assetlinks.json` need the host root.
2. Set backend `SHARE_BASE_URL` to that origin, for example `https://<username>.github.io` (no subpath). Pass the same hostname using `--dart-define=SHARE_LINK_HOST=<username>.github.io`; the Android manifest and Flutter parser both use this value. If a `SHARE_LINK_HOST` environment variable is set, it must match. For example, in PowerShell:

   ```powershell
   flutter build apk --debug --dart-define=SHARE_LINK_HOST=<username>.github.io
   ```

   Rebuild whenever this host changes. The Android manifest and Flutter validation must agree with the backend. Default `shagun.app` is a placeholder, not proof of ownership.
3. Get the SHA-256 certificate fingerprint of the key that signs the installed app. For a local keystore, run `keytool -list -v -keystore <path-to-keystore> -alias <alias>` and copy the SHA256 value. For an app signed by Google Play, use the **app signing** certificate in Play Console, not the upload certificate. Protect the keystore and never commit passwords or private keys.
4. Replace `REPLACE_WITH_SIGNING_CERTIFICATE_SHA256` in `.well-known/assetlinks.json` with the colon-separated SHA-256 fingerprint. Verify that `package_name` matches the final Android application ID. During key rotation, publish an entry for every currently valid signing certificate. Publish the file at `https://<host>/.well-known/assetlinks.json` over HTTPS as JSON, without a redirect or access restriction.
5. Install the correctly signed build. Android verifies the host asynchronously; use `adb shell pm get-app-links com.shagun.shagun` and Android's app-link settings to inspect its state. Test both cold and warm starts, both logged-in and logged-out, including a new user's profile setup. A placeholder or debug fingerprint does not verify a production-signed app.

The landing page offers an explicit Open Shagun button and a Play Store link using the current application ID. The Play Store link only works once an app with that ID is published. Replace or hide it if the final ID or store state changes. The site does not prove an app is installed or that a registry exists. Never rely on the QR alone: retain the code in the invitation.
