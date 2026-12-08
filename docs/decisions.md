# Decisions

What the project uses, why, and what it deliberately does not use. Each entry names the condition that would reopen it.

## The rule behind every choice: migration width

The question is never "what is best in the abstract" but **how much has to change if this decision is reversed tomorrow**.

**Wide** — reversing it does not touch one file, it touches every call site. It cannot be done one piece at a time and the two versions cannot coexist. A wide decision is either taken well up front or paid for twice.

**Narrow and incremental** — reversing it is done piece by piece, living alongside what already exists: the change stays inside one file or one provider, it can be undone by deleting that piece, and today does not need the final version.

| Decision | Width | What reversing touches | Consequence |
| --- | --- | --- | --- |
| Navigation: `go_router` | **wide** | The navigation point of every screen, and every widget test that asserts it | Decided now |
| Models: `freezed` | narrow | One file per model, plus the build step | Adopted when the catalog grew past one model |
| State: Riverpod with codegen | narrow | Provider by provider; generated and manual providers coexist in one graph | Adopted when the graph grew pagination and search |
| Network: `http` behind an own client | narrow | One decorator over `http.Client`; the repository shape does not change | Postponable |
| Images, fonts, lints | narrow | One package more or less, behind a widget or a config file | Postponable |
| Design tokens as `ThemeExtension` | narrow | The three files in `core/theme/`, because widgets already read the theme | Adopted because it is cheap, not because it is wide |

The stack is deliberately uneven: navigation is resolved as if it were going to grow, models and providers as if they were not. That asymmetry is the decision, not an oversight. Do not "simplify" a wide decision to look consistent with a narrow one.

## Stack

| Concern | Choice | Version |
| --- | --- | --- |
| SDK | Flutter / Dart, pinned with FVM in `.fvmrc` (exact, never `"stable"`) | Flutter `3.50.2` / Dart `3.14.2` |
| Material / Cupertino widgets | `material_ui` and `cupertino_ui` as **direct** dependencies (the widgets left the SDK in Flutter 3.47) | `^1.1.0` / `^1.1.7` |
| HTTP | `http` | `^1.6.0` |
| Models | `freezed` + `freezed_annotation`, hand-written `fromJson` | `^4.0.3` / `^3.1.0` |
| State | `flutter_riverpod` + `riverpod_generator` / `riverpod_annotation` | `^3.5.0` / `^4.0.10` / `^4.0.8` |
| Codegen | `build_runner`; `*.g.dart` and `*.freezed.dart` are committed | `^2.17.1` |
| Navigation | `go_router` | `^18.1.5` |
| Images | `cached_network_image` with `memCacheWidth` | `^4.1.1` |
| Fonts | `google_fonts`: Source Serif 4 + Inter, with platform fallback | `^9.0.0` |
| Theme tokens | `ThemeExtension` in three files, no dependency | — |
| API key | `--dart-define-from-file=.env` + `String.fromEnvironment` | SDK |
| Native bridge | One raw `MethodChannel` with a typed Dart wrapper | SDK |
| Lints | `very_good_analysis`, curated `analysis_options.yaml` | `^11.1.0` |
| Format | `dart format` owns layout | SDK |
| Coverage | `flutter test --coverage`, `cover check`, `genhtml`, plus `tool/coverage_scope_check.dart` | `cover ^0.9.0` |
| App icon | `flutter_launcher_icons`, generated from one source asset | `^0.14.4` |
| JSON parsing | `jsonDecode` on the main isolate | SDK |

`pubspec.yaml` carries the range (`^x.y.z`) and `pubspec.lock` is committed with the exact resolution.

## Decisions and why

### `http` instead of `dio`

Three reads on one base URL, no login, no token refresh, and transport errors mapped to domain exceptions in a single point. `http` needs no interceptors and no second error hierarchy; the cost is a few lines of hand-written status mapping.

**Revisit if** request cancellation, refresh tokens in an interceptor, or typed per-status errors across several endpoints become necessary.

### Models with `freezed`, `fromJson` by hand

`==`, `hashCode`, `toString` and `copyWith` are generated, and there are three data-only classes (`Breed`, `BreedsPage`, `BreedsState`). `json_serializable` is **not** added: the tolerant decode is the code that prevents one odd record from dropping the other 106, and it has to stay readable in the file (`(json['x'] as num?)?.toInt()`, absent `image`, raw `life_span`).

