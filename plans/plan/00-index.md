# Implementation Plan — Michi Wiki (michi_wiki)

> Plan de ejecución de `michi_wiki`: una app Flutter mobile (solo iOS y Android) que lista razas de gatos desde TheCatApi, con splash, landing con búsqueda y detalle con foto fija.
> Se construyó como una secuencia ordenada de **catorce** pull requests (PR-01 a PR-14, `hecho`), y la cola vigente agrega **ocho más** (PR-15 a PR-22) para llevar la app a una versión robusta: codegen, paginación y búsqueda contra el endpoint, detalle por `id`, caché de 1 h, datos vacíos ocultos y la paleta cálida ya decidida. Cada PR es una unidad de trabajo con su propio alcance, sus archivos y sus criterios de aceptación verificables.
> Este archivo es el índice del plan. El detalle de cada PR vive en `plans/plan/01-pr-01-05.md` (PR-01 a PR-05), `plans/plan/02-pr-06-12.md` (PR-06 a PR-12), `plans/plan/03-pr-13-14.md` (PR-13 y PR-14) y **`plans/plan/04-pr-15-21.md` (PR-15 a PR-21, la cola vigente)**; el pedido que originó esa segunda cola está en su sección `## Log`.
> **Regla de la secuencia:** cada PR es revisable y mergeable por sí solo — al terminar el PR-N el repo compila, `fvm flutter analyze` sale limpio y pasan los tests que ese PR declara, sin depender de código que llegue en PR-(N+1).
> Rutas, clases, providers y locations están fijados en `plans/architecture/`; este plan los consume tal cual y no renombra nada.
> El **contrato de la API** —esquema real de `Breed`, códigos de estado, límites y los tres huecos del enunciado medidos contra el endpoint— vive en `plans/api_reference.md`. `plans/architecture/` fija la arquitectura, `plans/api_reference.md` fija el contrato y este plan fija la secuencia: los tres se leen juntos y ninguno se corrige por separado.

---

## Pull Request Index

| # | Title | Layer | Depends on | Milestone |
|---|---|---|---|---|
| PR-01 | Bootstrap, dependencias y lint | Infra | — | M1 |
| PR-02 | Core: tema, constantes, excepciones | Core | PR-01 | M1 |
| PR-03 | Core: modelo `Breed` y cliente HTTP | Core | PR-02 | M1 |
| PR-04 | Feature breeds: repositorio remoto + fake | Data | PR-03 | M1 |
| PR-05 | Feature breeds: `BreedsNotifier` y búsqueda | Application | PR-04 | M1/M2 |
| PR-06 | Navegación y splash | Core | PR-02 | M1 |
| PR-07 | UI compartida con Atomic Design | Shared | PR-02 | M1 |
| PR-08 | UI Landing: lista y búsqueda | Presentation | PR-05, PR-06, PR-07 | M1/M2 |
| PR-09 | UI Detalle: foto fija + información scrollable | Presentation | PR-05, PR-06, PR-07 | M1 |
| PR-10 | Adaptativo Material / Cupertino | Presentation | PR-08, PR-09 | M2 |
| PR-11 | Estados, accesibilidad y pulido | Polish | PR-10 | M2/M3 |
| PR-12 | README de entrega y verificación final | Docs | PR-11 | M3 |
| PR-13 | Canal nativo: modo ahorro de energía | Core + Native | PR-01, PR-02 | M2 |
| PR-14 | Icono de app y splash animado | Polish | PR-01, PR-06 | M3 |

### Segunda cola — PR-15 a PR-22 (`plans/plan/04-pr-15-21.md`)

