# Architecture

How the app is put together: layers, data flow, state, navigation, errors and layout.

## The app in one table

| Fact | Value |
| --- | --- |
| Platforms | iOS and Android. No web, no desktop, no inbound deep links |
| Screens | Three: splash (`/`), landing (`/breeds`), detail (`/breeds/:id`). No settings screen |
| Data source | TheCatAPI over HTTPS, three reads: paginated list, search, detail by id |
| Backend | None. The key is compiled in, there is no server of our own |
| Persistence | None on disk. A 1-hour in-memory cache sits in front of the repository |
| Domain models | Three data-only `@freezed` classes: `Breed`, `BreedsPage`, `BreedsState` |
| State | `flutter_riverpod` with `@riverpod` codegen |
| Navigation | `go_router`, one route table, path-based |
| Secrets | API key comes from `--dart-define-from-file=.env` at build time only |

UI copy is English and lives in `lib/core/constants/app_strings.dart`. Breed data from the API is English too and is never translated; the free plan does not localise, so there is no language switch.

## Layers

Feature-first, with layers inside each feature. Cross-cutting concerns live in `lib/core/` and reusable widgets in `lib/shared/ui/`.

```text
lib/
├── main.dart                     # EnvKeys.ensureConfigured() + runApp + ProviderScope
├── app.dart                      # MaterialApp.router: routerConfig + theme
├── core/
│   ├── constants/                # base URL, timeouts, UI strings, env keys
│   ├── exceptions/               # sealed AppException and its subtypes
│   ├── models/                   # Breed (@freezed, hand-written fromJson)
│   ├── navigation/               # app_routes, app_router, app_router_provider
│   ├── network/                  # api_headers, error_mapper, breeds_api, http_client_provider
│   ├── platform/                 # power_save_service (MethodChannel wrapper)
│   ├── theme/                    # app_colors, app_typography, app_spacing, app_theme
│   └── time/                     # clock (injectable time source for the cache)
├── features/
│   ├── breeds/
│   │   ├── data/                 # IBreedsRepository, remote, cached, BreedsPage, provider
│   │   ├── application/          # notifier, state, search, detail, rate-limit cooldown
│   │   └── presentation/         # landing_screen, breed_detail_screen, widgets/
│   └── splash/presentation/      # splash_screen
└── shared/
    ├── ui/
    │   ├── atoms/                # app_network_image, breed_card_skeleton, photo_illustration
    │   ├── molecules/            # info_row, empty_view, error_view, app_notice_bar
    │   ├── organisms/            # breed_card
    │   ├── adaptive.dart         # the only platform check used by widgets
    │   └── network_image_factory.dart
    └── utils/                    # durations and plain helpers
```

Dependency direction is one-way: `presentation → application → data → core`. Never the reverse.

| Layer | Owns | Must not |
| --- | --- | --- |
| `data/` | The repository interface, its remote implementation, the cache decorator, the page shape | Import `presentation/` or Flutter widgets |
| `application/` | Providers and the state machine | Hold widgets or `BuildContext` |
| `presentation/` | Screens and feature widgets | Call HTTP, build a URL, know `page`/`limit`, filter breeds in memory |
| `core/` | Config, HTTP client, error mapping, routes, tokens, exceptions, clock | Import `features/` (two declared exceptions, below) |
| `shared/ui/` | Reusable visual pieces only | Import `features/` |

Two exceptions to "`core/` never imports a feature", both deliberate:

- `core/navigation/app_router.dart` imports the three screens because it builds them.
- `core/network/breeds_api.dart` imports `features/breeds/data/breeds_page.dart` because every paged read returns that shape and the pagination headers are parsed in exactly one place.

A third exception needs the same kind of explicit decision, not a quiet import.

### Atomic Design, only inside `lib/shared/ui/`

The global structure is feature-first; the atomic vocabulary describes the design system, not the app.

- **Atom** — one purpose, no app state, composes nothing from the system. `app_network_image`, `breed_card_skeleton`, `photo_illustration`.
- **Molecule** — composes atoms into a unit with its own meaning. `info_row` (label + value), `empty_view`, `error_view`, `app_notice_bar`.
- **Organism** — composes molecules; the only level allowed to read providers. `breed_card` does not, and neither does anything else in this repo: every shared widget takes data and callbacks through its constructor, so there is only one way to test each one.

