# User & Movie App (Flutter Assignment)

Offline-first Flutter app built with Riverpod, get_it, Dio, Drift, and WorkManager.

## Features

- Paginated user list from Reqres with avatar cards.
- Add user flow with online and offline behavior.
- Automatic background sync for pending users when network is restored.
- Paginated movie list (TMDB with OMDB fallback).
- Movie detail screen with bookmark toggle.
- User-scoped movie bookmarks stored fully offline.
- Network resilience:
	- 30% random GET failures via interceptor.
	- Silent retry with exponential backoff (1s, 2s, 4s).
	- Non-blocking reconnecting banners and retry footer widgets.

## Architecture

This project follows Riverpod + get_it architecture:

- `lib/app/di`: service locator setup using `get_it`.
- `lib/app/controllers`: `ChangeNotifier`-based state controllers exposed via Riverpod providers.
- `lib/app/views`: UI widgets using `ConsumerWidget`/`ConsumerStatefulWidget`.
- `lib/app/data/repositories`: orchestration between local and remote.
- `lib/app/data/local`: Drift database and DAOs.
- `lib/app/services`: Dio interceptors, connectivity, WorkManager sync.
- `lib/app/routes`: `onGenerateRoute` router and route constants.

## Tech Stack

- Flutter + Dart
- flutter_riverpod (state management)
- get_it (dependency injection)
- Dio (HTTP + interceptors)
- Drift + sqlite3_flutter_libs (local persistence)
- WorkManager (background sync)
- connectivity_plus (network state)
- cached_network_image
- infinite_scroll_pagination

## API Keys and Configuration

Keys are read from `--dart-define` and are never hardcoded:

- `REQRES_API_KEY` (optional unless Reqres requires it)
- `TMDB_API_KEY`
- `OMDB_API_KEY`

Run with inline defines:

```bash
flutter run \
	--dart-define=REQRES_API_KEY=YOUR_REQRES_KEY \
	--dart-define=TMDB_API_KEY=YOUR_TMDB_KEY \
	--dart-define=OMDB_API_KEY=YOUR_OMDB_KEY
```

Or use a defines file:

```bash
flutter run --dart-define-from-file=dart_defines.local.json
```

Example `dart_defines.local.json`:

```json
{
	"REQRES_API_KEY": "YOUR_REQRES_KEY",
	"TMDB_API_KEY": "YOUR_TMDB_KEY",
	"OMDB_API_KEY": "YOUR_OMDB_KEY"
}
```

## Setup

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter analyze
flutter test
```

## Offline and Sync Flow

1. Disable internet.
2. Add a user from Add User screen.
3. Verify user appears in user list immediately (local DB).
4. Open that user and bookmark movies.
5. Re-enable internet.
6. WorkManager service + connectivity listener sync pending users.
7. On success, local users update from `pending` to `synced` with `serverId`.

Bookmarks remain linked via local `localUserId`, so relationships stay valid across sync.

## Assignment Mapping (Summary)

- User list pagination + retry UI: done.
- Add user online/offline: done.
- WorkManager sync for pending users: done.
- Movie list + bookmark toggle (offline): done.
- Movie detail + bookmark toggle: done.
- Random-fail interceptor + exponential retry: done.

## Build Release APK

```bash
flutter build apk --release \
	--dart-define=REQRES_API_KEY=YOUR_REQRES_KEY \
	--dart-define=TMDB_API_KEY=YOUR_TMDB_KEY \
	--dart-define=OMDB_API_KEY=YOUR_OMDB_KEY
```

Output artifact:

- `build/app/outputs/flutter-apk/app-release.apk`

## Assumptions

- Reqres may require `x-api-key`; app supports injection through `REQRES_API_KEY`.
- Movie detail prefers TMDB; OMDB is fallback.
- Bookmarks are local-first and user-scoped to local user IDs.
- Sync target for assignment is user creation records; bookmark linkage is preserved locally.

## Submission Notes

- Architecture is aligned to the assignment-preferred stack with Riverpod for state and get_it for DI.
- No API keys are committed in source code; keys are provided only through `--dart-define`.
- Release build command is included above to generate the APK artifact expected for submission.
