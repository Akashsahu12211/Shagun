# Shagun 🎁 — Gift · Share · Celebrate

India's gift registry app. Hosts create a registry for any occasion, share one code on WhatsApp, guests reserve gifts
(no duplicates) or pledge towards a big gift together.

| Module | Tech |
|---|---|
| `mobile/` | Flutter (Android first), Riverpod, go_router, Dio |
| `backend/` | Java 21, Spring Boot 3.5, Spring Security (JWT), JPA, Flyway |
| Database | MySQL 8 |
| API | REST + OpenAPI (Swagger UI) |

## Run it

### 1. Database
Use your local MySQL (user `root`, password `root`, database `shagun` is created automatically) or:
```bash
docker compose up -d
```
Different credentials? Set `DB_URL`, `DB_USER`, `DB_PASSWORD`.

### 2. Backend
```bash
cd backend
mvn spring-boot:run          # or open backend/ in IntelliJ and run ShagunApplication
```
API on http://localhost:8080 · Swagger UI on http://localhost:8080/swagger-ui.html
In the dev profile the OTP is always **123456** (also printed in the console).

### 3. Mobile app
```bash
cd mobile
flutter create --org com.shagun --project-name shagun --platforms android .   # one time: generates android/
dart run tool/setup_android.dart                                            # one time: permissions + http for dev
flutter pub get
flutter run                                                                 # Android emulator -> API at 10.0.2.2:8080
```
Real phone on the same Wi-Fi: `flutter run --dart-define=API_BASE_URL=http://<your-laptop-ip>:8080/api/v1`

## Scope (v1)
Exactly the 8 designed screens (home, create event, registry builder, guest registry, product details, group gifting,
host dashboard, WhatsApp share) + login/OTP, my events, my gifts, profile, join-by-code / QR scan.
Not in v1: payments (by design), photo sharing (Shared Memories), web.

See `docs/API.md` for the API and business rules.

## Production checklist
- Implement `SmsSender` (MSG91 / Twilio / Gupshup) and run with `SPRING_PROFILES_ACTIVE=prod`.
- Set `JWT_SECRET` (32+ chars), DB credentials, `SHARE_BASE_URL`.
- Add a domain + Android App Links so shared links open the app directly.
