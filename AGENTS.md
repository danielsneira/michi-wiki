# AGENTS.md

Instructions for any AI coding agent working in this repository: Claude Code, Pi, Cursor, Copilot, or anything else. Read this file and the code; nothing here depends on external context. If a rule here conflicts with a suggestion you would normally make, this file wins.

The execution queue lives in `plans/pendientes.md`: it says what to do next and when to stop, and this file plus `plans/` remain the specification. The **current** queue is PR-15 to PR-22, specified in `plans/plan/04-pr-15-21.md`; PR-01 to PR-14 are done and their documents stay as history (`01-pr-01-05.md`, `02-pr-06-12.md`, `03-pr-13-14.md`).

## What this project is

`michi_wiki` (product name: **Michi Wiki**) is a Flutter mobile app for iOS and Android. It consumes TheCatAPI and shows the 107 cat breeds as photo cards, **paginated 25 at a time with automatic loading on scroll**, with a **server-side name search** (`GET /v1/breeds/search?q=`). Tapping a card opens a detail screen that paints the breed the list already loaded and then refreshes it with `GET /v1/breeds/{id}`, with a fixed photo and scrollable breed data. The mockup and the statement call the product `Catbreeds`; the name shown to the user is `Michi Wiki` by explicit product decision — the difference is not a bug and `michi_wiki` stays the Dart package name.

It is a technical test for Pragma. The statement asks for: consume the API with `x-api-key`, match the client's 4-screen mockup, use native components per platform, ship in a public repository, and send the repository URL. Those six points are the acceptance frame for everything you do here.

UI labels are in Spanish. Breed data from the API stays in English and is never translated.

## Non-negotiables

1. **The app runs on both iOS and Android.** A change that only works on one platform is not done.
2. **Never fabricate breed data.** If a field is missing, **the UI does not draw it** (PR-20): no row, no label, no `—`, no placeholder value inside a field. No defaults, no derived values, no "reasonable" substitutes. `Breed.fromJson` still tolerates `null` and absent keys; hiding is a UI decision, the parser never invents.
3. **Never invent an API field.** Use only the fields the payload actually carries. See the measured contract below; it is authoritative, and `plans/api_reference.md` is where it is re-measured (PR-15) when it changes.
4. **The statement is the frame.** API with `x-api-key`, mockup fidelity, native components per platform, public repo.
5. **Secrets never enter version control.** The local secret file is not versioned; `.env.example` documents its shape and is versioned. Do not read, print, or commit the local secret file — and never print the key to "verify" it: load it with `set -a; . ./.env; set +a` inside a shell command or pass it with `--dart-define-from-file=.env`.
6. **Layout matches the mockup.** Do not restyle screens because a component library suggests something else.
7. **The free plan allows 10 requests per minute.** Every data-layer decision (page size, debounce, cache, no polling, no request per keystroke) is read against that number; `429` is handled with the existing cooldown, never with automatic retries.

## Language rules

Write Spanish for people and English for the machine, never mixing them in one artefact; pick the language by artefact, not by habit. `AGENTS.md` is the documented exception: English, because it instructs models rather than people — do not "fix" it to Spanish.

| Artefacto | Idioma |
| --- | --- |
| Markdown docs — `README.md`, `plans/**`, any prose meant for a person | Spanish |
| Source code and identifiers — classes, variables, functions, files, folders | English |
| Comments, doc comments, log and exception messages, error identifiers, YAML keys, scripts | English |
| Test names and test descriptions | English |
| Commit messages and branch names | English |
| UI copy rendered to the user — `Michi Wiki`, `Nombre Raza`, `Más...`, `País de origen`, `Inteligencia`, `Adaptabilidad`, `Tiempo de vida`, `Buscar por raza`, `No se encontraron razas para "{consulta}"` | Spanish — named constants in one place, never literals inside widgets |
| Breed data from the API | English, shown verbatim, never translated |
| `AGENTS.md` | English — it instructs models, not people; documented exception |

## The stack, and what you must NOT add

Pinned and decided. Do not upgrade, swap, or "modernise" without an explicit request.

