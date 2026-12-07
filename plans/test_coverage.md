# Plan de cobertura de tests — Michi Wiki (`michi_wiki`)

> Qué prueba la suite, qué decidió **no** probar y dónde están los umbrales. Se lee junto con `AGENTS.md` («Testing policy»), `plans/pendientes.md` §10 (los números y los bloqueos) y `plans/plan/04-pr-15-21.md` § PR-21 (la auditoría que dejó la suite como está).
>
> Este documento describe la suite que **existe**, no la que se planeó. Cada archivo que se nombra se puede abrir en `test/`, y cada número de cobertura se midió con los comandos de §6 sobre el árbol final de PR-21; ninguno se estima.
>
> **Idioma.** La prosa de este documento va en español porque es para una persona; todo lo que se escribe en código va en inglés: nombres de archivo, `test(...)`, `group(...)` y `reason:`.

## 1. Estado actual

Medido en la rama `develop` con el árbol de PR-21 completo:

| Hecho | Valor observado |
| --- | --- |
| Casos | **339** (`fvm flutter test` → `+339: All tests passed!`) |
| Archivos de test | **43** en `test/`, más **4** de apoyo que no declaran casos |
| Cobertura global de `lib/` | **98.18 %** (1135 de 1156 líneas) contra un mínimo de 80 % |
| Cobertura de `lib/core/` | **98.11 %** (259 de 264) contra un mínimo de 90 % |
| Cobertura de `lib/features/breeds/{data,application}/` | **97.73 %** (129 de 132) contra un mínimo de 90 % |
| Archivos generados excluidos por el script | 10 (los que el `lcov` incluye; `lib/` tiene 13 `*.g.dart`/`*.freezed.dart`) |

Los tres ámbitos pasan su umbral y el script de ámbitos sale en 0; la tabla completa está en la salida de §6.

**Lo que este documento reemplaza.** Las versiones anteriores describían un plan de 14 PR, un filtro en memoria con debounce de 250 ms, `filteredBreedsProvider`, `fetchBreeds()` y un valor de relleno para los campos ausentes. Nada de eso existe hoy: la búsqueda va contra el endpoint, el listado pagina, el detalle pide su `id` y un dato ausente simplemente no se dibuja. Las secciones de abajo son la descripción vigente.

## 2. Estructura de la suite

```text
test/
├── fakes/
│   ├── fake_breeds_api.dart          # FakeBreedsApi: implements BreedsApi, cuenta y falla a pedido
│   └── fake_breeds_repository.dart   # BreedsRepositoryStub, FakeBreedsRepository y PagedBreedsRepository
├── fixtures/
│   ├── breeds.json                   # copia byte a byte del payload real de 107 razas
│   ├── breeds_full_schema.json       # 3 razas SINTÉTICAS con los puntajes poblados
│   └── README.md                     # origen de cada fixture (uno medido, uno sintético)
├── helpers/
│   └── ui_test_helpers.dart          # PNG 1×1, FakeNetworkImageFactory y pumpSharedUi
├── core/
│   ├── constants/{app_strings,env_keys}_test.dart
│   ├── exceptions/app_exceptions_test.dart
│   ├── models/{breed,breed_serialization}_test.dart
│   ├── navigation/{app_router,app_routes}_test.dart   # + test_app.dart (apoyo)
│   ├── network/{breeds_api,http_client_provider,pagination_headers_degradation}_test.dart
│   ├── platform/power_save_service_test.dart
│   └── theme/app_theme_test.dart
├── features/
│   ├── breeds/
│   │   ├── application/
│   │   │   ├── breed_detail_provider_test.dart
│   │   │   ├── breeds_contract_regression_test.dart
│   │   │   ├── breeds_notifier_test.dart
│   │   │   ├── breeds_search_provider_test.dart
│   │   │   ├── provider_shape_test.dart
│   │   │   └── rate_limit_cooldown_test.dart
│   │   ├── data/
│   │   │   ├── breeds_repository_provider_test.dart
│   │   │   ├── cached_breeds_repository_test.dart
│   │   │   └── remote_breeds_repository_test.dart
│   │   └── presentation/
│   │       ├── adaptive_screens_test.dart
│   │       ├── breed_detail_info_test.dart
│   │       ├── breed_detail_screen_test.dart
│   │       ├── breed_grid_prefetch_test.dart
│   │       ├── breeds_empty_state_test.dart
│   │       ├── landing_pagination_edges_test.dart
│   │       ├── landing_screen_test.dart
│   │       └── rate_limit_test.dart
│   └── splash/presentation/splash_screen_test.dart
├── shared/ui/
│   ├── adaptive_test.dart
│   ├── atomic_layers_test.dart
│   ├── breeds_states_test.dart
│   ├── network_image_factory_test.dart
│   ├── platform_guard_test.dart
│   ├── atoms/{app_network_image,breed_card_skeleton}_test.dart
│   ├── molecules/{empty_view,error_view,info_row}_test.dart
│   └── organisms/breed_card_test.dart
├── theme/app_colors_guard_test.dart
└── tool/coverage_scope_check_test.dart
```

