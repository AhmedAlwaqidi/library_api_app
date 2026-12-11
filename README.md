# Library API Flutter App (Offline-First)

A Flutter Library Management application built with **Clean Architecture**, **GetX** (state management, dependency injection, routing & route guards), **Dio** (HTTP client & interceptors), **GetStorage** (persistent JWT session storage), **Drift (SQLite)** & **Hive** (dual local persistence), and **connectivity_plus** (network monitoring), connected to the ASP.NET Core Library API at `http://ahmedlibrary.runasp.net`.

## Features

- **Authentication (`/api/Auth`):**
  - User registration (`POST /api/Auth/register`) with client-side validation and ASP.NET Identity error array parsing.
  - User login (`POST /api/Auth/login`) with JWT persistence (passwords are never stored or logged).
  - Persistent session restoration on app startup and safe logout (preserving local pending records).
  - Route protection via `AuthGuardMiddleware` and `GuestGuardMiddleware`.
  - Automatic `Authorization: Bearer <token>` injection and safe HTTP `401` session clearing via `AuthInterceptor`.
- **Offline-First Books CRUD (`/api/Books`):**
  - **Dual Local Storage Engines:** Supports both **Drift (SQLite)** and **Hive** behind a single `BookLocalSource` abstraction.
  - **Local-First Writes:** Creates, updates, and permanent deletes update local storage and the reactive UI immediately before any network call.
  - **Two-Stage Synchronization (`Push Pending` → `Pull & Merge`):** Pushes `pendingCreate`, `pendingUpdate`, and `pendingDelete` in order, then fetches remote books and merges them without overwriting pending local edits.
  - **4xx Rollback & Transient Retry:** Client rejections (HTTP 4xx, excluding 401/408/429) restore the last known valid local state and surface an error; timeouts, connection failures, and 5xx errors retain pending work for retry; HTTP 401 aborts sync safely without destroying pending records.
  - **User Scoping:** Local book records are scoped by the authenticated username (`ownerId`), preventing data leakage across accounts while retaining pending work across logout/login.
  - **Network Monitoring & Global Banner:** `NetworkService` combines `connectivity_plus` interface events with a real HTTP `HEAD /api/Books` probe (falling back to lightweight unauthenticated `GET /api/Books` on `405 Method Not Allowed`). `GlobalConnectionBanner` is mounted via `GetMaterialApp.builder`, and `SyncService` triggers automatic sync via `ever(_network.isOnline, ...)` when transitioning from offline to online.
  - **Sync Badges, Statistics & Dual-Delete UI:** Color + icon + text badges (`Synced`, `Pending Create`, `Pending Update`, `Pending Delete`), reactive statistics bar (`Total`, `Synced`, `Creates`, `Updates`, `Deletes`), a pending-queue sheet, manual Sync/Retry actions, and a dual-delete dialog (**Remove from this device only** vs. **Delete permanently**).

## Storage Engine Selection

In [lib/main.dart](lib/main.dart), toggle the single constant before building/running:

```dart
const bool useHiveStorage = false;
```

- `false` (default) → initializes **Drift (SQLite)** via `DriftBookLocalSource` (`AppDatabase`).
- `true` → initializes **Hive** via `HiveBookLocalSource` (`HiveBookRecordAdapter`).

Only the selected storage engine is opened at startup. Domain, repository, controller, and UI layers depend solely on `BookLocalSource`.

## Offline & Synchronization Behavior

| Operation | Local Behavior | Online Sync Behavior | On 4xx Rejection | On Timeout / 5xx |
|---|---|---|---|---|
| **Create** | Inserts record with generated `localId`, status `pendingCreate` | `POST /api/Books` (handles `200`/`201`), saves server `id`, marks `synced` | Removes invalid `pendingCreate` record and reports error | Retains `pendingCreate` (`createAttempted = true` checks remote list on retry to avoid duplicates) |
| **Update** | Saves rollback snapshot (if `synced`), sets `pendingUpdate` (or retains `pendingCreate`) | `PUT /api/Books/{id}` (handles `200`/`204`), marks `synced` | Restores previous valid fields and status `synced`, records error | Retains `pendingUpdate` for retry |
| **Remove Local Only** | Deletes record from local storage immediately | No remote `DELETE` sent (server copy may return on next pull) | N/A | N/A |
| **Delete Permanently** | Deletes unsynced `pendingCreate` immediately; otherwise preserves rollback snapshot, marks `pendingDelete`, hides from list | `DELETE /api/Books/{id}` (handles `200`/`204`), erases local record on confirmation | Restores record to visible list and reports error | Retains `pendingDelete` for retry |

### Conflict & Pull-Merge Policy