| Concern | Decision |
| --- | --- |
| SDK | Flutter 3.50.2 / Dart 3.14.2, via FVM; `.fvmrc` pins `3.50.2` exactly |
| Material / Cupertino widgets | `material_ui ^1.1.0` and `cupertino_ui ^1.1.7` as **direct** dependencies (the widgets left the SDK in Flutter 3.47): `import 'package:material_ui/material_ui.dart';` and `import 'package:cupertino_ui/cupertino_ui.dart';` |
| State | `flutter_riverpod ^3.5.0` + `riverpod_generator` (`@riverpod`); migration done provider by provider in PR-16 |
| Models | `freezed` + `freezed_annotation`; `fromJson` stays **hand-written** (tolerant decode visible). `json_serializable` is not added |
| Codegen | `build_runner`; generated `*.g.dart` and `*.freezed.dart` are **committed**, excluded from analysis and coverage, never hand-edited |
| HTTP | `http ^1.6.0` for the three reads (list page, search, by-id) |
| Navigation | `go_router ^18.1.5`; one route table in `lib/core/navigation/`, consumed by `MaterialApp.router` |
| Images | `cached_network_image ^4.1.1` with `memCacheWidth` |
| Fonts | `google_fonts`: Source Serif 4 headings, Inter body, automatic platform fallback |
| Theme tokens | three files in `lib/core/theme/` — `app_colors`, `app_typography`, `app_spacing` — exposed as `ThemeExtension` |
| Native bridge | one raw `MethodChannel` with a typed Dart wrapper (device power-save state) |
| Lints | `very_good_analysis ^11.1.0` with a curated `analysis_options.yaml`; generated files excluded |
| Dev tooling | `flutter_launcher_icons`; `cover` + `genhtml` for the coverage gate |
| Tests | `flutter_test` only, hand-written fakes, `MockClient` from `http` |

### Migration width

Every choice above is classified by one question: **how wide would its future migration be?** That single rule explains the whole stack, including the choices that look inconsistent next to each other.

- **Narrow and incremental → postpone, until the trigger lands.** The migration is local — one provider, one file — and it costs whatever it costs when the need actually appears.
- **Wide, touching every call site → decide now.** There is no cheap moment later, so the decision is made once, up front, and paid for. Navigation is that case: every screen calls it and every widget test asserts it, so going from scattered `Navigator.push` calls to a central route table would be a repo-wide change.

Applied: `go_router` is adopted now (wide). `flutter_riverpod` **with** codegen and models **with** `freezed` were postponed in the first queue and **adopted in PR-16**, exactly when their written trigger fired (the catalog grew from one model to `Breed` + `BreedsPage` + `BreedsState`, and state gained `copyWith`). Do not "simplify" a wide decision to look consistent with a narrow one, and do not extend codegen past models and providers without a reason written in `plans/stack.md`. If you believe the classification is wrong, stop and report it — do not silently migrate.

Do not add, and the trigger that would justify revisiting:

| Do not add | Why not | Would revisit when |
| --- | --- | --- |
| `dio` | `http` covers three reads on one base URL; dio adds interceptors and a second client | cancellation, refresh tokens, or retry policies are needed |
| `json_serializable` | the hand-written `fromJson` keeps the tolerant decode visible (`as num?`, absent `image`, raw `life_span`) | the model count grows and the decode stops being hand-tunable |
| `flutter_secure_storage` | there is no settings screen and no in-app key entry: the key is build-time only | the app gains a setup screen that stores a key at runtime |
| `mockito` / `mocktail` | hand-written fakes are cheaper and more readable here | stubbing becomes the dominant testing cost |
| any other state-management package | Riverpod is the decision | an explicit product decision replaces Riverpod |
| `flutter_dotenv` | the key arrives by `--dart-define-from-file` at build time | secrets move to a backend proxy |
| local persistence (`drift`, `hive`, `shared_preferences`) | the 1-hour in-memory cache covers the use case; a local database needs invalidation and migrations | the catalog must work offline |
| Flutter Web / Firebase / Amplify / dark theme / i18n / Isolates | out of scope for this test | the request changes the scope |

`freezed`, `freezed_annotation`, `riverpod_generator`, `riverpod_annotation` and `build_runner` were in this table until PR-16. They are **pinned dependencies now** — do not re-add them, they are already there; and do not reach for more codegen (canals, JSON, drift) without a trigger written in `plans/stack.md` §5.