**Cuatro archivos que no declaran casos** y existen para que el resto no abra red ni replique andamiaje: `test/fakes/fake_breeds_api.dart`, `test/fakes/fake_breeds_repository.dart`, `test/helpers/ui_test_helpers.dart` y `test/core/navigation/test_app.dart`.

**Dos dobles de repositorio, no uno.** `FakeBreedsRepository` devuelve una lista fija o lanza el `AppException` inyectado, y su `search` imita el contrato medido (substring del nombre sin distinguir mayúsculas, cortado por `page`/`limit`). `PagedBreedsRepository` pagina de verdad, registra cada request (`pageRequests`, `searchRequests`) y permite que el servidor informe un `pagination-limit` distinto del pedido: es la única forma de probar que `hasMore` no se calcula con ese header.

**Los fixtures no se tocan.** `breeds.json` es una copia sin editar del payload real (107 registros, `image` ausente en 41, `origin` nulo en 7); `breeds_full_schema.json` es **sintético** y así lo dice `test/fixtures/README.md`. Si el contrato cambia, el fixture se reemplaza a mano y se revisan los casos que lo leen; nunca se recorta en silencio.

## 3. Qué protege qué regla

| Regla del producto | Dónde se prueba | Qué se aserta |
| --- | --- | --- |
| Decode tolerante: un registro raro no se lleva los 107 | `core/models/breed_test.dart` | Los 107 registros reales decodifican sin lanzar; `intelligence`/`adaptability` aceptan `int`, `double`, `String` numérico y `null`; `image` ausente, `{}` o sin `url` dejan los tres campos en `null`; `origin` nulo queda `null` y no `''`; `life_span` se conserva crudo |
| Serialización sin campos inventados | `core/models/breed_serialization_test.dart` | `toJson` emite `image` sólo cuando hay algo que emitir; un tamaño `double`, entre comillas o entero decodifica sin lanzar |
| `status` → `AppException` en un solo punto | `core/network/breeds_api_test.dart` («failure mapping») | `403` → `ServerException(403, 'auth')`, `429` → `ServerException(429)` con **un** request (sin reintento), `SocketException`/`ClientException`/`TimeoutException` → `NetworkException` |
| Parseo de la paginación y su degradación | `core/network/breeds_api_test.dart` (`getPage`) y `core/network/pagination_headers_degradation_test.dart` | Los tres headers se parsean a `BreedsPage`; un header ausente o negativo degrada a lo pedido y deja `totalCount` en `null`, nunca inventa un total |
| La búsqueda nunca sale sin `q` | `core/network/breeds_api_test.dart` («search»), `features/breeds/application/breeds_search_provider_test.dart` | `q`, `limit` y `page` van en la URL con `q` codificada; sin resultados es una página vacía y no un error; una query en blanco no dispara `search` |
| Debounce: teclear es gratis, buscar no | `features/breeds/application/breeds_search_provider_test.dart` | Una ráfaga dentro de la ventana gasta **un** request, por el último texto; los tests leen `AppDurations.searchDebounce`, nunca un literal; una query de más de 30 caracteres se corta sin partir un par sustituto |
| La búsqueda no filtra en memoria | `features/breeds/application/breeds_search_provider_test.dart`, `breeds_contract_regression_test.dart` | El estado de la búsqueda son los ítems que devolvió el endpoint; la búsqueda pagina por el mismo `loadMore` |
| Volver de la búsqueda no cuesta requests | `features/breeds/application/breeds_search_provider_test.dart` | Con el decorador de caché real, escribir y borrar la query deja `pageRequests` en uno: la lista vuelve de la caché |
| Caché de 1 h con su borde exacto | `features/breeds/data/cached_breeds_repository_test.dart` | Dentro de la ventana se sirve de memoria; al vencer el TTL se vuelve a pedir y la entrada vieja se reemplaza; `(page, limit)` y `id` son claves distintas; **ni un error ni una búsqueda se cachean**; `clearCache()` vacía todo |
| El repositorio expuesto es el decorador | `features/breeds/data/breeds_repository_provider_test.dart` | Lo que lee la app es `CachedBreedsRepository` sobre el remoto |
| Delegación sin envolver errores | `features/breeds/data/remote_breeds_repository_test.dart` | Los tres métodos reenvían sus argumentos y propagan el mismo `AppException`, sin re-etiquetar |
| Paginación: una página por vez, sin duplicar | `features/breeds/application/breeds_notifier_test.dart` (`loadMore`) | La primera carga gasta un request por `page: 0` con el tamaño de página; dos llamadas en vuelo gastan uno; con `hasMore` falso no se pide nada; la página siguiente se agrega en orden |
| Un error de página no vacía la lista | `features/breeds/application/breeds_notifier_test.dart` | La página que falla conserva los ítems y expone el `AsyncError` |
| `hasMore` sale del conteo del servidor | `features/breeds/application/breeds_notifier_test.dart` (`hasMore`), `breeds_contract_regression_test.dart` | 25 de 25 cierra, 26 abre; una respuesta sin `pagination-count` cae a «página llena»; el `pagination-limit` informado no decide |
| Reintento manual, nunca automático | `features/breeds/application/provider_shape_test.dart` | Un fallo se publica **una** vez y no se reintenta solo; los providers sobreviven a su último listener (el chequeo de `autoDispose` no es vacuo) |
| `429`: cooldown compartido y sin reintento | `features/breeds/application/rate_limit_cooldown_test.dart`, `features/breeds/presentation/rate_limit_test.dart`, `breeds_notifier_test.dart` | Un `429` abre la ventana de 60 s desde la lista, la paginación y el detalle; el contador llega a 0 y sólo habilita la acción; el primer frame muestra la ventana completa y no `0 s` |
| Detalle por `id` sembrado con la lista | `features/breeds/application/breed_detail_provider_test.dart`, `breeds_contract_regression_test.dart`, `breed_detail_screen_test.dart` (`seeded detail`) | El endpoint confirma el registro; si falla, se conserva el de la lista y no hay pantalla de error; sin semilla, un `404` es «Raza no encontrada»; un `429` abre el cooldown igual |
| Vacío no se dibuja | `shared/ui/molecules/info_row_test.dart`, `breed_card_test.dart` (`foot row`), `breed_detail_info_test.dart`, `features/breeds/presentation/breed_detail_screen_test.dart` (`data`) | Una fila sin valor no existe (ni label, ni alto reservado); la tarjeta conserva el alto de su fila de pie aunque no la dibuje; la descripción vacía no dibuja su bloque ni su separación; la descripción con cola numérica corrupta se recorta |
| Fila de pie y tarjeta | `shared/ui/organisms/breed_card_test.dart` | Cabecera con nombre y `Más...`, foto en `3:2`, celdas por campo; sin siguiente raza no se precalienta otra foto; los hápticos se disparan donde corresponde |
| Scroll infinito y sus bordes | `features/breeds/presentation/landing_screen_test.dart` (`pagination`), `landing_pagination_edges_test.dart` | Al acercarse al final se pide la página siguiente una vez; un `429` en la página siguiente no se reintenta al scrollear; desmontar durante el scroll no rompe nada; una búsqueda con una página en vuelo descarta la página tardía |
| Esqueletos en vez de spinner | `features/breeds/presentation/landing_screen_test.dart` (`states`), `shared/ui/atoms/breed_card_skeleton_test.dart` | La primera carga y el footer de la página siguiente dibujan tres esqueletos con la altura de una tarjeta, sin spinner |
| Columnas por ancho y por orientación | `features/breeds/presentation/landing_screen_test.dart` (`breakpoints`), `shared/ui/adaptive_test.dart` | 599.9 → 1 columna, 600 y 1024 → 2, 1025 → 3; landscape sube el piso a 2 sin bajar una grilla más ancha |
| Foto: tres estados distintos | `shared/ui/atoms/app_network_image_test.dart`, `features/breeds/presentation/breed_grid_prefetch_test.dart` | Sin `url` → placeholder del sistema de diseño; descarga en curso → esqueleto estático; descarga fallida → logo del splash; con movimiento reducido no hay fade; el precalentamiento sólo ocurre con el ahorro de energía resuelto en `false` |
| Ancho de decodificación | `shared/ui/network_image_factory_test.dart` | La factory pide el ancho recibido y lo tapa en 1080 |
| Ramas de plataforma | `shared/ui/adaptive_test.dart`, `features/breeds/presentation/adaptive_screens_test.dart` | iOS: barra, campo de búsqueda, indicador, refresco y diálogo Cupertino; Android: sus equivalentes Material; y paridad de comportamiento entre las dos |
| Estados de la UI completos | `shared/ui/breeds_states_test.dart` | Cada fallo tiene su mensaje, un `403` no ofrece reintento, el vacío anuncia su texto, y una auditoría verifica que ninguna rama `error` esté vacía y que ningún widget pinte un `Text('')` |
| Guardas de arquitectura | `shared/ui/atomic_layers_test.dart`, `shared/ui/platform_guard_test.dart`, `theme/app_colors_guard_test.dart` | Átomos y moléculas no importan Riverpod; sólo `network_image_factory.dart` expone un provider en `shared/ui`; el `TargetPlatform` se lee en el helper adaptativo y en el router; ningún hex vive fuera de `app_colors.dart` |
| Navegación por tabla | `core/navigation/app_router_test.dart`, `app_routes_test.dart` | `/`, `/breeds` y `/breeds/:id` resuelven; el `id` llega como path parameter; volver conserva el texto y el scroll; una location desconocida no es un `StateError` |
| Tema y tokens | `core/theme/app_theme_test.dart` | Las dos paletas comparten tokens, las extensiones copian un token y conservan el resto, y la escala tipográfica es la del sistema de diseño |
| Configuración fail-fast | `core/constants/env_keys_test.dart`, `core/constants/app_strings_test.dart` | Una key vacía es `EnvConfigException` con el texto que manda a usar el flag; los textos del producto son exactos y los mensajes parametrizados interpolan |
| Canal nativo que degrada | `core/platform/power_save_service_test.dart` | `MissingPluginException`, `PlatformException` y un resultado nulo responden `false`; el nombre del canal vive en un solo archivo de `lib/` |
| Un cliente HTTP por app | `core/network/http_client_provider_test.dart` | Una instancia por contenedor, cerrada al liberarlo |
| El propio gate | `tool/coverage_scope_check_test.dart` | El parseo del `lcov`, el agrupado por ámbito, el salto de generados y el código de salida se prueban sobre un `lcov` sintético |

