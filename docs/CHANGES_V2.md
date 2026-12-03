# Shagun v2 change notes

## v2 - UX, joined registries, scale & operations
**Guest flow**
- Registries a guest opened or picked gifts in are now saved (`GET /me/registries`): shown on Home ("Registries you joined"),
  in My Gifts > Registries and on the Join page ("Recently opened"). No more retyping the code to pick another gift.
- Registry page: search, filters (All / Available / Group gifts / My picks), event countdown, sticky "N picks" bar, picks sheet.
- Gift page: "More from this registry" strip, "Pick another gift", success sheet after reserving.
- Join no longer replaces the page, so Back returns to where you were.

**UX / stability (Swiggy-Zomato style)**
- Home: greeting, search-style code bar, your registries and joined registries carousels, how-it-works.
- Gift cards size to their content (no fixed heights), text scaling capped at 130%, slide transitions with swipe-back,
  hero animation gift list -> gift page, success sheet with haptics, quiet auto-retry of GET requests on weak networks.
- Layout tests render the gift grid / registry cards on 320, 360 and 412 px wide phones at 100% and 130% text.

**Backend scale & operations**
- Pagination (`page`, `size`, max 100) on events, my gifts, commitments, joined registries; grouped gift counts (no N+1).
- DB: READ_COMMITTED + row locks for booking, pool tuning, batch fetching, new indexes (V3), gzip, graceful shutdown.
- Per-IP rate limiting (strict for login), disabled in dev, on in prod; X-Request-Id in every log line and response.
- Catalog: Cache-Control + ETag (304). Scheduled clean-up of expired OTPs / refresh tokens.
- Prod guard (refuses default JWT secret / fixed OTP), Swagger off in prod, health probes, Dockerfile, compose `--profile full`.
- GitHub Actions CI: backend unit + 100+ end-to-end checks against MySQL, Flutter analyze + tests.
