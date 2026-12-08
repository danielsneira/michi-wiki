# Michi Wiki · `michi_wiki`

A Flutter mobile app for iOS and Android that browses cat breeds from TheCatAPI. UI copy and breed data are both English: the free API plan does not localise, so the app offers no language switch.

Three screens: **splash**, **landing** (list + search) and **detail**.

## Features

- **Paginated list, 25 breeds per page**, requested from `GET /v1/breeds` with automatic loading near the end: the next page is requested once, when the row being built leaves three items ahead.
- **Server-side search** with `GET /v1/breeds/search?q=`: case-insensitive substring match on the name, 600 ms debounce, one request per stabilized query. No in-memory filtering.
- **Detail by id** (`GET /v1/breeds/{id}`): the screen paints the breed the list already loaded and confirms it with the endpoint, so opening a card does not flash. If the request fails, the loaded record stays; only a `404` without previous data shows "breed not found".
- **1-hour in-memory cache** for list pages and details, with an injectable clock. It never caches searches or failures, and pull-to-refresh clears it.
- **A missing value is not drawn.** No row, no cell, no label, no placeholder dash: the block simply does not exist. In the grid the card keeps its foot-row height so the layout stays aligned.
- **The card foot shows `Origin` and `Temperament`.** Temperament is the field the free plan actually returns (107 of 107), so the seven breeds without an origin still carry a value instead of an empty foot; the long comma-separated list is capped at two lines and ellipsized.
- **1, 2 or 3 columns** by logical width, with a floor of 2 columns in landscape.
- **Card-height skeletons** while the first page loads and while the next one arrives, instead of a full-screen spinner.
- **Photos:** a breed without `image` shows the design-system placeholder with the cat illustration; a photo that exists and fails to download shows the splash logo. Two different states, never a hole.
- Bar, search field, loading indicator, refresh and error dialog are **Cupertino on iOS and Material on Android**; on iOS the page transition is the native one, so the edge-swipe back works.
- Splash with the wordmark and illustration animated (~1.2 s), respecting reduced motion.
- **Power-save awareness:** the app asks the platform over a `MethodChannel` and, while power save is on, does not prefetch the next photo.
- **`429`:** retry is disabled with a 60-second countdown. Nothing retries on its own.

## Quick start

Requirements: macOS with Xcode and/or Android Studio, FVM, and a free TheCatAPI key from <https://thecatapi.com>. The free plan is enough: 10 requests per minute.

```bash
# 1. Project SDK (exact pin 3.50.2 in .fvmrc)
fvm install
fvm flutter pub get

# 2. The key, build time only (BYOK)
cp .env.example .env          # then fill THECATAPIKEY in that local file

# 3. Codegen, if a @freezed model or a @riverpod provider changed
fvm dart run build_runner build

# 4. Analyze and test
fvm flutter analyze
fvm flutter test

# 5. Run on a simulator and an emulator
fvm flutter devices
fvm flutter run --dart-define-from-file=.env -d <id>

# 6. Release builds
fvm flutter build apk --dart-define-from-file=.env
fvm flutter build ios --dart-define-from-file=.env
```

Every command is prefixed with `fvm`: a bare `flutter` uses the machine's global SDK, which may not be the project's.

`.env.example` is versioned and documents the variable name with an empty value; `.env` is git-ignored and never printed. The key enters the build through `--dart-define-from-file=.env` and exists in one line of Dart. Without it the app compiles, but `EnvKeys.ensureConfigured()` throws `EnvConfigException` in `main()`, before `runApp` and before the first frame.

Generated files (`*.g.dart`, `*.freezed.dart`) are committed, so a clean clone compiles without an extra step; run `build_runner` after touching a model or a provider.

## Tests and coverage

```bash
fvm flutter test                                   # 365 cases
fvm flutter test --coverage                        # writes coverage/lcov.info
fvm dart run cover check --min-coverage 80 --exclude-generated
fvm dart run tool/coverage_scope_check.dart
genhtml --output-directory coverage/html coverage/lcov.info   # browsable report
```

| Scope | Minimum | Current |
| --- | --- | --- |
| Global (`lib/`) | 80 % of lines | 98.35 % (1191/1211) |
| `lib/core/` | 90 % | 98.15 % (265/270) |
| `lib/features/breeds/{data,application}/` | 90 % | 97.89 % (139/142) |

`cover check` accepts no per-directory minimums, which is why the 90 % scopes live in `tool/coverage_scope_check.dart`: it reads the same `lcov.info`, groups by prefix, skips generated files and exits non-zero if a scope is short. Thresholds are not lowered to make a change pass.

The suite opens no network and needs no device: repositories are replaced with hand-written doubles, the HTTP client with `package:http/testing.dart`'s `MockClient`, and images with a 1×1 `MemoryImage`. What is tested, what was decided not to test and why: [docs/testing.md](docs/testing.md).

## Architecture

Feature-first, with layers inside each feature; cross-cutting concerns in `lib/core/`.

