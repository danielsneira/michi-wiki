# AGENTS.md

Instructions for any AI coding agent working in this repository: Claude Code, Pi, Cursor, Copilot, or anything else. Read this file and the code; nothing here depends on external context. If a rule here conflicts with a suggestion you would normally make, this file wins.

The execution queue for the fourteen PRs lives in `plans/pendientes.md`: it says what to do next and when to stop, and this file plus `plans/` remain the specification.

## What this project is

`michi_wiki` (product name: **Catbreeds**) is a Flutter mobile app for iOS and Android. It consumes `GET https://api.thecatapi.com/v1/breeds` from TheCatAPI and shows the 107 cat breeds the API returns as photo cards with a name search. Tapping a card opens a detail screen with a fixed photo and scrollable breed data.

It is a technical test for Pragma. The statement asks for: consume the API with `x-api-key`, match the client's 4-screen mockup, use native components per platform, ship in a public repository, and send the repository URL. Those six points are the acceptance frame for everything you do here.

UI labels are in Spanish. Breed data from the API stays in English and is never translated.

## Non-negotiables

1. **The app runs on both iOS and Android.** A change that only works on one platform is not done.
2. **Never fabricate breed data.** If a field is missing, the UI shows `—`. No defaults, no derived values, no "reasonable" substitutes, no placeholder numbers.
3. **Never invent an API field.** Use only the fields the payload actually carries. See the measured contract below; it is authoritative.
4. **The statement is the frame.** API with `x-api-key`, mockup fidelity, native components per platform, public repo.
5. **Secrets never enter version control.** The local secret file is not versioned; `.env.example` documents its shape and is versioned. Do not read, print, or commit the local secret file.
6. **Layout matches the mockup.** Do not restyle screens because a component library suggests something else.

## Language rules

Write Spanish for people and English for the machine, never mixing them in one artefact; pick the language by artefact, not by habit. `AGENTS.md` is the documented exception: English, because it instructs models rather than people — do not "fix" it to Spanish.

| Artefacto | Idioma |
| --- | --- |
| Markdown docs — `README.md`, `plans/**`, any prose meant for a person | Spanish |
| Source code and identifiers — classes, variables, functions, files, folders | English |
| Comments, doc comments, log and exception messages, error identifiers, YAML keys, scripts | English |
| Test names and test descriptions | English |
| Commit messages and branch names | English |
| UI copy rendered to the user — `Catbreeds`, `Nombre Raza`, `Más...`, `País de origen`, `Inteligencia`, `Adaptabilidad`, `Tiempo de vida`, `Buscar por raza`, `No se encontraron razas para "{consulta}"` | Spanish — named constants in one place, never literals inside widgets |
| Breed data from the API | English, shown verbatim, never translated |
| `AGENTS.md` | English — it instructs models, not people; documented exception |

## The stack, and what you must NOT add

Pinned and decided. Do not upgrade, swap, or "modernise" without an explicit request.

| Concern | Decision |
| --- | --- |
| SDK | Flutter 3.50.2 / Dart 3.14.2, via FVM; `.fvmrc` pins `3.50.2` exactly |
| Material / Cupertino widgets | `material_ui ^1.1.0` and `cupertino_ui ^1.1.7` as **direct** dependencies (the widgets left the SDK in Flutter 3.47): `import 'package:material_ui/material_ui.dart';` and `import 'package:cupertino_ui/cupertino_ui.dart';` |
| State | `flutter_riverpod ^3.5.0`, no codegen |
| HTTP | `http ^1.6.0` for the single GET |
| Navigation | `go_router ^18.1.5`; one route table in `lib/core/navigation/`, consumed by `MaterialApp.router` |
| Images | `cached_network_image ^4.1.1` with `memCacheWidth` |
| Fonts | `google_fonts`: Source Serif 4 headings, Inter body, automatic platform fallback |
| Theme tokens | three files in `lib/core/theme/` — `app_colors`, `app_typography`, `app_spacing` — exposed as `ThemeExtension` |
| Native bridge | one raw `MethodChannel` with a typed Dart wrapper (device power-save state) |
| Lints | `very_good_analysis ^11.1.0` with a curated `analysis_options.yaml`; generated files excluded |
| Dev tooling | `flutter_launcher_icons`; `cover` + `genhtml` for the coverage gate |
| Tests | `flutter_test` only, hand-written fakes |

