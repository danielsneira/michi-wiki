# Plan de Cobertura de Tests — Catbreeds (michi_wiki)

> Derivado de `plans/plan/00-index.md` y de los cuatro documentos de PR (`plans/plan/01-pr-01-05.md`, `plans/plan/02-pr-06-12.md`, `plans/plan/03-pr-13-14.md` y **`plans/plan/04-pr-15-21.md`**, que cubre PR-15 a PR-22), con la arquitectura en `plans/architecture/{00-overview,01-bootstrap,02-model-and-network,03-navigation-ui}.md`. La primera cola va de **PR-01 a PR-14** (canal nativo en PR-13, icono y splash animado en PR-14) y la **segunda, vigente, de PR-15 a PR-22**: contrato re-medido, codegen, paginación y búsqueda en el servidor, detalle por `id`, caché de 1 h, datos vacíos ocultos y paleta. **No hay PR de ajustes ni de almacenamiento seguro**: la key entra únicamente por `--dart-define-from-file=.env`, no hay pantalla que la pida y no hay secreto persistido que testear. La navegación es **`go_router`** con los paths `/`, `/breeds` y `/breeds/:id`, no `Navigator` con rutas nombradas.
> `flutter_test` y lo que ya trae el SDK o el propio `http` (`package:http/testing.dart`); **ningún paquete de mocking y ningún test abre un socket**. Los dobles siguen siendo **clases escritas a mano**: el codegen de PR-16 genera modelos y providers, no fakes, así que la regla de `plans/architecture/01-bootstrap.md` no cambia. El cliente HTTP se sustituye con `MockClient`, que viene con `http`.
>
> **Idioma en el código.** Las tablas de casos de este documento están en español porque son prosa para el lector; lo que se escribe en código va en **inglés**.
> Todo nombre de `test(` y de `group(`, todo `reason:` y todo nombre de archivo de test (`breed_test.dart`, `breeds_api_test.dart`) se escribe en inglés: la tabla se lee en español y se escribe en inglés, sin traducir el nombre del test.
> El español queda reservado para dos cosas: la prosa de los `.md` y el copy de UI, que vive como constantes en `app_strings.dart` y nunca como literal dentro de un widget (`plans/architecture/03-navigation-ui.md`, «Convenciones de idioma»).

## Estado actual

> **Actualizado tras PR-14.** El párrafo de abajo describe el primer día del repo y queda como registro histórico: hoy la suite tiene los helpers y fixtures de la Fase 1, las secciones 2a a 2j completas, y suma la Fase 4 de la segunda cola (PR-15 a PR-22). Los números vigentes están en §10 de `plans/pendientes.md` (248 casos, global 91.23 %, `lib/core/` en 73.85 % — por debajo de su 90 %) y en la Fase 4 de este documento.

- **1 archivo de test** (`test/widget_test.dart`) con **1 caso**: `Counter increments smoke test`, el smoke test que genera `fvm flutter create`. **0 casos sobre código de la app**: el test monta `MyApp` y verifica un contador (`find.text('0')`, `find.byIcon(Icons.add)`); la app que vamos a construir no tiene contador
- `lib/` sólo tiene el `main.dart` del template (la app del contador). No existe `lib/core/`, `lib/features/` ni `lib/shared/`: no hay nada más que testear todavía
- **Cobertura: no medida todavía.** Nunca se corrió `fvm flutter test --coverage`; no hay número que reportar y este documento no inventa uno
- `test/widget_test.dart` **se borra** en la Fase 1. No se "adapta": no aporta ninguna aserción sobre código propio y su `MyApp` desaparece en PR-01
- **Faltan los dos fixtures.** No existe `test/fixtures/` todavía. `breeds.json` será una copia **sin editar** del payload real de 107 razas (`/tmp/michi-api/breeds.json`, `plans/api_reference.md` §8); `breeds_full_schema.json` será una muestra sintética de 3 razas con el full breed schema poblado (`plans/api_reference.md` §9). Los crea la Fase 1 de este plan, y los casos que dependen de ellos (2a, 2b y 2g) no se pueden escribir antes

## Estructura objetivo

```text
test/
├── helpers/                                       # (nuevo)
│   ├── fakes.dart                                 # (nuevo) FakeBreedsRepository, FakeBreedsApi, breeds de prueba
│   └── pump_app.dart                              # (nuevo) pumpApp() con ProviderScope + overrides + MaterialApp.router (GoRouter) + factory de imágenes falsa
├── fixtures/                                      # (nuevo)
│   ├── breeds.json                                # (nuevo) payload real de 107 razas, copia sin editar
│   └── breeds_full_schema.json                    # (nuevo) 3 razas con el full breed schema poblado
├── core/
│   ├── models/breed_test.dart                     # (nuevo) PR-03
│   ├── network/breeds_api_test.dart               # (nuevo) PR-03 — MockClient de package:http/testing.dart
│   ├── navigation/app_router_test.dart            # (nuevo) PR-08/PR-09 — go_router: paths, :id y back
│   └── platform/power_save_service_test.dart      # (nuevo) PR-13
├── features/
│   ├── breeds/
│   │   ├── data/remote_breeds_repository_test.dart    # (nuevo) PR-04
│   │   ├── application/breeds_notifier_test.dart      # (nuevo) PR-05
│   │   ├── application/breeds_search_test.dart        # (nuevo) PR-05
│   │   ├── presentation/landing_screen_test.dart      # (nuevo) PR-08
│   │   └── presentation/breed_detail_screen_test.dart # (nuevo) PR-09
│   └── splash/presentation/splash_screen_test.dart    # (nuevo) PR-06 (+PR-14 animación)
└── widget_test.dart                               # (borrar) smoke test del template
```

**Cobertura por PR.** PR-03 → `breed_test` + `breeds_api_test`; PR-04 → `remote_breeds_repository_test`; PR-05 → `breeds_notifier_test` + `breeds_search_test`; PR-06 → `splash_screen_test`; PR-08 → `landing_screen_test` + el caso de tap de `app_router_test`; PR-09 → `breed_detail_screen_test` + los casos de `:id` y back de `app_router_test`; PR-13 → `power_save_service_test`; PR-14 → dos casos nuevos en `splash_screen_test` (animación activa y `MediaQuery.disableAnimations`), sin test automatizado para el icono porque es un asset generado por `flutter_launcher_icons` y se verifica en simulador y emulador. PR-01 y PR-02 no llevan archivo propio: se validan con `fvm flutter analyze` y con los textos y excepciones que asertan PR-08 y PR-09 (todo literal sale de `app_strings.dart`). PR-07, PR-10 y PR-11 tampoco: sus widgets, sus dos ramas de plataforma y los tres estados se asertan desde `landing_screen_test` y `breed_detail_screen_test` (casos marcados PR-07/PR-10/PR-11), que absorben `test/shared/ui/adaptive_test.dart` de PR-10 y `test/shared/ui/breeds_states_test.dart` de PR-11 sin duplicar pantallas. PR-12 es README: sin test.