| # | Title | Layer | Depends on | Milestone |
|---|---|---|---|---|
| PR-15 | Re-medición del contrato de la API y reescritura de `api_reference.md` | Docs | — | M4 |
| PR-16 | Tooling: `freezed` y `riverpod_generator` | Infra | PR-15 | M4 |
| PR-17 | Capa de datos: página, búsqueda, detalle por `id` y caché de 1 h | Data | PR-15, PR-16 | M4 |
| PR-18 | Application: notifier paginado, búsqueda en el servidor y detalle sembrado | Application | PR-17 | M4 |
| PR-19 | UI del listado: scroll infinito, esqueletos, landscape y fallback de imagen | Presentation | PR-18 | M4 |
| PR-20 | UI del detalle: request por `id` y datos vacíos ocultos | Presentation | PR-18 | M4 |
| PR-21 | Robustez: auditoría de tests, comentarios, SOLID y README | Polish | PR-19, PR-20 | M4 |
| PR-22 | Paleta cálida decidida (sólo `lib/core/theme/app_colors.dart`) | Design | — | M4 |

M4 es el hito de la segunda cola: **app robusta y escalable**, con el criterio del perfil de Pragma y SOLID aplicado sobre lo que ya funciona. **PR-22 no depende de nada**: la paleta ya está decidida (`04-pr-15-21.md` § Log, L3) y se aplica en un archivo, así que puede entrar en cualquier momento de la cola. PR-19 y PR-20 son paralelos entre sí; todo lo demás es estrictamente secuencial y **PR-15 bloquea a los seis primeros** (ver `plans/plan/04-pr-15-21.md`, «Reglas de esta cola» y «Riesgo por PR»).

La columna `Milestone` mapea cada PR a los tres hitos de `plans/scope.md` §7: **M1** funcional, **M2** señales del perfil, **M3** pulido. Un PR puede aportar a dos hitos, y las tres filas mixtas lo dicen: `M1/M2` en PR-05 y PR-08 (el filtro de búsqueda entra con el listado de M1 pero `plans/scope.md` §7 lo ubica en M2) y `M2/M3` en PR-11 (los estados se cierran con la suite de M2; la accesibilidad —semántica, tamaños táctiles y contraste— es el pulido de M3). **El primer hito que se revisa es M1**, completo y corriendo en ambas plataformas.

PR-06 y PR-07 dependen sólo de PR-02 y son independientes entre sí: se pueden tomar en paralelo o en cualquier orden, siempre antes de PR-08.

PR-03, PR-04 y PR-05 no tienen UI: se verifican con `fvm flutter test` y dejan la app compilando. PR-08 es el primer PR donde algo se ve en pantalla además del splash.

**Versiones.** Los rangos viven en `plans/stack.md` §1 y se fijan en **PR-01** con `fvm flutter pub add`: `pubspec.yaml` (rango) y `pubspec.lock` (resolución exacta) quedan como única fuente de verdad, y ningún PR posterior los vuelve a tocar. Los paquetes sin versión verificada —`google_fonts`, `flutter_launcher_icons` y `fvm`— se escriben como **versión a resolver en PR-01**: este plan no inventa números.

---

## Functional Requirements Coverage