### Migration width

Every choice above is classified by one question: **how wide would its future migration be?** That single rule explains the whole stack, including the choices that look inconsistent next to each other.

- **Narrow and incremental → postpone.** The migration is local — one provider, one file — and it costs whatever it costs when the need actually appears. Riverpod providers and the models are deliberately simple because replacing a manual provider with a generated one, or a hand-written model with a `freezed` one, is a bounded edit you can do piece by piece, in either order.
- **Wide, touching every call site → decide now.** There is no cheap moment later, so the decision is made once, up front, and paid for. Navigation is that case: every screen calls it and every widget test asserts it, so going from scattered `Navigator.push` calls to a central route table would be a repo-wide change.

Applied: `go_router` is adopted now (wide). `flutter_riverpod` without codegen and models without `freezed` are postponed (narrow). Do not "simplify" a wide decision to look consistent with a narrow one, and do not add codegen to a narrow decision to look consistent with a wide one. If you believe the classification is wrong, stop and report it — do not silently migrate.

Do not add, and the trigger that would justify revisiting:

| Do not add | Why not | Would revisit when |
| --- | --- | --- |
| `dio` | `http` covers one GET; dio adds interceptors and a second client | cancellation, refresh tokens, or retry policies are needed |
| `freezed` | the models are data-only: `final class`, `const`, value equality by hand | the model count reaches 4 to 6, or mutation and chained `copyWith` appear |
| `json_serializable` | hand-written `fromJson` keeps the tolerant decode visible | model count grows and the decode stops being hand-tunable |
| `build_runner` | nothing generates code here | codegen is accepted as a project decision |
| `riverpod_generator` | annotated providers are not used | state migration becomes worth a build step |
| `flutter_secure_storage` | there is no settings screen and no in-app key entry: the key is build-time only | the app gains a setup screen that stores a key at runtime |
| `mockito` / `mocktail` | hand-written fakes are cheaper and more readable here | stubbing becomes the dominant testing cost |
| any other state-management package | Riverpod is the decision | an explicit product decision replaces Riverpod |
| `flutter_dotenv` | the key arrives by `--dart-define-from-file` at build time | secrets move to a backend proxy |
| Flutter Web / Firebase / Amplify / dark theme / i18n / offline persistence / Isolates | out of scope for this test | the request changes the scope |

If you believe one of these is required, stop and report the concrete blocker. Do not add it and then document why.

### When to switch

Two of the postponements have a written path back, so you do not have to guess. Both are additive: call sites, tests and screens stay as they are.

**State → `riverpod_generator`.** Generated and manual providers coexist in the same `ProviderScope`, so migration is provider by provider, never a big-bang rewrite. It is worth it once the manual wiring of a provider outweighs a build step.

1. Add the tooling: `fvm flutter pub add dev:riverpod_generator dev:build_runner`.
2. Turn one manual provider into an annotated function and run the build:

```dart
// before
final breedsRepositoryProvider = Provider<IBreedsRepository>((ref) => ...);

// after — annotated with @riverpod, same name, generated file next to it
@riverpod
IBreedsRepository breedsRepository(Ref ref) => ...;
```

```bash
fvm dart run build_runner build --delete-conflicting-outputs
```

3. Delete the manual provider in the same change, one provider at a time. `*.g.dart` is already excluded from analysis and coverage; nothing else needs touching.

**Models → `freezed`.** The models are data-only today, so the switch is a codegen swap with no call-site change, and it is worth it when the model count reaches 4 to 6 or when mutation and chained `copyWith` appear.

1. Add the tooling: `fvm flutter pub add freezed_annotation` and `fvm flutter pub add dev:freezed dev:build_runner`.
2. Delete the hand-written class body, re-declare it annotated, keeping the constructor signature that call sites already use:

```dart
@freezed
class Breed with _$Breed {
  const factory Breed({required String id, required String name /* … */}) = _Breed;
  factory Breed.fromJson(Map<String, dynamic> json) => _$BreedFromJson(json);
}
```

3. Run `fvm dart run build_runner build --delete-conflicting-outputs`. `analysis_options.yaml` already excludes `*.freezed.dart` and `*.g.dart`; do not edit that block.
4. Run the whole suite: `==`, `hashCode` and `toString` are generated now, so the hand-written equality tests become redundant and can be deleted in the same change.

