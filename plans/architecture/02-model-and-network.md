# 02 · Modelo y red

Un modelo (`Breed`), tres excepciones, una capa HTTP de cuatro archivos, un repositorio de un método y el grafo de estado que los conecta. Nada de esta capa conoce widgets ni `BuildContext`.

## Modelo de dominio: `Breed` (`lib/core/models/breed.dart`)

Clase inmutable **`@freezed`** (PR-16) con `fromJson` y `toJson` **escritos a mano**: el codegen genera `==`, `hashCode`, `toString` y `copyWith`, pero el decode tolerante se queda visible en el archivo porque es la pieza que hace que un `5.0` no se lleve las 107 filas. `json_serializable` no se usa.

El esquema está **verificado contra el payload real**, no contra la documentación: 107 razas medidas el 2026-12-05 (`plans/api_reference.md` §3). La columna "Nulo/ausente" sale de ese payload.

| Campo API (snake_case) | Campo Dart | Tipo Dart | Nulo/ausente (de 107) | Notas |
|---|---|---|---|---|
| `id` | `id` | `String` | 0 ausente / 0 null | Identificador de la raza; es el `id` del path `/breeds/:id` (`03-navigation-ui.md`) |
| `name` | `name` | `String` | 0 / 0 | Encabezado de tarjeta y de detalle; es lo que filtra la búsqueda |
| `description` | `description` | `String` | 0 / 0 | Texto largo; el detalle lo muestra completo |
| `temperament` | `temperament` | `String` | 0 / 0 | Lista de temperamentos separada por comas; se muestra tal cual |
| `origin` | `origin` | `String?` | 0 ausente / **7 null** | País de origen. Nullable de verdad: "no sé el país" no es "país vacío" |
| `life_span` | `lifeSpan` | `String` | 0 / 0 | Texto crudo: `"14-17"` en 100/107 y sin separador en 7/107 (`"1"` ×4, `"5"` ×2, `"4"` ×1). Se muestra tal cual, no se parsea a número |
| `intelligence` | `intelligence` | `int?` | **ausente en 107/107** | La clave no existe con la key del enunciado (plan free); llega si el plan la habilita |
| `adaptability` | `adaptability` | `int?` | **ausente en 107/107** | Ídem: 0 ocurrencias de la clave |
| `image` (anidado) | — | `Map?` | **ausente en 41/107** | No llega `null`: la clave **no está**. Se lee con `?['url']` |
| `image.url` | `imageUrl` | `String?` | 0 null cuando hay `image` | URL que consume `cached_network_image` |
| `image.width` | `imageWidth` | `int?` | 0 null cuando hay `image` | Permite reservar la proporción antes de descargar |
| `image.height` | `imageHeight` | `int?` | 0 null cuando hay `image` | Ídem |

**No modelamos** (disponibles en el payload con su tipo real, listados en `plans/api_reference.md` §3 para quien los necesite): `weight` y `height` (objetos de strings, `{"imperial":"8-12","metric":"3.6-5.4"}`), `breed_group`, `country_code`, `country_codes` (**es un `String`**, no un array), `history`, `alt_names`, `species_id` e `image.id`. Y explícitamente **fuera del modelo**: `bred_for` y `perfect_for` (`null` en 107/107: no aportan un solo valor) y `reference_image_id` (`null` exactamente en las mismas 41 razas sin `image`: no sirve de fallback).

```dart
// lib/core/models/breed.dart
@freezed
abstract class Breed with _$Breed {
  const factory Breed({required String id, required String name /* … */}) = _Breed;

  factory Breed.fromJson(Map<String, dynamic> json) {
    final image = json['image'] as Map?; // ausente en 41/107; nunca null
    return Breed(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      temperament: json['temperament']?.toString() ?? '',
      origin: json['origin']?.toString(),                    // null en 7/107
      lifeSpan: json['life_span']?.toString() ?? '',         // "14-17", "1": texto crudo
      intelligence: _toInt(json['intelligence']),           // int, double, String numérico o null
      adaptability: _toInt(json['adaptability']),
      imageUrl: image?['url']?.toString(),
      imageWidth: _toInt(image?['width']),
      imageHeight: _toInt(image?['height']),
    );
  }

  final String id; // y los otros 10 campos de la tabla, todos `final`

  // toJson emite las mismas claves que lee fromJson (`image` anidado incluido),
  // para que el round-trip del test sea real. Vive en una `extension` sobre
  // `Breed`, para que su punto de uso siga siendo `breed.toJson()`.
}
```