**Dos nombres de archivo, a propósito.** `test/helpers/fakes.dart` consolida el `test/fakes/fake_breeds_repository.dart` que declara PR-04 (mismo fake de §8, más `FakeBreedsApi` y los datos de prueba, en una sola fuente) y `breeds_search_test.dart` cubre el `breeds_search_provider_test.dart` de PR-05 (`BreedsSearchQuery` + `filteredBreedsProvider` son un solo tema). Las rutas de `lib/` no cambian: son exactamente las de `plans/architecture/00-overview.md` (mapa de `lib/`) y `plans/plan/00-index.md` (qué PR toca cada archivo).

## Fases

### Fase 1 — Helpers compartidos

> Prerrequisito de toda la Fase 2: sin estos archivos no se escribe ningún test de feature.

#### `test/helpers/fakes.dart`

Los dobles deterministas (sin `DateTime.now()`, sin `Random`, sin `sleep`) y los datos de prueba, en un solo archivo:

| Elemento | Qué es |
|---|---|
| `testBreeds` | 4 `Breed` fijas: `Persian` (Iran), `Persian Chinchilla` (Iran), `Siamese` (Thailand), `Bengal` (United States). `Persian` con `imageUrl` poblado y los puntajes **presentes** (`intelligence: 5`, `adaptability: 4`); `Bengal` con `imageUrl: null`; `Persian Chinchilla` **mixta**: `intelligence: 3` presente y `adaptability: null`. Es la única forma de que un widget test vea los dos casos sin depender del fixture de red |
| `FakeBreedsRepository` | Copia literal del fake de `plans/plan/01-pr-01-05.md` (PR-04): `breeds`, `AppException? error`, `int fetchCalls`. Incrementa `fetchCalls` y devuelve la lista o lanza el error |
| `FakeBreedsApi` | `implements BreedsApi`. Cada instancia declara qué lanza: `NetworkException`, `ServerException(500)`, `ParseException` o nada. Cuenta `fetchCalls` |

**Regla de red, aplicada en todo el plan.** Tres niveles, ninguno toca la red:

1. Encima de `BreedsApi` (repositorio, notifier, búsqueda, pantallas) todo corre con `FakeBreedsRepository` inyectado por `breedsRepositoryProvider.overrideWithValue(...)` dentro del `ProviderScope`. `FakeBreedsApi` se usa sólo donde `BreedsApi` es una dependencia inyectada, o sea en `RemoteBreedsRepository`.
2. `breeds_api_test.dart` es el único test que ejercita el `BreedsApi` real, y lo hace sobre el `MockClient` de `package:http/testing.dart` inyectado en el constructor. **No hay adaptador de transporte que mockear y no hace falta ningún paquete de mocking**: `MockClient` viene con `http`, recibe una función que ve el `http.Request` —así se asierta el header `x-api-key`— y devuelve el `http.Response` preparado. Ningún test construye un `http.Client` real.
3. **Las imágenes tampoco salen a la red.** `AppNetworkImage` no construye su `ImageProvider`: lo pide a `NetworkImageFactory`, que en producción devuelve `CachedNetworkImageProvider` y en tests devuelve `MemoryImage` de un PNG 1×1. `pumpApp` instala ese override por defecto. Sin él, `cached_network_image` intentaría HTTP real y platform channels en un widget test: colgaría o fallaría, y la suite dejaría de ser reproducible.

**Ningún test lee la key desde `.env`.** No hay lector de archivos de entorno en el proyecto: la clave es `const String catApiKey = String.fromEnvironment('THECATAPIKEY')`, vacía en el entorno de test. Ningún test lee `EnvKeys`; la key llega a `BreedsApi` por constructor con el literal falso `'test-key'`, y el header `x-api-key` se compara contra ese valor.

#### `test/helpers/pump_app.dart`

```dart
// PNG 1×1 transparente, 68 bytes: el "servidor de imágenes" de toda la suite.
const _testPngBytes = <int>[/* … */];

Future<void> pumpApp(WidgetTester tester, {
    String initialLocation = AppRoutes.splash,
    RouterConfig<Object>? routerConfig,          // por defecto: buildAppRouter()
    List<Override> overrides = const [],
    TargetPlatform platform = TargetPlatform.android}) async {
  // ProviderScope(overrides: [
  //   networkImageFactoryProvider.overrideWithValue(_memoryImageFactory), // SIEMPRE
  //   appRouterProvider.overrideWithValue(router),                        // el mismo que se asierta
  //   ...overrides,
  // ]) + MaterialApp.router(theme: AppTheme.light.copyWith(platform: platform),
  //                         routerConfig: router)
}
```

`overrides` es la vía de inyección de cada caso: casi siempre `breedsRepositoryProvider` y, en los casos del canal nativo, `powerSaveServiceProvider`; en el test de red se inyecta directamente el `BreedsApi` con su `MockClient`. `pumpApp` **agrega siempre** el override de `networkImageFactoryProvider` con una factory que devuelve `MemoryImage(_testPngBytes)`: ningún widget test pide una foto por HTTP ni necesita los platform channels de `cached_network_image`. Un caso puntual puede reemplazarlo pasando su propio override.

El árbol lo arma `MaterialApp.router` con el `GoRouter` real de `lib/core/navigation/app_router.dart` (`buildAppRouter()`): no hay `onGenerateRoute` ni `home`, porque la navegación es una **tabla de paths**. La pantalla con la que arranca un caso se elige con `initialLocation` (`/breeds`, `/breeds/pers`), no montando el widget a mano. Cuando el caso necesita navegar de verdad, se toca el widget y se asierta la **location resultante sobre el router inyectado** (`router.routerDelegate.currentConfiguration.uri.path`), más la pantalla que quedó montada. Ahora las locations existen y son el contrato (`/`, `/breeds`, `/breeds/:id`): lo que no se hace es escribir un path a mano en una pantalla ni comparar contra un `String` armado en el test.

`pumpApp` **no** llama a `main()`: monta el árbol con `ProviderScope` y `MaterialApp.router`, así que `EnvKeys.ensureConfigured()` no corre en un widget test y la key vacía de `String.fromEnvironment` nunca se consulta. La única aparición de la key en un test es el literal falso `'test-key'` que recibe `BreedsApi` en 2b.