## 4. Cobertura por tramo

**Primera cola (PR-01 a PR-14), cerrada.** Dejó los archivos base: `breed_test`, `breeds_api_test`, `remote_breeds_repository_test`, `breeds_notifier_test`, `landing_screen_test`, `breed_detail_screen_test`, `splash_screen_test`, `app_router_test`, `power_save_service_test`, más `adaptive_test` y `breeds_states_test` para las ramas de plataforma y los tres estados. PR-01, PR-02, PR-12, PR-13 (lado nativo) y PR-14 (asset del ícono) no llevan archivo propio: se verifican con `analyze`, con aserciones de textos y, cuando hace falta dispositivo, a mano.

**Segunda cola (PR-15 a PR-22).** Lo que agregó o reescribió cada PR:

| PR | Aporte a la suite |
| --- | --- |
| PR-15 | Ninguno: es medición. Sus números viven en `plans/api_reference.md` y son la entrada de los casos de PR-17 |
| PR-16 | Borra los tests de igualdad escritos a mano (`freezed` genera `==`/`hashCode`); agrega el round-trip de `toJson` en `breed_serialization_test` |
| PR-17 | `pagination_headers_degradation_test`, `cached_breeds_repository_test`, `breeds_repository_provider_test`; `breeds_api_test` pasa de una lectura a tres |
| PR-18 | Reescribe `breeds_notifier_test` (paginación, `hasMore`, `refresh`), `breeds_search_provider_test` (debounce contra el endpoint) y agrega `breed_detail_provider_test`, `breeds_contract_regression_test` y `provider_shape_test` |
| PR-19 | `breed_card_skeleton_test`, `breed_grid_prefetch_test`, `landing_pagination_edges_test`; el grupo `pagination` y `breakpoints` de `landing_screen_test` |
| PR-20 | `info_row_test`, `breed_detail_info_test` y el grupo `data` de `breed_detail_screen_test`: vacío no se dibuja |
| PR-21 | Auditoría: **borra** los casos que sólo repetían el contrato del endpoint y los obvios, y **agrega** las guardas de error que faltaban (la búsqueda y `getById` propagan su `AppException`) |
| PR-22 | `app_colors_guard_test` sigue igual; la paleta nueva se verifica con el guard y la tabla de contrastes de `plans/design_system.md` §2 |