> **Regla:** `fromJson` tolera `null`, claves ausentes **y tipos numéricos distintos**: cada campo numérico opcional pasa por el helper `_toInt`, que acepta `int`, `double`, `String` numérico y devuelve `null` en cualquier otro caso; los textos se leen con `json['x']?.toString()`. Un `as int?` sobre un `5.0` lanza, y como la lista se decodifica entera, **un solo registro que lance mata los 107**. La API es despareja entre razas (`origin` null en 7/107, `image` **ausente** en 41/107), así que un cast duro convierte un dato faltante en un crash de toda la lista. Los campos de texto requeridos caen a cadena vacía; `origin`, los numéricos y los tres de imagen son nullable. La UI **no dibuja** un campo sin valor (PR-20): ni fila, ni label, ni relleno sustituyendo al dato, y el placeholder de foto cuando `imageUrl` es `null`. El parser nunca inventa un valor. El invariante completo está en `plans/api_reference.md` §4: **`Breed.fromJson` no puede lanzar con ninguno de los 107 registros reales**, y el test lo prueba con el payload completo (`test/fixtures/breeds.json`).

~~Sin `copyWith`, sin `==`/`hashCode` custom y sin `Equatable`~~ **Superado en PR-16:** `copyWith`, `==`, `hashCode` y `toString` son generados por `freezed`, y son los que usa `BreedsState` para acumular páginas y cambiar de query (PR-18). `Breed` sigue sin lógica: el único código propio es `fromJson`/`toJson`.
## Excepciones de dominio (`lib/core/exceptions/app_exceptions.dart`)

```dart
sealed class AppException implements Exception {
  const AppException(this.message);
  final String message;
}

/// Sin conexión, DNS, timeout de conexión o de lectura.
final class NetworkException extends AppException {
  const NetworkException([super.message = 'network']);
}

/// El servidor respondió con un status >= 400.
/// `message` es la clave del texto de UI; sólo `403` usa algo distinto de 'server'.
final class ServerException extends AppException {
  const ServerException(this.statusCode, [super.message = 'server']);
  final int statusCode;
}

/// El payload llegó pero no tiene la forma esperada.
final class ParseException extends AppException {
  const ParseException([super.message = 'parse']);
}
```

- `AppException` es `sealed`: el `switch` en la UI es exhaustivo y el compilador avisa si aparece un subtipo nuevo sin tratar.
- **El mapeo de errores de `http` → `AppException` ocurre en UN solo lugar**: `error_mapper.dart`. Ni el repositorio, ni el notifier, ni la UI inspeccionan `http.ClientException`, `SocketException`, `TimeoutException` ni códigos HTTP. El notifier sólo propaga: un `AppException` que sale del repositorio termina como `AsyncError` y la UI elige el mensaje por tipo (vía `error_view.dart`), usando textos de `core/constants/`.

| Situación real | Status | Excepción |
|---|---|---|
| Falta la key o es inválida | **`403`** | `ServerException(403)` con `message: 'auth'` → `errorAuthMessage`. **Nunca se trata como `401`** |
| `id` o path inexistente | `404` | `ServerException(404)` |
| Límite de 10 requests/minuto excedido | `429` | `ServerException(429)` |
| Timeout de la llamada (`.timeout(ApiConstants.receiveTimeout)`) | — | `NetworkException` |
| `SocketException` o `http.ClientException` (sin red, DNS, conexión cortada) | — | `NetworkException` |
| `TimeoutException` | — | `NetworkException` |
| Body no parseable, forma inesperada o cast fallido | — | `ParseException` |