Feature widgets live inside their feature with domain names (`landing_search_field`, `breed_grid`, `breeds_empty_state`, `breeds_error_state`, `failure_notice`, `breed_detail_info`); they are not part of the atomic hierarchy.

**The card foot** is two `info_row` molecules (`origin`, `temperament`), and the payload decides the pair, not taste: temperament arrives in 107 of 107 breeds and `intelligence` in 0 of 107 (paid schema only), so a score cell would be empty on every card. `CardFoot.height(context)` is the single measurement of a full foot row — label, `space4`, then the `InfoRow.stackedValueMaxLines` value lines, measured with the layout engine at the current text scale — and the card and `breed_card_skeleton` both reserve it, so a card with nothing to draw keeps its neighbours' height and a grid row never jumps. A cell without a value is not drawn. Margins, type and the skeleton itself are in [design-system.md](design-system.md).

## Data flow

```text
LandingScreen / BreedDetailScreen
        │ reads
        ▼
BreedsNotifier (AsyncNotifier<BreedsState>)      breedDetailProvider(id)
        │                                          │
        ▼                                          ▼
        IBreedsRepository  ◄──────────────  both go through the interface
        │
        ▼
CachedBreedsRepository  (decorator: pages + details, 1 h TTL, injected clock)
        │ miss / not cacheable
        ▼
RemoteBreedsRepository  (delegates, never re-wraps errors)
        │
        ▼
BreedsApi  (URI, x-api-key header, timeout, status check, JSON decode, headers)
        │
        ▼
http.Client  (one instance per app, closed on dispose)
```

Failures travel back the same path as a value: `error_mapper` turns a status code or a transport error into an `AppException`, the repository propagates it untouched, the notifier publishes it, the screen renders its message. Nothing logs a payload, a URL or the key.

### Providers

| Provider | Type | Role |
| --- | --- | --- |
| `httpClientProvider` | `Provider<http.Client>` | One client per app, `keepAlive`, closed on dispose |
| `breedsApiProvider` | `Provider<BreedsApi>` | The API client; receives the key from `EnvKeys` |
| `breedsRepositoryProvider` | `Provider<IBreedsRepository>` | The cache decorator over the remote repository, `keepAlive` |
| `breedsNotifierProvider` | `AsyncNotifierProvider<BreedsNotifier, BreedsState>` | The single catalog state machine |
| `breedsSearchQueryProvider` | `NotifierProvider<BreedsSearchQuery, String>` | Raw text typed in the field |
| `breedsSearchDebouncedProvider` | `StreamProvider<String>` | The raw text after `AppDurations.searchDebounce` |
| `breedsAppliedQueryProvider` | `NotifierProvider<BreedsAppliedQuery, String>` | Stabilized, normalized query: the input of the state machine |
| `breedDetailProvider(id)` | `FutureProvider<Breed>` family | Detail by id, seeded from the list |
| `clockProvider` | `Provider<Clock>` | Time source for the cache TTL |
| `rateLimitCooldownProvider` | `NotifierProvider<RateLimitCooldown, int>` | Seconds left of the `429` cooldown |
| `powerSaveServiceProvider` | `Provider<PowerSaveService>` | Typed wrapper of the native channel |
| `networkImageFactoryProvider` | `Provider<NetworkImageFactory>` | Injection point for the `ImageProvider` |
| `appRouterProvider` | `Provider<GoRouter>` | The router consumed by `MaterialApp.router` |

`breedsRepositoryProvider` is `keepAlive`: if it were `autoDispose`, the `http.Client` and its connection pool would be created and closed on every navigation.

## The catalog state machine

The paginated list and the search are **the same state**; the query is the only input that changes which read runs.

```dart
// features/breeds/application/breeds_state.dart
BreedsState(items, page, hasMore, isLoadingMore, query, loadMoreError)
```

