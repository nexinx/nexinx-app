# Nexinx mobile app

Flutter app for Android and iOS. It works with the same `nexinx-api` server as the web app. Store staff use it to:

- scan a label and a product and assign them
- manage products, labels, racks, areas, templates, base stations and users

The design follows the reference images in this folder (`Login.jpg`, `Register.jpg`, `After_login_page.jpg`).

## Screens

| Screen | What it does |
|---|---|
| Login / Register | Sign in; sign up and wait for approval. Shows the API's messages, e.g. "2 attempts left", "blocked", "waiting for approval" |
| Home | The 9 module tiles from the design, plus a store overview: labels up to date, pending and failed updates, stations online, recent activity |
| Scan / Quick Scan | Scan the label, then the product, optionally pick rack, level and slot, then assign. New labels are registered on the fly. "Scan next label" moves to the next slot |
| Search | Products and labels by name, SKU, barcode or label ID; you can scan instead of typing |
| Alerts | Broker or worker down, offline base stations, failed label updates (with "Retry all") |
| Products | List and filters, details with photos and barcode, create and edit. Photos come from the camera or gallery; the barcode can be scanned into the form |
| Labels | List by status, details with the image the label shows (rendered by the server), assign or change product, send again, unassign, delete |
| Racks | List, create and edit, plus a slot grid coloured by label status |
| Areas, Base stations | List, details, create, edit, delete. Base stations show the MQTT status and their last heartbeat |
| Templates | Preview, activate, rename, duplicate, delete. Designing a layout stays in the web app |
| Users (admins) | Approve sign-ups, unblock (super admin only), roles, activate, reset passwords |
| Profile / Settings | Name, change password, server, sign out |

What a user can do follows their role, the same as on the web: viewers read only, managers edit, and admins also manage users.

## How it connects

- **Server:** each customer runs their own `nexinx-api`. Set the address with **Server** under the login form, e.g. `https://app.example.com`. The app calls `<server>/api/v1`.
- **Sessions:** the API's refresh token (`epaper_refresh` cookie) is read from the response.
  - With **Remember me** ticked, it's kept in the iOS Keychain / Android Keystore (`flutter_secure_storage`).
  - Otherwise it's kept in memory only, and you're signed out when the app closes.
  - The 15-minute access token lives only in memory. It's refreshed automatically when a request returns 401.
- **Images:** product photos, label previews and template previews are loaded with the access token.

## Develop

Requires Flutter 3.44+ (Dart 3.11+). Without a local Flutter you can use Docker (see below).

```bash
flutter pub get
flutter run                                   # emulator or connected phone
```

Start the backend from `nexinx-devops` (`docker compose -f docker-compose.dev.yml up`). Then point the app at the API on port 8000:

| Device | Server address |
|---|---|
| Android emulator | `http://10.0.2.2:8000` (the default) |
| iOS simulator | `http://localhost:8000` |
| Phone on the same Wi-Fi | `http://<your PC's IP>:8000`, e.g. `http://192.168.1.92:8000` |

To build with a different default server: `flutter run --dart-define=SERVER_URL=https://app.example.com`.

Plain HTTP works only for development:
- **Android:** debug builds allow it (`android/app/src/debug/res/xml/network_security_config.xml`). Release builds allow HTTPS only.
- **iOS:** allows HTTP to local-network addresses only (`NSAllowsLocalNetworking`).

### Checks

```bash
flutter analyze
flutter test                                   # widget tests
flutter test --update-goldens --tags screenshots   # renders test/goldens/*.png (login, register, home)
```

With Docker instead of a local Flutter:

```bash
docker run --rm -v "$PWD:/app" -v nexinx-pub-cache:/root/.pub-cache -w /app ghcr.io/cirruslabs/flutter:stable \
  sh -c "flutter pub get && flutter analyze && flutter test"
```

## Release

- **Android:** set up signing (`android/key.properties`, see the [Flutter docs](https://docs.flutter.dev/deployment/android)), then run `flutter build appbundle` for Play Store.
- **iOS** (needs a Mac with Xcode): open `ios/Runner.xcworkspace`, set the team and bundle ID (`com.nexinx.nexinxApp`), then run `flutter build ipa`.
- Production servers must use **HTTPS**.

## Code layout

```
lib/
  main.dart, app.dart        start-up; the sign-in state picks Login or Home
  core/
    api.dart                 Dio client, refresh-cookie handling, error messages
    auth.dart                AuthController (login, register, restore, logout)
    models.dart              API data classes
    repo.dart                every API call
    theme.dart, format.dart  colours from the designs, number and date formatting
  widgets/                   logo, paged list, forms, detail sheets, authenticated images
  features/<module>/         one folder per screen group
```