Consequences to accept: a build step in the development loop, generated files in the repo (excluded from analysis and coverage, never hand-edited), and classes declared `abstract` with `_X implements X` in `freezed` 4.

**Revisit if** codegen costs more than it saves (slow builds with no other consumer, generated files conflicting on every merge): it is reversed model by model by deleting the annotation.

### Riverpod with codegen

The graph has pagination, debounced search, a per-id detail family, a cache with an injectable clock and a rate-limit cooldown. `@riverpod` writes the provider type and the `Ref`, removing ceremony per provider and the chance to declare a type that does not match.

Twelve providers coexist in one `ProviderScope`, so a rollback is provider by provider: delete the annotation, write the manual version under the same name, run the build. Provider names widgets already read are preserved with `@Riverpod(name: ...)` where the generator would strip a `Notifier` suffix.

### `go_router` and a declarative route table

Three destinations, one of them with a parameter, and navigation is the wide decision: reversing it rewrites every screen. The table lives in `core/navigation/app_router.dart`, paths are typed constants in `app_routes.dart`, and the `id` arrives as a path parameter. Adding a destination touches two files and no screen.

**Revisit only if** `go_router` stops being maintained, or a flow needs imperative navigation outside the table.

### One raw `MethodChannel` instead of `pigeon`

One small native call (power-save state) with a contract that does not change. `pigeon` pays for codegen and an extra tool when there are many messages. The method name and payload shape are a manual agreement between Dart and the platform, held in one file per side plus a widget test that replaces the channel.

**Revisit when** the native contract grows past three or four messages or needs nested types.

### No isolates

The measured payload is about 88 KB over 107 records. `jsonDecode` on that size is a few milliseconds, and spawning an isolate plus copying the message can cost more than the decode.

**Revisit if** a profile trace shows the decode holding a long frame, or the payload grows by an order of magnitude.

### `--dart-define-from-file` instead of `flutter_dotenv`

The key is a build-time value, not user data: the app has no screen that asks for one. A compiled define is never packaged as an asset, so the key is not an inspectable resource, and a build without the flag fails loudly instead of starting without credentials. `.env` is git-ignored; `.env.example` documents the variable name with an empty value.

Consequences: rotating the key means recompiling, and whoever runs the project must create `.env` before the first run. Any credential embedded in a mobile client can be extracted from the binary; the real fix is a backend proxy, which is out of scope here.

### Curated `analysis_options.yaml` over `very_good_analysis`

The linter owns **quality**; `dart format` owns **layout**. Style rules that a formatter or a reviewer settles (line length, trailing commas, import order, quotes, cascades) are turned off; quality rules are spelled out explicitly so the intent survives a `very_good_analysis` upgrade.

`flutter_lints` is not used: a subset of rules, and running two sets in parallel adds nothing.

**Risk to keep in mind:** a trimmed lint file can look lax. Everything turned off is style; no quality rule was dropped.

### `cached_network_image` with an explicit downscale

A measured photo is 1.87 MB at 3114×2609. `Image.network` caches in memory only and would decode at full size. The provider is built with `memCacheWidth` (logical width × device pixel ratio, capped at 1080) and passed the same width as the disk-cache maximum.

**Consequence:** the disk cache brings `flutter_cache_manager` along, and its default expiry is not configured here: if a photo changes at the source, the cache may keep showing the previous one.

### Design tokens in one file each

A palette change cannot be a `sed` across `lib/`. Colors, type scale and spacing live in three files exposed as `ThemeExtension`s, `app_colors.dart` is the only file with `Color(0x`, and a guard test enforces it.

**Consequence:** widgets read their color from the theme, not from an imported constant, which adds a `context` to any helper that paints.

### Feature-first with Atomic Design limited to `lib/shared/ui/`

The official Flutter architecture guide suggests layers (views, view models, repositories, services) and says they are guidelines. Atomic Design has no official Flutter convention: it is naming vocabulary for a design system, not an application architecture. So the app is feature-first and only the shared widgets use the atomic hierarchy; feature widgets stay in their feature with domain names.

**Revisit if** the shared widget set grows enough that two places to look for a widget becomes a real cost.

### Generated app icon

`flutter_launcher_icons` generates the iOS `AppIcon` set and the Android adaptive icon from one source asset, so no dozens of PNGs are versioned and no asset catalog is edited by hand. The price is that the icon is a generated artifact: changing it means re-running the generator.