| # | Requirement | Implementing PRs |
|---|---|---|
| FR-1 | Splash: fondo blanco, texto `Michi Wiki` centrado y logo de gato debajo; sin red; navega al landing tras ~1,2 s | PR-06 (pantalla + timer + `context.go(AppRoutes.breeds)`), PR-07 (`app_network_image` no interviene: el logo es asset local), PR-11 (semántica del logo), PR-14 (animación de entrada con `AnimationController`, respetando `MediaQuery.disableAnimations`) |
| FR-2 | `GET https://api.thecatapi.com/v1/breeds` con header `x-api-key`, parseo tolerante, timeout, errores de `http` → `AppException` en un solo lugar | PR-03 (constantes, `env_keys`, `http.Client`, `api_headers`, `error_mapper`, `BreedsApi`), PR-04 (repositorio que lo expone) |
| FR-3 | Landing: grilla scrolleable (1, 2 o 3 columnas según ancho, FR-9) de tarjetas con nombre + `Más...`, foto, `País de origen` + `Inteligencia`. La fila de pie de la tarjeta usa **`País de origen`**; el detalle usa `Nombre del País` (FR-5): son dos labels distintos para el mismo campo. **Fallback explícito:** sin foto (`image` ausente en 41/107) → placeholder del design system; sin `Inteligencia` (`intelligence` ausente en 107/107) → **la celda no se dibuja** y la otra ocupa el ancho completo; con las dos celdas vacías no se dibuja la fila de pie y la tarjeta conserva su alto de rejilla (PR-20) | PR-07 (`breed_card`, `info_row`, `app_network_image`), PR-08 (grilla), PR-11 (estados), PR-19 (scroll, esqueletos), PR-20 (vacíos ocultos) |
| FR-4 | ~~Búsqueda por nombre en memoria con debounce de 250 ms~~ **Superado por FR-11 (PR-17/PR-18):** la búsqueda va contra `GET /v1/breeds/search?q=`, coincidencia parcial sobre el nombre, con debounce de 500–1000 ms en un token y **cero filtrado en memoria**. Placeholder `Buscar por raza`; sin resultados → `No se encontraron razas para "{consulta}"` | PR-05 (histórico: `breedsSearchQueryProvider`), PR-17 (`search`), PR-18 (`breedsAppliedQueryProvider` + la máquina de estados), PR-19 (campo y estado vacío) |
| FR-5 | Detalle: barra con volver + nombre; foto fija de alto `min(50 % de la altura disponible, 360 lógicos)` — en landscape `min(40 %, 280 lógicos)` — y zona scrollable con descripción y filas etiquetadas **`Nombre del País`**, `Inteligencia`, `Adaptabilidad`, `Tiempo de vida`, que conserva al menos 200 lógicos de alto. **Fallback explícito:** sin foto → placeholder en la zona fija; `Inteligencia`/`Adaptabilidad`/`origin` ausentes → **la fila no se dibuja** (ni label, ni `—`, ni alto reservado), y una descripción vacía no dibuja su bloque ni su separación (PR-20); `life_span` se muestra crudo, sin parsear. El `id` llega como path parameter de `/breeds/:id`; desde PR-18 la pantalla pinta la semilla de la lista y refresca con el endpoint (FR-12), no una lectura pura de la lista | PR-09 (pantalla, zonas), PR-10 (barra adaptativa), PR-18 (semilla y provider), PR-20 (vacíos ocultos) |
| FR-6 | Loading, error con reintento (`ref.invalidate`) y vacío por búsqueda; detalle cubre raza no encontrada | PR-07 (`error_view`, `empty_view`), PR-08 y PR-09 (`AsyncValue.when`), PR-11 (auditoría de los tres estados) |
| FR-7 | Componentes nativos: Cupertino en iOS, Material en Android, una sola capa adaptativa en `shared/ui/adaptive.dart` | PR-07 (helper), PR-10 (ramas por plataforma en barra, volver, búsqueda, transición, refresco y diálogo) |
| FR-8 | Entrega: repositorio público con README de instalación/ejecución | PR-12 (README). El push y el cambio de visibilidad quedan fuera de este plan: son decisión del humano |
| FR-9 | Layout adaptativo por **ancho lógico**: breakpoints `compact` <600, `medium` 600–1024, `expanded` >1024; el listado pasa de **1 a 2 a 3 columnas** con `LayoutBuilder` + `GridView`; el detalle no rompe en landscape ni con escala de texto grande (foto `min(50 %, 360)` / landscape `min(40 %, 280)`, información con ≥200 lógicos) | PR-08 (grilla del landing), PR-09 (detalle adaptativo), PR-10 (ramas de plataforma) |

> **Key invariant (reemplazado en PR-20):** un campo ausente nunca rompe la UI y **no se dibuja**: ni fila, ni celda, ni label, ni descripción, ni `—` —`AppStrings.emptyValue` se borró—. Ninguna pantalla muestra `null` ni un valor de relleno, ninguna tarjeta cambia de alto por un dato faltante en la grilla (el alto de la fila de pie se reserva) y ninguna raza se filtra de la lista porque le falte un dato. `Breed.fromJson` tolera `null` y claves ausentes; la UI decide cómo se ve un vacío, el parser no.