#### `test/fixtures/breeds.json`

Copia **sin editar** del payload real de `GET /v1/breeds`: 107 razas, medido el 2026-12-05. El archivo está en `/tmp/michi-api/breeds.json` y se copia tal cual (`plans/api_reference.md` §8). No se recorta, no se reformatea y no se le borran campos: su valor está en conservar las rarezas del contrato real —`image` **ausente** en 41 razas, `origin` null en 7, `life_span` sin separador en 7— que un fixture inventado nunca tendría.

- Lo leen `breed_test` (2a) y `breeds_api_test` (2b) con `File('test/fixtures/breeds.json').readAsStringSync()`; es el único uso de `dart:io` en los tests y **no abre un socket**.
- Ningún test lo escribe ni lo regenera en runtime: si el contrato cambia, se reemplaza a mano y se revisan los casos que lo leen.

#### `test/fixtures/breeds_full_schema.json`

Muestra chica —**3 razas**— con el **full breed schema poblado**: `intelligence`, `adaptability` y los demás puntajes 1–5 con valores, más los rasgos booleanos. Es el **único** fixture que ejercita el camino "el valor viene": `breeds.json` es una copia del payload real y, con una cuenta free, trae `intelligence` y `adaptability` ausentes en **107/107** (`plans/api_reference.md` §7a), así que por sí solo nunca prueba la rama con valor.

- **Es sintético y así se documenta en el propio archivo.** No es una copia de nada medido: no tuvimos una cuenta de plan pago (`plans/api_reference.md` §9). El `test/fixtures/README.md` lo dice, para que nadie lo confunda con el payload real ni lo cite como evidencia del contrato.
- **Misma forma que el endpoint**: array en la raíz, `image` anidado, `life_span` como string. La única diferencia con `breeds.json` es que los campos del full schema aparecen.
- **Tres registros, tres casos**: uno con **todos** los puntajes poblados, uno **mixto** (`intelligence` presente y `adaptability` ausente) y uno con los dos ausentes (control, igual al payload real).
- Lo leen `breed_test` (2a) para el parseo y `breed_detail_screen_test` (2g) para el render; los `testBreeds` con valor presente de `test/helpers/fakes.dart` salen de acá.

#### `test/widget_test.dart` — borrar

Se elimina el archivo completo y no se reemplaza por nada: la primera pantalla real (splash) se cubre en `2h`, y PR-01 cambia `main.dart` por `runApp(const ProviderScope(child: MichiWikiApp()))`.

**Verificar**: `fvm flutter analyze`

### Fase 2 — Tests unitarios y de widget (paralelos: sólo dependen de la Fase 1, en cualquier orden)

#### 2a. `Breed.fromJson`

**Archivo**: `test/core/models/breed_test.dart` · **PR**: PR-03 · **Cobertura**: parseo tolerante de FR-2 y defaults de §4

| Caso | Qué valida |
|------|------------|
| **Payload real completo**: `test/fixtures/breeds.json`, 107 razas | Recorre los 107 registros y **ninguno lanza**; en todos, `id`, `name`, `description` y `temperament` salen no vacíos. Es el invariante de `plans/api_reference.md` §4 y el criterio central de PR-03 |
| **Full schema poblado**: `test/fixtures/breeds_full_schema.json`, 3 razas | En los registros con puntajes, `intelligence`, `adaptability` y los demás puntajes 1–5 decodifican **con su valor** y ninguno queda `null` por accidente. Es el único fixture que prueba la rama "el valor viene" (`plans/api_reference.md` §9), porque el payload real trae esos campos ausentes en 107/107 |
| `image` **ausente** (el caso real de 41/107, ya incluido por el fixture), `image: null` y `image: {}` sin `url` | `imageUrl`, `imageWidth` e `imageHeight` quedan `null` en los tres casos y no se lanza ninguna excepción |
| `origin: null` (el caso real de 7/107) | `origin == null`, **no** `''`: un país desconocido no se disfraza de país vacío |
| `intelligence` y `adaptability` ausentes o `null` (el caso real de 107/107 con esta key) | Ambos quedan `null`; no caen a `0` ni a un valor calculado a partir de `temperament` |
| `intelligence: 5` y `adaptability: 4` **presentes** | Decodifican a `5` y `4`: el fixture real nunca trae esos campos, así que sin este caso el camino con valor presente queda sin ejercitar |
| **Registro mixto** del fixture: `intelligence: 3` presente y `adaptability` ausente | `intelligence == 3` y `adaptability == null` **en el mismo objeto**: la tolerancia es por campo, no por raza, y un puntaje presente no arrastra al otro |
| `intelligence: 5.0` y `adaptability: 4.0` (`double`) | Decodifican a `5` y `4` sin lanzar: se lee `(json['x'] as num?)?.toInt()`. Un `as int?` acá revienta y se lleva los 107 registros |
| `image.width`/`height` como `double` y numéricos como `String` (`'5'`) | Decodifican y no lanzan: cada campo opcional acepta `int`, `double`, `String` numérico y `null` |
| `life_span` `'14-17'` y `'1'` (rango y sin separador) | Se conserva el `String` crudo en los dos casos; no se parsea a número ni se parte por `-` |
| `name`, `description` y `temperament` ausentes o `null` | Caen a `''`, nunca a `null` |
| `image` con `width`/`height` reales (3114×2609) | `imageWidth` e `imageHeight` quedan poblados con los ints del payload, no en `null` |
| Escalar con tipo inesperado (`name: 42`) | `Breed.fromJson` lanza; traducirlo a `ParseException` es de `BreedsApi` y se asierta en `2b`. La tolerancia de §4 es para `null` y claves ausentes, no para tipos cambiados |
| `toJson` → `fromJson` | Round-trip: los once campos se reconstruyen idénticos |

**Verificar**: `fvm flutter test test/core/models/breed_test.dart`

#### 2b. `BreedsApi` y el mapeo de errores

**Archivo**: `test/core/network/breeds_api_test.dart` · **PR**: PR-03 · **Cobertura**: header `x-api-key`, parseo de la lista, key mal configurada, errores de `http` → `AppException` en un solo punto · **Setup**: `MockClient` de `package:http/testing.dart` inyectado en `BreedsApi(mockClient, apiKey: 'test-key')`, con el mapeo real de `error_mapper.dart` en el camino — sin `.env` de por medio y sin abrir un socket