| Entry point | What it does | Guards |
| --- | --- | --- |
| `build()` | Reads page `0` for the applied query: `/breeds` when the query is empty, the search endpoint otherwise | Watches the repository and the query, so an override or a new query rebuilds the state |
| `loadMore()` | Appends the next page | No-op while a page is in flight, when `hasMore` is false, or when the query changed after the page left |
| `refresh()` | Clears the cache and reads page `0` again | Ignored while a request is in flight (ten requests per minute is the budget) |

Why `isLoadingMore` and `loadMoreError` live in the state instead of in `AsyncValue`:

- `AsyncValue` describes the first load and its failures. `BreedsState` describes accumulation.
- A next page that fails must not empty the list. The items stay, `loadMoreError` carries the failure, the screen paints a notice over the list, and `hasMore` is closed because scrolling is not a retry. The way out is the pull gesture.
- Automatic retries are off (`retry: _noRetry`). A failure reaches the UI once, as `AsyncError` or as `loadMoreError`; retrying is always a user action.

`hasMore` never comes from a constant or from the `pagination-limit` the server reports:

| Source | Rule |
| --- | --- |
| `/breeds` | `items.length < totalCount` (`pagination-count`) |
| `/breeds/search` | a full page, i.e. `items.length == breedsPageSize` (the search sends no `pagination-count`) |
| Server-reported `pagination-limit` | ignored: it says how many items came back, not how many were asked for |

A `429` opens the shared cooldown from `application/`, so it fires identically from the list, the search, the pagination and the detail.

### Stale reads

Two reads can be in flight at once (the scroll and a refresh), and a rebuild can replace the state under both, so a result is applied only while it is still the result someone is waiting for. `_generation` is a private counter bumped by `build()` and by `refresh()`; every read remembers the value it left with, and a state transition with a stale value never happens.

| Situation | What happens |
| --- | --- |
| A next page lands after the list restarted | Dropped, and `isLoadingMore` is cleared so the scroll can ask for that page again (skipped while a newer build is loading, because that state owns the flag) |
| A next page fails after the list restarted | Dropped the same way: a failure of the list the user left never surfaces over the new one |
| `refresh()` while a next page is in flight | Ignored as a request: the counter is bumped, the page in flight is dropped instead of flushed, and no request is spent — the scroll reads that page again once the list is whole |
| `refresh()` during the first load | Ignored (`state.isLoading`), so a rebuild and a gesture never cost two requests |
| A refresh lands after the applied query changed | Discarded: the state belongs to the query on screen, not to the one the gesture started from |

### Search

```text
field text ──► BreedsSearchQuery ──► breedsSearchDebounced (600 ms)
                                          │
                                          ▼
                             normalizeBreedsQuery: trim, cut to 30 code points
                                          │
                                          ▼
                             BreedsAppliedQuery ──► BreedsNotifier.build()
```

- **Empty after trim means no search call.** The endpoint answers a missing `q` with ten arbitrary breeds, so an empty field goes back to the paginated list (served from the cache, no request).
- **Over 30 characters is cut, not rejected.** The endpoint turns 31 characters into a `400`; rejecting a keystroke would look like a broken search. The cut counts code points, so a surrogate pair is never split.
- **Typing is free, searching is not.** A burst of keystrokes inside the window spends one request, for the last text.
- The debounce is a `StreamController` plus a `Timer`, cancelled on dispose. Tests read `AppDurations.searchDebounce`; no test fixes the number.
- `origin` and `temperament` are not searchable: `q` matches the name only, and the UI copy says so.

### Detail

`BreedDetailScreen` receives only the id, taken from `state.pathParameters['id']`.

1. `breedDetailProvider(id)` seeds from `breedsNotifierProvider` items, so the screen paints the breed the list already loaded: no full-screen spinner, no layout jump.
2. It refreshes with `GET /v1/breeds/{id}`, cached for an hour by the decorator.
3. If the request fails and there is a seed, the seeded breed is returned and the screen shows the data with a notice: the user asked for that breed, and it is on screen.
4. Without a seed, a failure is a real error state; a `404` renders "not found" with a way back and no retry.

### Caching

`CachedBreedsRepository` is a decorator in front of the remote repository, with an injected `Clock` and a 1-hour TTL counted from the write.