> **Segunda cola — qué FR quedan superados.** FR-3, FR-4, FR-5 y FR-9 describen la app de PR-01 a PR-14 y **dejan de ser la especificación** en los puntos que toca PR-15 a PR-21. Lo que cambia, con su PR: la búsqueda pasa de filtro en memoria a `GET /v1/breeds/search?q=` con debounce de 500–1000 ms ajustado en dispositivo (FR-4 → **FR-11**); el listado pasa a paginarse de a 25 con carga automática al scrollear (FR-3 → **FR-10**); el detalle deja de resolver el `id` contra la lista y pasa a pedirlo con la lista como semilla (FR-5 → **FR-12**); un dato ausente deja de escribirse `—` y pasa a **no dibujarse** (FR-3, FR-5 y el *key invariant* de arriba → **FR-14**); y el layout gana el piso de 2 columnas en landscape (FR-9 → sigue vigente con esa excepción). FR-1, FR-2, FR-6, FR-7 y FR-8 no cambian.

| # | Requirement (segunda cola) | Implementing PRs |
|---|---|---|
| FR-10 | Listado paginado: páginas de 25 contra `/v1/breeds`, carga automática al acercarse al final, `hasMore` derivado del total del servidor, esqueletos mientras carga y sin vaciar la lista por un error de página siguiente | PR-17 (`BreedsPage`, headers), PR-18 (`loadMore`), PR-19 (scroll, esqueletos) |
| FR-11 | Búsqueda **en el servidor** por nombre de raza con `GET /v1/breeds/search?q=`, debounce de 500–1000 ms en un único token ajustable en dispositivo (`AppDurations.searchDebounce`), paginada con la misma máquina de estados que la lista, cero filtrado en memoria; sin resultados → `No se encontraron razas para "{consulta}"` | PR-15 (contrato medido), PR-17 (`search`), PR-18 (debounce y estado), PR-19 (campo y estado vacío) |
| FR-12 | Detalle por `id`: `GET /v1/breeds/{id}`, pintado inmediato con lo que ya traía la lista y refresco con la respuesta; si el request falla se conserva lo de la lista y no hay pantalla de error | PR-17 (`fetchById`, caché), PR-18 (`breedDetailProvider`), PR-20 (pantalla) |
| FR-13 | Caché de 1 hora en memoria para las páginas de la lista y el detalle por `id`, sin dependencia nueva, con reloj inyectable; no cachea búsquedas ni errores, y el pull-to-refresh la limpia | PR-17 (`CachedBreedsRepository`) |
| FR-14 | Dato vacío = dato oculto: ninguna fila, celda ni descripción se dibuja sin valor, y `—` desaparece de la app | PR-20 (detalle, tarjeta, `InfoRow`) |

---

## Trazabilidad del enunciado

El enunciado es una prueba técnica. Sus seis requisitos, citados literalmente, y dónde los cubre este plan:

| # | Requisito del enunciado | Dónde se cumple (FR / PR) | Estado |
|---|---|---|---|
| 1 | Consumir `https://api.thecatapi.com/v1/breeds` usando el header `x-api-key` o el query param `api_key` | FR-2 · PR-03 (`BreedsApi` agrega `x-api-key` con la key que recibe por constructor), PR-04 | Cubierto |
| 2 | Documentación asociada `https://developers.thecatapi.com/` | FR-2 · PR-12 (el README cita la doc de la API y el endpoint usado) | Cubierto |
| 3 | Mostrar la información según el mockup de 4 pantallas | FR-1, FR-3, FR-4, FR-5, FR-6 · PR-06, PR-07, PR-08, PR-09 | Cubierto |
| 4 | La app debe estar en un repositorio público | FR-8 · PR-12 deja el README listo; el cambio de visibilidad no lo ejecuta ningún PR | Fuera de alcance (decisión del humano) |
| 5 | Enviar la URL del repositorio como resultado del ejercicio | FR-8 · PR-12 deja la sección "Repositorio" del README; el envío es del humano | Fuera de alcance (decisión del humano) |
| 6 | Utilizar componentes nativos para la plataforma de destino | FR-7 · PR-10 (ramas Cupertino y Material en `shared/ui/adaptive.dart`) | Cubierto |

