# Shagun REST API (v1)

Base URL: `http://localhost:8080/api/v1` · Interactive docs: `http://localhost:8080/swagger-ui.html`
All endpoints except `/auth/**` need `Authorization: Bearer <accessToken>`.
Errors: `{ "status": 400, "code": "VALIDATION_FAILED", "message": "...", "fieldErrors": { } }`.

## Auth (mobile number + OTP, no password)
| Method | Path | Body | Notes |
|---|---|---|---|
| POST | /auth/otp/request | `{mobile}` | 204. Max 6 requests/hour/number. Dev OTP = `123456` |
| POST | /auth/otp/verify | `{mobile, otp}` | Creates the account on first login. Returns tokens + user |
| POST | /auth/refresh | `{refreshToken}` | Rotates the refresh token |
| POST | /auth/logout | `{refreshToken}` | 204 |

## Profile
| GET | /me | | |
| PUT | /me | `{name}` | Name is required before reserving / pledging |
| GET | /me/gifts | | Everything I reserved or pledged |

## Host
| Method | Path | Notes |
|---|---|---|
| POST | /events | `{occasion,title,eventDate,city,message?,visibility?}` creates a DRAFT |
| GET | /events/mine | |
| GET / PUT | /events/{id} | |
| POST | /events/{id}/publish | needs at least one gift |
| GET | /events/{id}/share | code, link, QR data, WhatsApp text |
| GET | /events/{id}/gifts | |
| POST | /events/{id}/gifts | `{gifts:[GiftRequest]}` bulk add |
| PUT / DELETE | /events/{id}/gifts/{giftId} | blocked while guests have reserved / pledged |
| GET | /events/{id}/dashboard | stats + recent activity |
| GET | /events/{id}/commitments | who reserved / pledged, with messages |

## Guest
| Method | Path | Notes |
|---|---|---|
| GET | /registries/{code} | registry + gifts with live status |
| GET | /registries/{code}/gifts/{giftId} | |
| POST | /gifts/{id}/reservations | `{message?}` |
| DELETE | /gifts/{id}/reservations | cancel mine |
| POST | /gifts/{id}/contributions | `{amountInr, message?}` pledge (no online payment) |
| DELETE | /gifts/{id}/contributions | withdraw my pledge |

## Helpers
| GET | /catalog?category=&q= | built-in product ideas |
| GET | /link-preview?url= | title / image / price from a product link |

## Business rules
- A gift is `AVAILABLE`, `RESERVED` (all quantity taken), `FUNDING` (pledges exist) or `FUNDED` (pledges >= price).
- A gift is either reserved or funded by pledges, never both. Group gifting only for quantity = 1.
- Gift rows are locked (`SELECT ... FOR UPDATE`) on reserve / pledge / cancel, so two guests can never take the same gift.
- No money moves through Shagun. Guests hand over the gift or cash directly; the app only coordinates and records the message.