El set queda en **tres subtipos**: **no se agrega `RateLimitException`**. `429` es un error de servidor reintentable con el mismo texto que un `500`, y un subtipo nuevo obligaría a una rama nueva en cada `switch` exhaustivo sin cambiar lo que ve el usuario. El `403` tampoco es `401`: la app no tiene login ni sesión, así que sin key el problema es de configuración, no una sesión expirada. La UI elige el texto por tipo (y, para `ServerException`, por la clave `message`), nunca mirando `statusCode`. Los textos de autenticación, red, servidor y datos viven en `core/constants/` (`errorAuthMessage`, `errorNetworkMessage`, `errorServerMessage`, `errorParseMessage`).

## Cliente HTTP y contrato de la API (`lib/core/network/`)

| Ítem | Valor |
|---|---|
| Método y path | Tres lecturas (PR-17): `GET /v1/breeds` paginado, `GET /v1/breeds/search` y `GET /v1/breeds/{id}` |
| Base URL | `https://api.thecatapi.com/v1` (constante, `core/constants/`) |
| Autenticación | Header `x-api-key: <key>`. El query param `?api_key=` **también funciona** (mismo `200`, body byte-idéntico), pero usamos el header: la key no entra en la URL ni en logs |
| Query params | `limit=25&page=N` (`breedsPageSize`, `page` con la base que mida **PR-15**); en la búsqueda, `q` + `limit` + `page`; `attach_image` nunca |
| Respuesta | `List<dynamic>` en la raíz — array de razas —: no viene envuelto en un objeto. Los headers `pagination-count`/`page`/`limit` se parsean a `BreedsPage` (PR-17) |
| Sin key | **`403`** `"Authentication required. Please provide a valid API key."` — no `401`. En la app ese caso no debería ocurrir: sin `THECATAPIKEY` el arranque falla con `EnvConfigException`, y un `403` real significa key presente pero inválida |
| `GET /v1/breeds/{id}` | Devuelve un **objeto suelto**, no un array. **Se usa desde PR-17** (`fetchById`): el detalle pinta primero lo de la lista y se refresca con esta llamada (FR-12) |

Una sola forma de leer datos: las tres lecturas pasan por el repositorio y el detalle pinta lo que la lista ya trae mientras confirma con `GET /breeds/{id}` (PR-18), sin un segundo camino para el mismo dato. El contrato completo, con las mediciones y los códigos de estado, está en `plans/api_reference.md` §2 y §6.

`attach_image` **no es un parámetro documentado** de breeds: no se envía, y las fotos se resuelven por `image.url` del propio payload. El rate limit del plan free es de **10 requests por minuto**, razón adicional para no paginar ni re-pedir por tecla.

### API key: una copia, inyectada por constructor

La key es una **key pública de prueba de TheCatApi**, no un secreto de producción. No se lee en runtime ni se edita desde la app: entra en la compilación con `--dart-define-from-file=.env` (`01-bootstrap.md`) y existe en **un único archivo**:

```dart
// lib/core/constants/env_keys.dart
/// ÚNICA copia de la clave en todo el repo. `--dart-define-from-file=.env`
/// la completa en cada `flutter run` / `flutter build`.
const String catApiKey = String.fromEnvironment('THECATAPIKEY');

/// Error de configuración: queda fuera de la jerarquía `sealed AppException`
/// porque no es un error de runtime de la app sino un bootstrap incompleto.
class EnvConfigException implements Exception {
  const EnvConfigException(this.message);
  final String message;

  @override
  String toString() => 'EnvConfigException: $message';
}

abstract final class EnvKeys {
  static String get theCatApiKey {
    final key = catApiKey.trim();
    if (key.isEmpty) {
      throw const EnvConfigException(
        'Falta THECATAPIKEY. Corré la app con --dart-define-from-file=.env',
      );
    }
    return key;
  }

  /// Se llama en `main()` antes de `runApp`: falla ruidoso y temprano.
  static void ensureConfigured() => theCatApiKey;
}```