```text
lib/
├── main.dart                  # EnvKeys.ensureConfigured() + ProviderScope
├── app.dart                   # MaterialApp.router: router + theme
├── core/
│   ├── constants/             # base URL, timeouts, UI strings, env key
│   ├── exceptions/            # sealed AppException and its three subtypes
│   ├── models/                # Breed (@freezed, hand-written fromJson)
│   ├── navigation/            # app_routes, app_router, app_router_provider
│   ├── network/               # breeds_api, api_headers, error_mapper, http_client_provider
│   ├── platform/              # power_save_service (MethodChannel)
│   ├── theme/                 # app_colors, app_typography, app_spacing, app_theme
│   └── time/                  # clock (injectable time source for the cache)
├── features/
│   ├── breeds/
│   │   ├── data/              # IBreedsRepository, remote, cached, BreedsPage, provider
│   │   ├── application/       # notifier, state, search, detail, rate-limit cooldown
│   │   └── presentation/      # landing_screen, breed_detail_screen, widgets/
│   └── splash/presentation/
└── shared/ui/                 # atoms, molecules, organisms, adaptive.dart, image factory
```

Dependency direction is `presentation → application → data → core`, never the reverse. `data/` imports no widgets; `core/` imports no features, with **two declared exceptions**: `app_router.dart` (it builds the screens) and `breeds_api.dart` (it returns `BreedsPage`).

Two pieces absorb most changes:

- **Routes:** `app_router.dart` is the only table (`/`, `/breeds`, `/breeds/:id`), `app_routes.dart` holds the typed paths, `app_router_provider.dart` exposes the `GoRouter`. Adding a destination touches those two files and no screen.
- **Tokens:** `app_colors.dart` is the only file with color literals; `app_typography.dart` and `app_spacing.dart` hold the type scale and spacing. A guard test fails if a `Color(0x` appears outside `app_colors.dart`.

Details: [docs/architecture.md](docs/architecture.md).

## Rate limit: 10 requests per minute

That is the free plan's limit, and the whole data layer is read against it.

- One request per page, 25 breeds per page (five pages for 107 breeds).
- One request per stabilized search, with a 600 ms debounce and the query cut to 30 characters (the endpoint's maximum).
- 1-hour cache for pages and details, never for searches or errors.
- No polling, no automatic retry. A failure reaches the screen with its message, and retrying is a user action.
- A `429` opens a 60-second cooldown shared by list, pagination, search and detail; the counter only re-enables the button, it never fires the request.
- Pull to refresh is ignored while a request is in flight, and it clears the cache before re-reading page 0.

## API notes

Docs: <https://developers.thecatapi.com/>. Everything below is measured over the real 107-breed payload; commands and full detail are in [docs/api-contract.md](docs/api-contract.md).

1. **41 of 107 breeds have no photo.** The `image` key is absent (not `null`). The card reserves the box and paints the placeholder; a photo that fails to download shows the splash logo. Never a hole.
2. **`intelligence` and `adaptability` do not exist on the free plan** (0 of 107). The gate is the account plan, not the key. The model declares them `int?` so they activate on their own the day they arrive, and until then the row is not drawn — they are never invented or derived from `temperament`. That absence is why the card foot shows `temperament` (107/107) and keeps the scores for the detail.
3. **One record is corrupt.** `Caracat`'s `description` ends with the numeric tail of the columns that follow it, and its `weight`/`height` carry shifted phrases. The app trims that tail from the description and shows the rest; `weight` and `height` are not modelled, so the shifted values never reach the screen.
4. **`life_span` is free text:** `"14-17"`, and seven breeds carry a bare `"1"`. It is shown raw, never parsed. `origin` is `null` in 7 of 107, and then that row is not drawn.

## Security

- **The key is not in the repository.** It lives in a git-ignored `.env`, enters the build with `--dart-define-from-file=.env`, and exists in one line of code (`String.fromEnvironment('THECATAPIKEY')`).
- **The key is not logged.** Nothing logs the key, the full URL or payloads; it travels by constructor to the HTTP client and is used only to build the `x-api-key` header.
- **HTTPS only.** The base URL is `https://api.thecatapi.com/v1`; there are no cleartext endpoints and no per-environment configuration.
- **Errors without data.** A failure becomes a typed `AppException` in one place and the UI chooses where to show it: a dialog with `Retry` when nothing survives, a non-blocking notice over data that does. The response body is never shown or persisted.
- **Honest about scope.** Any credential embedded in a mobile client can be extracted from the binary; the real fix is a backend proxy, which is out of scope here. What is avoided is committing it, printing it or packaging it as an asset.

## Documentation

- [docs/architecture.md](docs/architecture.md) — layers, data flow, state machine, navigation, error model.
- [docs/api-contract.md](docs/api-contract.md) — the measured API contract and how to re-measure it.
- [docs/design-system.md](docs/design-system.md) — palette, contrast table, typography, components.
- [docs/decisions.md](docs/decisions.md) — stack choices, what was deliberately not added, and the trigger that would reopen it.
- [docs/testing.md](docs/testing.md) — testing policy, coverage gates, what is not tested.
- [AGENTS.md](AGENTS.md) — how to work in this repository.

## Repository

**https://github.com/danielsneira/michi-wiki**

A complete Flutter project at the root (`pubspec.yaml`, `analysis_options.yaml`, `.fvmrc`) with `android/` and `ios/` included. It is not published on the App Store or Google Play: the delivery channel is the repository.

## Build notes

- **Android release builds are signed with the debug key** (`android/app/build.gradle.kts`, `signingConfig = signingConfigs.getByName("debug")`): that is enough to install and run a release build, and it is not meant for a store. A store build needs its own `signingConfig`.
- **CI** (`.github/workflows/ci.yml`) runs on every push and pull request to `main` and `develop`: `flutter analyze`, `flutter test --coverage`, and then both coverage gates (`cover check --min-coverage 80 --exclude-generated` and `tool/coverage_scope_check.dart`).

## License

MIT — see [LICENSE](LICENSE).