If you believe one of these is required, stop and report the concrete blocker. Do not add it and then document why.

### Codegen: adopted (PR-16)

`freezed` and `riverpod_generator` are **in use**. This section is no longer a "someday" path: it is the rule the code follows. It is kept because it explains **how** the migration is allowed to happen, which is still the rule for any provider or model you add.

**Adding or changing a provider.** Providers are `@riverpod` functions. Generated and manual providers coexist in the same `ProviderScope`, so a migration or a rollback is provider by provider, never a big-bang rewrite.

1. Annotate the function and keep the name widgets already read:

```dart
@riverpod
IBreedsRepository breedsRepository(Ref ref) => ...;
```

2. Run the build:

```bash
fvm dart run build_runner build
```

3. Delete the manual provider of the same name in the same commit. `*.g.dart` is already excluded from analysis and coverage.

**Adding or changing a model.** Models are data-only `@freezed` classes. Keep the constructor signature call sites already use, and keep `fromJson` **hand-written**: the tolerant decode (`(json['x'] as num?)?.toInt()`, absent `image`, raw `life_span`) is the code that prevents one bad row from killing all 107.

```dart
@freezed
abstract class Breed with _$Breed {
  const factory Breed({required String id, required String name /* … */}) = _Breed;

  /// Hand-written on purpose: the tolerant decode stays visible and outside codegen.
  factory Breed.fromJson(Map<String, dynamic> json) { /* … */ }
}
```

- The class is `abstract` because the generated `_Breed implements Breed`: `freezed` 4 requires it, and any other member you add (such as the hand-written `toJson`) goes in an `extension` on `Breed`, so its call site stays `breed.toJson()`.
- A class-based provider keeps its published name with `@Riverpod(name: 'breedsNotifierProvider', …)` when the class name ends in `Notifier`; the generator strips that suffix and would otherwise rename the provider.

- Run `fvm dart run build_runner build`. `analysis_options.yaml` already excludes `*.freezed.dart` and `*.g.dart`; do not edit that block.
- `==`, `hashCode`, `toString` and `copyWith` are generated: do not maintain hand-written value equality, and delete tests that only assert it.
- Generated files are **committed** so a clean clone compiles without an extra step. Never hand-edit them; never add `json_serializable` to generate the `fromJson`.

## Architecture and where code goes

Feature-first with layers inside each feature; cross-cutting concerns live in `lib/core/`.

```text
lib/
├── app.dart               # MaterialApp.router: routerConfig and theme
├── core/                  # config, http client, navigation, theme, native channel, errors, clock
│   ├── navigation/        # app_routes.dart, app_router.dart, app_router_provider.dart
│   └── theme/             # app_colors.dart, app_typography.dart, app_spacing.dart, app_theme.dart
├── shared/ui/
│   ├── atoms/             # text, button, chip, placeholder
│   ├── molecules/         # search field, empty view, error view, info row
│   └── organisms/         # breed card
├── features/
│   ├── breeds/
│   │   ├── data/          # DTOs, API client, repository
│   │   ├── application/   # Riverpod providers, feature state
│   │   └── presentation/  # screens and feature widgets
│   └── splash/
│       └── presentation/  # splash screen
└── main.dart
```

Rules per layer:

- `core/` — no feature imports. Configuration, HTTP client, navigation table, theme tokens, the `MethodChannel` wrapper, failure types, the injected clock. There are two declared exceptions: `core/navigation/app_router.dart` imports the screens because it builds them, and `core/network/breeds_api.dart` imports `features/breeds/data/breeds_page.dart` because `BreedsPage` is the shape every paged read returns and the headers are parsed in exactly one place. Both are named here on purpose; a third needs the same explicit decision, not a quiet import.
- `data/` — talks to the API and returns models. Never imports `presentation` or Flutter widgets.
- `application/` — providers and state. Orchestrates `data`, exposes state to `presentation`. No widgets.
- `presentation/` — screens and feature widgets. No direct HTTP calls.
- `shared/ui/` — reusable visual pieces only. Atomic Design applies here and only here; it is not the global folder structure.

Dependency direction: `presentation → application → data → core`. Never the reverse.