`main()` sólo valida, no carga archivos ni hace `await`: `void main() { EnvKeys.ensureConfigured(); runApp(const ProviderScope(child: MichiWikiApp())); }` — sin la key la app no arranca.

- **Una sola copia, un solo lugar.** `String.fromEnvironment('THECATAPIKEY')` aparece únicamente en `env_keys.dart`; `api_constants.dart` no conoce la key (sólo `catApiBaseUrl` y los timeouts). Nada de la key se duplica en tests, docs, scripts ni en el README.
- **La key viaja por constructor y falla temprano.** `BreedsApi(http.Client, apiKey: …)` la recibe inyectada, `apiHeaders()` es el único punto que nombra el header `x-api-key`, y `BreedsApi` no lee archivos. Si la key llega vacía, `EnvConfigException` corta en `main()` —y también en el constructor de `BreedsApi`— con `Falta THECATAPIKEY. Corré la app con --dart-define-from-file=.env`: no se llega a la API para recibir un `403` silencioso, y la app igual compila y abre, sólo no autentica. Por eso ningún test necesita un `.env`: pasan un literal falso (`'test-key'`).

### Piezas

| Archivo | Responsabilidad |
|---|---|
| `env_keys.dart` | Única copia de la clave: `const String catApiKey = String.fromEnvironment('THECATAPIKEY')`, que `--dart-define-from-file=.env` completa, más `EnvKeys.ensureConfigured()`, que falla ruidoso si llega vacía. Ningún otro archivo del repo conoce el nombre de la variable de entorno. |
| `api_headers.dart` | `Map<String, String> apiHeaders(String apiKey) => {'x-api-key': apiKey}`. **Único lugar del repo donde se nombra el header de autenticación**: cambiarlo es editar una línea. No conoce la fuente de la key ni arma URLs. |
| `error_mapper.dart` | Traduce status HTTP y errores de transporte a `AppException`: `403` → `ServerException(403, 'auth')`; `404` y `429` → `ServerException` con su código; `5xx` → `ServerException`; `SocketException`, `http.ClientException` y `TimeoutException` → `NetworkException`; body que no decodifica o forma inesperada → `ParseException`. Único lugar de mapeo. |
| `breeds_api.dart` | Las **tres** lecturas del contrato: `getPage(page, limit)`, `search(q, page, limit)` y `getById(id)`. Cada una hace el `GET` con el `http.Client` y la key que recibe por constructor, aplica `apiHeaders()`, aplica `.timeout(ApiConstants.receiveTimeout)`, valida el status con `mapStatus` y decodifica con `jsonDecode`. Las dos paginadas devuelven un `BreedsPage` y son el **único** lugar que nombra los headers `pagination-*`. `getById` decodifica un objeto suelto (`/v1/breeds/{id}`), nunca un array. |
| `http_client_provider.dart` | `Provider<http.Client>` (`keepAlive`): una sola instancia por app, cerrada en `ref.onDispose`. No conoce la key. |

```dart
// lib/core/network/error_mapper.dart
/// Status HTTP → excepción de dominio. Único lugar de mapeo.
AppException mapStatus(int statusCode) => switch (statusCode) {
      403 => const ServerException(403, 'auth'), // key ausente o inválida
      404 => const ServerException(404),
      429 => const ServerException(429), // rate limit: el mensaje propio lo elige la UI
      _ => ServerException(statusCode), // 5xx y cualquier otro >= 400
    };

/// Errores de transporte y de parseo → excepción de dominio.
AppException mapTransportError(Object error) => switch (error) {
      SocketException() || http.ClientException() || TimeoutException() =>
        const NetworkException(),
      FormatException() => const ParseException('breeds: body no parseable'),
      _ => const ParseException('breeds: forma inesperada'),
    };
```

