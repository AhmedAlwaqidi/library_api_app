# Library API Flutter App

A Flutter Library Management application built with **Clean Architecture**, **GetX** (state management, dependency injection, routing & route guards), **Dio** (HTTP client & interceptors), and **GetStorage** (persistent JWT session storage), connected to the ASP.NET Core Library API at `http://ahmedlibrary.runasp.net`.

## Features

- **Authentication:**
  - User registration (`POST /api/Auth/register`) with client-side validation and ASP.NET Identity error array parsing.
  - User login (`POST /api/Auth/login`) with JWT persistence (passwords are never stored or logged).
  - Persistent session restoration on app startup and safe logout.
  - Route protection via `AuthGuardMiddleware` and `GuestGuardMiddleware`.
  - Automatic `Authorization: Bearer <token>` injection and safe HTTP `401` session clearing via `AuthInterceptor`.
- **Books CRUD (`/api/Books`):**
  - List all books (`GET /api/Books`) with pull-to-refresh, responsive list/grid layout, and client-side search.
  - View single book details (`GET /api/Books/{id}`).
  - Create book (`POST /api/Books`, handles `200`/`201`).
  - Edit book (`PUT /api/Books/{id}`, handles `200`/`204`).
  - Delete book (`DELETE /api/Books/{id}`, handles `200`/`204`) with confirmation dialog.
  - Explicit loading, error (with retry), and empty UI states, plus light/dark theme support.

## Architecture

```text
lib/
├── main.dart
├── app/
│   ├── app.dart
│   ├── bindings/initial_binding.dart
│   ├── routes/ (app_routes.dart, app_pages.dart, auth_guard_middleware.dart)
│   └── theme/ (app_colors.dart, app_typography.dart, app_theme.dart)
├── core/
│   ├── constants/ (api_constants.dart, storage_keys.dart)
│   ├── network/ (dio_client.dart, auth_interceptor.dart, api_error_handler.dart, api_exception.dart)
│   ├── storage/token_storage_service.dart
│   ├── utils/ (app_logger.dart, validators.dart)
│   └── widgets/ (app_button.dart, app_text_field.dart, empty_widget.dart, error_banner.dart, error_widget.dart, loading_widget.dart)
└── features/
    ├── auth/ (data, domain, presentation)
    └── books/ (data, domain, presentation)
```

## Verified Backend Contract

Inspected via `http://ahmedlibrary.runasp.net/swagger/v1/swagger.json` (`LibraryAPI v1.0`):

- **Auth:** `POST /api/Auth/register`, `POST /api/Auth/login`
- **Books (JWT required):** `GET /api/Books`, `GET /api/Books/{id}`, `POST /api/Books`, `PUT /api/Books/{id}`, `DELETE /api/Books/{id}`
- **Backend Notes:**
  - `/api/Categories` does not exist (`404 NotFound`); the app implements the verified `Books` resource.
  - No refresh-token endpoint exists; expired or `401` sessions clear local storage and redirect to `/login`.

## Security Notice (Development HTTP Configuration)

The hosted API at `http://ahmedlibrary.runasp.net` currently resets TLS handshakes on port 443 and only accepts HTTP. Therefore:
- [AndroidManifest.xml](android/app/src/main/AndroidManifest.xml) enables `android:usesCleartextTraffic="true"` for **development only**.
- [Info.plist](ios/Runner/Info.plist) configures an `NSAppTransportSecurity` domain exception for `ahmedlibrary.runasp.net` for **development only**.

Before any production release, enable HTTPS on the backend, update `ApiConstants.baseUrl` to `https://`, and remove cleartext HTTP exceptions.

## Getting Started

Prerequisites: Flutter `3.50.0` (Dart `3.14.0`).

```bash
flutter pub get
dart format .
flutter analyze
flutter test
flutter run
```
