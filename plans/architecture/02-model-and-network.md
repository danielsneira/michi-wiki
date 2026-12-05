# 02 · Modelo y red

Un modelo (`Breed`), tres excepciones, una capa HTTP de cuatro archivos, un repositorio de un método y el grafo de estado que los conecta. Nada de esta capa conoce widgets ni `BuildContext`.

## Modelo de dominio: `Breed` (`lib/core/models/breed.dart`)

Clase inmutable con constructor `const`, campos `final`, `fromJson` y `toJson` escritos a mano (sin codegen, `01-bootstrap.md`).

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
class Breed {
  const Breed({
    required this.id,
    required this.name,
    required this.description,
    required this.temperament,
    required this.lifeSpan,
    this.origin,
    this.intelligence,
    this.adaptability,
    this.imageUrl,
    this.imageWidth,
    this.imageHeight,
  });

  factory Breed.fromJson(Map<String, dynamic> json) {
    final image = json['image'] as Map?; // ausente en 41/107; nunca null
    return Breed(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      temperament: json['temperament']?.toString() ?? '',
      origin: json['origin']?.toString(),                    // null en 7/107
      lifeSpan: json['life_span']?.toString() ?? '',         // "14-17", "1": texto crudo
      intelligence: (json['intelligence'] as num?)?.toInt(),  // int, double, String numérico o null
      adaptability: (json['adaptability'] as num?)?.toInt(),
      imageUrl: image?['url']?.toString(),
      imageWidth: (image?['width'] as num?)?.toInt(),
      imageHeight: (image?['height'] as num?)?.toInt(),
    );
  }

  final String id; // y los otros 10 campos de la tabla, todos `final`

  // toJson emite las mismas claves que lee fromJson (`image` anidado incluido),
  // para que el round-trip del test sea real.
}
```

> **Regla:** `fromJson` tolera `null`, claves ausentes **y tipos numéricos distintos**: `(json['x'] as num?)?.toInt()` en los cuatro numéricos y `json['x']?.toString()` en los textos. Un `as int?` sobre un `5.0` lanza, y como la lista se decodifica entera, **un solo registro que lance mata los 107**: el parser tiene que sobrevivir a `int`, `double`, `String` numérico y `null` en cada campo opcional. La API es despareja entre razas (`origin` null en 7/107, `image` **ausente** en 41/107), así que un cast duro convierte un dato faltante en un crash de toda la lista. Los campos de texto requeridos caen a cadena vacía; `origin`, los numéricos y los tres de imagen son nullable. La UI decide cómo mostrar un vacío —`—` de `AppStrings.emptyValue` para un dato, o el placeholder de foto cuando `imageUrl` es `null`—, el parser no. El invariante completo está en `plans/api_reference.md` §4: **`Breed.fromJson` no puede lanzar con ninguno de los 107 registros reales**, y el test lo prueba con el payload completo (`test/fixtures/breeds.json`).

Sin `copyWith`, sin `==`/`hashCode` custom y sin `Equatable`: no hay comparación estructural en el flujo (la búsqueda filtra, no diffea). Si hiciera falta, se agrega con su motivo.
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
| Método y path | `GET /v1/breeds` — el **único** endpoint que consume la app |
| Base URL | `https://api.thecatapi.com/v1` (constante, `core/constants/`) |
| Autenticación | Header `x-api-key: <key>`. El query param `?api_key=` **también funciona** (mismo `200`, body byte-idéntico), pero usamos el header: la key no entra en la URL ni en logs |
| Query params | **ninguno**: ni `limit`, ni `page`, ni `attach_image`. El `limit` default del servidor es **1000** y `pagination-count` es **107**: **una sola llamada trae todo**, no se pagina |
| Respuesta | `List<dynamic>` en la raíz — **array de 107 objetos raza** —: no viene envuelto en un objeto |
| Sin key | **`403`** `"Authentication required. Please provide a valid API key."` — no `401`. En la app ese caso no debería ocurrir: sin `THECATAPIKEY` el arranque falla con `EnvConfigException`, y un `403` real significa key presente pero inválida |
| `GET /v1/breeds/{id}` | Devuelve un **objeto suelto**, no un array. **No se usa**: no hay `fetchBreedById` |

