# Testing

What the suite protects, what it deliberately does not test, and how to run the gates.

## Policy

Three questions decide whether a case belongs in the suite:

1. **Does it test our code or the vendor's contract?** Restating the endpoint's behavior (`limit` accepts 1..1000, a `403` is a `403`, `/breeds/search` returns an array, `image` is absent in 41/107) is out. That contract lives in [api-contract.md](api-contract.md), where it is re-measured.
2. **Is it obvious?** Getters, `const` constructors, generated `toString`, `expect(1, 1)` — no.
3. **Does it protect a product rule?** Then it stays, tolerant decoding included: it is our parser, and one `5.0` read with a hard cast drops all 107 rows.

A test that cannot fail for a plausible behavior change is not a test.

**Test-first for behavior.** Write the failing test, see it fail for the intended reason, then implement. Widget tests never open the network.

## Running

```bash
fvm flutter analyze                                 # very_good_analysis, includes test/
fvm flutter test                                    # the whole suite, no network, no device
fvm flutter test --coverage                         # writes coverage/lcov.info
fvm dart run cover check --min-coverage 80 --exclude-generated
fvm dart run tool/coverage_scope_check.dart          # the 90% per-scope gate
genhtml --output-directory coverage/html coverage/lcov.info   # optional browsable report
```

Every command is prefixed with `fvm`: a bare `flutter` uses the machine's global SDK, which may not be the project's.

### Current state

| Fact | Value |
| --- | --- |
| Cases | **365** (`fvm flutter test` → `All tests passed!`) |
| Global line coverage of `lib/` | **98.35 %** (1191 of 1211), minimum 80 % |
| `lib/core/` | **98.15 %** (265 of 270), minimum 90 % |
| `lib/features/breeds/{data,application}/` | **97.89 %** (139 of 142), minimum 90 % |
| Generated files skipped by the gate | 10 |

The case count is informative; the coverage percentages and a green run are what is enforced.

### Gates

| Gate | Threshold | How |
| --- | --- | --- |
| Global | **≥ 80 %** of `lib/` lines | `cover check --min-coverage 80 --exclude-generated` |
| Per scope | **≥ 90 %** in `lib/core/` and `lib/features/breeds/{data,application}/` | `tool/coverage_scope_check.dart` |

`cover check` does not accept per-directory minimums, which is why the 90 % lives in `tool/coverage_scope_check.dart`: it parses the same `lcov.info`, groups by file prefix, skips generated files, prints the table and exits non-zero if any scope is short. The script has its own tests (`test/tool/coverage_scope_check_test.dart`) over a synthetic lcov.

A percentage threshold is used instead of a per-file check because `flutter test --coverage` omits files that no test imports: they never appear at 0 %, so a per-file check would pass while the denominator grew.

**Thresholds are not lowered silently.** If a scope falls short, the two legitimate answers are writing the missing tests or proposing a new threshold in writing with its reason. Weakening a test or excluding a file to make a gate pass is not one of them.

## Layout of `test/`

```text
test/
├── fakes/
│   ├── fake_breeds_api.dart            # counts calls, fails on demand
│   └── fake_breeds_repository.dart     # stub, fake and a truly paging repository
├── fixtures/
│   ├── breeds.json                     # byte-for-byte copy of the real 107-breed payload
│   ├── breeds_full_schema.json         # 3 synthetic breeds with the optional scores present
│   └── README.md                       # where each fixture comes from
├── helpers/ui_test_helpers.dart        # 1×1 PNG, fake image factory, shared-UI pump helper
├── core/                               # constants, exceptions, models, navigation, network,
│                                       # platform channel, theme
├── features/
│   ├── breeds/application/             # notifier, search, detail, cooldown, provider shape
│   ├── breeds/data/                    # remote, cached, repository provider
│   ├── breeds/presentation/            # landing, detail, grid, pagination edges, rate limit
│   └── splash/presentation/
├── shared/ui/                          # adaptive, atoms, molecules, organisms, guard tests
├── theme/app_colors_guard_test.dart
└── tool/coverage_scope_check_test.dart
```