> **Nota de alcance:** el repo hoy es privado y vacío. Ningún PR hace `git push` ni cambia la visibilidad. PR-12 escribe el README y la checklist de verificación; publicar y enviar la URL son pasos del humano, posteriores a PR-12.

---

## End-to-end User Flows

### Flow A — Del splash al landing con búsqueda (FR-1, FR-2, FR-3, FR-4, FR-6)

```
App arranca (main.dart → ProviderScope → app.dart → MaterialApp.router + routerConfig)
  └─ / → SplashScreen                                         [FR-1]
       ├─ fondo blanco, texto "Michi Wiki" centrado
       ├─ logo de gato debajo (asset local, cero red)
       ├─ animación de entrada (PR-14), anulada si MediaQuery.disableAnimations
       └─ Timer(AppDurations.splash = 1,2 s)
            └─ if (!mounted) return;  context.go(AppRoutes.breeds)

LandingScreen monta y escucha breedsNotifierProvider          [FR-3][FR-6][FR-10]
  └─ BreedsNotifier.build() → página 0 de la query aplicada
       └─ breedsRepositoryProvider (CachedBreedsRepository)
            └─ RemoteBreedsRepository → BreedsApi → http.Client
                 ├─ apiHeaders(): agrega x-api-key (key inyectada) [FR-2]
                 └─ error_mapper: http.ClientException / SocketException /
                                  TimeoutException / status → AppException

  ├─ AsyncLoading  → esqueletos de tarjeta (sin spinner)           [FR-6][FR-10]
  ├─ AsyncError    → mensaje por tipo + "Reintentar"
  │                    └─ tap → ref.invalidate(breedsNotifierProvider)
  │                         └─ vuelve a AsyncLoading → refetch
  └─ AsyncData(BreedsState) → BreedGrid sobre CustomScrollView
       ├─ encabezado con campo de búsqueda (adaptativo)         [FR-11][FR-7]
       │    └─ onChanged → breedsSearchQueryProvider.set(texto crudo)
       │         └─ breedsSearchDebouncedProvider: StreamController + Timer
       │              └─ breedsAppliedQueryProvider (trim, máx. 30): la entrada
       │                   └─ GET /v1/breeds/search?q=…&page=0&limit=25   [FR-11]
       │                        └─ NO hay filtro en memoria: la búsqueda es el
       │                           mismo estado, con la query como input
       └─ BreedGrid: 1/2/3 columnas según ancho, piso de 2 en landscape  [FR-9]
            ├─ una BreedCard por raza
            │    ├─ fila superior:  "Nombre Raza" (Breed.name) ...... "Más..."  [FR-3]
            │    ├─ medio:          foto (app_network_image + placeholder)
            │    └─ fila inferior:  "País de origen" .. "Inteligencia" (sólo con valor)
            └─ al acercarse al final → loadMore() → página siguiente  [FR-10]
                 └─ mientras llega: tres esqueletos en el footer

  └─ query sin coincidencias → AsyncData(items vacío) → empty_view      [FR-11][FR-6]
       └─ mensaje `No se encontraron razas para "{consulta}"` (nunca lista en blanco)
```

### Flow B — Del landing al detalle con foto fija (FR-2, FR-5, FR-6)