Una sola llamada en toda la app: el detalle no hace request propio, resuelve la raza desde la lista ya cargada (`03-navigation-ui.md`). El contrato completo, con las mediciones y los códigos de estado, está en `plans/api_reference.md` §2 y §6.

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
| `breeds_api.dart` | `Future<List<Breed>> fetchBreeds()`: hace el `GET` con el `http.Client` y la key que recibe por constructor, aplica `apiHeaders()`, aplica `.timeout(ApiConstants.receiveTimeout)`, valida el status con `mapStatus`, decodifica con `jsonDecode` y mapea cada elemento con `Breed.fromJson`. |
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

  Future<List<Breed>> fetchBreeds() async {
    final http.Response response;
    try {
      response = await _client
          .get(
            Uri.parse('$catApiBaseUrl/breeds'),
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
    if (decoded is! List) {
      throw const ParseException('breeds: forma inesperada');
    }
    try {
      return decoded
          .cast<Map<String, dynamic>>()
          .map(Breed.fromJson)
          .toList(growable: false);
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
// features/breeds/data/i_breeds_repository.dart
abstract interface class IBreedsRepository {
  Future<List<Breed>> fetchBreeds();
}

// features/breeds/data/remote_breeds_repository.dart
class RemoteBreedsRepository implements IBreedsRepository {
  RemoteBreedsRepository(this._api);
  final BreedsApi _api;

  @override
  Future<List<Breed>> fetchBreeds() => _api.fetchBreeds();
}

// features/breeds/data/breeds_repository_provider.dart
final breedsApiProvider = Provider<BreedsApi>(
  (ref) => BreedsApi(ref.watch(httpClientProvider), apiKey: EnvKeys.theCatApiKey),
);

final breedsRepositoryProvider = Provider<IBreedsRepository>(
  (ref) => RemoteBreedsRepository(ref.watch(breedsApiProvider)),
);
```

`breedsRepositoryProvider` es `keepAlive: true`: sin codegen, un `Provider` global de Riverpod no es auto-dispose por defecto, así que no se marca `autoDispose` y el repositorio sobrevive a cualquier rebuild del árbol de widgets. Si alguien lo pasa a `autoDispose`, se cerraría el `http.Client` y su pool de conexiones en cada navegación.

## Repositorios y fakes

Un repositorio (`IBreedsRepository` → `RemoteBreedsRepository`, en `features/breeds/data/`) y un método contra un endpoint (`GET /v1/breeds`). No hay repositorio de detalle, ni de imágenes, ni de favoritos: cualquiera de esos sería `IBreedsRepository` con otro método, no una interfaz nueva por pantalla.

**No hay seed ni datos demo.** La app no siembra una base local ni arranca con razas hardcodeadas: si no hay red, hay `NetworkException` y `error_view.dart` con reintento. Eso es comportamiento esperado, no un caso a tapar con datos falsos en producción.

El fake existe **sólo en tests**, como doble determinista del repositorio, y es la única fuente de datos de los tests de widget y de aplicación:

```dart
// test/fakes/fake_breeds_repository.dart
class FakeBreedsRepository implements IBreedsRepository {
  FakeBreedsRepository({this.breeds = const [], this.error});

  final List<Breed> breeds;
  final AppException? error;
  int fetchCalls = 0;

  @override
  Future<List<Breed>> fetchBreeds() async {
    fetchCalls++;
    if (error != null) throw error!;
    return breeds;
  }
}
```
Reglas del fake:

- Se inyecta por override del provider: `breedsRepositoryProvider.overrideWithValue(FakeBreedsRepository(...))` dentro de `ProviderScope` en el test. Cero red en tests.
- Es determinista: misma lista en cada corrida, sin `DateTime.now()`, sin `Random`, sin `sleep`.
- `fetchCalls` existe para poder afirmar la regla de "el detalle no hace un segundo fetch" y para verificar que el reintento sí vuelve a pedir.

## Estado (Riverpod)

El grafo completo se declara a mano. Todos son estado o puntos de inyección; ninguno se genera:

| Provider | Tipo | Archivo | Rol |
|---|---|---|---|
| `httpClientProvider` | `Provider<http.Client>` | `core/network/http_client_provider.dart` | Instancia única del cliente HTTP, `keepAlive` |
| `breedsApiProvider` / `breedsRepositoryProvider` | `Provider<BreedsApi>` / `Provider<IBreedsRepository>` | `features/breeds/data/breeds_repository_provider.dart` | Cliente del endpoint (recibe la key de `EnvKeys`) e interfaz de datos (`keepAlive`), ver arriba |
| `breedsNotifierProvider` | `AsyncNotifierProvider<BreedsNotifier, List<Breed>>` | `features/breeds/application/breeds_notifier.dart` | Carga la lista |
| `breedsSearchQueryProvider` | `NotifierProvider<BreedsSearchQuery, String>` | `features/breeds/application/breeds_search_provider.dart` | Texto crudo de búsqueda |
| `breedsSearchDebouncedProvider` | `StreamProvider<String>` | `features/breeds/application/breeds_search_provider.dart` | Query con debounce de 250 ms (`StreamController` + `Timer`) |
| `filteredBreedsProvider` | `Provider<AsyncValue<List<Breed>>>` | `features/breeds/application/breeds_search_provider.dart` | Lista filtrada derivada |
| `rateLimitCooldownProvider` | `NotifierProvider<RateLimitCooldown, int>` | `features/breeds/application/rate_limit_cooldown.dart` | Segundos restantes del cooldown de 60 s tras un `429` (PR-11) |
| `powerSaveServiceProvider` | `Provider<PowerSaveService>` | `core/platform/power_save_service.dart` | Wrapper tipado del `MethodChannel` (PR-14) |
| `networkImageFactoryProvider` | `Provider<NetworkImageFactory>` | `shared/ui/network_image_factory.dart` | Punto de inyección del `ImageProvider`; los tests lo overridean con `MemoryImage` (`03-navigation-ui.md`) |
| `appRouterProvider` | `Provider<GoRouter>` | `core/navigation/app_router_provider.dart` | Router de la app (`03-navigation-ui.md`) |

### Carga: `BreedsNotifier`

```dart
// features/breeds/application/breeds_notifier.dart
class BreedsNotifier extends AsyncNotifier<List<Breed>> {
  @override
  Future<List<Breed>> build() =>
      ref.watch(breedsRepositoryProvider).fetchBreeds();
}

final breedsNotifierProvider =
    AsyncNotifierProvider<BreedsNotifier, List<Breed>>(BreedsNotifier.new);
```

`build()` es la única carga. No hay métodos `load()`/`refresh()` en el notifier: el reintento lo dispara la UI con `ref.invalidate(breedsNotifierProvider)`, que vuelve a correr `build()` y deja `AsyncValue` en `loading` → `data`/`error` sin código extra.

### Búsqueda: query + provider derivado

```dart
// features/breeds/application/breeds_search_provider.dart
class BreedsSearchQuery extends Notifier<String> {
  @override
  String build() => '';

  void set(String value) => state = value;
}

final breedsSearchQueryProvider =
    NotifierProvider<BreedsSearchQuery, String>(BreedsSearchQuery.new);

/// Debounce de 250 ms sin Rx: cada tecla rearma el stream y el timer anterior
/// se cancela en `onDispose`.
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

final filteredBreedsProvider = Provider<AsyncValue<List<Breed>>>((ref) {
  final query =
      ref.watch(breedsSearchDebouncedProvider).valueOrNull?.trim().toLowerCase() ?? '';
  return ref.watch(breedsNotifierProvider).whenData((breeds) {
    if (query.isEmpty) return breeds;
    return breeds
        .where((b) => b.name.toLowerCase().contains(query))
        .toList(growable: false);
  });
});
```

El filtrado es **local, en memoria y sólo por nombre**: no hay request por búsqueda, no hay cancelación de requests, y `origin` y `temperament` no entran en el `where` (por eso el placeholder dice `Buscar por raza` y no promete país). Lo único que se difiere es el **debounce de 250 ms**, resuelto con un `Stream` (`StreamController` + `Timer`) expuesto como `StreamProvider`: teclear rápido emite una sola vez y refiltra una sola vez. La pantalla escucha `filteredBreedsProvider`; `BreedsSearchQuery.set` es la única forma de cambiar el texto. Los estados que la UI deriva de ese `AsyncValue` —carga, datos, vacío, error— se detallan en `03-navigation-ui.md`.