```dart
// lib/core/network/breeds_api.dart
class BreedsApi {
  BreedsApi(this._client, {required String apiKey}) : _apiKey = apiKey.trim() {
    if (_apiKey.isEmpty) {
      throw const EnvConfigException(
        'Falta THECATAPIKEY en .env: copiá .env.example a .env y completá el valor.',
      );
    }
  }

  final http.Client _client;
  final String _apiKey;

  Future<BreedsPage> getPage({required int page, required int limit}) => _paged(
        path: '/breeds',
        queryParameters: {'limit': '$limit', 'page': '$page'},
        page: page,
        limit: limit,
      );

  Future<BreedsPage> search({
    required String query,
    required int page,
    required int limit,
  }) => _paged(
        path: '/breeds/search',
        queryParameters: {'q': query, 'limit': '$limit', 'page': '$page'},
        page: page,
        limit: limit,
      );

  Future<Breed> getById(String id) async {
    final http.Response response;
    try {
      response = await _client
          .get(
            Uri.parse('$catApiBaseUrl/breeds/$id'),
            headers: apiHeaders(_apiKey),
          )
          .timeout(ApiConstants.receiveTimeout);
    } on Object catch (error) {
      throw mapTransportError(error); // SocketException, ClientException, Timeout
    }
    if (response.statusCode >= 400) throw mapStatus(response.statusCode);

    final Object? decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException catch (error) {
      throw mapTransportError(error); // body no parseable
    }
    // El detalle devuelve un objeto suelto; la lista es la que llega como array.
    if (decoded is! Map<String, dynamic>) {
      throw const ParseException('breeds: forma inesperada');
    }
    try {
      return Breed.fromJson(decoded);
    } on Object {
      throw const ParseException('breeds: forma inesperada');
    }
  }
}
```

- `httpClientProvider` es una sola instancia por app (`keepAlive`), con `ref.onDispose(client.close)`: el pool de conexiones no se crea y se destruye en cada navegación.
- Los timeouts son constantes de `ApiConstants`, definidas una sola vez; no se repiten en el repositorio ni en la UI.
- `BreedsApi` no conoce Riverpod ni `BuildContext` ni de dónde sale la key: recibe el `http.Client` y la key por constructor, así que cualquier test lo instancia con un `MockClient` de `package:http/testing.dart` y `'test-key'` sin tocar `.env` ni abrir un socket (`plans/test_coverage.md` 2b). **No hay adaptador que mockear**: `MockClient` recibe una función `http.Request → http.Response`, así que el propio `BreedsApi` es lo que se ejercita, sin dobles de la capa de transporte y sin paquete de mocking.

## Patrón repositorio

La UI y los notifiers **nunca** hablan con `BreedsApi`. Hablan con una interfaz.

```dart
// features/breeds/data/i_breeds_repository.dart — desde PR-17
abstract interface class IBreedsRepository {
  Future<BreedsPage> getPage({required int page, required int limit});
  Future<BreedsPage> search({required String query, required int page, required int limit});
  Future<Breed> getById(String id);
  void clearCache();
}

// features/breeds/data/remote_breeds_repository.dart
class RemoteBreedsRepository implements IBreedsRepository {
  RemoteBreedsRepository(this._api);
  final BreedsApi _api;

  @override
  Future<BreedsPage> getPage({required int page, required int limit}) =>
      _api.getPage(page: page, limit: limit);

  @override
  Future<BreedsPage> search({required String query, required int page, required int limit}) =>
      _api.search(query: query, page: page, limit: limit);

  @override
  Future<Breed> getById(String id) => _api.fetchById(id);

  @override
  void clearCache() {} // el remoto no cachea
}

// features/breeds/data/cached_breeds_repository.dart — PR-17
// Decorador con TTL de 1 h, reloj inyectable, sólo páginas y detalle por id:
// no cachea búsquedas ni errores. clearCache() alimenta el pull-to-refresh.

// features/breeds/data/breeds_repository_provider.dart
@riverpod
BreedsApi breedsApi(Ref ref) => BreedsApi(ref.watch(httpClientProvider), apiKey: EnvKeys.theCatApiKey);

@riverpod
IBreedsRepository breedsRepository(Ref ref) => CachedBreedsRepository(
      RemoteBreedsRepository(ref.watch(breedsApiProvider)),
      clock: ref.watch(clockProvider),
      ttl: breedsCacheTtl,
    );
```