| Caso | Qué valida |
|------|------------|
| Lista de dos razas | Devuelve `List<Breed>` de 2, en el mismo orden, con los campos mapeados |
| **Payload real completo** (`test/fixtures/breeds.json`) | Devuelve `List<Breed>` de **107**, en el orden del payload: `GET /breeds` es un **array en la raíz**, sin envoltorio |
| **Full schema poblado** (`test/fixtures/breeds_full_schema.json`) | Devuelve `List<Breed>` de **3** con los puntajes 1–5 poblados: el parseo de la lista no depende de que el payload sea el de una cuenta free |
| `http.Request` capturado por el `MockClient` | Incluye `x-api-key` con el valor inyectado en el constructor (`'test-key'`), puesto por `apiHeaders()`; ningún otro header lo agrega |
| Key vacía o sólo espacios (`''`, `' '`) | `EnvConfigException` con el mensaje `Falta THECATAPIKEY en .env: …` desde el constructor de `BreedsApi`: el `MockClient` **no recibe ningún request**, no se sale a la red |
| Respuesta con body vacío (`''`) | `ParseException`, no `TypeError` |
| Respuesta con forma de **objeto** (el body de `/breeds/{id}`, que devuelve un objeto suelto) | `ParseException`: `/breeds` es lista y un objeto en la raíz es forma inesperada. Deja fijado que el by-id no se consume |
| Elemento con tipo inesperado en la lista (`[42]`) | `ParseException`, no `TypeError` |
| `SocketException` (sin red, DNS) | `NetworkException` |
| `http.ClientException` (conexión cortada) | `NetworkException` |
| `TimeoutException` del `.timeout(...)` | `NetworkException` |
| Status `500` | `ServerException` con `statusCode == 500` |
| Status **`403`** (falta la key o es inválida, el caso real del endpoint) | `ServerException(403)` con `message == 'auth'`: **no** `401`, no `NetworkException`. La UI usa `errorAuthMessage` |
| Status `404` (`id` o path inexistente: `"Breed not found"` / `"Cannot GET /v1/…"`) | `ServerException(404)`, mensaje genérico de servidor |
| Status `429` (límite de 10 req/min) | `ServerException(429)`: el set de excepciones queda en tres subtipos, sin `RateLimitException` |
| Body que no decodifica (`jsonDecode` lanza `FormatException`) | `ParseException` |
| Todos los casos de error anteriores | Lo lanzado `is AppException` y nunca `is http.ClientException`, `is SocketException`, `is TimeoutException` ni `is FormatException`: nada escapa de `core/network/` |

**`/breeds/{id}` está dentro del alcance desde PR-17.** Este párrafo queda como registro histórico. Hoy `BreedsApi` expone `fetchById(id)` además de `fetchPage(...)` y `search(...)`: el detalle pide la raza por `id` y pinta primero lo que traía la lista (FR-12), y el objeto suelto se parsea como objeto. Los casos nuevos están en **4a** y **4e** de la Fase 4; el caso negativo «objeto → `ParseException`» se borra en la auditoría de PR-21 porque ya no describe una regla del producto.

**Verificar**: `fvm flutter test test/core/network/breeds_api_test.dart`

#### 2c. `RemoteBreedsRepository`

**Archivo**: `test/features/breeds/data/remote_breeds_repository_test.dart` · **PR**: PR-04 · **Cobertura**: contrato de `IBreedsRepository`, propagación sin envolver · **Setup**: `RemoteBreedsRepository(FakeBreedsApi(...))`

| Caso | Qué valida |
|------|------------|
| `FakeBreedsApi` devuelve `testBreeds` | Devuelve la misma lista, con el mismo orden y la misma longitud |
| `FakeBreedsApi` devuelve `[]` | Devuelve `[]` sin lanzar: lista vacía no es error |
| `FakeBreedsApi` lanza `NetworkException` | Se propaga como `NetworkException`, la misma instancia |
| `FakeBreedsApi` lanza `ServerException(500)` | Se propaga con `statusCode == 500` |
| `FakeBreedsApi` lanza `ParseException` | Se propaga tal cual, ni envuelto ni re-etiquetado |
| Dos llamadas a `fetchBreeds()` | `FakeBreedsApi.fetchCalls == 2`: el repositorio delega, no cachea |

**Verificar**: `fvm flutter test test/features/breeds/data/remote_breeds_repository_test.dart`

#### 2d. `BreedsNotifier`

**Archivo**: `test/features/breeds/application/breeds_notifier_test.dart` · **PR**: PR-05 · **Cobertura**: `AsyncLoading` → `AsyncData`/`AsyncError`, reintento por `invalidate` · **Setup**: `ProviderContainer` con `breedsRepositoryProvider.overrideWithValue(FakeBreedsRepository(...))` y `addTearDown(container.dispose)`

| Caso | Qué valida |
|------|------------|
| Primer `read` antes de que el future resuelva | Estado `AsyncLoading` sin valor previo |
| Fake con `testBreeds` | `AsyncData` con las 4 razas, en orden |
| Fake con `error: NetworkException()` | `AsyncError` y `error is NetworkException` |
| Fake con `error: ServerException(500)` | `AsyncError` con `statusCode == 500`: el notifier propaga, la UI elige el mensaje |
| `container.invalidate(breedsNotifierProvider)` | Pasa por `AsyncLoading` y vuelve a `AsyncData`, con `fetchCalls` de 1 a 2 |
| Montar y leer el provider dos veces sin invalidar | `fetchCalls == 1`: `build()` es la única carga y no se re-ejecuta por lecturas |

**Verificar**: `fvm flutter test test/features/breeds/application/breeds_notifier_test.dart`

#### 2e. Búsqueda (`BreedsSearchQuery` + `filteredBreedsProvider`)

**Archivo**: `test/features/breeds/application/breeds_search_test.dart` · **PR**: PR-05 · **Cobertura**: FR-4, filtrado local por nombre · **Setup**: `ProviderContainer` con el fake de `testBreeds`; el query se cambia con `container.read(breedsSearchQueryProvider.notifier).set(...)`