## Architecture and where code goes

Feature-first with layers inside each feature; cross-cutting concerns live in `lib/core/`.

```text
lib/
├── app.dart               # MaterialApp.router: routerConfig and theme
├── core/                  # config, logger, http client, navigation, theme, native channel, errors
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

- `core/` — no feature imports. Configuration, logging, HTTP client, navigation table, theme tokens, the `MethodChannel` wrapper, failure types. The one declared exception is `core/navigation/app_router.dart`, which imports the screens because it builds them.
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
- No `print`. Use the app logger from `core/`.
- Every user-visible string is a named constant, not a literal inside a widget.
- Which language to write is decided by the language-rules table above, not by preference: Spanish for human docs and UI copy, English for code, comments, tests, commits, and messages.
- No magic numbers. Spacing, radii, and durations come from theme tokens.
- Models are data-only: `final class`, `const`, an explicit `fromJson`, value equality written by hand with `Object.hash`. No mutable state on a model.
- Widgets up to ~150 lines. Past that, split into smaller widgets with a clear responsibility.
- No `dynamic` except at the JSON boundary, and narrow it immediately (`as num?`, `as String?`, `as Map<String, dynamic>`). Never let `dynamic` travel through a function signature.
- Optional numeric JSON fields decode as `(json['x'] as num?)?.toInt()`. A single `5.0` decoded with `as int?` throws and drops all 107 records.
- Handle every `AsyncValue` state in the UI: loading, error, and data. No unhandled `when`/`switch` branch.
- Errors are values you render, not exceptions you swallow. The failure type carries the message the UI shows.

## Testing rules

- Test-first for behaviour. Write the failing test, see it fail for the intended reason, then implement.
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

Measured against all 107 breeds. Do not re-derive this by probing the API, and do not "improve" it from memory of other endpoints.

| Fact | Reality |
| --- | --- |
| Endpoint | `GET https://api.thecatapi.com/v1/breeds` |
| Auth | `x-api-key` header |
| Payload size | one call returns everything; `limit` defaults to 1000 |
| Pagination | not needed; `page=1` returns `[]` |
| Missing / invalid key | **403**, not 401 |
| Rate limit | 10 requests per minute on the free plan; excess returns **429** |
| `image` | absent in 41 of 107 breeds |
| `intelligence`, `adaptability` | do not exist in the free payload (0 of 107); paid "full breed schema" only |
| `life_span` | free text: `"14-17"`, and 7 breeds carry a bare `"1"`, `"4"`, `"5"`; shown raw, never parsed |
| `origin` | `null` in 7 of 107 |
| Response size | about 88 KB |
| A real photo | 1.87 MB, 3114×2609; the CDN accepts no size parameters, so use `memCacheWidth` |

Consequences you must respect:

- A missing field renders as `—` or as the design-system placeholder. Never a fabricated value, never a derived one.
- `life_span` is displayed as returned. Do not convert it to a number or a range object.
- Decode tolerantly: `as num?` for numeric fields, then narrow.

## Commands

```bash
fvm install                      # downloads the SDK pinned in .fvmrc (3.50.2)
fvm flutter pub get
fvm flutter analyze
fvm flutter test
fvm flutter test --coverage
fvm flutter run --dart-define-from-file=.env
```

Notes:

- Always use the `fvm` prefix. The Flutter version is pinned to `3.50.2` in `.fvmrc`; a global `flutter` may be different. `fvm use` is what writes that pin (do not hand-edit `.fvmrc` to `stable`), `fvm install` is what downloads the SDK, and `fvm flutter --version` is how you verify you are in the declared stack.
- `--dart-define-from-file=.env` supplies `THECATAPIKEY` at build time. It is required for authenticated runs and builds. Without it the app starts but cannot fetch.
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
- [ ] Every `AsyncValue` in the touched screens handles loading, error, and data.
- [ ] Missing data renders as `—` or the placeholder; no fabricated values.
- [ ] Both iOS and Android run; nothing platform-specific is hardcoded to one side.
- [ ] No new dependency without an explicit request.
- [ ] Docs updated when a command, option, or user-visible message changed.
- [ ] No secret, no local secret file, and no generated artifact in the change.