## 5. Política: qué se prueba y qué no

La regla de `AGENTS.md` («Testing policy») aplicada, en orden. Las tres preguntas de la auditoría de PR-21:

1. **¿Prueba nuestro código o el de TheCatAPI?** Lo segundo se borra. El contrato del endpoint se mantiene en `plans/api_reference.md`, donde se re-mide; no en la suite.
2. **¿Prueba lo obvio?** Se borra: getters, constructores `const`, `toString` generado, `expect(1, 1)`.
3. **¿Protege una regla del producto?** Se queda, incluido el decode tolerante: es nuestro parser y un `5.0` leído con un cast duro mata las 107 filas.

**Lo que se conserva aunque parezca «de API»:** el decode de los 107 registros reales, el mapeo `status → AppException`, el parseo de los headers de paginación, la normalización de la query, la regla «la búsqueda no filtra en memoria», el borde del TTL de la caché, «un error de página no vacía la lista», «el detalle conserva lo de la lista si el request falla» y «lo vacío no se dibuja».

### Lo que se decidió **no** probar, con su razón

| No se prueba | Por qué |
| --- | --- |
| `ParseException` cuando el body de la lista llega con forma de objeto | Era un caso negativo que existía para fijar que el by-id **no** se consumía. Hoy se consume, así que la aserción ya no describe ninguna regla del producto: el cast del body es una línea defensiva, y el contrato del endpoint se mantiene en `plans/api_reference.md` §2 |
| `ParseException` cuando el body del detalle llega como array | Simétrico al anterior y con la misma razón: es la otra mitad de una aserción sobre la forma del payload, no sobre el comportamiento de la app. Queda cubierto de hecho por el caso «un elemento no-map es `ParseException`» en la lista, que sí protege el decode del catálogo |
| El **orden** del array que devuelve `/breeds/search` | El orden no es una regla del producto: la app no reordena ni promete un orden distinto del que llega. Lo que sí se prueba es que los ítems del estado son los que devolvió el endpoint y que la búsqueda no filtra |
| Rangos y códigos del endpoint: `limit` 1..1000, `q` 1..30, el `403` es `403`, `image` falta en 41/107 | Es el contrato del proveedor. Lo prueba TheCatAPI y lo documenta `plans/api_reference.md`; repetirlo acá crearía un test que falla cuando el proveedor cambia algo que la app tolera |
| Igualdad de valor de los modelos | La genera `freezed` y no es una regla nuestra. Los tests escritos a mano se borraron en PR-16 |
| Un valor de relleno para un campo ausente | El relleno se eliminó de la app (PR-20). Un test que lo esperara estaría fijando el comportamiento contrario |
| Golden tests de píxeles | Sensibles a la plataforma y a las fuentes; se decidieron fuera de alcance. La estructura se prueba por widgets y texto, y el aspecto se verifica a mano en simulador y emulador |
| Paleta por contraste numérico en un test | La tabla de contrastes vive en `plans/design_system.md` §2 y el guard de tokens impide un hex suelto; medir ratios en un test sería duplicar la calculadora sin proteger una regla nueva |

