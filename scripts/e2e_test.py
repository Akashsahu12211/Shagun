#!/usr/bin/env python3
"""Shagun end-to-end API tests (python3 standard library only).

Usage:  python3 scripts/e2e_test.py [BASE_URL]      default http://localhost:8080/api/v1
Needs the backend running with the dev profile (OTP is always 123456).
Exit code 0 = all passed, 1 = at least one failure. Writes test-results/e2e_results.json.
"""
import json
import base64
import os
import random
import sys
import threading
import urllib.error
import urllib.parse
import urllib.request
from datetime import date, timedelta

BASE = sys.argv[1] if len(sys.argv) > 1 else "http://localhost:8080/api/v1"
ROOT = BASE.split("/api/v1")[0]
OTP = "123456"
results = []


def call(method, path, body=None, token=None, base=None):
    data = json.dumps(body).encode() if body is not None else None
    req = urllib.request.Request((base or BASE) + path, data=data, method=method)
    req.add_header("Content-Type", "application/json")
    if token:
        req.add_header("Authorization", "Bearer " + token)
    try:
        with urllib.request.urlopen(req, timeout=30) as r:
            raw = r.read().decode()
            return r.status, (json.loads(raw) if raw else None)
    except urllib.error.HTTPError as e:
        raw = e.read().decode()
        try:
            return e.code, json.loads(raw)
        except ValueError:
            return e.code, raw


def call_h(method, path, body=None, token=None, headers=None):
    """Like call() but also returns the response headers (lower-cased keys)."""
    data = json.dumps(body).encode() if body is not None else None
    req = urllib.request.Request(BASE + path, data=data, method=method)
    req.add_header("Content-Type", "application/json")
    if token:
        req.add_header("Authorization", "Bearer " + token)
    for k, v in (headers or {}).items():
        req.add_header(k, v)
    try:
        with urllib.request.urlopen(req, timeout=30) as r:
            raw = r.read().decode()
            return r.status, (json.loads(raw) if raw else None), {k.lower(): v for k, v in r.headers.items()}
    except urllib.error.HTTPError as e:
        raw = e.read().decode()
        try:
            body_out = json.loads(raw)
        except ValueError:
            body_out = raw
        return e.code, body_out, {k.lower(): v for k, v in e.headers.items()}


def check(name, cond, detail=""):
    ok = bool(cond)
    results.append({"test": name, "passed": ok, "detail": "" if ok else str(detail)})
    print(("PASS  " if ok else "FAIL  ") + name + ("" if ok else "   -> " + str(detail)[:300]))


def mobile():
    return random.choice("6789") + "".join(random.choice("0123456789") for _ in range(9))


def login(name=None):
    m = mobile()
    s, _ = call("POST", "/auth/otp/request", {"mobile": m})
    assert s == 204, "otp request failed: %s" % s
    s, body = call("POST", "/auth/otp/verify", {"mobile": m, "otp": OTP})
    assert s == 200, "otp verify failed: %s %s" % (s, body)
    u = {"mobile": m, "token": body["accessToken"], "refresh": body["refreshToken"], "id": body["user"]["id"],
         "complete": body["user"]["profileComplete"]}
    if name:
        s, _ = call("PUT", "/me", {"name": name}, u["token"])
        assert s == 200
    return u


def gift(title, price, qty=1, group=True, cat="HOME", prio="HIGH", note=None):
    return {"title": title, "category": cat, "priority": prio, "priceInr": price, "quantity": qty,
            "allowContributions": group, "hostNote": note, "emoji": "🎁"}


def by_title(gifts, title):
    return next(g for g in gifts if g["title"] == title)


def upload_image(data, token=None, filename="image.png"):
    boundary = "shagun-test-boundary-9048"
    body = (f'--{boundary}\r\nContent-Disposition: form-data; name="file"; filename="{filename}"\r\n'
            f'Content-Type: application/octet-stream\r\n\r\n').encode() + data + f'\r\n--{boundary}--\r\n'.encode()
    req = urllib.request.Request(BASE + "/uploads", data=body, method="POST")
    req.add_header("Content-Type", f"multipart/form-data; boundary={boundary}")
    if token:
        req.add_header("Authorization", "Bearer " + token)
    try:
        with urllib.request.urlopen(req, timeout=30) as response:
            return response.status, json.loads(response.read().decode())
    except urllib.error.HTTPError as error:
        raw = error.read().decode()
        try:
            return error.code, json.loads(raw)
        except ValueError:
            return error.code, raw


def staging_beta_checks():
    """Run only against a disposable staging DB with the specified test allow-list."""
    allowed = os.environ.get("BETA_TEST_ALLOWED_MOBILE", "9876543210")
    denied = os.environ.get("BETA_TEST_DENIED_MOBILE", "9999999999")
    s, body = call("POST", "/auth/otp/request", {"mobile": denied})
    check("beta blocks unlisted OTP requests", s == 403 and body.get("message") == "This app is in private beta", (s, body))
    s, body = call("POST", "/auth/otp/verify", {"mobile": denied, "otp": OTP})
    check("beta blocks unlisted OTP verification", s == 403 and body.get("message") == "This app is in private beta", (s, body))
    s, body = call("POST", "/auth/otp/request", {"mobile": allowed})
    check("beta permits listed OTP requests", s == 204, (s, body))
    s, body = call("POST", "/auth/otp/verify", {"mobile": allowed, "otp": OTP})
    check("beta permits listed OTP verification", s == 200 and bool(body.get("accessToken")), (s, body))
    return finish()