1. **Stage A (Push Pending)** always runs before **Stage B (Pull & Merge)** inside a concurrency-guarded `sync()` call.
2. During Pull & Merge, confirmed server records are upserted as `synced`, and `synced` records absent from the server are removed locally.
3. Unsynchronized local records (`pendingCreate`, `pendingUpdate`, `pendingDelete`) are **never overwritten** by incoming remote snapshots during pull; for `pendingUpdate`, the rollback snapshot is refreshed to the latest server copy.

## Architecture

```text
lib/
├── main.dart                                  # Single useHiveStorage switch & startup init
├── app/
│   ├── app.dart                               # GetMaterialApp + GlobalConnectionBanner builder
│   ├── bindings/initial_binding.dart          # Core, Auth, NetworkService, BookLocalSource, SyncService
│   ├── routes/ (app_routes.dart, app_pages.dart, auth_guard_middleware.dart)
│   └── theme/ (app_colors.dart, app_typography.dart, app_theme.dart)
├── core/
│   ├── constants/ (api_constants.dart, storage_keys.dart)
│   ├── network/ (dio_client.dart, auth_interceptor.dart, api_error_handler.dart, api_exception.dart, network_service.dart)
│   ├── storage/token_storage_service.dart
│   ├── utils/ (app_logger.dart, validators.dart)
│   └── widgets/ (app_button.dart, app_text_field.dart, empty_widget.dart, error_banner.dart, error_widget.dart, global_connection_banner.dart, loading_widget.dart)
└── features/
    ├── auth/ (data, domain, presentation)
    └── books/
        ├── data/
        │   ├── datasources/
        │   │   ├── book_local_source.dart     # BookLocalSource abstraction
        │   │   ├── books_remote_datasource.dart
        │   │   └── local/
        │   │       ├── local_book_sync_helper.dart
        │   │       ├── drift/ (app_database.dart, app_database.g.dart, drift_book_local_source.dart)
        │   │       └── hive/ (hive_book_record.dart, hive_book_local_source.dart)
        │   ├── models/ (book_model.dart, local_book_record.dart)
        │   └── repositories/books_repository_impl.dart
        ├── domain/
        │   ├── entities/ (book.dart, sync_status.dart, sync_stats.dart, sync_result.dart)
        │   ├── repositories/books_repository.dart
        │   └── usecases/ (get_books, get_all_local_books, get_book_by_id, create_book, update_book, delete_book, delete_book_permanently, remove_book_locally, get_sync_stats, sync_books)
        └── presentation/
            ├── bindings/books_binding.dart
            ├── controllers/ (books_controller.dart, sync_service.dart)
            ├── pages/ (books_page.dart, book_detail_page.dart, book_form_page.dart)
            └── widgets/ (book_card.dart, book_form.dart, delete_book_dialog.dart, pending_queue_sheet.dart, sync_stats_bar.dart, sync_status_badge.dart)
```

## Verified Backend Contract & Limitations

Inspected via `http://ahmedlibrary.runasp.net/swagger/v1/swagger.json` (`LibraryAPI v1.0`):

- **Auth:** `POST /api/Auth/register`, `POST /api/Auth/login`
- **Books (JWT required):** `GET /api/Books`, `GET /api/Books/{id}`, `POST /api/Books`, `PUT /api/Books/{id}`, `DELETE /api/Books/{id}`
- **Known Limitations:**
  - `/api/Categories` returns `404 Not Found`; the app implements the offline-first architecture for the verified `Books` resource via `BookLocalSource`.
  - No refresh-token endpoint exists; `401` responses clear the session and pause sync without erasing local pending writes.
  - The API does not expose ETags, `updatedAt` timestamps, conflict-resolution endpoints, or `POST` idempotency keys; pull-and-merge and duplicate-create retry protection are best-effort client-side policies.
  - `HEAD /api/Books` returns `405 Method Not Allowed` (`Allow: GET, POST`); `NetworkService` automatically falls back to a lightweight unauthenticated `GET /api/Books` probe (`401 Unauthorized` confirms host reachability).

## Security Notice (Development HTTP Configuration)

The hosted API at `http://ahmedlibrary.runasp.net` currently resets TLS handshakes on port 443 and only accepts HTTP. Therefore:
- [AndroidManifest.xml](android/app/src/main/AndroidManifest.xml) enables `android:usesCleartextTraffic="true"` for **development only**.
- [Info.plist](ios/Runner/Info.plist) configures an `NSAppTransportSecurity` domain exception for `ahmedlibrary.runasp.net` for **development only**.

Before any production release, enable HTTPS on the backend, update `ApiConstants.baseUrl` to `https://`, and remove cleartext HTTP exceptions.

## Getting Started

Prerequisites: Flutter `3.50.0` (Dart `3.14.0`).

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs
dart format .
flutter analyze
flutter test
flutter run
```