| Caso | Qué valida |
|------|------------|
| Query `'pers'` | Devuelve `Persian` y `Persian Chinchilla`: coincidencia parcial por substring |
| Query `'PERSIAN'` | Mismo conjunto que `'persian'`: no distingue mayúsculas |
| Query `'  siam  '` | Devuelve `Siamese`: el `trim()` se aplica antes de comparar |
| Query `''` | Lista completa, en el orden del repositorio |
| Query `'zzz'` | `AsyncData([])`, **no** `AsyncError`: el vacío por búsqueda es estado de datos |
| Query `'iran'` (coincide con el `origin` de `Persian`, con ningún `name`) | `AsyncData([])`: el filtro es sólo por nombre, no por `origin` ni `temperament`. Sigue siendo válido porque **ningún nombre de raza contiene "iran"** |
| Query `'egypt'` con un fake que agrega `Abyssinian` (`origin: 'Egypt'`, nombre sin "egypt") | `AsyncData([])`: la consulta coincide con el país y **no** con el nombre, así que el país no filtra. Es el caso que fija que una coincidencia de país no devuelve nada |
| Dos `set` dentro de la ventana de debounce (250 ms, `fakeAsync`) | Se emite una sola vez y se refiltra una sola vez; antes de vencer el debounce la lista sigue siendo la anterior |
| Diez cambios de query seguidos | `fetchCalls` sigue en 1: filtrar no dispara requests |
| Query mientras la carga está en curso, y con `NetworkException` | `filteredBreedsProvider` propaga `AsyncLoading` / `AsyncError` sin tragarlo |

**Verificar**: `fvm flutter test test/features/breeds/application/breeds_search_test.dart`

#### 2f. Widget test — `LandingScreen`

**Archivo**: `test/features/breeds/presentation/landing_screen_test.dart` · **PR**: PR-08 (+PR-07 widgets, +PR-10 plataformas, +PR-11 estados) · **Setup**: `pumpApp` con `initialLocation: '/breeds'` y override de `breedsRepositoryProvider`; para el caso de tap, el `GoRouter` real de `buildAppRouter()`, cuya location se asierta

| Caso | Qué valida |
|------|------------|
| Tres razas cargadas | Tres `BreedCard`, en el orden del repositorio |
| Fila superior de cada tarjeta | `Nombre Raza` con el nombre del modelo a la izquierda y `Más...` a la derecha |
| Fila inferior de cada tarjeta | `País de origen` e `Inteligencia` con los valores del modelo (PR-07, `InfoRow`) |
| Raza con `imageUrl == null` y raza con `imageUrl` poblado | La primera muestra el placeholder del design system en la zona de foto (misma altura y proporción `3:2` que la segunda) y **no** un hueco ni un ícono de error: el alto de las dos tarjetas coincide |
| Raza con `intelligence == null` (todas con esta key) | El label `Inteligencia` aparece y el valor es `—` de `AppStrings.emptyValue`: nunca `null`, nunca la fila vacía |
| Raza con `intelligence: 5` presente (`Persian`, de `breeds_full_schema.json`) | La celda `Inteligencia` muestra `5`, **no** `—`: la rama con valor también se dibuja en la tarjeta, no sólo en el detalle |
| Antes de que el future resuelva | Indicador de carga visible y cero `BreedCard` |
| Fake con `NetworkException` | `errorNetworkMessage` y botón `Reintentar` visibles (PR-11) |
| Tap en `Reintentar` | Vuelve al estado de carga y, con el fake corregido, termina en la lista; `fetchCalls` pasa de 1 a 2 |
| Escribir `siam` en el campo | Sólo quedan las razas cuyo nombre contiene "siam"; `fetchCalls` sigue en 1 |
| Escribir `SIAM` | Mismo conjunto que `siam` |
| Borrar el texto | Restaura las cuatro tarjetas |
| Escribir `zzz` | `empty_view` con `AppStrings.emptySearchMessage('zzz')` y cero tarjetas: nunca una lista en blanco sin mensaje |
| Tap en `Más...` | Se apila el detalle: la location del `GoRouter` pasa a `/breeds/pers` (el `id` de esa tarjeta) y `BreedDetailScreen` queda montada. El contenido y el back se asientan en 2g y 2i |
| Veinte razas en el fake + `drag` hacia arriba | Se llega a la última tarjeta sin `RenderFlex overflow` en consola |
| Anchos `compact` (<600), `medium` (600–1024) y `expanded` (>1024), fijados con `tester.view.physicalSize` + `devicePixelRatio` | La grilla muestra **1**, **2** y **3** columnas respectivamente, con la misma cantidad de tarjetas y el mismo orden (FR-9) |
| Todas las tarjetas, con el override de imágenes de `pumpApp` | El `ImageProvider` es un `MemoryImage` de 1×1: ninguna request de imagen, ninguna advertencia de `cached_network_image` y ningún platform channel (D9) |
| `pumpApp(platform: TargetPlatform.iOS)` vs `.android` | iOS: `CupertinoSearchTextField` y `CupertinoActivityIndicator`; Android: `SearchBar`/`TextField` y `CircularProgressIndicator` (PR-10) |

**Verificar**: `fvm flutter test test/features/breeds/presentation/landing_screen_test.dart`

**Texto del vacío**: se asierta contra la constante, no contra un literal suelto. `AppStrings.emptySearchMessage(query)` devuelve `No se encontraron razas para "zzz"` para la query `zzz`, con la consulta interpolada; el test verifica el texto completo y que no queden tarjetas. Si producto quiere otro texto, se cambia primero la constante y el test la sigue.

#### 2g. Widget test — `BreedDetailScreen`

**Archivo**: `test/features/breeds/presentation/breed_detail_screen_test.dart` · **PR**: PR-09 (+PR-07 widgets, +PR-10 barra, +PR-11 estados) · **Setup**: `pumpApp` con `initialLocation: '/breeds/pers'` y el `GoRouter` real, `breedsRepositoryProvider` overrideado con `testBreeds` · **Invariante**: la foto vive fuera del scrollable

