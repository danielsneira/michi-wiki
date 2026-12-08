# Michi Wiki · `michi_wiki`

A Flutter app for iOS and Android that browses cat breeds from [TheCatAPI](https://thecatapi.com): splash, a paginated list with search, and a detail screen.

<p align="center"><img src="docs/media/demo.gif" alt="Michi Wiki demo: splash, search and breed detail" width="300"></p>

## Features

- **Paginated list**, 25 breeds per page, loaded automatically while scrolling.
- **Server-side search** with a 600 ms debounce.
- **Detail by id**: paints the breed the list already loaded and refreshes it from the API.
- **1-hour in-memory cache** for pages and details.
- **Rate-limit aware** (free plan: 10 requests/minute): a `429` shows a 60-second countdown; nothing retries on its own.
- **A missing value is not drawn**: no empty row, no placeholder dash.
- **Adaptive UI**: Cupertino on iOS, Material on Android.

## Architecture

Feature-first, with layers inside each feature; cross-cutting code in `lib/core/`.

```text
lib/
├── core/                  # constants, exceptions, models, navigation, network, theme, platform channel
├── features/
│   ├── breeds/            # data/ → application/ → presentation/
│   └── splash/
└── shared/ui/             # atoms, molecules, organisms
```

Dependencies point one way: `presentation → application → data → core`.

Stack: `flutter_riverpod`, `freezed`, `go_router`, `http`, `cached_network_image`, `google_fonts`. Details in [docs/architecture.md](docs/architecture.md).

## Run it

Requirements: [FVM](https://fvm.app), Xcode and/or Android Studio, and a free TheCatAPI key.

```bash
fvm install
fvm flutter pub get
cp .env.example .env     # then set THECATAPIKEY in .env
fvm flutter run --dart-define-from-file=.env
```

The key is read at build time only and `.env` is git-ignored. Without it the app compiles but stops at startup with an `EnvConfigException`.

## Tests

```bash
fvm flutter analyze
fvm flutter test
```

CI (`.github/workflows/ci.yml`) runs analyze, tests and the coverage gates on every push and pull request to `main` and `develop`. Coverage commands and policy: [docs/testing.md](docs/testing.md).

## Documentation

- [docs/architecture.md](docs/architecture.md) — layers, data flow, state, navigation, errors.
- [docs/api-contract.md](docs/api-contract.md) — the measured API contract.
- [docs/design-system.md](docs/design-system.md) — palette, typography, components.
- [docs/decisions.md](docs/decisions.md) — stack choices and what was left out.
- [docs/testing.md](docs/testing.md) — testing policy and coverage gates.
- [AGENTS.md](AGENTS.md) — guide for working in this repository.

## License

MIT — see [LICENSE](LICENSE).