- **Hand-written fakes, no mocking package.** The doubles are plain classes with call counters (`pageCalls`, `searchCalls`, `byIdCalls`, `clearCalls`), deterministic: no `DateTime.now()`, no `Random`, no `sleep`. The cache TTL boundary is tested by moving an injected clock.
- **Two repository doubles, not one.** `FakeBreedsRepository` returns a fixed list or throws the injected `AppException`, and its `search` imitates the measured contract (case-insensitive substring of the name, paginated). `PagedBreedsRepository` really paginates, records every request and lets the server report a `pagination-limit` different from the one requested — the only way to prove `hasMore` does not read that header.
- **Fixtures are not edited.** `breeds.json` is an unedited copy of the real payload; `breeds_full_schema.json` is synthetic and says so. If the contract changes, the fixture is replaced by hand and the cases that read it are reviewed.
- **Four support files declare no cases**: the two fakes, the UI helper and the navigation test app. They exist so the rest does not open a network or replicate scaffolding.

## What protects which rule

| Rule | What is asserted |
| --- | --- |
| Tolerant decode | All 107 real records decode without throwing; numeric fields accept `int`, `double`, numeric `String` and `null`; an absent `image`, `{}` or a missing `url` leaves the three image fields null; `origin: null` stays null; `life_span` stays raw |
| Serialization | `toJson` emits `image` only when there is something to emit; a `double`, quoted or integer size decodes without throwing |
| Status → `AppException` in one place | `403` → `ServerException(403, 'auth')`; `429` → `ServerException(429)` with **one** request (no retry); transport errors → `NetworkException` |
| Pagination header parsing and degradation | The three headers become a `BreedsPage`; a missing or negative header degrades to what was requested and leaves `totalCount` null, never an invented total |
| Search never leaves without `q` | `q`, `limit` and `page` are in the URL with `q` encoded; no results is an empty page, not an error; a blank query never calls `search` |
| Debounce | A burst inside the window spends one request, for the last text; tests read the duration token, never a literal; a query over 30 characters is cut without splitting a surrogate pair |
| Search does not filter in memory | The state holds the items the endpoint returned; the search paginates through the same `loadMore` |
| Coming back from a search costs nothing | With the real cache decorator, typing and erasing the query leaves `pageRequests` at one |
| Cache TTL boundary | Inside the window it is served from memory; at expiry it re-reads and replaces the entry; `(page, limit)` and `id` are separate keys; **no error and no search is cached**; `clearCache()` empties everything |
| The exposed repository is the decorator | What the app reads is `CachedBreedsRepository` over the remote one |
| Delegation without re-wrapping | The three methods forward their arguments and propagate the same `AppException` |
| One page at a time, no duplicates | The first load spends one request at `page: 0` with the page size; two calls in flight spend one; with `hasMore` false nothing is requested; the next page is appended in order |
| A failed page does not empty the list | The failing page keeps the items and exposes the failure |
| Stale reads are dropped (`refresh races`) | A next page that lands after a refresh is discarded and its flag cleared so the page can be asked for again; a late page that fails never surfaces; a refresh during a next page spends no request; a refresh that lands after the applied query changed is discarded; a refresh during the first load spends no second request |
| `hasMore` comes from the server count | 25 of 25 closes, 26 opens; a response without `pagination-count` falls back to "full page"; the reported `pagination-limit` does not decide |
| Manual retry only | A failure is published once and never retried automatically; providers survive their last listener |
| `429` cooldown | A `429` opens the 60-second window from the list, the pagination and the detail; the counter reaches zero and only re-enables the action; the first frame shows the full window, not `0 s`; the error state only watches the counter (a spy proves it never calls `start()`), so a window already running keeps the seconds it had |
| Detail seeded from the list | The endpoint confirms the record; on failure the list record is kept with no error screen; without a seed a `404` is "not found"; a `429` opens the cooldown the same way |
| The empty is not drawn | A row without a value does not exist (no label, no reserved height); the card keeps its full foot-row height without drawing it; an empty description draws neither its block nor its separator |
| Card and foot row | Header with name and `More...`, photo at 3:2, `Origin` and `Temperament` cells, one cell at full width when the other is empty; a long temperament ellipsized at two lines without growing the card; the skeleton matches the card's height; no prefetch of a photo that does not exist; haptics fire where they should |
| Infinite scroll and its edges | Near the end the next page is requested once; a `429` on the next page is not retried by scrolling; unmounting mid-scroll breaks nothing; a search with a page in flight discards the late page |
| Skeletons instead of a spinner | First load and next-page footer draw three card-height skeletons, no spinner |
| Columns by width and orientation | 599.9 → 1 column, 600 and 1024 → 2, 1025 → 3; landscape raises the floor to 2 without lowering a wider grid |
| Three photo states | No `url` → design-system placeholder; downloading → static skeleton; failed → splash logo; reduced motion drops the fade; prefetch only when power save is resolved to `false` |
| Decode width | The factory requests the width it receives and caps it at 1080 |
| Platform branches | iOS: Cupertino bar, field, indicator, refresh and dialog; Android: the Material equivalents; and behavioral parity between them |
| Every `AsyncValue` branch | Each failure has its message, a `403` offers no retry, the empty state announces its text, and an audit proves no `error` branch is empty and no widget paints a `Text('')` |
| Architecture guards | Atoms and molecules do not import Riverpod; only `network_image_factory.dart` exposes a provider in `shared/ui`; `TargetPlatform` is read only in the adaptive helper and the router; no hex outside `app_colors.dart` |
| Route table | `/`, `/breeds` and `/breeds/:id` resolve; the id arrives as a path parameter; back keeps the text and the scroll; an unknown location is not a `StateError` |
| Theme and tokens | Both palettes share tokens, the extensions copy one token and keep the rest, and the type scale matches the design system |
| Fail-fast configuration | An empty key is an `EnvConfigException` with the message that points at the flag; product strings are exact and parameterized messages interpolate |
| A native channel that degrades | `MissingPluginException`, `PlatformException` and a null result all answer `false`; the channel name lives in one file of `lib/` |
| One HTTP client per app | One instance per container, closed when it is disposed |
| The gate itself | lcov parsing, scope grouping, generated-file skipping and the exit code are tested over a synthetic lcov |