| Caso | Qué valida |
|------|------------|
| La barra superior | Muestra el nombre de la raza (`Persian`) además del botón de volver |
| El cuerpo scrollable | Contiene la descripción completa del modelo |
| `drag` de -200 px sobre el cuerpo | La fila `Adaptabilidad` (fuera del viewport inicial) queda visible |
| Mismo `drag` | La fila `Tiempo de vida` queda visible y `Nombre Raza` sigue estando |
| Mismo `drag`, medido sobre la foto | `tester.getTopLeft(find.byType(AppNetworkImage))` es **idéntico** al de antes del drag, y el `getTopLeft` de la primera `InfoRow` cambió. Se asierta sobre la posición del widget de imagen, no sobre un `find` genérico |
| `Bengal` (`imageUrl == null`) | La zona superior muestra el placeholder, la posición de la foto no cambia y no hay overflow |
| `Persian Chinchilla` (`adaptability == null`) | Las cinco filas se dibujan igual y `Adaptabilidad` muestra `—` de `AppStrings.emptyValue`: se degrada el valor, no se esconde la fila |
| `Persian` con `intelligence: 5` **presente** (de `breeds_full_schema.json`) | La fila `Inteligencia` muestra `5`, **no** `—`, y las demás filas no cambian: la rama con valor se prueba sobre la pantalla, no sólo sobre el modelo |
| Raza **mixta** (`Persian Chinchilla`: `intelligence: 3` presente, `adaptability: null`) | En la **misma** pantalla, `Inteligencia` muestra `3` y `Adaptabilidad` muestra `—`: el vacío es **por campo**, no por raza, y no se propaga de una fila a la otra |
| Raza con `origin == null` (7/107 reales) | `Nombre del País` muestra `—`, no una cadena vacía, y las demás filas no cambian. El label del detalle es `Nombre del País`, **no** `País de origen` (ese es el de la tarjeta) |
| Raza con `lifeSpan == '1'` (7/107 reales, sin separador) | La fila `Tiempo de vida` muestra `1` tal cual: no se reformatea ni se convierte a número |
| `id` inexistente en `/breeds/no-existe-123` | `notFoundMessage` (`Raza no encontrada`) con acción de volver; `fetchCalls` no cambia |
| Entrar desde el landing y volver | `fetchCalls == 1`: entrar y salir no re-fetchea |
| Abrir `/breeds/pers` **antes** de que la lista cargue (deep link) | Resuelve la raza con el fallback fetch y deja `fetchCalls == 1` |
| `pumpApp(platform: TargetPlatform.iOS)` vs `.android` | iOS: `CupertinoNavigationBar`; Android: `AppBar` con el back de `Scaffold` (PR-10) |
| `Orientation.landscape` (viewport apaisado por `tester.view.physicalSize`) | La foto mide `min(40 %, 280)`, la zona informativa conserva ≥200 lógicos, las filas siguen alcanzables con `drag` y no hay `RenderFlex overflow` (FR-9) |
| `textScaler: TextScaler.linear(1.5)` | Las filas crecen en alto, la foto no, y el `drag` llega hasta `Tiempo de vida` sin overflow. Con `1.5` **y** landscape a la vez, ninguna fila queda inalcanzable (FR-9) |
| Cualquier caso con imagen | El `ImageProvider` viene del override de `pumpApp` (`MemoryImage`): el detalle no abre red ni platform channels (D9) |

**Verificar**: `fvm flutter test test/features/breeds/presentation/breed_detail_screen_test.dart`

#### 2h. Widget test — `SplashScreen`

**Archivo**: `test/features/splash/presentation/splash_screen_test.dart` · **PR**: PR-06 (+PR-14 animación) · **Cobertura**: FR-1, navegación temporizada sin red, animación respetando movimiento reducido · **Setup**: `pumpApp` con `initialLocation: '/'` y el `GoRouter` real con `breedsRepositoryProvider` overrideado, para poder asertar qué pantalla queda montada y en qué location

| Caso | Qué valida |
|------|------------|
| Al montar | Se ve `Catbreeds` centrado y el fondo del contenedor raíz es el blanco del tema |
| Al montar | La ilustración del gato se renderiza: `find.byKey(const Key('splash-logo'))` encuentra el `Image.asset('assets/images/gato-splash.png')`. No basta con el texto ni con el fondo |
| Antes de `AppDurations.splash` | El splash sigue montado y no hay `LandingScreen` |
| `pump(AppDurations.splash)` + `pumpAndSettle()` | `LandingScreen` montada y el splash fuera del stack: el final del splash es la location **`/breeds`** (`context.go`), así que volver desde el landing no vuelve al splash |
| Mientras el splash está en pantalla | `fetchCalls == 0`: el splash no toca providers de datos |
| Desmontar el splash antes del vencimiento (`pumpWidget(SizedBox())`) | No navega y no lanza "setState called after dispose" |
| La tabla de rutas del router | Resuelve `/` → `SplashScreen`, `/breeds` → `LandingScreen` y `/breeds/:id` → `BreedDetailScreen`; una location desconocida (`/no-existe`) cae en el manejo de no-encontrado, no en un `StateError` |
| Animación de entrada (PR-14), por defecto | Tras `pump` + `pumpAndSettle`, opacidad y escala del icono y del wordmark están en su valor final; la navegación sigue ocurriendo a los ~1,2 s |
| Animación de entrada (PR-14) con `MediaQuery.disableAnimations: true` | La pantalla se pinta en su estado final sin animar y navega igual: el movimiento reducido no cambia el flujo |
| Desmontar el splash durante la animación | El `AnimationController` se libera en `dispose`: no hay excepción de ticker ni "setState called after dispose" |

**Verificar**: `fvm flutter test test/features/splash/presentation/splash_screen_test.dart`

#### 2i. Navegación con `go_router`

**Archivo**: `test/core/navigation/app_router_test.dart` · **PR**: PR-08 y PR-09 · **Cobertura**: la tabla de rutas (`/`, `/breeds`, `/breeds/:id`), el `:id` como path parameter, el back con estado y la raza no encontrada · **Setup**: `pumpApp` con el `GoRouter` real (`buildAppRouter()`) y `breedsRepositoryProvider` overrideado con `testBreeds`; la location se lee del router inyectado, no de un `String` armado en el test

| Caso | Qué valida |
|------|------------|
| Tap en la tarjeta de `Persian` desde `/breeds` | La location pasa a `/breeds/pers` y `BreedDetailScreen` queda montada **con esa raza**: el `:id` llega como path parameter y se resuelve contra la lista ya cargada, sin request por `id` |
| `:id` desconocido (`/breeds/no-existe-123`) con la lista cargada | `notFoundMessage` (`Raza no encontrada`) con acción de volver; `fetchCalls` no cambia y no hay pantalla de error separada |
| Query escrito ("siam") y grilla scrolleada, tap en una tarjeta y `context.pop()` | Vuelve a `/breeds` con el **mismo texto** en el campo y la **misma posición de scroll**: `push` apila la página, así que el landing conserva su `State` en vez de reconstruirse |

**Verificar**: `fvm flutter test test/core/navigation/app_router_test.dart`

#### 2j. Canal nativo: modo ahorro de energía

**Archivo**: `test/core/platform/power_save_service_test.dart` · **PR**: PR-13 · **Cobertura**: wrapper tipado sobre `MethodChannel`, degradación ante plataforma sin implementación, consumo en `AppNetworkImage` · **Setup**: `TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler` sobre `MethodChannel('com.danielsneira/michi_wiki')`. **Ningún test necesita dispositivo, simulador ni emulador.**