```
Desde BreedCard el usuario toca "Más..." en la tarjeta de una raza
  └─ context.push(AppRoutes.breedDetail(breed.id))   →  /breeds/:id
       └─ BreedDetailScreen(id del path parameter)            [FR-5]
            └─ ref.watch(breedDetailProvider(id))               [FR-12]
                 ├─ loading con la raza en la lista (semilla):
                 │    pinta el registro que el usuario tocó, en el layout final
                 ├─ loading sin semilla (deep link):
                 │    indicador adaptativo
                 ├─ data: el registro del endpoint confirma el de la lista
                 ├─ error con semilla:
                 │    se conserva la raza de la lista, sin pantalla de error
                 ├─ error sin semilla:
                 │    ├─ 404      → "Raza no encontrada" + acción de volver   [FR-6]
                 │    └─ otro     → mensaje por tipo + "Reintentar"
                 │                   └─ ref.invalidate(breedDetailProvider(id))
                 └─ cualquier error: si es 429, abre el cooldown compartido

Layout del detalle (el invariante central)
  ┌────────────────────────────────┐
  │ <  [barra adaptativa]  Nombre  │  fijo   (CupertinoNavigationBar / AppBar)
  ├────────────────────────────────┤
  │                                │
  │            FOTO                │  fijo: min(50% disponible, 360)
  │      (no scrollea nunca)       │  landscape: min(40%, 280)
  ├────────────────────────────────┤
  │ Nombre Raza          <valor>   │  ↕ scrollable (≥200 lógicos)
  │ "Nombre del País"    <valor>   │  ↕ scrollable
  │ "Inteligencia"       <valor>   │  ↕ scrollable
  │ "Adaptabilidad"      <valor>   │  ↕ scrollable
  │ "Tiempo de vida"     <valor>   │  ↕ scrollable
  │ descripción completa           │  ↕ scrollable
  └────────────────────────────────┘
       └─ scrollear mueve SÓLO la mitad inferior
```

> **Key invariant:** la foto del detalle vive **fuera** del scrollable. Arriba un `SizedBox` (o `ConstrainedBox`) de alto calculado —`min(50% de la altura disponible, 360)` vertical y `min(40%, 280)` en landscape, nunca un `50%` fijo— con `app_network_image`; abajo un `SingleChildScrollView` (o `CustomScrollView`) con descripción y filas de datos, que conserva al menos 200 lógicos. Si alguien mete la foto dentro del scrollable "para que se vea más grande" o vuelve al `50%` fijo, rompe FR-5 y el PR se rechaza.

---

## Running the full project

```bash
# 0. SDK del proyecto (una sola vez): deja .fvmrc versionado y .fvm/ ignorado
fvm install 3.50.2 && fvm use 3.50.2
fvm flutter --version                 # debe informar 3.50.2 / Dart 3.14.2

# 1. Crear el .env local y completar THECATAPIKEY (una sola vez; .env está en .gitignore)
cp .env.example .env

# 2. Resolver dependencias (única fuente de versiones: pubspec.yaml, fijado en PR-01)
fvm flutter pub get

# 3. Análisis estático con very_good_analysis
fvm flutter analyze

# 4. Suite completa (sin red: todos los tests inyectan FakeBreedsRepository,
#    MockClient y una factory de imágenes falsa)
fvm flutter test

# 5. Cobertura: lcov.info, HTML con genhtml y los dos gates de plans/test_coverage.md
fvm flutter test --coverage
fvm dart run cover check --min-coverage 80 --exclude-generated

# 6. Dispositivos disponibles
fvm flutter devices

# 7. Correr en simulador iOS y en emulador Android pasando la key por --dart-define-from-file
fvm flutter run --dart-define-from-file=.env -d <id-del-simulador-ios>
fvm flutter run --dart-define-from-file=.env -d <id-del-emulador-android>

# 8. Build de release (necesita el permiso INTERNET del manifest de src/main)
fvm flutter build apk --dart-define-from-file=.env

# 9. Cambiar de key de build: editar THECATAPIKEY en el .env local y volver a correr con el mismo flag
```

**Sin `--dart-define-from-file=.env` la app compila y arranca igual**, pero no autentica: `EnvKeys.ensureConfigured()` corta con `EnvConfigException`. El flag es el único canal de la key: no hay asset de `.env`, ni lector de entorno en runtime, ni un paso de `cp` obligatorio para que el build funcione.

**El codegen existe desde PR-16.** `fvm dart run build_runner build` es el paso de regeneración tras cambiar un modelo `@freezed` o un provider `@riverpod`; los `.g.dart` y `.freezed.dart` **se versionan** para que un clon limpio compile sin un paso extra, y `analysis_options.yaml` los excluye del análisis y del gate de cobertura (`--exclude-generated`). Detalle y criterio en `plans/plan/04-pr-15-21.md` § PR-16 y en `plans/stack.md`.

