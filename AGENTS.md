# AGENTS.md

Rules for any AI coding agent working on this repo. The detail lives in [docs/](docs/): [architecture](docs/architecture.md), [api-contract](docs/api-contract.md), [design-system](docs/design-system.md), [decisions](docs/decisions.md), [testing](docs/testing.md). If this file conflicts with a habit of yours, this file wins.

## Project

`michi_wiki` (shown as **Michi Wiki**) is a Flutter app for iOS and Android over TheCatAPI: the 107 cat breeds as photo cards, 25 per page with infinite scroll, server-side name search, and a detail screen. UI copy and breed data are English.

## Non-negotiables

1. Works on both iOS and Android.
2. **Never fabricate data.** A missing field is not drawn: no row, no label, no `—`, no placeholder. `Breed.fromJson` tolerates `null` and absent keys but never invents values.
3. Only use fields the API really returns ([docs/api-contract.md](docs/api-contract.md) is authoritative).
4. **Secrets stay out of git.** The key lives in the git-ignored local env file; never read, print or commit it. Load it inside a shell command with `set -a; . ./.env; set +a`.
5. The free plan allows **10 requests/minute**: one request per page, 600 ms search debounce, no polling, no automatic retry. A `429` uses the existing cooldown.
6. Visual changes follow [docs/design-system.md](docs/design-system.md); new UI uses the existing tokens and shared widgets.

## Stack

Flutter 3.50.2 / Dart 3.14.2 via FVM · `material_ui` + `cupertino_ui` · `flutter_riverpod` + `riverpod_generator` · `freezed` (hand-written `fromJson`) · `http` · `go_router` · `cached_network_image` · `google_fonts` · `very_good_analysis` · `flutter_test` with hand-written fakes.

Versions are pinned; don't upgrade or swap them as a side effect of a feature. Before adding a dependency (e.g. `dio`, `json_serializable`, a mocking package, another state manager, local persistence, i18n), check [docs/decisions.md](docs/decisions.md): it records why each was left out and what would justify adding it.

## Architecture

Feature-first, layers inside each feature, cross-cutting code in `lib/core/`.

```text
lib/core/        config, http, navigation, theme, platform channel, exceptions, clock
lib/features/<f>/{data,application,presentation}
lib/shared/ui/   atoms, molecules, organisms (Atomic Design applies here only)
```

- Direction: `presentation → application → data → core`, never the reverse.
- `core/` imports no features, except `app_router.dart` (builds screens) and `breeds_api.dart` (returns `BreedsPage`). A third exception needs an explicit decision.
- `data/` and `application/` have no widgets; `presentation/` makes no HTTP calls.
- Pagination, search and detail go through the repository. Only `BreedsApi` knows `page`/`limit`; no widget or provider builds URLs or filters in memory.
- The 1-hour cache is the `CachedBreedsRepository` decorator with an injected clock: no `DateTime.now()` inside, never cache errors or searches.
- Routes: `lib/core/navigation/app_router.dart` is the only table; paths come from `app_routes.dart`.

## Coding rules

- Import `package:material_ui/material_ui.dart` and `package:cupertino_ui/cupertino_ui.dart`; **never** `package:flutter/material.dart` or `cupertino.dart`.
- Colors, type, spacing, radii and durations come from the theme tokens in `lib/core/theme/`. `Color(0x` only in `app_colors.dart` (a guard test enforces it).
- Every user-visible string is a constant in `lib/core/constants/app_strings.dart`, never a literal in a widget.
- No `print` or logging; failures are `AppException` values the UI renders. Never log payloads, URLs or the key.
- Models are data-only `@freezed` classes with hand-written tolerant `fromJson` (`_toInt` for numeric fields). No `dynamic` beyond the JSON boundary.
- Handle loading, error and data in every `AsyncValue`; a failed next page must not empty the list.
- Widgets stay around 150 lines; split past that.
- `life_span` is shown raw; the card foot is `origin` + `temperament`.
- Codegen: after touching a model or `@riverpod` provider run `fvm dart run build_runner build` and commit the `*.g.dart` / `*.freezed.dart`. Never hand-edit them.

## API facts (measured)

- Endpoints: `GET /v1/breeds` (`limit`, zero-based `page`; `pagination-count` header), `GET /v1/breeds/search?q=` (1..30 chars, no `pagination-*` headers, the end is `items.length < limit`), `GET /v1/breeds/{id}` (an object; `404` if unknown).
- Auth: `x-api-key`; a missing or invalid key returns **403**, not 401.
- `image` is absent in 41 of 107 breeds; `origin` is `null` in 7; `intelligence` and `adaptability` do not exist on the free plan.

## Testing

- Test-first for behavior; assert the observable effect, including that rejected input leaves state unchanged.
- Don't test the vendor's API or write obvious tests ([docs/testing.md](docs/testing.md)).
- Tests never touch the network or read the env file; use hand-written fakes and `MockClient`.
- Coverage gate: global ≥ 80 %, `lib/core/` and `breeds/{data,application}` ≥ 90 %.

## Commands

```bash
fvm install && fvm flutter pub get
fvm dart run build_runner build
fvm flutter analyze
fvm flutter test --coverage
fvm dart run cover check --min-coverage 80 --exclude-generated
fvm dart run tool/coverage_scope_check.dart
fvm flutter run --dart-define-from-file=.env
```

Always use the `fvm` prefix.

## Before opening a PR

- [ ] `analyze` clean, tests green, coverage gates met.
- [ ] Missing data is not drawn; nothing fabricated.
- [ ] Repository boundary respected; codegen re-run and committed.
- [ ] Works on iOS and Android; no new dependency without an explicit request.
- [ ] Docs updated when a command, option or user-visible message changed.
- [ ] No secrets in the change.