| Caso | Qué valida |
|------|------------|
| Handler mockeado devuelve `true` | `PowerSaveService.isPowerSaveMode()` resuelve `true` |
| Handler mockeado devuelve `false` | Resuelve `false` |
| Handler lanza `MissingPluginException` | Resuelve `false` y **no** lanza: una plataforma sin implementación no rompe la app |
| Handler lanza `PlatformException` | Resuelve `false`, mismo criterio que el anterior |
| El nombre del canal aparece una sola vez | La búsqueda del literal `com.danielsneira/michi_wiki` devuelve un solo archivo de `lib/` |
| `AppNetworkImage` con el provider reportando `true` | No se pide prefetch de la próxima imagen; la imagen visible se pinta igual |
| `AppNetworkImage` con el provider reportando `false` | El prefetch sí ocurre |

**Verificar**: `fvm flutter test test/core/platform/power_save_service_test.dart`

### Fase 3 — Validación final

Depende de que **todas** las secciones de la Fase 2 estén completas.

1. `fvm flutter analyze` — `No issues found!` con el `analysis_options.yaml` de `very_good_analysis` (cubre `lib/` y `test/`).
2. `fvm flutter test` — todos los casos en verde, sin `skip` ni `expect` comentados. **La cantidad de casos es informativa, nunca un gate**: la suite puede crecer sin que nadie ajuste un número.
3. `fvm flutter test --coverage` — genera `coverage/lcov.info`, que es el insumo crudo de los dos gates.
4. **Reporte HTML**: `genhtml --output-directory coverage/html coverage/lcov.info`. `lcov` y `genhtml` son herramientas de sistema, no paquetes Dart, y no entran al `pubspec.yaml`.

**Dos gates, con mecanismos distintos, y esto es a propósito.**

| Gate | Comando | Umbral |
|---|---|---|
| Global | `fvm dart run cover check --min-coverage 80 --exclude-generated` | **≥ 80 %** sobre `lib/` |
| Estricto por ámbito | `fvm dart run tool/coverage_scope_check.dart` | **≥ 90 %** en `lib/core/` y `lib/features/breeds/{data,application}/` |

5. **Por qué hay un script propio para el segundo gate.** `cover check` **no acepta umbrales por directorio**: sólo tiene un `--min-coverage` global. El 90 % de `lib/core/` y `breeds/{data,application}` es un criterio distinto del 80 % global, así que vive en un script chico y versionado (`tool/coverage_scope_check.dart`, ~40 líneas) que lee `coverage/lcov.info`, agrupa las líneas por prefijo de archivo e **imprime la tabla por ámbito y sale con código ≠ 0** si alguno queda debajo. El script no es un segundo framework de cobertura: es el parseo de un archivo de texto, y existe exactamente porque la herramienta elegida no toma el umbral que el criterio pide.
6. **Por qué un umbral numérico y no un chequeo por archivo.** "Ningún archivo de `lib/` en 0 %" no puede detectar un archivo sin test: `fvm flutter test --coverage` **no incluye en el lcov los archivos que ningún test importa**. El archivo no aparece, no aparece en 0 % y el chequeo pasa. Un umbral numérico sí falla cuando el denominador no crece con el código.
7. Chequeo de "cero red": `grep -rn 'MockClient' test/` aparece sólo en `breeds_api_test.dart` y en los helpers; no existe ningún `http.Client()` real en `test/`, y `grep -rn 'CachedNetworkImageProvider' test/` no devuelve nada (las imágenes llegan como `MemoryImage` desde `pumpApp`). Un cliente real o una imagen real en un test es un test mal escrito.
8. Chequeo de "cero key duplicada": ningún archivo de `test/` contiene la key real ni lee `.env`; el header se compara contra el literal falso `'test-key'` que se inyecta por constructor.
9. Chequeo de "cero canal nativo real": ningún test invoca el `MethodChannel` sin `setMockMethodCallHandler`; el único canal del repo es el de `power_save_service.dart`.

## Fase 4 — Segunda cola (PR-15 a PR-22)

> Estas secciones se escriben con el mismo formato que la Fase 2 y reemplazan lo que la primera cola dejó obsoleto: `filteredBreedsProvider`, el filtro en memoria, `fetchBreeds()` y el `—` de los campos ausentes. Los umbrales de la Fase 3 **no cambian**.

### 4a. `BreedsApi` con página, búsqueda y detalle (PR-17)

**Archivo**: `test/core/network/breeds_api_test.dart` · **Setup**: `MockClient` + `apiKey: 'test-key'`

| Caso | Qué valida |
|---|---|
| `fetchPage(page: 0, limit: 25)` | La URL lleva `limit=25&page=0`; el header `x-api-key` sigue siendo el único de auth |
| Headers `pagination-count`/`page`/`limit` | Se parsean a `BreedsPage.totalCount/page/limit`; un header ausente degrada sin lanzar |
| `search('beng', ...)` | La `q` va codificada en la URL y la respuesta se mapea a `BreedsPage` |
| Búsqueda sin coincidencias | `BreedsPage` con `items` vacío, **nunca** una excepción: el vacío es estado de datos |
| `fetchById('abys')` | Parsea un **objeto suelto**, no un array |
| `fetchById('no-existe')` → `404` | `ServerException(404)` por `error_mapper` |

### 4b. `CachedBreedsRepository` (PR-17)

**Archivo**: `test/features/breeds/data/cached_breeds_repository_test.dart` · **Setup**: reloj fijo inyectado

| Caso | Qué valida |
|---|---|
| Dos `getPage` iguales dentro de la hora | Un solo request al remoto |
| Páginas distintas (`0` y `1`) | Dos requests: la clave incluye `page` y `limit` |
| A los 59:59 con TTL de 1 h | Golpea caché |
| A los 60:01 | Vuelve a pedir: el borde del TTL se mide exacto |
| Error del remoto | No se cachea: el segundo intento sale a la red |
| Dos `search` con la misma `q` | **No** se cachea: la búsqueda siempre va al endpoint |
| `clearCache()` | La siguiente lectura sale a la red |
| `getById` dos veces | Un solo request, y la misma clave sirve al detalle |

### 4c. Estado paginado (PR-18)

**Archivo**: `test/features/breeds/application/breeds_notifier_test.dart`