Navigation rule: `lib/core/navigation/app_router.dart` is the only route table (`/`, `/breeds`, `/breeds/:id`), `app_routes.dart` holds the typed paths and helpers, `app_router_provider.dart` exposes the `GoRouter`. No screen builds a path by hand, and adding a destination touches those two files and nothing else.

## Coding rules

- `very_good_analysis` is the only linter. Do not add lint packages, presets, or `analysis_options` includes.
- **Never import `package:flutter/material.dart` or `package:flutter/cupertino.dart`.** Since Flutter 3.47 the Material and Cupertino widgets ship as standalone packages and both old paths are deprecated. Import `package:material_ui/material_ui.dart` for Material and `package:cupertino_ui/cupertino_ui.dart` for Cupertino; both are declared in `pubspec.yaml`, because importing a transitive dependency breaks `depend_on_referenced_packages`. Everything else in the framework is unchanged: `package:flutter/foundation.dart`, `package:flutter/widgets.dart`, `dart:io`, `dart:ui` and `package:flutter_test/flutter_test.dart`.
- `analysis_options.yaml` is curated: the linter owns quality, `dart format` owns layout. Style rules that the formatter or the reviewer settles (line length, trailing commas, import order, quotes) are off; quality rules are explicit so the intent survives a `very_good_analysis` upgrade. The full file and its rationale live in `plans/architecture/01-bootstrap.md`; do not re-open the rule set per PR.
- **Theme tokens: three files, zero hex outside `app_colors.dart`.** `lib/core/theme/{app_colors,app_typography,app_spacing}.dart` are the only source of colour, type scale and spacing/radii, and they are exposed to widgets as `ThemeExtension`s. A guard test (`test/theme/app_colors_guard_test.dart`) scans `lib/` for `Color(0x` and fails on any hit outside `app_colors.dart`. A palette change edits one file; a font-family change is one line in `app_typography.dart`. Never write a colour, radius, spacing, or duration literal in a screen or in `shared/ui/`.
- No `print`, no logging package: a failure is a value. Every failure leaves the data layer as an `AppException` and the UI renders its message; the app never logs a payload, a url or the key. Adding a logger is a new decision (`plans/plan/04-pr-15-21.md`, «Sugerencias adicionales»), not a silent import.
- Every user-visible string is a named constant, not a literal inside a widget.
- Which language to write is decided by the language-rules table above, not by preference: Spanish for human docs and UI copy, English for code, comments, tests, commits, and messages.
- No magic numbers. Spacing, radii, and durations come from theme tokens.
- Models are data-only `@freezed` classes: `const`, no mutable state, `==`/`hashCode`/`copyWith` generated, `fromJson` written by hand. Generated files are committed and never hand-edited.
- **A missing value is not drawn (PR-20).** No `—`, no empty label, no `Text('')` in its place: an empty row, cell or description simply does not exist, and the separator above it is not reserved either. In the grid the card keeps the row height its neighbours have (the foot row's space is reserved, never drawn); in the detail the block collapses. `InfoRow.hasValue` is the one definition of "there is something to draw".
- Pagination, search and detail-by-id go through the repository: no widget and no provider builds a URL, knows `page`/`limit`, or filters breeds in memory. The only place that knows how the endpoint paginates is `BreedsApi`.
- The 1-hour cache is a decorator on the repository (`CachedBreedsRepository`) with an injected clock. Never call `DateTime.now()` inside the cache; never cache an error; never cache a search query.
- Widgets up to ~150 lines. Past that, split into smaller widgets with a clear responsibility.
- No `dynamic` except at the JSON boundary, and narrow it immediately (`as num?`, `as String?`, `as Map<String, dynamic>`). Never let `dynamic` travel through a function signature.
- Optional numeric JSON fields decode through the file-local `_toInt` helper (`Breed.fromJson`): it accepts `num` and numeric `String`, and returns `null` for anything else. A single `5.0` decoded with `as int?` throws and drops all 107 records.
- Handle every `AsyncValue` state in the UI: loading, error, and data. No unhandled `when`/`switch` branch.
- Errors are values you render, not exceptions you swallow. The failure type carries the message the UI shows.

## Testing rules

- Test-first for behaviour. Write the failing test, see it fail for the intended reason, then implement.
- **Do not test the API itself and do not write obvious tests** — the full policy is in `## Testing policy` below. Cover our rules, not the vendor's contract.
- Every test asserts the observable effect: exit code, the exact text shown, and that a rejected input left stored state unchanged.
- Widget tests never open the network. Override the image provider and inject fakes; a test that reaches the API is a bug.
- No test reads the local secret file. The API key arrives by constructor.
- Fakes are hand-written classes. No mocking package.
- The token guard test is part of the suite, not an optional check. Never weaken it to land a colour literal.
- Coverage thresholds are a gate; the case count is informative only:
  - global lines >= 80%
  - `lib/core/` and `breeds/{data,application}` >= 90%
- When you add or change a command, option, or user-visible message, update the docs that describe it in the same change.

## The API contract (measured — do not re-derive it)

Measured against all 107 breeds. Do not re-derive this by probing the API, and do not "improve" it from memory of other endpoints. Pagination, search and detail-by-id were measured in PR-15 (2026-12-07); `plans/api_reference.md` has the commands and outputs and wins over this summary.

| Fact | Reality |
| --- | --- |
| Endpoints | `GET /v1/breeds` (paginated), `GET /v1/breeds/search?q=`, `GET /v1/breeds/{id}` (returns an **object**, not an array) |
| Auth | `x-api-key` header |
| Pagination | `limit=25&page=N`, **`page` is zero-based**; `limit` 1..1000 (400 outside). Past the end: `200` with `[]`. Headers `pagination-count` (107), `pagination-page`, `pagination-limit` |
| Search | `q` 1..30 chars (400 outside), case-insensitive substring match; `limit` 1..100 (default 10), `page` zero-based and paginates. Without `q` it returns 10 breeds, so never call it without `q`. No `pagination-*` headers observed: the end is `items.length < limit`. `order` has no effect on the free plan; `breed_groups` filters. Results are complete records (same 18 keys, `image` when present) |
| Detail | `GET /v1/breeds/{id}` returns a single object with the same 18 keys; unknown id → `404 Breed not found` |
| Missing / invalid key | **403**, not 401 |
| Rate limit | 10 requests per minute on the free plan; excess returns **429**. Mitigations: 1-hour cache, 500–1000 ms search debounce, one request per page, no polling |
| `image` | absent in 41 of 107 breeds |
| `intelligence`, `adaptability` | do not exist in the free payload (0 of 107); paid "full breed schema" only |
| `life_span` | free text: `"14-17"`, and 7 breeds carry a bare `"1"`, `"4"`, `"5"`; shown raw, never parsed |
| `origin` | `null` in 7 of 107 |
| Response size | about 88 KB for the full list |
| A real photo | 1.87 MB, 3114×2609; the CDN accepts no size parameters, so use `memCacheWidth` |

Consequences you must respect:

- **A missing field is hidden, not rendered (PR-20).** No `—`, no empty label, no reserved row in the detail: the field does not exist on screen. In the card foot the row is not drawn either; the space a full foot row takes is reserved so the grid row keeps one height. A missing photo is different from a failed photo: no `image` → design-system placeholder, download error → the splash logo.
- `life_span` is displayed as returned. Do not convert it to a number or a range object.
- Decode tolerantly: `as num?` for numeric fields, then narrow.
- A page is not "everything": `hasMore` comes from `pagination-count` on `/breeds` and from `items.length < limit` on search, never from a guess of 107.

## Testing policy

- **Do not test the API.** The provider vendor tests it. Cases that only restate the endpoint's behavior (`limit` accepts 1..1000, the 403 is a 403, `/breeds/search` returns an array, `image` is absent in 41/107) do not belong in the suite: the contract lives in `plans/api_reference.md`, where it is maintained and re-measured.
- **Do not test the obvious.** Getters, `const` constructors, generated `toString`, `expect(1, 1)`. If a test cannot fail for a plausible behavior change, it is not a test.
- **Do test our rules**: tolerant decode over the real 107-breed fixture, `status → AppException` mapping, pagination header parsing, the cache TTL boundary, "search does not filter in memory", "a failed page does not empty the list", "a failed `getById` keeps the list data", and "an empty value is not drawn".
- Widget tests for empty versus complete data are required, not nice to have (PR-20).

## Commands

```bash
fvm install                      # downloads the SDK pinned in .fvmrc (3.50.2)
fvm flutter pub get
fvm dart run build_runner build   # after touching a @freezed model or a @riverpod provider
fvm flutter analyze
fvm flutter test
fvm flutter test --coverage
fvm flutter run --dart-define-from-file=.env
```

Notes:

- Always use the `fvm` prefix. The Flutter version is pinned to `3.50.2` in `.fvmrc`; a global `flutter` may be different. `fvm use` is what writes that pin (do not hand-edit `.fvmrc` to `stable`), `fvm install` is what downloads the SDK, and `fvm flutter --version` is how you verify you are in the declared stack.
- Codegen is part of the loop: change a model or a provider, run `build_runner`, and commit the regenerated `*.g.dart`/`*.freezed.dart`. Analyze and the coverage gate exclude them.
- `--dart-define-from-file=.env` supplies `THECATAPIKEY` at build time. It is required for authenticated runs and builds. Without it the app starts but cannot fetch.
- When you need the key for a shell command (a measurement, a `curl`), load it with `set -a; . ./.env; set +a` inside that command. Never read the file with a tool, never `echo` it, never paste it into docs, fixtures, logs or commits.
- `.env.example` shows the expected key name. Copy it to the local secret file and fill the value; never commit that file.
- The API key comes from the build only: there is no settings screen, no in-app key entry and no secure storage. If a task asks for one, it is a scope change — stop and report it.

## Context budget

Treat context as a budget you spend on purpose. The threshold is **30 % of the model's context window**, and crossing it is a mandatory checkpoint, not a preference. Do not wait for a hard limit to force your hand.

1. **Save before compacting, always.** The save must let a fresh session resume without the transcript: the objective in one line, what is done plus the evidence that proves it, what is pending with the exact next command, open decisions with their reason, and the repository-relative paths involved. No secrets, no raw dumps, no transient noise.
2. **Save as a topic, not a log.** Search for the existing topic first and update it; create a new topic only when the subject is genuinely new. A save that appends one entry per checkpoint is noise.
3. **After compacting, read the memory back before typing the next command.** A compacted summary is a lossy view; the memory is the deliberate record. If they disagree, the memory wins.
4. **Save what survives, skip what one command rebuilds.** Worth saving: decisions and their rationale, measured facts that were expensive to obtain, blockers, the resumption point. Not worth saving: routine progress, file listings `git status` already answers, anything reconstructible in one command.
5. **Shrink context by delegating, not by summarising harder.** At the checkpoint, hand the next bounded unit to a subagent instead of absorbing it; a long multi-task session stays healthy by handing off.

| Señal | Acción |
| --- | --- |
| 20 % | Keep working; watch the growth and keep saves short. |
| 30 % | Checkpoint: save the state to memory, then compact. |
| Above 40 % | Stop starting new work, finish the current unit, save, and hand off. |

## Definition of done

Self-verify before reporting a change as finished:

- [ ] `fvm flutter analyze` is clean.
- [ ] `fvm flutter test` is green.
- [ ] Coverage thresholds met: global >= 80%, `core` and `breeds/{data,application}` >= 90%.
- [ ] The token guard test passes: no `Color(0x` outside `lib/core/theme/app_colors.dart`.
- [ ] Every `AsyncValue` in the touched screens handles loading, error, and data — including a failed next page, which must not empty the list.
- [ ] Missing data is **not drawn** (no `—`, no empty label, no reserved row); no fabricated or derived values.
- [ ] Pagination, search and detail-by-id go through the repository: no URL, `page`/`limit` or in-memory filtering outside `data/`.
- [ ] Codegen re-run and generated files committed after touching a model or a provider; nothing hand-edited in `*.g.dart`/`*.freezed.dart`.
- [ ] Both iOS and Android run; nothing platform-specific is hardcoded to one side.
- [ ] No new dependency without an explicit request.
- [ ] Docs updated when a command, option, or user-visible message changed.
- [ ] No secret, no local secret file, and no generated artifact in the change — generated **code** is the exception and it is committed on purpose.