`breedsRepositoryProvider` es `keepAlive: true`. El repositorio expuesto desde PR-17 es el **decorador de caché** (`CachedBreedsRepository`) sobre el remoto: el resto del grafo no sabe que existe una caché. Si el provider se pasara a `autoDispose`, se cerraría el `http.Client` y su pool de conexiones en cada navegación.

## Repositorios y fakes

Un repositorio (`IBreedsRepository` → `RemoteBreedsRepository`, en `features/breeds/data/`) y tres lecturas contra el mismo endpoint: `getPage`, `search` y `getById`. No hay repositorio de detalle, ni de imágenes, ni de favoritos: cualquiera de esos sería `IBreedsRepository` con otro método, no una interfaz nueva por pantalla. La caché es un decorador sobre la misma interfaz (`CachedBreedsRepository`), no un cuarto método.

**No hay seed ni datos demo.** La app no siembra una base local ni arranca con razas hardcodeadas: si no hay red, hay `NetworkException` y `error_view.dart` con reintento. Eso es comportamiento esperado, no un caso a tapar con datos falsos en producción.

El fake existe **sólo en tests**, como doble determinista del repositorio, y es la única fuente de datos de los tests de widget y de aplicación:

```dart
// test/fakes/fake_breeds_repository.dart
class FakeBreedsRepository implements IBreedsRepository {
  FakeBreedsRepository({this.breeds = const [], this.error});

  List<Breed> breeds;          // mutable: una caché cambia la respuesta
  AppException? error;         // mutable: se limpia para probar el reintento
  int pageCalls = 0;
  int searchCalls = 0;
  int byIdCalls = 0;
  int clearCalls = 0;
  String? lastSearchQuery;     // lo último que salió como `q`

  @override
  Future<BreedsPage> getPage({required int page, required int limit}) async {
    pageCalls++;
    return pageOf(await _answer(), page: page, limit: limit);
  }

  @override
  Future<BreedsPage> search({
    required String query,
    required int page,
    required int limit,
  }) async {
    searchCalls++;
    lastSearchQuery = query;
    // El fake imita el contrato medido: `q` es substring del nombre, sin
    // distinguir mayúsculas, y también pagina.
    return pageOf(
      [for (final breed in await _answer()) if (breed.name.toLowerCase().contains(query.toLowerCase())) breed],
      page: page,
      limit: limit,
    );
  }

  @override
  Future<Breed> getById(String id) async { /* cuenta, o lanza ServerException(404) */ }

  @override
  void clearCache() => clearCalls++;
}
```

`PagedBreedsRepository` es el segundo doble: pagina de verdad (`page` cero-based, página pasada del final `[]`, `pagination-count` con el total), registra cada request (`pageRequests`, `searchRequests`) y permite que el servidor reporte un `pagination-limit` distinto del pedido (`reportedLimit`) — la regla que `hasMore` no puede leer del header.
Reglas del fake:

- Se inyecta por override del provider: `breedsRepositoryProvider.overrideWithValue(FakeBreedsRepository(...))` dentro de `ProviderScope` en el test. Cero red en tests.
- Es determinista: misma lista en cada corrida, sin `DateTime.now()`, sin `Random`, sin `sleep`.
- Los contadores son por método (`pageCalls`, `searchCalls`, `byIdCalls`, `clearCalls`) desde PR-17, para poder afirmar tres reglas distintas: la búsqueda no pide páginas, volver de la búsqueda no gasta requests (caché), y el detalle pide su `id` una vez por tarjeta abierta. `PagedBreedsRepository` (PR-18) agrega la lista de requests, que es lo que permite fijar `(page: 0, limit: 25)` en la primera carga y el doble `loadMore`.

## Estado (Riverpod)