| Caso | Qué valida |
|---|---|
| `loadMore()` | Agrega la página siguiente en orden, sin duplicar el último ítem de la anterior |
| `loadMore()` durante la carga en vuelo | Un solo request: el guarda es del estado, no un `bool` local |
| `hasMore` falso en la última página | `loadMore()` no pide nada |
| La página siguiente falla | Los ítems previos siguen en pantalla y el error queda expuesto |
| `refresh()` | Limpia caché y vuelve a la página 0 |

### 4d. Búsqueda en el servidor (PR-18)

**Archivo**: `test/features/breeds/application/breeds_search_test.dart`

| Caso | Qué valida |
|---|---|
| Cuatro teclas dentro de la ventana del debounce | Un solo `search` |
| Espera `AppDurations.searchDebounce` | El test lee el token, no un literal: ajustar el valor no rompe la suite |
| Query `''` después de una búsqueda | Vuelve a la lista desde la caché, con **cero** requests nuevos |
| Query con coincidencia en `origin` y no en el nombre | No devuelve nada por filtrado local: **no existe** `filteredBreedsProvider` |
| `429` durante una búsqueda | El cooldown se activa igual que en la carga inicial |

### 4e. Detalle por `id` (PR-18 y PR-20)

**Archivo**: `test/features/breeds/application/breed_detail_provider_test.dart` y `breed_detail_screen_test.dart`

| Caso | Qué valida |
|---|---|
| `id` presente en la lista | El provider devuelve el objeto del endpoint y la pantalla pinta la semilla antes de que resuelva |
| `getById` falla con semilla | Devuelve el de la lista y **no** lanza: no hay `error_view` |
| `getById` falla sin semilla | Lanza `ServerException`/`NetworkException` y la pantalla muestra error con reintento |
| `404` sin semilla | `notFoundMessage` con acción de volver |
| Raza **completa** | Todas las filas, en el orden del design system |
| Raza **vacía** (descripción, origen, puntajes y `life_span` vacíos) | Cero filas y ningún `—` en pantalla |
| Raza mixta | Sólo las filas con valor |

### 4f. Listado: scroll, esqueletos y landscape (PR-19)

**Archivo**: `test/features/breeds/presentation/landing_screen_test.dart` y `breed_card_skeleton_test.dart`

| Caso | Qué valida |
|---|---|
| Scroll hasta el final con dos páginas | `pageCalls == 2` y la segunda tanda visible |
| `hasMore` falso | No hay requests al llegar al final |
| Antes de la primera página | Esqueletos visibles, con la altura de una tarjeta real |
| Landscape compacto (`568×320`) y medium (`852×393`) | **2 columnas** |
| Portrait `390×844` | 1 columna |
| Foto con URL que falla | Se ve el logo del splash, con la proporción reservada |
| Raza con `imageUrl == null` | Placeholder del design system y **no** el logo |
| `disableAnimations` | Sin fade de imagen |

### 4g. Paleta (PR-22)

**Archivo**: `test/theme/app_colors_guard_test.dart` (**sin cambios**) y la suite de tema

| Caso | Qué valida |
|---|---|
| Guard de `Color(0x` | Sigue fallando si aparece un hex fuera de `app_colors.dart`: la paleta nueva no relaja la regla |
| Contrastes | La tabla de `plans/design_system.md` §2 se verifica contra los tokens: todo par texto/superficie ≥ 4.5:1 |

### Política de tests de esta cola: qué **no** se testea (PR-21)

Criterio acordado: **no se testea la API**, la testea la empresa; y no se escriben tests obvios. Criterio, en orden:

1. **¿Prueba nuestro código o el de TheCatAPI?** Se borra lo segundo («`limit` acepta 1..1000», «el `403` es `403`», «`image` falta en 41/107»). El contrato del endpoint vive en `plans/api_reference.md`, no en la suite.
2. **¿Prueba lo obvio?** Se borra: getters, `const` constructors, `toString` generado, `expect(1, 1)`.
3. **¿Protege una regla del producto?** Se queda, incluido el decode tolerante del fixture real: es nuestro parser, no el de la API.

Lo que **sí** se conserva: decode tolerante de los 107 registros, mapeo `status → AppException`, parseo de headers, TTL de la caché, «la búsqueda no filtra en memoria», «el detalle no pierde lo de la lista si falla el request» y «vacío no se dibuja».

---

## Resumen

| Tipo | Archivos nuevos | Casos estimados |
|------|-----------------|-----------------|
| Helpers | 2 | — |
| Fixtures (`breeds.json`, `breeds_full_schema.json`) | 2 | — |
| Unit tests (`breed`, `breeds_api`, `power_save`, repositorio, notifier, búsqueda) | 6 | 60 |
| Widget tests (landing, detalle, splash, navegación) | 4 | 49 |
| **Total** | **14 nuevos + 1 borrado** | **~109** |

Desglose: `breed_test` 14 · `breeds_api_test` 17 · `remote_breeds_repository_test` 6 · `breeds_notifier_test` 6 · `breeds_search_test` 10 · `power_save_service_test` 7 = **60** unitarios; `landing_screen_test` 18 · `breed_detail_screen_test` 18 · `splash_screen_test` 10 · `app_router_test` 3 = **49** de widget. Archivos: 2 helpers + 2 fixtures + 10 de test = **14 nuevos**, y 1 borrado (`widget_test.dart`). Ninguno de los dos fixtures aporta casos propios: los consumen 2a, 2b y 2g.

**El número de casos no es el gate.** Se reporta para dimensionar el trabajo; lo que se exige es el **porcentaje de cobertura** de la Fase 3, con sus dos umbrales: **≥ 80 % global** por `cover check` y **≥ 90 %** en `lib/core/` y `lib/features/breeds/{data,application}/` por `tool/coverage_scope_check.dart`.

## Comandos

```bash
# Correr un test individual
fvm flutter test test/core/models/breed_test.dart

# Correr todos los tests
fvm flutter test

# Correr con cobertura: escribe coverage/lcov.info
fvm flutter test --coverage

# Reporte HTML (lcov y genhtml son herramientas de sistema, no paquetes Dart)
genhtml --output-directory coverage/html coverage/lcov.info

# Gate global: 80 % sobre lib/. cover check NO acepta umbrales por directorio
fvm dart run cover check --min-coverage 80 --exclude-generated

# Gate estricto por ámbito: 90 % en lib/core/ y breeds/{data,application}
# Script propio que parsea coverage/lcov.info, justamente porque cover check no lo hace
fvm dart run tool/coverage_scope_check.dart

# Resumen crudo del lcov, si hace falta mirar un archivo puntual
lcov --summary coverage/lcov.info

# Análisis estático (very_good_analysis, incluye test/)
fvm flutter analyze
```