**Nada de lo anterior se borró para que un gate pasara.** Después de la auditoría los tres ámbitos siguen por encima de su umbral (§1).

## 6. Umbrales y cómo se corren los gates

```bash
# 1. Suite completa (sin red: fakes, MockClient y una factory de imágenes falsa)
fvm flutter test

# 2. Cobertura: escribe coverage/lcov.info
fvm flutter test --coverage

# 3. Gate global: 80 % sobre lib/, generados excluidos
fvm dart run cover check --min-coverage 80 --exclude-generated

# 4. Gate por ámbito: 90 % en lib/core/ y breeds/{data,application}
fvm dart run tool/coverage_scope_check.dart

# 5. Análisis estático (very_good_analysis, incluye test/)
fvm flutter analyze

# Reporte HTML, si hace falta mirar un archivo puntual
genhtml --output-directory coverage/html coverage/lcov.info
```

Salida observada del paso 4 en el árbol final de PR-21:

```text
scope                                       lines  covered   coverage   minimum  result
global (lib/)                                1156     1135     98.18%    80.00%  PASS
lib/core/                                     264      259     98.11%    90.00%  PASS
lib/features/breeds/{data,application}/       132      129     97.73%    90.00%  PASS
Generated files skipped: 10
Coverage gate: every scope is at or above its minimum.
```