| Caches | Keys |
| --- | --- |
| Catalog pages | `(page, limit)` |
| Details | `id` |

| Never caches | Why |
| --- | --- |
| Searches | Every `q` is unique, so a map keyed by free text grows without a ceiling |
| Failures | Only a successful answer is stored, so `Retry` after a `429` or a network error really leaves for the network |

`clearCache()` drops everything and feeds the pull gesture: refreshing with a warm cache would otherwise be a silent no-op for an hour. The server's `cache-control` is 10 minutes; an hour is an app decision, not a consequence of that header.

## Error model

`AppException` is `sealed`, with three subtypes. The UI switch is exhaustive: a new subtype breaks the compiler before it can break a screen.

| Subtype | Carries | Covers |
| --- | --- | --- |
| `NetworkException` | message key `network` | Timeout, `SocketException`, `http.ClientException` |
| `ServerException` | `statusCode` and a message key (`server`, `auth` for `403`) | Any status ≥ 400, from `403` to `5xx` |
| `ParseException` | message key `parse` | Body that does not decode, or a payload of the wrong shape |

| Status | Exception | Message shown |
| --- | --- | --- |
| `403` | `ServerException(403, 'auth')` | Authentication text. No retry action: the key is missing or invalid |
| `404` | `ServerException(404)` | Server text; the detail treats it as "not found" when there is no seed |
| `429` | `ServerException(429)` | Own message with the seconds left and a disabled action during the cooldown |
| Other ≥ 400 | `ServerException(statusCode)` | Server text |

There is no `RateLimitException`: a `429` is a retryable server failure, and a fourth subtype would add a branch to every exhaustive switch without changing a pixel. There is no `401` either: the app has no session, so a `403` is a configuration problem.

### Dialog or notice

Two pieces carry a failure, and which one is drawn depends on whether anything worth reading survives.

| Situation | Piece | Behaviour |
| --- | --- | --- |
| First load, search, refresh | `ErrorView` (takes the screen) | Message plus `Retry`. The search field keeps its text, and retry repeats that query |
| Next page of the list | `app_notice_bar` via `failure_notice` | Drawn around the data, never in its place. `hasMore` is closed; the pull gesture is the way out |
| Detail refresh over a seeded breed | `app_notice_bar` via `failure_notice` | The breed stays on screen; the notice says it could not be confirmed |
| `404` over a seeded breed | nothing | The breed no longer exists on the server and there is nothing to retry |

The copy comes from one place (`ErrorView.messageFor`) for both pieces, so they can never disagree about the same failure. A `403` offers no action; a `429` renders its countdown and keeps the action disabled.

The countdown lives in `rateLimitCooldownProvider` (60 seconds, one timer, one tick per second) and never fires a request: reaching zero only re-enables the button. The first frame of a `429` paints the full window instead of `0 s`.

### Tolerant decoding

`Breed.fromJson` is hand-written on purpose and is the one place that tolerates the payload.

- Text is read with `json['x']?.toString()`.
- Numeric fields go through a file-local `_toInt` helper that accepts `num` and numeric `String` and returns `null` for anything else. Never `as int?`: a single `5.0` would throw, and one record that throws drops all 107.
- `image` is read as a `Map` and then chained (`imageMap?['url']`); the key is absent in 41 of 107 breeds, and a record whose `image` is not a map at all is read the same way — no photo, no throw — because one bad row must not fail the whole page.
- `origin` stays `String?`; a missing country is `null`, never `''`.
- `life_span` stays raw text: `"14-17"` and the bare `"1"` are both shown as they arrive.

A changed type is absorbed, not thrown: `name: 42` becomes `"42"` through `toString()`, and a score that is neither `num` nor numeric `String` becomes `null` through `_toInt`. Rejecting a body that is not even a JSON object or array is `BreedsApi`'s job (`ParseException`), not the model's.

## Navigation

One route table, one file per responsibility:

| Path | Screen | Helper |
| --- | --- | --- |
| `/` | `SplashScreen` | `AppRoutes.splash` |
| `/breeds` | `LandingScreen` | `AppRoutes.breeds` |
| `/breeds/:id` | `BreedDetailScreen` | `AppRoutes.breedDetail(id)` |