El grafo se declara con **`@riverpod`** desde PR-16: el generador escribe el tipo del provider y el `Ref`, y los nombres públicos (`breedsNotifierProvider`, `breedsRepositoryProvider`, `rateLimitCooldownProvider`, …) se conservan. Los providers nuevos de la segunda cola: `clockProvider` (PR-17), el `breedsNotifierProvider` paginado sobre `BreedsState` y `breedDetailProvider(id)` como familia (PR-18). La tabla de abajo sigue siendo el mapa del grafo; `filteredBreedsProvider` **ya no existe** (PR-18).

| Provider | Tipo | Archivo | Rol |
|---|---|---|---|
| `httpClientProvider` | `Provider<http.Client>` | `core/network/http_client_provider.dart` | Instancia única del cliente HTTP, `keepAlive` |
| `breedsApiProvider` / `breedsRepositoryProvider` | `Provider<BreedsApi>` / `Provider<IBreedsRepository>` | `features/breeds/data/breeds_repository_provider.dart` | Cliente del endpoint (recibe la key de `EnvKeys`) e interfaz de datos (`keepAlive`), ver arriba |
| `breedsNotifierProvider` | `AsyncNotifierProvider<BreedsNotifier, BreedsState>` | `features/breeds/application/breeds_notifier.dart` | Estado paginado: ítems, página, `hasMore`, `isLoadingMore`, query (PR-18) |
| `breedsSearchQueryProvider` | `NotifierProvider<BreedsSearchQuery, String>` | `features/breeds/application/breeds_search_provider.dart` | Texto crudo de búsqueda |
| `breedsSearchDebouncedProvider` | `StreamProvider<String>` | `features/breeds/application/breeds_search_provider.dart` | Query con debounce (`AppDurations.searchDebounce`, 600 ms inicial dentro de la ventana de 500–1000 ms, PR-18) |
| `breedsAppliedQueryProvider` | `NotifierProvider<BreedsAppliedQuery, String>` | `features/breeds/application/breeds_search_provider.dart` | Query **estabilizada** y normalizada (`trim`, máximo 30 caracteres): la entrada de la máquina de estados (PR-18) |
| `breedDetailProvider` | familia `FutureProvider<Breed>` (`@riverpod`) | `features/breeds/application/breed_detail_provider.dart` | Detalle por `id`, sembrado con lo que ya está en la lista (PR-18) |
| `clockProvider` | `Provider<Clock>` | `core/time/clock.dart` | Reloj inyectable de la caché TTL (PR-17) |
| `rateLimitCooldownProvider` | `NotifierProvider<RateLimitCooldown, int>` | `features/breeds/application/rate_limit_cooldown.dart` | Segundos restantes del cooldown de 60 s tras un `429` (PR-11) |
| `powerSaveServiceProvider` | `Provider<PowerSaveService>` | `core/platform/power_save_service.dart` | Wrapper tipado del `MethodChannel` (PR-14) |
| `networkImageFactoryProvider` | `Provider<NetworkImageFactory>` | `shared/ui/network_image_factory.dart` | Punto de inyección del `ImageProvider`; los tests lo overridean con `MemoryImage` (`03-navigation-ui.md`) |
| `appRouterProvider` | `Provider<GoRouter>` | `core/navigation/app_router_provider.dart` | Router de la app (`03-navigation-ui.md`) |

### Carga: `BreedsNotifier` (una sola máquina de estados)

```dart
// features/breeds/application/breeds_state.dart  (freezed)
BreedsState(items, page, hasMore, isLoadingMore, query)

// features/breeds/application/breeds_notifier.dart
@Riverpod(keepAlive: true, retry: _noRetry, name: 'breedsNotifierProvider')
class BreedsNotifier extends _$BreedsNotifier {
  @override
  Future<BreedsState> build() {
    ref.watch(breedsRepositoryProvider);          // un override tiene que reconstruir
    return _firstPage(ref.watch(breedsAppliedQueryProvider));  // la query es la entrada
  }

  Future<void> loadMore() async { /* guardas: en vuelo, hasMore, query cambiada */ }
  Future<void> refresh() async { /* clearCache() + página 0, sin segundo request en vuelo */ }
}
```