| Umbral | Valor | Cómo se verifica |
| --- | --- | --- |
| Global | **≥ 80 %** de líneas de `lib/` | `cover check --min-coverage 80 --exclude-generated` |
| Estricto por ámbito | **≥ 90 %** en `lib/core/` y `lib/features/breeds/{data,application}/` | `tool/coverage_scope_check.dart` |

**Los umbrales no se bajan en silencio.** `cover check` no acepta mínimos por directorio, y por eso el 90 % vive en `tool/coverage_scope_check.dart`: un script de ~100 líneas que parsea `coverage/lcov.info`, agrupa por prefijo de archivo, salta los generados e imprime la tabla de arriba, saliendo con código ≠ 0 si algún ámbito queda por debajo. El script tiene sus propios tests (`test/tool/coverage_scope_check_test.dart`) sobre un `lcov` sintético.

Si un ámbito no llegara al umbral, las dos salidas legítimas son **agregar los tests que faltan** o **proponer un umbral nuevo por escrito, con su razón**. Debilitar un test o excluir un archivo para que el gate pase no es una de ellas.

**Por qué un umbral y no un chequeo por archivo.** `fvm flutter test --coverage` no incluye en el `lcov` los archivos que ningún test importa: no aparecen, no aparecen en 0 % y un chequeo por archivo pasaría. Un umbral numérico falla cuando el denominador no crece con el código.

## 7. Reglas que la suite respeta

- **Ningún test abre un socket.** `breeds_api_test` usa el `MockClient` de `package:http/testing.dart`; todo lo que está por encima de `BreedsApi` corre con un repositorio falso inyectado por `breedsRepositoryProvider.overrideWithValue(...)`; las imágenes salen de `FakeNetworkImageFactory` (un `MemoryImage` de un PNG 1×1), así que `cached_network_image` nunca pide red ni un platform channel.
- **Ningún test lee la key.** La key llega por constructor con el literal falso `'test-key'`; `String.fromEnvironment` está vacío en el entorno de test y nadie abre `.env`.
- **Ningún canal nativo real.** El `MethodChannel` se sustituye con `TestDefaultBinaryMessengerBinding`; ningún test necesita dispositivo, simulador ni emulador.
- **Sin paquetes de mocking.** Los dobles son clases escritas a mano (`test/fakes/`), deterministas: sin `DateTime.now()`, sin `Random`, sin `sleep`. El reloj de la caché es una función inyectada, así que el borde del TTL se prueba moviendo el reloj.
- **Sin `skip` ni `expect` comentados.** La cantidad de casos es informativa; lo que se exige es el porcentaje y el verde.

## 8. Cómo agregar un caso

1. ¿Protege una regla del producto? Si no, no es un test (§5).
2. Escribilo primero y vela fallar por la razón correcta: un test que no puede fallar por un cambio de comportamiento plausible no es un test.
3. Asertá el efecto observable: el texto exacto, el contador de requests (`pageCalls`, `searchRequests`, `byIdCalls`), el código de salida del gate. No la estructura interna.
4. Si el caso depende de un tiempo, leelo del token (`AppDurations.searchDebounce`) o inyectá el reloj; nunca escribas el número.
5. Corré el archivo, después la suite y los dos gates (§6). Si el cambio toca un provider o un modelo `@freezed`, corré antes `fvm dart run build_runner build`.
6. Si el caso cambia un comando, una opción o un mensaje visible, actualizá la documentación que lo describe en el mismo commit.