| File | Responsibility |
| --- | --- |
| `core/navigation/app_routes.dart` | Typed path constants and one helper per destination |
| `core/navigation/app_router.dart` | The only path → screen table |
| `core/navigation/app_router_provider.dart` | The `GoRouter` as a provider, overridable in tests |

- No screen builds a path by hand; adding a destination touches these two files and nothing else.
- `context.go` replaces the location (splash → landing, so back does not return to the splash); `context.push` stacks (landing → detail).
- Back works on both platforms because each destination is a real page in the stack: the Android system button and the iOS edge gesture and bar button both work. No back button is drawn by hand.
- The splash waits `AppDurations.splash` (1.2 s) and its timer is cancelled on dispose, with a `mounted` check before navigating.

## Adaptive widgets

The statement asks for native components per platform. There is no generic `AdaptiveScaffold` and no parallel widget layer: each adaptive piece has two concrete branches, and the platform decision is taken in the widget that draws.

`shared/ui/adaptive.dart` is the only place widgets ask which platform they are on, using `Theme.of(context).platform` (which respects theme overrides in tests). `Platform.isIOS` is used only outside the widget tree, in `core/` factories.

| Piece | Material (Android) | Cupertino (iOS) |
| --- | --- | --- |
| Navigation bar + back | `AppBar` with `Scaffold`'s automatic back | `CupertinoNavigationBar` + `CupertinoNavigationBarBackButton` |
| Search field | `SearchBar` | `CupertinoSearchTextField` |
| Pull to refresh | `RefreshIndicator` | `CupertinoSliverRefreshControl` |
| Loading indicator | `CircularProgressIndicator` | `CupertinoActivityIndicator` |
| Error dialog | `AlertDialog` | `CupertinoAlertDialog` |
| Page transition | Material transition | `CupertinoPageTransitionsBuilder` |

Both branches import from the split packages (`package:material_ui/material_ui.dart`, `package:cupertino_ui/cupertino_ui.dart`). The old `package:flutter/material.dart` and `package:flutter/cupertino.dart` paths are deprecated since Flutter 3.47 and are not imported anywhere.

## Layout

The logical width of the viewport is the only input of the adaptive layout; the platform decides widgets, never column counts.

| Constant | Value | Effect |
| --- | --- | --- |
| `breakpointCompactMax` | 600 | Below: 1 column |
| `breakpointMediumMax` | 1024 | 600–1024 inclusive: 2 columns; above: 3 |
| `landscapeColumnsFloor` | 2 | Landscape raises the floor: `max(columnsForWidth(width), 2)` |
| `detailImageFraction` | 0.5 vertical / 0.4 landscape | Detail photo height, capped by `detailImageMax` 360 / 280 |
| `detailInfoMin` | 200 | The scrollable info area never goes below this; the photo shrinks first |

The list is one `LayoutBuilder` + `GridView` for all widths. The card keeps its `3:2` photo and `space24` separation at every width: it gets narrower, never out of proportion.

## Theme tokens

Three token files expose colors, type scale and spacing as `ThemeExtension`s, and a fourth consumes them into `MaterialApp`'s theme. `app_colors.dart` is the only file in the repo with `Color(0x`, enforced by a guard test that scans `lib/`. Details, values and the contrast table are in [design-system.md](design-system.md).

## Platform channel

`core/platform/power_save_service.dart` wraps one raw `MethodChannel` with a typed Dart API. It reports whether the device power-save mode is active; while it is, the list does not prefetch the next photo. `MissingPluginException`, `PlatformException` and a null result all resolve to `false`, so the channel degrades instead of failing. The channel name lives in one file.

## Configuration and secrets

- `EnvKeys.ensureConfigured()` runs in `main()` before `runApp`: an empty key throws `EnvConfigException`, so the app compiles but never reaches its first frame.
- `String.fromEnvironment('THECATAPIKEY')` exists in exactly one file. `BreedsApi` receives the key through its constructor and `api_headers.dart` is the only place that names the `x-api-key` header.
- No file is read at runtime: the key is a build-time value. Nothing logs it, the URL or a payload.