**Revisit if** the icon needs per-platform geometry the generator cannot express.

## Deliberately not added, and what would reopen it

| Not added | Why not | Would be reconsidered when |
| --- | --- | --- |
| `dio` | Three reads on one base URL; no interceptors or cancellation needed | Cancellation, refresh tokens, or typed per-status errors |
| `json_serializable` | The tolerant decode must stay visible and hand-tunable | The number of models with `fromJson` grows and the decode stops being tunable |
| `flutter_secure_storage` + a key screen | There is no settings screen and no in-app key entry: the key is build-time only | The app gains a runtime key entry, or a non-technical user has to paste a key |
| `flutter_dotenv` | The key would be packaged as an asset and exposed to the leading-dot asset bug | Secrets move behind a backend proxy |
| `pigeon` | A single native method does not pay for codegen | The native contract grows to several messages |
| Local persistence (`drift`, `hive`, `shared_preferences`) | The 1-hour memory cache covers the use case; a local database needs invalidation and migrations | The catalog must work offline |
| `BLoC` | Three read-only screens do not need an event/state apparatus; `AsyncValue` already exposes loading, data and error | Many concurrent event flows, or a team already on BLoC |
| `provider` / `StateNotifierProvider` | Legacy APIs next to `Notifier`/`AsyncNotifier`, and no `AsyncValue` | Never inside this project: migrating backwards is not justified |
| `Image.network` | Memory-only cache, no disk size control | Re-downloading on every start becomes acceptable |
| `Isolate.run` / `compute` | ~88 KB and 107 records do not justify the spawn | A profile trace shows a long frame in the decode |
| `flutter_lints` | Fewer rules and a slower release cadence than `very_good_analysis` | `very_good_analysis` stops publishing |
| Named routes / `onGenerateRoute` | The table already exists and is `go_router`; named routes would pass the `id` as a rebuilt `Object?` | Not applicable |
| Flutter Web | The statement asks for native components; the platform channel depends on `dart:io` | The request changes scope |
| Firebase / Amplify | No backend, auth or analytics in scope | A requirement appears |
| Dark theme | One light theme, one contrast validation pass | A dark mockup arrives with its own tokens |
| i18n framework | The product is English-only: breed data arrives in English, and the free plan answers `403` for `?lang=` (measured 2026-12-07: `lang=es|it|xx` → `403` "Translations and localisations are available for premium accounts only"; `lang=en` → `200`). One language needs no framework, no locale files and no toggle | A paid plan with localisation is adopted, or a second UI language becomes a product requirement |
| A logging package | A failure is a value that the UI renders; nothing logs a payload, a URL or the key | A remote log sink becomes a product requirement |
| A second state-management package | Riverpod is the decision | An explicit product decision replaces it |
| Any new color, font or dependency for looks | The design system is measured, not improvised | The mockup changes |

## Known constraints and risks

- **The API key is extractable from the binary.** Inherent to a mobile client with an embedded credential; the real answer is a proxy.
- **Rotating the key requires a rebuild.** There is no settings screen.
- **The code of conduct for the payload:** `Breed.fromJson` is hand-written, so it can drift from the payload. The mitigation is not care: the decode test runs over the real 107-record fixture and fails if a record stops decoding.
- **The free plan allows 10 requests per minute.** A `429` opens a 60-second cooldown; that number is a conservative default for the plan's worst case, kept in one provider.
- **`google_fonts` needs the network the first time.** The first paint never waits; the text degrades to the platform family with the same layout height.
- **The codegen step is part of the loop.** Touching a `@freezed` model or a `@riverpod` provider without running `build_runner` leaves the tree compiling against stale files, and merges can conflict in generated files. Generated files are committed, regenerated with one command, and never hand-edited.
- **Two tools write style.** `dart format` owns layout and the linter owns quality; a diff can contain reflow nobody typed. Review formatting and logic as separate things.
- **The `.fvmrc` pin is exact on purpose.** `"stable"` would let two machines resolve different SDKs without anyone deciding.
- **The coverage gate depends on a single-maintainer tool.** `cover` is not official; the raw `lcov.info` stays available and the per-scope thresholds are declared in `tool/coverage_scope_check.dart`, so replacing the tool does not change the criteria.