`build()` es la primera carga: página `0` de `/breeds` cuando la query estabilizada está vacía, y la primera página de `search(...)` cuando no lo está — **la misma ruta de datos para lista y búsqueda**. `isLoadingMore` es explícito y no derivado de `AsyncLoading`, porque una página siguiente no puede borrar la lista: `AsyncValue` describe la primera carga y sus errores, `BreedsState` describe la acumulación. Un error de página siguiente deja los ítems y publica el `AsyncError`; un `429` abre el cooldown desde `application/`, igual que la búsqueda y el detalle. `hasMore` sale de `items.length < totalCount` (`pagination-count`) en `/breeds` y de «página llena» en la búsqueda, que no manda el header, **nunca** de `BreedsPage.limit`. El reintento de la primera página sigue siendo `ref.invalidate(breedsNotifierProvider)`.

### Búsqueda: query + debounce, contra el endpoint

> **Forma vigente desde PR-18.** El bloque de abajo muestra el molde de `BreedsSearchQuery` y del `Stream` con debounce, que no cambió de técnica; lo que cambió es la ventana (`AppDurations.searchDebounce`, 500–1000 ms) y que la query estabilizada ya **no** alimenta un filtro en memoria: alimenta el `search(...)` del repositorio, con la misma máquina de estados paginada que la lista.

```dart
// features/breeds/application/breeds_search_provider.dart
class BreedsSearchQuery extends Notifier<String> {
  @override
  String build() => '';

  void set(String value) => state = value;
}

final breedsSearchQueryProvider =
    NotifierProvider<BreedsSearchQuery, String>(BreedsSearchQuery.new);

/// Debounce de `AppDurations.searchDebounce` (600 ms inicial, ventana objetivo
/// 500–1000 ms, ajustada en dispositivo) sin Rx: cada tecla rearma el stream y
/// el timer anterior se cancela en `onDispose`.
final breedsSearchDebouncedProvider = StreamProvider<String>((ref) {
  final query = ref.watch(breedsSearchQueryProvider);
  final controller = StreamController<String>();
  final timer = Timer(AppDurations.searchDebounce, () => controller.add(query));
  ref.onDispose(() {
    timer.cancel();
    controller.close();
  });
  return controller.stream;
});

/// La query que la máquina de estados construye: sólo una estabilizada.
@Riverpod(keepAlive: true)
class BreedsAppliedQuery extends _$BreedsAppliedQuery {
  @override
  String build() {
    ref.listen(breedsSearchDebouncedProvider, (previous, next) {
      final stabilized = next.value;
      if (stabilized == null) return;
      state = normalizeBreedsQuery(stabilized);   // trim + máximo 30
    });
    return '';                                    // la app abre en la lista
  }
}

// Las dos guardas viven en `application/`, no en el campo de texto: sin `q` el
// endpoint responde 10 razas arbitrarias, y 31 caracteres son un `400`.
String normalizeBreedsQuery(String raw) {
  final trimmed = raw.trim();
  return trimmed.length <= breedsSearchQueryMaxLength
      ? trimmed
      : trimmed.substring(0, breedsSearchQueryMaxLength);  // se corta, no se rechaza
}
```

El filtrado local **se borró en PR-18**: la búsqueda va contra `GET /v1/breeds/search?q=` con un `Stream` con debounce (`AppDurations.searchDebounce`) y **pagina con la misma máquina de estados que la lista**. `BreedsSearchQuery.set` sigue siendo la única forma de cambiar el texto y `origin`/`temperament` siguen sin ser buscables, porque `q` matchea el nombre. Una query vacía después de `trim` **no llama** a `search`: vuelve a la lista paginada desde la caché de 1 h, sin request; una de más de 30 caracteres se **corta** a 30 antes de salir. La pantalla escucha el estado paginado; los estados derivados se detallan en `03-navigation-ui.md`. Detalle completo en `plans/plan/04-pr-15-21.md` § PR-18.