`fvm flutter run -d chrome`, `-d macos` y cualquier target desktop o web no aplican: esas plataformas no existen.

---

## Architecture decisions — quick reference

| Decision | Rationale |
|---|---|
| Riverpod con `riverpod_generator` (PR-16) | Los providers pasan a `@riverpod`: el generador escribe el tipo del provider y el `Ref`, y la migración fue provider por provider, conviviendo los dos estilos en el mismo grafo mientras duró. Con paginación, búsqueda y detalle el grafo creció y la escritura manual pasó a ser el costo dominante |
| Codegen: `freezed` + `riverpod_generator` + `build_runner` (PR-16); **`json_serializable` sigue fuera** | El modelo y el estado del listado (`BreedsPage`, `BreedsState`) son data-only: `const`, `copyWith`, `==`/`hashCode` generados, sin tocar call sites. El `fromJson` tolerante se queda escrito a mano y visible, así que `json_serializable` no tiene trabajo que hacer. Los generados se versionan; `analysis_options.yaml` los excluye del análisis y del gate |
| `http` en vez de un cliente con interceptores | Un endpoint, una llamada por carga y sin refresh de token: no hacen falta interceptores ni jerarquía tipada por status. El header vive en `api_headers.dart` y el mapeo a `AppException` en `error_mapper.dart`, los dos escritos a mano; `package:http/testing.dart` trae `MockClient`, así que el cliente real se testea sin red real y sin paquete de mocking |
| `--dart-define-from-file=.env` para la key | El repo es público: una key escrita en un `.dart` se filtra con el primer push, así que el valor vive en un `.env` gitignoreado y entra en la compilación con `--dart-define-from-file=.env`. La clave existe en **una sola copia** (`String.fromEnvironment('THECATAPIKEY')` en `env_keys.dart`) y llega a `BreedsApi` por constructor, así que ningún test toca `.env`. Un clon limpio **compila y arranca**; sólo no autentica. Costo asumido: el valor viaja dentro del IPA/APK, extraíble como cualquier credencial de cliente, y el README lo dice en una línea en vez de fingir que es un secreto. **Alternativas rechazadas:** (a) cargar el `.env` como asset de Flutter con un paquete lector de entorno — rompe el build en un clon limpio porque el asset gitignoreado no existe, y arrastra el defecto de assets con nombre que empieza con punto (Flutter `3.50.0`, corregido en `3.50.2`); (b) un literal en el código o como `defaultValue` de `String.fromEnvironment` — se filtra con el primer push a un repo público |
| Sin pantalla de configuración de la key y sin almacenamiento seguro: la key entra sólo por `--dart-define-from-file=.env` | El mockup del enunciado define las pantallas y una pantalla extra de configuración no está entre ellas: agregarla es más riesgo que valor para el entregable (suma estado, persistencia y errores de Keychain/Keystore a un alcance que no los pide). El secreto se inyecta en la compilación —`String.fromEnvironment('THECATAPIKEY')` en `env_keys.dart`, nunca escrito en el código— y si llega vacío `EnvKeys.ensureConfigured()` corta el arranque en `main()` con `EnvConfigException`, cuyo mensaje manda a correr con el flag; el README es el único camino de setup y no hay entrada de key dentro de la app |
| `go_router` con las rutas declaradas en `app_router.dart` y los paths en `app_routes.dart` | Escalabilidad: una tabla de rutas central hace que agregar un destino sea una entrada en `routes:` más una constante tipada, sin tocar pantallas ni propagar builders por el árbol. El detalle entra por `/breeds/:id` como path parameter y se resuelve contra la lista ya cargada, así que hay URL real por pantalla sin sumar un solo request. Las rutas anidadas, las guardas y los deep links, si el producto los pide, llegan sobre la misma tabla, no como una migración posterior |
| Un `MethodChannel` crudo con wrapper tipado (PR-13) | Un solo método (`isPowerSaveMode`) no paga `pigeon` ni codegen. `PowerSaveService` esconde el `String` del canal y trata `MissingPluginException` como `false`, así que una plataforma sin implementación no rompe la app |
| `flutter_launcher_icons` para el icono (PR-14) | Un archivo de origen (`assets/images/icono-app.png`) y una entrada en `pubspec.yaml` generan iOS y el adaptativo de Android; no se versionan decenas de PNG por plataforma |
| Atomic Design sólo dentro de `lib/shared/ui/{atoms,molecules,organisms}` | La estructura global es feature-first; átomos, moléculas y organismos describen el sistema de diseño sin imponerle a la app una carpeta por nivel de composición (`plans/stack.md` ADR-11) |
| Gate de cobertura con `fvm flutter test --coverage` + `genhtml` + `cover check` | `cover check` da el umbral global de 80 %; el 90 % de `lib/core/` y `breeds/{data,application}` sale de un script propio que lee `coverage/lcov.info`, porque `cover check` no acepta umbrales por directorio (`plans/test_coverage.md` Fase 3) |
| `cached_network_image` con factory inyectable | Las fotos son remotas y el landing scrollea: cache en disco y placeholder sin escribir un widget de imágenes con estado propio. El `ImageProvider` sale de `networkImageFactoryProvider`, que los tests overridean con `MemoryImage`, y se decodifica a `memCacheWidth` (ancho lógico × DPR, tope 1080) porque el CDN no acepta parámetros de tamaño |
| `google_fonts` para Source Serif 4 + Inter | Es la única forma de cumplir el design system §3 sin versionar `.ttf`: las fuentes se resuelven en runtime y, si no están disponibles, caen a la familia de la plataforma sin bloquear la primera pintura |
| `LayoutBuilder` + `GridView` con tres breakpoints | El listado es la pantalla que más cambia entre un teléfono y una tablet: 1/2/3 columnas según ancho lógico, sin una segunda pantalla ni un layout adaptativo de plataforma |
| `very_good_analysis` como único linter | Un solo set de reglas; se quita `flutter_lints` para no correr dos configuraciones en paralelo |
| Adaptativo por plataforma en una sola capa (`shared/ui/adaptive.dart`) | Cada pieza tiene dos ramas concretas por widget, no un tema global ni un `AdaptiveScaffold` que fabrica un tercer look. Una sola pantalla por feature |
| `Theme.of(context).platform` en widgets, `Platform.isIOS` sólo fuera del árbol | El primero respeta overrides de tema en tests; el segundo es seguro únicamente porque no hay build web |
| Sin almacenamiento local | No hay favoritos, historial ni offline en el alcance: la lista vive en memoria mientras la app corre. Agregar persistencia sería otra implementación de `IBreedsRepository` |
| Sin internacionalización formal | La UI está en español y los datos llegan en inglés tal como los entrega la API; no hay `flutter_localizations` ni ARB porque no hay segundo idioma de UI. La búsqueda trabaja sobre el nombre en inglés |
| Detalle sembrado + `GET /breeds/{id}` | La pantalla pinta lo que la lista ya trae y lo confirma con el endpoint: cero parpadeo al abrir una tarjeta, y si el request falla el usuario se queda con el registro que tocó. El detalle tiene su propio provider (`breedDetailProvider(id)`), pero comparte repositorio, caché y cooldown con la lista |
| `AppException` `sealed` | El `switch` de la UI es exhaustivo: agregar un subtipo nuevo rompe la compilación en el lugar exacto donde hay que decidir el mensaje. Por eso `429` llega como `ServerException(429)` y no como un cuarto subtipo |
| `intelligence` y `adaptability` como `int?` aunque esta key nunca los devuelva | El contrato de la API los admite en el schema completo (planes Startup/Enterprise) y el enunciado los pide en pantalla. Declararlos opcionales cuesta dos líneas y hace que una key de plan full no requiera tocar el modelo; mientras no llegan, **la UI no dibuja esas filas** (PR-20), sin inventar ni derivar valores de otros campos |
| Fake sólo en `test/fakes/`, nunca en `lib/` | Los tests no tocan la red y la app no arranca con datos inventados: si no hay red hay error con reintento, que es el comportamiento correcto |