## What is deliberately not tested

| Not tested | Why |
| --- | --- |
| The endpoint's ranges and status codes (`limit` 1..1000, `q` 1..30, `403` is `403`, `image` missing in 41/107) | The vendor tests its own contract; repeating it creates a red test when the provider changes something the app tolerates. It is documented in [api-contract.md](api-contract.md) |
| The order of the `/breeds/search` array | Order is not a product rule: the app neither reorders nor promises one. What is tested is that the state holds the items the endpoint returned |
| Payload-shape negatives that only pin the endpoint's form | The cast is a defensive line; the contract is documented, not asserted |
| Model value equality | `freezed` generates it and it is not our rule |
| A placeholder value for a missing field | The app no longer has one; a test expecting it would pin the opposite behavior |
| Pixel golden tests | Platform- and font-sensitive, decided out of scope. Structure is tested by widgets and text; looks are verified by hand on simulator and emulator |
| Contrast ratios computed in a test | The contrast table lives in [design-system.md](design-system.md) and the token guard prevents a stray hex; recomputing the ratios in a test would duplicate the calculator without protecting a new rule |

## Rules the suite respects

- **No test opens a socket.** `MockClient` from `package:http/testing.dart` stands in for the transport; everything above `BreedsApi` runs with a fake repository injected through `breedsRepositoryProvider.overrideWithValue(...)`; images come from a fake factory (a 1×1 PNG as `MemoryImage`), so `cached_network_image` never reaches the network or a platform channel.
- **No test reads the key.** It arrives by constructor as the false literal `'test-key'`; `String.fromEnvironment` is empty in the test environment and nobody opens `.env`.
- **No real native channel.** It is replaced with `TestDefaultBinaryMessengerBinding`; no device, simulator or emulator is needed.
- **No mocking package.** Doubles are hand-written classes in `test/fakes/`.
- **No `skip` and no commented-out expectations.** The case count is informative; what is enforced is the percentage and a green run.

## Adding a case

1. Does it protect a product rule? If not, it is not a test.
2. Write it first and watch it fail for the right reason.
3. Assert the observable effect: the exact text, the request counters (`pageCalls`, `searchCalls`, `byIdCalls`), the gate's exit code. Not internal structure.
4. If the case depends on time, read the token (`AppDurations.searchDebounce`) or inject the clock; never write the number.
5. Run the file, then the suite and both gates. If the change touches a provider or a `@freezed` model, run `fvm dart run build_runner build` first.
6. If the case changes a command, an option or a user-visible message, update the docs that describe it in the same change.