def main():
    future = (date.today() + timedelta(days=30)).isoformat()
    past = (date.today() - timedelta(days=1)).isoformat()

    # ------------------------------------------------------------------ platform / security basics
    s, b = call("GET", "/actuator/health", base=ROOT)
    check("health endpoint is UP", s == 200 and b and b.get("status") == "UP", (s, b))
    s, _ = call("GET", "/me")
    check("protected endpoint without token -> 401", s == 401, s)
    s, _ = call("GET", "/me", token="garbage.token.value")
    check("invalid JWT -> 401", s == 401, s)

    # ------------------------------------------------------------------ OTP / auth
    s, b = call("POST", "/auth/otp/request", {"mobile": "12345"})
    check("invalid mobile number -> 400 INVALID_MOBILE", s == 400 and b.get("code") == "INVALID_MOBILE", (s, b))
    s, b = call("POST", "/auth/otp/request", {"mobile": "5876543210"})
    check("mobile starting with 5 rejected", s == 400, (s, b))
    s, b = call("POST", "/auth/otp/request", {})
    check("missing mobile -> 400 validation", s == 400 and b.get("code") == "VALIDATION_FAILED", (s, b))

    m = mobile()
    call("POST", "/auth/otp/request", {"mobile": m})
    s, b = call("POST", "/auth/otp/verify", {"mobile": m, "otp": "000000"})
    check("wrong OTP -> 400 OTP_INVALID", s == 400 and b.get("code") == "OTP_INVALID", (s, b))
    s, b = call("POST", "/auth/otp/verify", {"mobile": m, "otp": "12"})
    check("OTP not 6 digits -> 400", s == 400, (s, b))
    s, b = call("POST", "/auth/otp/verify", {"mobile": m, "otp": OTP})
    check("correct OTP logs in and creates account", s == 200 and b["user"]["profileComplete"] is False and b["accessToken"], (s, b))
    s, b2 = call("POST", "/auth/otp/verify", {"mobile": m, "otp": OTP})
    check("OTP cannot be reused", s == 400, (s, b2))

    m = mobile()
    call("POST", "/auth/otp/request", {"mobile": m})
    codes = [call("POST", "/auth/otp/verify", {"mobile": m, "otp": "999999"})[0] for _ in range(5)]
    s, _ = call("POST", "/auth/otp/verify", {"mobile": m, "otp": OTP})
    check("5 wrong attempts burn the OTP (even the right code -> 429)", codes == [400] * 5 and s == 429, (codes, s))

    m = mobile()
    codes = [call("POST", "/auth/otp/request", {"mobile": m})[0] for _ in range(8)]
    check("OTP request rate limit (7th request -> 429)", codes[:6] == [204] * 6 and codes[6] == 429, codes)

    t = login()
    s, nb = call("POST", "/auth/refresh", {"refreshToken": t["refresh"]})
    check("refresh token rotates", s == 200 and nb["refreshToken"] != t["refresh"], (s, nb))
    s, _ = call("POST", "/auth/refresh", {"refreshToken": t["refresh"]})
    check("re-using an old refresh token -> 401", s == 401, s)
    s, _ = call("POST", "/auth/refresh", {"refreshToken": nb["refreshToken"]})
    check("token reuse revokes the whole session family", s == 401, s)
    t2 = login()
    s, _ = call("POST", "/auth/logout", {"refreshToken": t2["refresh"]})
    s2, _ = call("POST", "/auth/refresh", {"refreshToken": t2["refresh"]})
    check("logout revokes refresh token", s == 204 and s2 == 401, (s, s2))

    first = login("Session Owner")
    call("POST", "/auth/otp/request", {"mobile": first["mobile"]})
    s, second = call("POST", "/auth/otp/verify", {"mobile": first["mobile"], "otp": OTP})
    check("second device can log in to the same account", s == 200 and bool(second.get("accessToken")), s)
    s, _ = call("POST", "/me/logout-all", token=first["token"])
    access1, _ = call("GET", "/me", token=first["token"])
    access2, _ = call("GET", "/me", token=second["accessToken"])
    refresh1, _ = call("POST", "/auth/refresh", {"refreshToken": first["refresh"]})
    refresh2, _ = call("POST", "/auth/refresh", {"refreshToken": second["refreshToken"]})
    check("logout all invalidates both devices' access and refresh tokens", s == 204 and [access1, access2, refresh1, refresh2] == [401, 401, 401, 401], (s, access1, access2, refresh1, refresh2))
    call("POST", "/auth/otp/request", {"mobile": first["mobile"]})
    s, fresh = call("POST", "/auth/otp/verify", {"mobile": first["mobile"], "otp": OTP})
    fresh_me, _ = call("GET", "/me", token=fresh.get("accessToken"))
    check("account can log in again after logout all", s == 200 and fresh_me == 200, (s, fresh_me))

    race_user = login("Race Owner")
    barrier = threading.Barrier(2)
    outcome = {}
    def logout_race():
        barrier.wait()
        outcome['logout'] = call("POST", "/me/logout-all", token=race_user['token'])[0]
    def refresh_race():
        barrier.wait()
        outcome['refresh'] = call("POST", "/auth/refresh", {"refreshToken": race_user['refresh']})
    race_threads = [threading.Thread(target=logout_race), threading.Thread(target=refresh_race)]
    for thread in race_threads: thread.start()
    for thread in race_threads: thread.join()
    race_status, race_body = outcome['refresh']
    new_access = call("GET", "/me", token=race_body['accessToken'])[0] if race_status == 200 else 401
    new_refresh = call("POST", "/auth/refresh", {"refreshToken": race_body['refreshToken']})[0] if race_status == 200 else 401
    check("logout all serializes with refresh", outcome['logout'] == 204 and race_status in (200, 401) and new_access == 401 and new_refresh == 401, (outcome['logout'], race_status, new_access, new_refresh))

    # ------------------------------------------------------------------ profile
    host = login()
    s, b = call("PUT", "/me", {"name": "R"}, host["token"])
    check("name shorter than 2 chars -> 400", s == 400, (s, b))
    s, b = call("PUT", "/me", {"name": "Rahul Sharma"}, host["token"])
    check("update name -> profileComplete", s == 200 and b["profileComplete"] is True, (s, b))
    s, b = call("GET", "/me", token=host["token"])
    check("GET /me returns the profile", s == 200 and b["name"] == "Rahul Sharma" and b["mobile"].startswith("+91"), (s, b))

    # ------------------------------------------------------------------ safe photo upload
    webp = base64.b64decode("UklGRjIAAABXRUJQVlA4ICYAAABwAQCdASoDAAIAAUAmJaACdAGIQAD+9wpng/+Wf/7Lf9lvCAAAAA==")
    s, b = upload_image(webp)
    check("photo upload requires authentication", s == 401, (s, b))
    s, b = upload_image(b"not an image", host["token"], "fake.png")
    check("photo upload rejects fake image bytes", s == 400 and b.get("code") == "INVALID_IMAGE", (s, b))
    s, b = upload_image(b"x" * (3 * 1024 * 1024 + 1), host["token"], "too-large.png")
    check("photo upload rejects files larger than 3 MB", s == 413, (s, b))
    s, b = upload_image(webp, host["token"], "photo.webp")
    check("authenticated WebP upload returns file URL", s == 200 and b.get("url", "").startswith("/files/"), (s, b))
    uploaded_url = b.get("url") if s == 200 and isinstance(b, dict) else None
    if s == 200 and isinstance(b, dict) and b.get("url"):
        with urllib.request.urlopen(ROOT + b["url"], timeout=30) as response:
            header = response.read(8)
            check("uploaded image is a public PNG with cache headers", response.status == 200 and header == b"\x89PNG\r\n\x1a\n" and "max-age=31536000" in response.headers.get("Cache-Control", ""), (response.status, response.headers.get("Cache-Control")))
    limit_user = login("Photo Limit Test")
    upload_statuses = [upload_image(webp, limit_user["token"], "photo.webp")[0] for _ in range(31)]
    check("daily photo limit blocks the 31st upload", upload_statuses[:30] == [200] * 30 and upload_statuses[30] == 429, upload_statuses)

    # ------------------------------------------------------------------ catalog & link preview
    s, b = call("GET", "/catalog", token=host["token"])
    check("catalog has the seeded products", s == 200 and len(b) >= 25, (s, len(b) if isinstance(b, list) else b))
    s, b = call("GET", "/catalog?category=KITCHEN", token=host["token"])
    check("catalog filter by category", s == 200 and b and all(i["category"] == "KITCHEN" for i in b), (s, b))
    s, b = call("GET", "/catalog?q=fridge", token=host["token"])
    s2, b2 = call("GET", "/catalog?q=refrigerator", token=host["token"])
    check("catalog search by name", s2 == 200 and len(b2) == 1, (s2, b2))
    s, b = call("GET", "/link-preview?url=" + urllib.parse.quote("http://127.0.0.1:8080/"), token=host["token"])
    check("link preview blocks localhost (SSRF) -> 400", s == 400, (s, b))
    s, b = call("GET", "/link-preview?url=" + urllib.parse.quote("ftp://example.com/x"), token=host["token"])
    check("link preview rejects non-http schemes -> 400", s == 400, (s, b))

    # ------------------------------------------------------------------ event lifecycle (host)
    ev = {"occasion": "WEDDING", "title": "Rahul & Priya's Wedding", "eventDate": future, "city": "New Delhi",
          "message": "Your presence is the greatest gift!", "visibility": "ANYONE_WITH_LINK", "coverUrl": uploaded_url}
    s, b = call("POST", "/events", dict(ev, eventDate=past), host["token"])
    check("event in the past -> 400", s == 400, (s, b))
    s, b = call("POST", "/events", {"occasion": "WEDDING"}, host["token"])
    check("event with missing fields -> 400 with fieldErrors", s == 400 and b.get("fieldErrors"), (s, b))
    s, event = call("POST", "/events", ev, host["token"])
    check("create event -> 201 DRAFT with share code", s == 201 and event["status"] == "DRAFT" and event["code"].startswith("rahul-priya-s-wedding-"), (s, event))
    check("host can attach own uploaded cover", bool(uploaded_url) and event.get("coverUrl") == uploaded_url, event)
    eid, code = event["id"], event["code"]

    s, b = call("POST", f"/events/{eid}/publish", token=host["token"])
    check("publish without gifts -> 400 NO_GIFTS", s == 400 and b.get("code") == "NO_GIFTS", (s, b))

    s, b = call("POST", f"/events/{eid}/gifts", {"gifts": []}, host["token"])
    check("empty gift list -> 400", s == 400, (s, b))
    s, b = call("POST", f"/events/{eid}/gifts", {"gifts": [gift("Bad", 0)]}, host["token"])
    check("gift price 0 -> 400", s == 400, (s, b))
    s, b = call("POST", f"/events/{eid}/gifts", {"gifts": [dict(gift("Bad", 100), productUrl="javascript:alert(1)")]}, host["token"])
    check("gift product link must be http(s) -> 400", s == 400, (s, b))

    gifts_payload = [dict(gift("Refrigerator", 35000, note="A fridge for our new home"), imageUrl=uploaded_url),
                     gift("Air Fryer", 5000, qty=2, prio="MEDIUM"),
                     gift("Dinner Set", 4000, prio="LOW")]
    s, gl = call("POST", f"/events/{eid}/gifts", {"gifts": gifts_payload}, host["token"])
    check("add 3 gifts in bulk -> 201", s == 201 and len(gl) == 3, (s, gl))
    check("host can attach own uploaded gift photo", bool(uploaded_url) and by_title(gl, "Refrigerator").get("imageUrl") == uploaded_url, gl)
    check("gifts sorted by priority (HIGH first)", gl[0]["title"] == "Refrigerator" and gl[-1]["title"] == "Dinner Set", [g["title"] for g in gl])
    check("group gifting disabled automatically when quantity > 1", by_title(gl, "Air Fryer")["allowContributions"] is False, gl)
    A, B, C = by_title(gl, "Refrigerator"), by_title(gl, "Air Fryer"), by_title(gl, "Dinner Set")

    stranger = login("Not The Host")
    s, b = call("POST", "/events", dict(ev, title="Unauthorized cover"), stranger["token"])
    check("another user cannot attach someone else's upload", bool(uploaded_url) and s == 403, (s, b))
    s, stranger_event = call("POST", "/events", dict(ev, title="Other event", coverUrl=None), stranger["token"])
    if s == 201:
        s, b = call("POST", f"/events/{stranger_event['id']}/gifts", {"gifts": [dict(gift("Photo", 1000), imageUrl=uploaded_url)]}, stranger["token"])
        check("another user cannot use someone else's gift photo", bool(uploaded_url) and s == 403, (s, b))
    else:
        check("another user cannot use someone else's gift photo", False, (s, stranger_event))
    s, _ = call("GET", f"/events/{eid}", token=stranger["token"])
    check("other user cannot read host event -> 403", s == 403, s)
    s, _ = call("POST", f"/events/{eid}/gifts", {"gifts": [gift("Hack", 100)]}, stranger["token"])
    check("other user cannot add gifts -> 403", s == 403, s)
    s, _ = call("GET", f"/events/{eid}/dashboard", token=stranger["token"])
    check("other user cannot open dashboard -> 403", s == 403, s)

    g1, g2, g3 = login("Priya Sharma"), login("Rohan Mehta"), login("Neha Gupta")
    s, _ = call("GET", f"/registries/{code}", token=g1["token"])
    check("draft registry is hidden from guests -> 404", s == 404, s)
    s, _ = call("POST", f"/gifts/{A['id']}/reservations", {}, g1["token"])
    check("cannot reserve a gift of an unpublished registry -> 404", s == 404, s)

    s, pub = call("POST", f"/events/{eid}/publish", token=host["token"])
    check("publish registry", s == 200 and pub["status"] == "PUBLISHED", (s, pub))
    s, sh = call("GET", f"/events/{eid}/share", token=host["token"])
    check("share info has code, HTTPS link, matching QR data and WhatsApp text", s == 200 and sh["code"] == code and sh["link"].startswith("https://") and sh["link"].endswith("/r/" + code) and sh["qrData"] == sh["link"] and sh["link"] in sh["message"] and code in sh["message"], (s, sh))

    # ------------------------------------------------------------------ guest: open registry
    s, reg = call("GET", f"/registries/{code}", token=g1["token"])
    if s != 200 or not isinstance(reg, dict) or "gifts" not in reg:
        check("guest opens published registry", False, (s, reg))
        return finish("stopped early: guest cannot open the registry")
    check("guest opens published registry", s == 200 and reg["title"] == ev["title"] and reg["host"] is False and len(reg["gifts"]) == 3, (s, reg))
    check("guest sees cover and gift image URLs", bool(uploaded_url) and reg.get("coverUrl") == uploaded_url and by_title(reg["gifts"], "Refrigerator").get("imageUrl") == uploaded_url, reg)
    check("all gifts start AVAILABLE", all(g["status"] == "AVAILABLE" for g in reg["gifts"]), reg["gifts"])
    s, _ = call("GET", f"/registries/{code.upper()}", token=g2["token"])
    check("registry code is case-insensitive", s == 200, s)
    call("GET", f"/registries/{code}", token=g3["token"])
    call("GET", f"/registries/{code}", token=g1["token"])  # repeat visit must not double count
    s, _ = call("GET", f"/registries/does-not-exist", token=g1["token"])
    check("unknown registry code -> 404", s == 404, s)
    s, hv = call("GET", f"/registries/{code}", token=host["token"])
    check("host can preview own registry (host=true)", s == 200 and hv["host"] is True, (s, hv))

    # ------------------------------------------------------------------ reserve rules
    nameless = login()
    s, b = call("POST", f"/gifts/{A['id']}/reservations", {}, nameless["token"])
    check("reserve without a profile name -> 400 PROFILE_INCOMPLETE", s == 400 and b.get("code") == "PROFILE_INCOMPLETE", (s, b))
    s, b = call("POST", f"/gifts/{A['id']}/reservations", {"message": "x" * 301}, g1["token"])
    check("reservation message > 300 chars -> 400", s == 400, (s, b))
    s, b = call("POST", f"/gifts/{A['id']}/reservations", {"message": "I'll bring it on the wedding day"}, g1["token"])
    check("guest reserves a gift", s == 200 and b["status"] == "RESERVED" and b["reservedByMe"] is True, (s, b))
    s, notices = call("GET", "/me/notifications?size=1&page=0", token=host["token"])
    check("reservation creates a host notification", s == 200 and len(notices) == 1 and notices[0]["giftId"] == A["id"] and notices[0]["host"] is True and not notices[0]["read"], (s, notices))
    check("reservation notification also has Hindi text", s == 200 and "आरक्षित किया" in (notices[0].get("messageHi") or ""), (s, notices))
    notice_id = notices[0]["id"]
    s, count = call("GET", "/me/notifications/unread-count", token=host["token"])
    check("host unread count includes reservation", s == 200 and count["count"] >= 1, (s, count))
    s, b = call("PUT", f"/me/notifications/{notice_id}/read", token=g1["token"])
    check("another user cannot mark host notification read", s == 404, (s, b))
    s, b = call("PUT", f"/me/notifications/{notice_id}/read", token=host["token"])
    check("host can mark own notification read", s == 204, (s, b))
    s, notices = call("GET", "/me/notifications?size=1&page=0", token=host["token"])
    check("notification read state persists", s == 200 and notices[0]["read"] is True, (s, notices))
    s, b = call("POST", f"/gifts/{A['id']}/reservations", {}, g1["token"])
    check("same guest reserving again -> 409", s == 409, (s, b))
    s, b = call("POST", f"/gifts/{A['id']}/reservations", {}, g2["token"])
    check("second guest cannot take an already reserved gift -> 409 (no duplicates)", s == 409, (s, b))
    s, b = call("POST", f"/gifts/{A['id']}/contributions", {"amountInr": 1000}, g2["token"])
    check("cannot pledge towards a reserved gift -> 409", s == 409, (s, b))
    s, b = call("GET", f"/registries/{code}/gifts/{A['id']}", token=g2["token"])
    check("other guests see 'RESERVED' but not who reserved", s == 200 and b["status"] == "RESERVED" and b["reservedByMe"] is False, (s, b))
    s, b = call("DELETE", f"/gifts/{A['id']}/reservations", token=g2["token"])
    check("cannot cancel somebody else's reservation -> 404", s == 404, (s, b))
    s, b = call("DELETE", f"/gifts/{A['id']}/reservations", token=g1["token"])
    check("guest cancels own reservation -> gift AVAILABLE again", s == 200 and b["status"] == "AVAILABLE", (s, b))
    s, notices = call("GET", "/me/notifications?size=1", token=host["token"])
    check("host is notified about reservation cancellation", s == 200 and "cancelled" in notices[0]["message"], (s, notices))
    s, b = call("POST", f"/gifts/{A['id']}/reservations", {"message": "Mine now"}, g2["token"])
    check("freed gift can be reserved by someone else", s == 200 and b["reservedByMe"] is True, (s, b))
    s, b = call("POST", f"/gifts/{A['id']}/reservations", {}, host["token"])
    check("host cannot reserve own gift -> 403", s == 403, (s, b))

    # quantity 2 gift
    s1, _ = call("POST", f"/gifts/{B['id']}/reservations", {"message": "Two for you"}, g1["token"])
    s2, _ = call("POST", f"/gifts/{B['id']}/reservations", {}, g2["token"])
    s3, b3 = call("POST", f"/gifts/{B['id']}/reservations", {}, g3["token"])
    check("quantity-2 gift allows exactly 2 reservations", (s1, s2, s3) == (200, 200, 409), (s1, s2, s3, b3))
    s, b = call("POST", f"/gifts/{B['id']}/contributions", {"amountInr": 500}, g3["token"])
    check("group gifting not allowed for quantity > 1 -> 400", s == 400, (s, b))

    # ------------------------------------------------------------------ group gifting (pledges)
    s, b = call("POST", f"/gifts/{C['id']}/contributions", {"amountInr": 0}, g1["token"])
    check("pledge of 0 -> 400", s == 400, (s, b))
    s, b = call("POST", f"/gifts/{C['id']}/contributions", {"amountInr": 50}, g1["token"])
    check("pledge below minimum Rs.100 -> 400 AMOUNT_TOO_LOW", s == 400 and b.get("code") == "AMOUNT_TOO_LOW", (s, b))
    s, b = call("POST", f"/gifts/{C['id']}/contributions", {"amountInr": 1000, "message": "Congratulations!"}, g1["token"])
    check("first pledge -> FUNDING 25%", s == 200 and b["status"] == "FUNDING" and b["fundedPercent"] == 25 and b["pledgedInr"] == 1000 and b["myPledgeInr"] == 1000, (s, b))
    s, notices = call("GET", "/me/notifications?size=1", token=host["token"])
    check("host is notified about a pledge", s == 200 and "pledged" in notices[0]["message"] and notices[0]["giftId"] == C["id"], (s, notices))
    check("pledge notification has Hindi text and amount", s == 200 and "वादा किया" in (notices[0].get("messageHi") or "") and "1000" in notices[0]["messageHi"], (s, notices))
    s, b = call("POST", f"/gifts/{C['id']}/contributions", {"amountInr": 500}, g1["token"])
    check("same guest pledging twice -> 409", s == 409, (s, b))
    s, b = call("POST", f"/gifts/{C['id']}/reservations", {}, g2["token"])
    check("cannot reserve a gift that people are funding -> 409", s == 409, (s, b))
    s, b = call("POST", f"/gifts/{C['id']}/contributions", {"amountInr": 3001}, g2["token"])
    check("pledge above the remaining amount -> 400 AMOUNT_TOO_HIGH", s == 400 and b.get("code") == "AMOUNT_TOO_HIGH", (s, b))
    s, b = call("POST", f"/gifts/{C['id']}/contributions", {"amountInr": 3000}, g2["token"])
    check("remaining amount pledged -> FUNDED 100%", s == 200 and b["status"] == "FUNDED" and b["fundedPercent"] == 100 and b["contributorCount"] == 2, (s, b))
    s, b = call("POST", f"/gifts/{C['id']}/contributions", {"amountInr": 100}, g3["token"])
    check("pledge to a fully funded gift -> 409", s == 409, (s, b))
    s, b = call("DELETE", f"/gifts/{C['id']}/contributions", token=g2["token"])
    check("withdraw pledge -> FUNDING again", s == 200 and b["status"] == "FUNDING" and b["pledgedInr"] == 1000, (s, b))
    s, notices = call("GET", "/me/notifications?size=1", token=host["token"])
    check("host is notified about a withdrawn pledge", s == 200 and "withdrew" in notices[0]["message"], (s, notices))
    s, b = call("POST", f"/gifts/{C['id']}/contributions", {"amountInr": 3000}, g2["token"])
    check("re-pledge after withdrawing", s == 200 and b["status"] == "FUNDED", (s, b))
    s, b = call("POST", f"/gifts/{C['id']}/contributions", {"amountInr": 100}, host["token"])
    check("host cannot pledge to own registry -> 403", s == 403, (s, b))

    # ------------------------------------------------------------------ guest lists
    s, mine = call("GET", "/me/gifts", token=g1["token"])
    kinds = sorted(x["kind"] for x in mine) if s == 200 else None
    check("guest 'My Gifts' lists reservation + pledge", s == 200 and kinds == ["PLEDGED", "RESERVED"], (s, mine))

    # ------------------------------------------------------------------ host dashboard
    s, d = call("GET", f"/events/{eid}/dashboard", token=host["token"])
    check("dashboard: gifts reserved = 3 (1 fridge + 2 air fryers)", s == 200 and d["giftsReserved"] == 3, d)
    check("dashboard: group fund = Rs.4000", d["groupFundInr"] == 4000, d)
    check("dashboard: 3 guests visited (repeat visits not double counted)", d["guestsVisited"] == 3, d)
    check("dashboard: total gifts = 3", d["totalGifts"] == 3, d)
    check("dashboard: recent activity feed filled and readable", len(d["recentActivity"]) >= 5 and any("reserved" in a["text"] for a in d["recentActivity"]) and any("pledged" in a["text"] for a in d["recentActivity"]), d["recentActivity"][:3])
    check("dashboard: activity contains structured names and gift titles for translation", all(a.get("actorName") and a.get("giftTitle") for a in d["recentActivity"]) and any(a.get("type") == "CONTRIBUTED" and a.get("amountInr") for a in d["recentActivity"]), d["recentActivity"][:3])
    s, com = call("GET", f"/events/{eid}/commitments", token=host["token"])
    check("host sees every reservation and pledge with guest name + mobile", s == 200 and len(com) == 5 and all(c["guestMobile"].startswith("+91") for c in com), (s, com))
    check("host sees the guests' messages", any(c.get("message") == "Congratulations!" for c in com) and any(c.get("message") == "Two for you" for c in com), com)
    s, b = call("PUT", f"/gifts/{B['id']}/reservations/message", {"message": "Updated reservation"}, g1["token"])
    check("guest can edit own reservation message", s == 200, (s, b))
    s, b = call("PUT", f"/gifts/{C['id']}/contributions/message", {"message": "Updated pledge"}, g1["token"])
    check("guest can edit own pledge message", s == 200, (s, b))
    s, b = call("GET", f"/gifts/{B['id']}/reservations/message", token=g1["token"])
    check("guest can read own reservation message", s == 200 and b.get("message") == "Updated reservation", (s, b))
    s, b = call("GET", f"/gifts/{C['id']}/contributions/message", token=g1["token"])
    check("guest can read own pledge message", s == 200 and b.get("message") == "Updated pledge", (s, b))
    s, b = call("PUT", f"/gifts/{C['id']}/contributions/message", {"message": "x" * 301}, g1["token"])
    check("edited message length is validated", s == 400, (s, b))
    outsider = login("Outsider")
    s, b = call("GET", f"/gifts/{B['id']}/reservations/message", token=outsider["token"])
    check("another guest cannot read reservation message", s == 404, (s, b))
    s, b = call("PUT", f"/gifts/{B['id']}/reservations/message", {"message": "Not mine"}, outsider["token"])
    check("another guest cannot edit reservation message", s == 404, (s, b))
    s, b = call("PUT", f"/gifts/{C['id']}/contributions/message", {"message": "Not mine"}, outsider["token"])
    check("another guest cannot edit pledge message", s == 404, (s, b))
    s, com = call("GET", f"/events/{eid}/commitments", token=host["token"])
    check("host sees updated commitment messages", s == 200 and any(c.get("message") == "Updated reservation" for c in com) and any(c.get("message") == "Updated pledge" for c in com), (s, com))
    s, b = call("PUT", f"/events/{eid}/gifts/{A['id']}/received", {"received": True}, outsider["token"])
    check("guest cannot mark gift received", s == 403, (s, b))
    s, b = call("PUT", f"/events/{eid}/gifts/{A['id']}/received", {"received": True}, host["token"])
    check("host marks reserved gift received", s == 200 and b.get("received") is True, (s, b))
    s, b = call("PUT", f"/gifts/{A['id']}/reservations/message", {"message": "Changed after receipt"}, g2["token"])
    check("received reservation message cannot be edited", s == 409 and b.get("code") == "GIFT_RECEIVED", (s, b))
    s, b = call("PUT", f"/events/{eid}/gifts/{A['id']}/received", {"received": False}, host["token"])
    check("host can undo reserved gift receipt", s == 200 and b.get("received") is False, (s, b))
    s, b = call("PUT", f"/events/{eid}/gifts/{C['id']}/received", {"received": True}, host["token"])
    check("host marks fully funded gift received", s == 200 and b.get("received") is True, (s, b))
    s, b = call("PUT", f"/gifts/{C['id']}/contributions/message", {"message": "Changed after receipt"}, g1["token"])
    check("received pledge message cannot be edited", s == 409 and b.get("code") == "GIFT_RECEIVED", (s, b))
    s, b = call("DELETE", f"/gifts/{C['id']}/contributions", token=g1["token"])
    check("received gift pledge cannot be withdrawn", s == 409 and b.get("code") == "GIFT_RECEIVED", (s, b))
    s, b = call("GET", f"/registries/{code}/gifts/{C['id']}", token=g1["token"])
    check("guest can see gift was received", s == 200 and b.get("received") is True, (s, b))
    s, b = call("PUT", f"/events/{eid}/gifts/{C['id']}/received", {"received": False}, host["token"])
    check("host can undo received status", s == 200 and b.get("received") is False, (s, b))

    # ------------------------------------------------------------------ host edits vs guest commitments
    s, b = call("PUT", f"/events/{eid}/gifts/{C['id']}", gift("Dinner Set", 3000), host["token"])
    check("cannot lower price below pledged amount -> 409", s == 409, (s, b))
    s, b = call("PUT", f"/events/{eid}/gifts/{A['id']}", gift("Refrigerator", 35000, qty=1), host["token"])
    check("host can edit a reserved gift if rules still hold", s == 200 and b["status"] == "RESERVED", (s, b))
    s, notices = call("GET", "/me/notifications", token=g2["token"])
    check("guest is notified when host edits their gift", s == 200 and any(n["giftId"] == A["id"] and n["host"] is False and n["code"] == code for n in notices), (s, notices))
    s, b = call("PUT", "/me/notifications/read-all", token=g2["token"])
    s2, count = call("GET", "/me/notifications/unread-count", token=g2["token"])
    check("mark all read clears guest unread count", s == 204 and s2 == 200 and count["count"] == 0, (s, s2, count))
    s, b = call("PUT", f"/events/{eid}/gifts/{B['id']}", gift("Air Fryer", 5000, qty=1, group=False), host["token"])
    check("cannot reduce quantity below reserved count -> 409", s == 409, (s, b))
    s, _ = call("DELETE", f"/events/{eid}/gifts/{A['id']}", token=host["token"])
    check("cannot delete a gift guests already reserved -> 409", s == 409, s)
    s, extra = call("POST", f"/events/{eid}/gifts", {"gifts": [gift("Mixer", 3000)]}, host["token"])
    mixer = by_title(extra, "Mixer")
    s, _ = call("DELETE", f"/events/{eid}/gifts/{mixer['id']}", token=host["token"])
    check("delete an untouched gift -> 204", s == 204, s)
    s, upd = call("PUT", f"/events/{eid}", dict(ev, title="Rahul & Priya Wedding 2"), host["token"])
    check("edit event details", s == 200 and upd["title"] == "Rahul & Priya Wedding 2" and upd["code"] == code, (s, upd))
    s, mine_events = call("GET", "/events/mine", token=host["token"])
    check("'My Events' lists the event with gift count", s == 200 and any(e["id"] == eid and e["giftCount"] == 3 for e in mine_events), (s, mine_events))

    # private events
    s, pev = call("POST", "/events", dict(ev, title="Secret Party", visibility="PRIVATE"), host["token"])
    _, private_gifts = call("POST", f"/events/{pev['id']}/gifts", {"gifts": [gift("Secret", 1000)]}, host["token"])
    call("POST", f"/events/{pev['id']}/publish", token=host["token"])
    s, _ = call("GET", f"/registries/{pev['code']}", token=g1["token"])
    check("PRIVATE registry hidden from guests even when published -> 404", s == 404, s)
    s, b = call("PUT", f"/events/{pev['id']}", dict(ev, title="Secret Party", visibility="ANYONE_WITH_LINK"), g1["token"])
    check("guest cannot change registry visibility", s == 403, (s, b))
    s, b = call("PUT", f"/events/{pev['id']}", dict(ev, title="Secret Party", visibility="ANYONE_WITH_LINK"), host["token"])
    check("host can make registry visible", s == 200 and b.get("visibility") == "ANYONE_WITH_LINK", (s, b))
    s, b = call("GET", f"/registries/{pev['code']}", token=g1["token"])
    check("guest can open newly visible registry", s == 200, (s, b))
    s, b = call("PUT", f"/events/{pev['id']}", dict(ev, title="Secret Party", visibility="PRIVATE"), host["token"])
    check("host can make registry private again", s == 200 and b.get("visibility") == "PRIVATE", (s, b))
    s, b = call("GET", f"/registries/{pev['code']}", token=g1["token"])
    check("previous guest cannot open registry after privacy change", s == 404, (s, b))
    s, b = call("POST", f"/gifts/{private_gifts[0]['id']}/reservations", {}, g1["token"])
    check("guest cannot reserve using a known gift id after privacy change", s == 404, (s, b))

    # ------------------------------------------------------------------ v2: joined registries, paging, ops headers
    s, jr = call("GET", "/me/registries", token=g1["token"])
    mine_g1 = next((r for r in jr if r["code"] == code), None) if s == 200 else None
    check("guest 'Registries I joined' lists the registry with my reservations and pledges",
          mine_g1 is not None and mine_g1["myReservations"] == 1 and mine_g1["myPledges"] == 1 and mine_g1["giftCount"] == 3
          and mine_g1["title"].startswith("Rahul & Priya"), (s, jr))
    s, jr3 = call("GET", "/me/registries", token=g3["token"])
    check("a guest who only opened the registry still sees it in 'Registries I joined'",
          s == 200 and any(r["code"] == code and r["myReservations"] == 0 and r["myPledges"] == 0 for r in jr3), (s, jr3))
    s, jr_h = call("GET", "/me/registries", token=host["token"])
    check("host does not see own registry in 'Registries I joined'", s == 200 and all(r["code"] != code for r in jr_h), (s, jr_h))
    s, jr_s = call("GET", "/me/registries", token=stranger["token"])
    check("user without any registry gets an empty list", s == 200 and jr_s == [], (s, jr_s))
    s, jr_p = call("GET", "/me/registries?size=1&page=5", token=g1["token"])
    check("paging beyond the last page returns an empty list", s == 200 and jr_p == [], (s, jr_p))
    s, p0 = call("GET", "/events/mine?size=1&page=0", token=host["token"])
    s2, p1 = call("GET", "/events/mine?size=1&page=1", token=host["token"])
    check("paging /events/mine returns one event per page and different events", s == 200 and s2 == 200 and len(p0) == 1 and len(p1) == 1 and p0[0]["id"] != p1[0]["id"], (p0, p1))
    s, many = call("GET", "/events/mine?size=100000", token=host["token"])
    check("page size is capped (huge size still works)", s == 200 and len(many) >= 2, (s, many))
    s, cm = call("GET", f"/events/{eid}/commitments?size=2", token=host["token"])
    check("commitments support paging", s == 200 and len(cm) == 2, (s, cm))
    s, mg = call("GET", "/me/gifts?size=1", token=g1["token"])
    check("my gifts supports paging", s == 200 and len(mg) == 1, (s, mg))

    s, _, h = call_h("GET", "/me", token=host["token"], headers={"X-Request-Id": "test-request-id-12345"})
    check("X-Request-Id is echoed for tracing", s == 200 and h.get("x-request-id") == "test-request-id-12345", h)
    s, _, h = call_h("GET", "/me", token=host["token"], headers={"X-Request-Id": "bad id with spaces!"})
    check("unsafe X-Request-Id is replaced by a generated one", s == 200 and h.get("x-request-id") and " " not in h["x-request-id"], h)
    s, cat, h = call_h("GET", "/catalog", token=host["token"])
    etag = h.get("etag")
    check("catalog is cacheable (Cache-Control + ETag)", s == 200 and etag and "max-age" in h.get("cache-control", ""), h)
    s, _, h2 = call_h("GET", "/catalog", token=host["token"], headers={"If-None-Match": etag or ""})
    check("catalog revalidation with If-None-Match -> 304", s == 304, (s, h2))

    # ------------------------------------------------------------------ concurrency
    s, cg = call("POST", f"/events/{eid}/gifts", {"gifts": [gift("Race Item", 1000, group=True), gift("Race Fund", 1000, group=True)]}, host["token"])
    race, fund = by_title(cg, "Race Item"), by_title(cg, "Race Fund")
    users = [login("Racer %d" % i) for i in range(10)]
    out_r, out_f = [None] * 10, [None] * 10

    def go_reserve(i):
        out_r[i] = call("POST", f"/gifts/{race['id']}/reservations", {}, users[i]["token"])[0]

    def go_fund(i):
        out_f[i] = call("POST", f"/gifts/{fund['id']}/contributions", {"amountInr": 500}, users[i]["token"])[0]

    threads = [threading.Thread(target=go_reserve, args=(i,)) for i in range(10)] + [threading.Thread(target=go_fund, args=(i,)) for i in range(10)]
    [t.start() for t in threads]
    [t.join() for t in threads]
    check("CONCURRENCY: 10 guests race for one gift -> exactly 1 wins, 9 get 409", sorted(out_r).count(200) == 1 and sorted(out_r).count(409) == 9, out_r)
    s, fg = call("GET", f"/registries/{code}/gifts/{fund['id']}", token=host["token"])
    check("CONCURRENCY: 10 pledges of Rs.500 on a Rs.1000 gift -> max 2 accepted, never overfunded", out_f.count(200) == 2 and fg["pledgedInr"] == 1000, (out_f, fg))

    s, b = call("POST", f"/events/{eid}/archive", {}, g1["token"])
    check("guest cannot archive host registry", s == 403, (s, b))
    s, extra = call("POST", f"/events/{eid}/gifts", {"gifts": [gift("Archive Race", 1200)]}, host["token"])
    archive_gift = by_title(extra, "Archive Race")
    s, b = call("PUT", f"/events/{eid}/gifts/{archive_gift['id']}/received", {"received": True}, host["token"])
    check("unreserved gift cannot be marked received", s == 409 and b.get("code") == "GIFT_NOT_COMPLETE", (s, b))
    race_results = [None, None]
    barrier = threading.Barrier(2)

    def racing_archive():
        barrier.wait()
        race_results[0] = call("POST", f"/events/{eid}/archive", {}, host["token"])[0]

    def racing_reserve():
        barrier.wait()
        race_results[1] = call("POST", f"/gifts/{archive_gift['id']}/reservations", {}, g1["token"])[0]

    archive_threads = [threading.Thread(target=racing_archive), threading.Thread(target=racing_reserve)]
    [thread.start() for thread in archive_threads]
    [thread.join() for thread in archive_threads]
    check("CONCURRENCY: archive and reservation serialize without errors", race_results[0] == 200 and race_results[1] in (200, 409), race_results)
    s, b = call("POST", f"/events/{eid}/archive", {}, host["token"])
    check("host archives registry", s == 200 and b.get("status") == "ARCHIVED", (s, b))
    s, notices = call("GET", "/me/notifications", token=g2["token"])
    check("guest is notified when host closes registry", s == 200 and any(n["eventId"] == eid and "closed" in n["message"] for n in notices), (s, notices))
    s, b = call("GET", f"/registries/{code}", token=g1["token"])
    check("guest sees closed registry", s == 409 and b.get("code") == "REGISTRY_CLOSED", (s, b))
    s, b = call("POST", f"/gifts/{race['id']}/reservations", {}, g1["token"])
    check("closed registry rejects new reservations", s == 409 and b.get("code") == "REGISTRY_CLOSED", (s, b))
    s, b = call("POST", f"/gifts/{fund['id']}/contributions", {"amountInr": 100}, g1["token"])
    check("closed registry rejects new pledges", s == 409 and b.get("code") == "REGISTRY_CLOSED", (s, b))
    s, b = call("POST", f"/events/{eid}/publish", {}, host["token"])
    check("archived registry cannot be republished", s == 409 and b.get("code") == "REGISTRY_CLOSED", (s, b))
    s, b = call("DELETE", f"/events/{eid}", token=g1["token"])
    check("guest cannot delete host registry", s == 403, (s, b))
    s, b = call("DELETE", f"/events/{eid}", token=host["token"])
    check("host can soft-delete registry", s == 204, (s, b))
    s, events_after = call("GET", "/events/mine?size=100", token=host["token"])
    check("deleted registry is hidden from host list", s == 200 and all(e['id'] != eid for e in events_after), (s, events_after))
    s, b = call("GET", f"/events/{eid}", token=host["token"])
    check("deleted registry cannot be reopened by host", s == 404, (s, b))
    s, b = call("GET", f"/registries/{code}", token=g1["token"])
    check("guest sees deleted registry is closed", s == 409 and b.get("code") == "REGISTRY_CLOSED", (s, b))
    s, b = call("POST", f"/events/{eid}/archive", {}, host["token"])
    check("deleted registry cannot be restored by archiving", s == 404, (s, b))
    s, picks_after = call("GET", "/me/gifts", token=g1["token"])
    check("soft delete preserves guest commitment history", s == 200 and any(p['giftId'] == B['id'] for p in picks_after), (s, picks_after))
    _, deletion_event = call("POST", "/events", dict(ev, title="Delete race"), host["token"])
    delete_id = deletion_event['id']
    _, deletion_gifts = call("POST", f"/events/{delete_id}/gifts", {"gifts": [gift("Delete Race Gift", 1500)]}, host["token"])
    call("POST", f"/events/{delete_id}/publish", token=host["token"])
    delete_race = [None, None]
    barrier = threading.Barrier(2)

    def racing_delete():
        barrier.wait()
        delete_race[0] = call("DELETE", f"/events/{delete_id}", token=host["token"])[0]

    def racing_delete_reserve():
        barrier.wait()
        delete_race[1] = call("POST", f"/gifts/{deletion_gifts[0]['id']}/reservations", {}, g1["token"])[0]

    threads = [threading.Thread(target=racing_delete), threading.Thread(target=racing_delete_reserve)]
    [thread.start() for thread in threads]
    [thread.join() for thread in threads]
    check("CONCURRENCY: delete and reservation serialize", delete_race[0] == 204 and delete_race[1] in (200, 409), delete_race)
    s, b = call("POST", f"/gifts/{deletion_gifts[0]['id']}/reservations", {}, g2["token"])
    check("deleted registry blocks later reservations", s == 409 and b.get("code") == "REGISTRY_CLOSED", (s, b))

    # Account deletion: isolated synthetic accounts, preserving other users' commitments.
    dh = login("Delete Host")
    dg = login("Delete Guest")
    other = login("Other Guest")
    _, de = call("POST", "/events", dict(ev, title="Private Delete Registry", coverUrl=None), dh["token"])
    _, dgs = call("POST", f"/events/{de['id']}/gifts", {"gifts": [gift("Guest gift", 1200), gift("Group gift", 1000)]}, dh["token"])
    call("POST", f"/events/{de['id']}/publish", token=dh["token"])
    first_gift, group_gift = by_title(dgs, "Guest gift"), by_title(dgs, "Group gift")
    call("POST", f"/gifts/{first_gift['id']}/reservations", {"message": "private deletion message"}, dg["token"])
    call("POST", f"/gifts/{group_gift['id']}/contributions", {"amountInr": 300, "message": "other guest message"}, other["token"])
    _, dphoto = upload_image(webp, dg["token"], "delete-photo.webp")
    photo_url = dphoto["url"]
    s, _ = call("DELETE", "/me", token=dg["token"])
    old_access, _ = call("GET", "/me", token=dg["token"])
    old_refresh, _ = call("POST", "/auth/refresh", {"refreshToken": dg["refresh"]})
    check("account deletion revokes both access and refresh sessions", s == 204 and old_access == 401 and old_refresh == 401, (s, old_access, old_refresh))
    photo_status, _ = call("GET", photo_url, base=ROOT)
    check("deleted user's photo URL is inaccessible", photo_status == 404, photo_status)
    s, host_commitments = call("GET", f"/events/{de['id']}/commitments", token=dh["token"])
    anon = next((c for c in host_commitments if c['giftTitle'] == "Guest gift"), {}) if s == 200 else {}
    check("deleted guest commitment stays anonymous without phone or message", s == 200 and anon.get("guestName") == "Deleted user" and not anon.get("guestMobile") and not anon.get("message"), (s, anon))
    s, dreg = call("GET", f"/registries/{de['code']}", token=other["token"])
    check("another guest's group pledge is preserved after account deletion", s == 200 and by_title(dreg['gifts'], "Group gift").get("pledgedInr", 0) == 300, (s, dreg))
    call("POST", "/auth/otp/request", {"mobile": dg["mobile"]})
    s, rejoined = call("POST", "/auth/otp/verify", {"mobile": dg["mobile"], "otp": OTP})
    check("a deleted phone can register as a new account", s == 200 and rejoined['user']['id'] != dg['id'], (s, rejoined.get('user', {}).get('id')))
    s, _ = call("DELETE", "/me", token=dh["token"])
    closed_status, closed_body = call("GET", f"/registries/{de['code']}", token=other["token"])
    picks_status, picks = call("GET", "/me/gifts", token=other["token"])
    remaining = next((p for p in picks if p['giftId'] == group_gift['id']), {}) if picks_status == 200 else {}
    check("deleting a host closes their registry and preserves guest pledge history", s == 204 and closed_status == 409 and closed_body.get('code') == 'REGISTRY_CLOSED' and remaining.get('amountInr') == 300 and remaining.get('eventTitle') == 'Deleted registry', (s, closed_status, remaining))

    race_host, race_guest = login("Race Host"), login("Race Guest")
    _, re = call("POST", "/events", dict(ev, title="Account Delete Race", coverUrl=None), race_host['token'])
    _, rg = call("POST", f"/events/{re['id']}/gifts", {"gifts": [gift("Race gift", 1000)]}, race_host['token'])
    call("POST", f"/events/{re['id']}/publish", token=race_host['token'])
    barrier = threading.Barrier(2)
    account_race = [None, None]
    def delete_guest_race():
        barrier.wait()
        account_race[0] = call("DELETE", "/me", token=race_guest['token'])[0]
    def reserve_guest_race():
        barrier.wait()
        account_race[1] = call("POST", f"/gifts/{rg[0]['id']}/reservations", {"message": "private race message"}, race_guest['token'])[0]
    threads = [threading.Thread(target=delete_guest_race), threading.Thread(target=reserve_guest_race)]
    [thread.start() for thread in threads]
    [thread.join() for thread in threads]
    _, race_commitments = call("GET", f"/events/{re['id']}/commitments", token=race_host['token'])
    check("CONCURRENCY: account deletion and reservation cannot retain personal messages", account_race[0] == 204 and account_race[1] in (200, 401) and all(c.get('guestName') == 'Deleted user' and not c.get('guestMobile') and not c.get('message') for c in race_commitments), (account_race, race_commitments))

    photo_user = login("Photo Race")
    barrier = threading.Barrier(2)
    photo_race = [None, None]
    def delete_photo_user():
        barrier.wait()
        photo_race[0] = call("DELETE", "/me", token=photo_user['token'])[0]
    def upload_during_delete():
        barrier.wait()
        photo_race[1] = upload_image(webp, photo_user['token'], "race.webp")
    threads = [threading.Thread(target=delete_photo_user), threading.Thread(target=upload_during_delete)]
    [thread.start() for thread in threads]
    [thread.join() for thread in threads]
    photo_status, photo_body = photo_race[1]
    accessible = call("GET", photo_body['url'], base=ROOT)[0] if photo_status == 200 else 404
    check("CONCURRENCY: account deletion and photo upload leave no accessible photo", photo_race[0] == 204 and photo_status in (200, 401) and accessible == 404, (photo_race[0], photo_status, accessible))

    otp_user = login("OTP Race")
    call("POST", "/auth/otp/request", {"mobile": otp_user['mobile']})
    barrier = threading.Barrier(2)
    otp_race = [None, None]
    def delete_otp_user():
        barrier.wait()
        otp_race[0] = call("DELETE", "/me", token=otp_user['token'])[0]
    def verify_during_delete():
        barrier.wait()
        otp_race[1] = call("POST", "/auth/otp/verify", {"mobile": otp_user['mobile'], "otp": OTP})
    threads = [threading.Thread(target=delete_otp_user), threading.Thread(target=verify_during_delete)]
    [thread.start() for thread in threads]
    [thread.join() for thread in threads]
    otp_status, otp_body = otp_race[1]
    otp_access = call("GET", "/me", token=otp_body['accessToken'])[0] if otp_status == 200 else 401
    check("CONCURRENCY: account deletion and OTP verification do not retain a session", otp_race[0] == 204 and otp_status in (200, 400, 401) and otp_access == 401, (otp_race[0], otp_status, otp_access))

    closing_host, visiting_guest = login("Closing Host"), login("Visiting Guest")
    _, he = call("POST", "/events", dict(ev, title="Host Account Race", coverUrl=None), closing_host['token'])
    _, hg = call("POST", f"/events/{he['id']}/gifts", {"gifts": [gift("Host race gift", 1000)]}, closing_host['token'])
    call("POST", f"/events/{he['id']}/publish", token=closing_host['token'])
    barrier = threading.Barrier(2)
    host_race = [None, None]
    def delete_host_account():
        barrier.wait()
        host_race[0] = call("DELETE", "/me", token=closing_host['token'])[0]
    def reserve_while_host_deletes():
        barrier.wait()
        host_race[1] = call("POST", f"/gifts/{hg[0]['id']}/reservations", {}, visiting_guest['token'])[0]
    threads = [threading.Thread(target=delete_host_account), threading.Thread(target=reserve_while_host_deletes)]
    [thread.start() for thread in threads]
    [thread.join() for thread in threads]
    s, closed = call("GET", f"/registries/{he['code']}", token=visiting_guest['token'])
    check("CONCURRENCY: host deletion and guest reservation leave a closed registry", host_race[0] == 204 and host_race[1] in (200, 409) and s == 409 and closed.get('code') == 'REGISTRY_CLOSED', (host_race, s, closed))
    return finish()


def finish(note=""):
    print()
    failed = [r for r in results if not r["passed"]]
    print("=" * 60)
    if note:
        print(note)
    print("TOTAL %d   PASSED %d   FAILED %d" % (len(results), len(results) - len(failed), len(failed)))
    os.makedirs("test-results", exist_ok=True)
    with open("test-results/e2e_results.json", "w") as f:
        json.dump(results, f, indent=2, ensure_ascii=False)
    for r in failed:
        print("  FAILED:", r["test"], "->", r["detail"][:200])
    return 1 if failed else 0


if __name__ == "__main__":
    try:
        sys.exit(staging_beta_checks() if os.environ.get("BETA_E2E") == "1" else main())
    except (KeyError, TypeError, IndexError, StopIteration) as e:
        check("script aborted on unexpected response", False, repr(e))
        sys.exit(finish("aborted: unexpected response shape (see FAIL lines above)"))
    except AssertionError as e:
        print("SETUP FAILURE (is the backend running with the dev profile?):", e)
        sys.exit(2)
    except urllib.error.URLError as e:
        print("Cannot reach the backend at", BASE, "->", e)
        sys.exit(2)
