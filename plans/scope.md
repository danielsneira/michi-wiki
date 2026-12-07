# Alcance — Michi Wiki (michi_wiki)

> Este documento fija **qué se entrega, qué no se entrega y con qué criterio se decidió cada corte**. El criterio es único: **tier B — MVP fiel al enunciado más las señales que el perfil de Pragma declara**. "Fiel al enunciado" significa que cada pantalla, dato y comportamiento del material entregado se implementa; "señales del perfil" significa que cada requisito técnico del aviso de Pragma tiene un artefacto verificable en el repositorio o una razón escrita para no tenerlo. Lo que queda afuera, queda afuera con su razón: no hay alcance implícito, no hay "ya que estamos".

## 1. El enunciado en una frase

Una aplicación Flutter nativa para iOS y Android que consume TheCatAPI, lista las razas de gatos **paginadas de a 25 con carga automática al scrollear**, busca **contra el endpoint** (`GET /v1/breeds/search?q=`) y abre cada raza en un detalle con la foto en una zona fija y la información en una zona scrollable, **pidiendo la raza por `id` y pintando primero lo que traía la lista**. La API key entra en el build por `--dart-define-from-file=.env`: no hay pantalla que la pida y la app no guarda secretos (la razón del corte está en §4). La búsqueda, la paginación, el detalle por `id` y la caché de 1 h son la segunda cola (PR-15 a PR-22, `plans/plan/04-pr-15-21.md`).

Las dos fuentes de las que sale el alcance no se mezclan: el **enunciado** aporta las pantallas, la clave pública, la API y el comportamiento visual; el **perfil de Pragma** aporta la vara técnica con la que se evalúa cómo está construido. Ninguna agrega una funcionalidad de producto que la otra no pida. La tecnología concreta que sostiene cada pieza está en `plans/stack.md`; este documento no repite versiones ni justifica paquetes.

El tier B se eligió porque las tres alternativas fallaban en algo concreto. Un MVP mínimo que sólo pintara la lista no daba señales del perfil y dejaba media evaluación sin evidencia. Un alcance ampliado con backend, auth y persistencia agregaba producto que nadie pidió y ponía el riesgo en piezas que el enunciado no evalúa. Y un alcance aspiracional con codegen, Web y multi-plataforma habría cubierto más casillas del perfil con más superficie de fallo y menos tiempo por casilla. El punto medio es éste: todo lo que el enunciado pide, más un artefacto verificable por cada requisito del perfil, sin una sola funcionalidad de producto que el enunciado no nombre.

El corte tiene dos límites duros. **No se agregan pantallas** que el enunciado no describa, aunque cubran un plus del perfil. **No se agregan capas** que no tengan un consumidor real en la app: una capa sin consumidor no es arquitectura, es código que hay que mantener y no se ejecuta.

## 2. Pantallas y estados

Cuatro vistas de mockup sobre tres pantallas. El mockup trae cuatro: splash, landing, detalle arriba y el mismo detalle con la información scrolleada. La app monta **tres pantallas** —Splash, Landing y Detalle— y la cuarta vista es un **estado del Detalle**: el scroll no cambia de ruta ni monta otro árbol de widgets. No se agrega una quinta pantalla que el mockup no tenga.

### Splash

- **Qué ve el usuario.** El icono del gato y el wordmark `Michi Wiki` sobre el fondo del design system, con la animación de entrada. Sin barra de progreso ni texto de carga.
- **De qué depende.** De los activos locales del icono y del wordmark, del tema, y de que la ruta `/breeds` exista en la tabla de `go_router` antes de navegar. No depende de la red: el splash no espera la API.

### Landing (listado con búsqueda)

- **Loading.** Placeholder de la lista mientras la primera llamada está en vuelo. No hay spinner de pantalla completa: la estructura de la lista ya se ve. Desde **PR-19** ese placeholder son **esqueletos de tarjeta** (`breed_card_skeleton`) con la altura de una tarjeta real —barra de encabezado, bloque de foto en `card_photo_aspect` y barra de pie, todo en `surface_container_high`—, **sin shimmer** (§5 del design system), tres por tanda. El mismo esqueleto hace de footer cuando se está cargando la página siguiente, y la búsqueda recargada también los muestra en lugar del spinner.
- **Data.** Lista de razas con la tarjeta del design system: foto, nombre y los datos de la tarjeta. Scroll continuo sobre las 107 razas: **scroll infinito desde PR-19**, un request por página cuando faltan tres ítems para el final visible, guardado por `hasMore` e `isLoadingMore` del estado (nunca por un `bool` local) y sin vaciar la lista mientras carga. La rejilla usa 1/2/3 columnas según el ancho y **landscape sube el piso a 2 (PR-19)**: un teléfono apaisado de 568 lógicos pasa de 1 a 2 columnas y una tablet no cambia.
- **Empty by search.** La consulta no matchea ninguna raza. Es un estado propio, distinto del error y distinto de la carga: muestra el término buscado y una acción para limpiar la búsqueda.
- **Error.** Key ausente o inválida (`403`), límite de requests (`429`), error de red, error de parseo. Cada uno con su mensaje, y el reintento disponible sólo donde tiene sentido.
- **De qué depende.** Del repositorio de razas a través del provider de estado, del input de búsqueda (**debounce de 500–1000 ms**, valor ajustado en dispositivo, PR-18) y del cliente HTTP con la key inyectada en build. Cada query estabilizada es un `GET /v1/breeds/search?q=` contra el endpoint, no un filtro local (PR-17/PR-18).

### Detalle

- **Zona fija.** La foto ocupa la parte superior y no se mueve mientras la información hace scroll por debajo. La proporción se reserva antes de descargar la imagen usando las dimensiones que trae el payload.
- **Zona scrollable.** Nombre, origen, temperamento, esperanza de vida y descripción, en el orden del design system.
- **Estados de dato.** Raza sin foto (41 de 107): la zona fija muestra el placeholder del design system y nunca un recuadro roto; si la foto tiene URL y la descarga falla, muestra el logo del splash (PR-19). **Campo opcional ausente (PR-20): no se dibuja** —ni la fila, ni el label, ni un `—`—, y la regla anterior queda superada. No se inventa ni se deriva ningún valor.
- **De qué depende.** De la lista ya cargada **como semilla** y de `GET /v1/breeds/{id}`: pinta al instante lo que trajo la lista y se refresca con la respuesta; si el request falla, se conserva lo de la lista y no hay pantalla de error (PR-17/PR-18/PR-20). El `id` llega como path parameter de `/breeds/:id`. ~~no hay segunda llamada ni `fetchBreedById`~~ → **superado por FR-12**.

### Matriz de estados

Los estados no se descubren implementando: se listan acá para que la suite de tests tenga un caso por fila.

| Pantalla | Estado | Disparador | Qué se ve | ¿Ofrece reintento? |
|---|---|---|---|---|
| Splash | animación | arranque de la app | icono y wordmark animados | no |
| Landing | cargando | primera llamada en vuelo | estructura de lista con placeholders | no |
| Landing | cargando la página siguiente | el scroll llega a tres ítems del final | las tarjetas ya cargadas y tres esqueletos de footer (PR-19) | no |
| Landing | datos | respuesta `200` decodificada | 107 tarjetas, scroll continuo | no |
| Landing | vacío por búsqueda | query sin coincidencias | término buscado y acción para limpiar | no |
| Landing | error `403` | key ausente o inválida | mensaje de configuración, sin botón de reintento | no |
| Landing | error `429` | más de 10 requests por minuto | mensaje con la espera y reintento deshabilitado | no |
| Landing | error de red | timeout, DNS, sin conexión | mensaje de red | sí |
| Landing | error de parseo | payload con forma inesperada | mensaje genérico de datos | sí |
| Detalle | con foto | `image` presente (66 de 107) | foto en zona fija, información con scroll | no |
| Detalle | sin foto | `image` ausente (41 de 107) | placeholder en la zona fija, misma jerarquía | no |
| Detalle | dato opcional ausente | `origin` nulo, `intelligence`/`adaptability` ausentes | la fila no se dibuja: ni label, ni `—`, ni alto reservado (PR-20) | no |
| Detalle | con scroll | el usuario desplaza la zona de información | la foto sigue fija arriba y la información se desplaza por debajo | no |

El reintento no es un botón decorativo: existe sólo donde repetir la operación puede cambiar el resultado. Un `403` no mejora reintentando, y un `429` empeora.

## 3. Dentro del alcance

- **Bootstrap reproducible.** `.fvmrc` con pin exacto `3.50.2`, `.fvm/` ignorado, `.env.example` versionado, `.env` ignorado, `analysis_options.yaml` curado sobre un único linter y `dart format` como dueño del layout. Artefacto: PR-01, con el `pubspec.yaml` y el lock resueltos; el archivo de lints completo está en `plans/architecture/01-bootstrap.md`.
- **Núcleo compartido.** Tema y tokens del design system como `ThemeExtension` (`app_colors.dart`, `app_typography.dart`, `app_spacing.dart`, con cero hex fuera de `app_colors.dart`), constantes de layout, excepciones de dominio y cliente HTTP con la key en un solo punto. Artefacto: `lib/core/` completo, sin dependencias de feature (PR-02 y PR-03); detalle en `plans/architecture/02-model-and-network.md` y `03-navigation-ui.md`.
- **Contrato de la API modelado con evidencia.** `Breed` de 11 campos, `fromJson` que no lanza con ninguno de los 107 registros reales, mapeo de status a excepción en un solo lugar. Artefacto: modelo, cliente y fixture real versionado como fixture de tests.
- **Repositorio con implementación remota y falsa.** Interfaz de repositorio, implementación HTTP y `FakeBreedsRepository` con datos de semilla para que la suite y las pantallas corran sin red. Artefacto: PR-04.
- **Estado con Riverpod.** Carga de razas y query de búsqueda como providers separados, con `AsyncValue` exponiendo carga, dato y error. Artefacto: `breeds/application/`.
- **Búsqueda con debounce real.** `StreamController` alimentado por el input, debounce de **500–1000 ms** en un solo token (`AppDurations.searchDebounce`, PR-18) y `StreamProvider` como fuente del término. **El filtrado pasó al servidor** (PR-17/PR-18): cada query estabilizada es un `GET /v1/breeds/search?q=` paginado, y el filtro en memoria de PR-05 ya no existe. Artefacto: repositorio con `search`, estado paginado y sus tests.
- **Paginación y scroll infinito.** `GET /v1/breeds?limit=25&page=N`, `hasMore` derivado del total del servidor, carga automática al acercarse al final y esqueletos mientras carga (PR-17 a PR-19). Artefacto: `BreedsPage`, `BreedsState`, landing.
- **Caché de 1 hora en memoria.** Páginas y detalle por `id`, con reloj inyectable, sin dependencia nueva; no cachea búsquedas ni errores y el pull-to-refresh la limpia (PR-17). Artefacto: `CachedBreedsRepository` y su test de vencimiento.
- **Codegen acotado.** `freezed` para los modelos data-only y `riverpod_generator` para los providers, con `build_runner` en el ciclo y los generados versionados; **`json_serializable` queda fuera** porque el `fromJson` tolerante se escribe a mano (PR-16). Artefacto: `pubspec.yaml`, `*.freezed.dart`/`*.g.dart` versionados y `AGENTS.md` actualizado.
- **Las tres pantallas y todos sus estados.** Según §2, con `go_router` como tabla de rutas central (`app_router.dart` + `app_routes.dart`, PR-06) y la transición splash → landing por `/breeds`. Artefacto: `breeds/presentation/` y `lib/core/navigation/` (PR-06 a PR-09).
- **Layout adaptativo con breakpoints.** `MediaQuery` y `LayoutBuilder` para decidir densidad de lista y ancho de columna; widgets Material o Cupertino según plataforma en los controles que el sistema dibuja. Artefacto: PR-10.
- **Integración nativa mínima.** Un `MethodChannel` con wrapper tipado que reporta si el sistema está en modo de ahorro de energía; mientras lo está, la app no prefetchea imágenes. Artefacto: PR-13 —Dart más el lado Swift y Kotlin— y un test con el canal sustituido, sin dispositivo.
- **Icono de aplicación.** Icono de iOS y adaptativo de Android generados desde el activo de origen del enunciado, que es un **placeholder**: reemplazarlo es cambiar el archivo y la configuración del generador, sin tocar código. Artefacto: PR-14.
- **Lints y análisis limpio.** `flutter analyze` sin hallazgos con `analysis_options.yaml` curado sobre `very_good_analysis`: reglas de estilo apagadas con su razón y reglas de calidad explícitas, con `dart format` como dueño del layout. Artefacto: `analysis_options.yaml` más el estado del análisis en el README de entrega.
- **Cobertura con umbral y gate.** `flutter test --coverage`, HTML con `genhtml` y `cover check` con umbral global y umbrales por ámbito. Artefacto: `plans/test_coverage.md` ejecutado más el comando de gate.
- **Accesibilidad mínima.** Semántica en los elementos interactivos, tamaños táctiles del design system, contraste verificado sobre la paleta, y textos de estado anunciados por el lector de pantalla. Artefacto: PR-11 y su test.
- **Splash animado.** Animación de entrada del icono y el wordmark con su controlador y respeto por `MediaQuery.disableAnimations`, sin bloquear la carga de datos. Artefacto: PR-06 (pantalla y timer) y PR-14 (animación).
- **Tratamiento de errores en UI.** Los cuatro estados de la landing y el detalle de una raza inexistente, con mensaje propio, construidos sobre las excepciones de dominio. Artefacto: PR-11.
- **README de entrega.** Instalación, creación del `.env`, cómo correr en simulador y emulador, las decisiones con su disparador de cambio, los tres huecos de la API, y las secciones de OWASP, observabilidad y publicación. Artefacto: PR-12, el README raíz.

## 4. Fuera del alcance (y por qué)

- **Flutter Web.** El enunciado pide componentes nativos y la app depende de `dart:io` para el canal nativo; Web cambia el runtime de esa pieza y obliga a revisar la navegación y los widgets adaptativos, no sólo el build.
- **Firebase / Amplify.** No hay backend propio, ni auth, ni analytics en el producto pedido; suman configuración de plataforma y credenciales sin cubrir un requisito.
- **Tema oscuro.** El design system define una sola jerarquía de superficies sobre fondo claro; un segundo tema duplica la paleta y obliga a validar contraste dos veces.
- **Framework de i18n.** Los labels de interfaz son en español y fijos; los datos de raza llegan en inglés y se muestran tal cual. No existe un segundo idioma que traducir.
- **Persistencia offline.** La caché en memoria del provider y la caché de disco de imágenes cubren el caso de uso; una base local exige política de invalidación y migraciones que nadie pidió.
- **Publicación en tiendas.** No hay build de release firmado, ni ficha, ni capturas, ni proceso de revisión. Queda un apartado en el README: qué haría falta, no cómo hacerlo.
- **Isolates y Workers.** El payload medido es de ~88 KB y 107 registros; el decode no justifica el costo de un isolate, y la medición es la justificación, no una intuición.
- **`dio`.** Un endpoint no necesita interceptores, cancelación por request ni jerarquía tipada de errores; el disparador para migrar está escrito en `plans/stack.md` §5. La navegación **no** entra en este corte: `go_router` sí se usa, porque migrarla después toca cada pantalla.
~~**`freezed` / `json_serializable` / `riverpod_generator` / `build_runner`.** Un modelo de 11 campos no paga el codegen; el disparador para incorporarlo y la receta de migración están en `plans/stack.md` §3 y §5.~~ **Superado en PR-16:** `freezed`, `riverpod_annotation`, `riverpod_generator` y `build_runner` **entran** (el catálogo pasó a `Breed` + `BreedsPage` + `BreedsState` y el estado muta con `copyWith`). `json_serializable` **sigue fuera**: el `fromJson` tolerante se queda a mano y visible.
- **Pantalla de configuración y entrada de la key dentro de la app.** El mockup fija las pantallas y una quinta fuera del contrato es más riesgo que valor: suma estado, persistencia segura y errores de Keychain/Keystore a un alcance que no los pide. La key entra en build por `--dart-define-from-file=.env` y el README explica cómo obtener una (BYOK) y configurarla. Volvería a considerarse en una demo instalable donde una persona no técnica tenga que pegar su key.
- **`pigeon` y `flutter_dotenv`.** Un contrato nativo de un método no necesita codegen, y la clave no puede viajar como asset.
- **Favoritos, historial y comparador.** No están en el enunciado: son producto nuevo, no un detalle de implementación.
- **Registro, login y cuentas.** La API se autentica con una key de aplicación; un `403` es configuración, no una sesión de usuario que expira.
~~**Búsqueda contra la API.** El debounce de 250 ms filtra en memoria sobre las 107 razas ya cargadas; una request por tecla no aporta resultados distintos y multiplica el consumo del límite de 10 por minuto.~~ **Superado (PR-17/PR-18):** la búsqueda **va contra el endpoint** (`GET /v1/breeds/search?q=`, coincidencia parcial sobre el nombre). El riesgo del límite de 10 por minuto se gestiona con debounce de 500–1000 ms, caché de 1 h para la lista y un request por página —nunca una request por tecla—.
~~**Paginación y scroll infinito.** El default del servidor trae las 107 en una sola respuesta (`pagination-limit` 1000 frente a `pagination-count` 107): no hay segunda página que pedir.~~ **Superado (PR-15 a PR-19):** la app pagina de a 25 con scroll infinito; el default de 1000 es justamente lo que evita pedir, y la semántica de `page` se fija en la re-medición de PR-15 antes de escribir el código.
- **Tests de integración en dispositivo.** La suite corre sin red con repositorio falso y factory de imágenes falsa; automatizar simuladores y emuladores en CI es infraestructura que el alcance no incluye.
- **Animaciones compartidas entre pantallas.** La transición la resuelve `go_router` con la página de cada plataforma; una coreografía propia no está en el enunciado.

## 5. Mapeo del perfil de Pragma a artefactos concretos

Cada fila del aviso, con el artefacto donde se puede verificar. "Parcial" no es un eufemismo: dice exactamente qué parte del requisito se ejerció y cuál no.

| Requisito del perfil | Cómo se cubre | Artefacto | ¿Cubierto? |
|---|---|---|---|
| Dart bajo paradigmas OO y funcional/reactivo | `final class` inmutables con constructor `const`, `factory fromJson`, composición de funciones puras en el filtrado, streams para el input reactivo | modelo, repositorio, cadena de búsqueda | Sí |
| Principios SOLID | Interfaz de repositorio con dos implementaciones, cliente HTTP aislado, cada clase con una responsabilidad y dependencias inyectadas por el grafo de providers | `lib/core/network/`, `breeds/data/`, `breeds/application/` | Sí |
| Patrones de diseño GoF | Repository (acceso a datos detrás de una interfaz), Adapter (wrapper tipado sobre `MethodChannel` y sobre `http.Client`), Factory (`fromJson`), Decorator (cliente que agrega el header y traduce errores) | repositorio, wrapper del canal, cliente HTTP | Sí |
| DRY, KISS, YAGNI | Un solo lugar de mapeo de errores, un solo punto de construcción de URLs, un solo decorador de caché, una sola máquina de estados para lista y búsqueda; el codegen se limita a los modelos data-only y a los providers, y cada decisión de agregar o no agregar tiene su disparador escrito | `plans/stack.md` §3 y §5, `plans/plan/04-pr-15-21.md` § PR-21 | Sí |
| Arquitecturas limpias y modulares de bajo acoplamiento | Tres capas por feature (data / application / presentation), `core` sin conocer features, ninguna excepción de transporte cruza el repositorio, y la navegación centralizada en `go_router` (`app_router.dart` + `app_routes.dart`), único archivo de `core/` que importa pantallas | árbol de `lib/`, `lib/core/navigation/` y sus imports | Sí |
| Widgets Stateless, Stateful e Inherited | `StatelessWidget` para todo lo que sólo pinta, `StatefulWidget` donde hay controlador de animación y foco, `ProviderScope` como `InheritedWidget` del framework. **No se escribe un `InheritedWidget` propio**: no tiene un trabajo real que hacer y agregarlo sería ceremonia, así que se documenta como concepto comprendido y no forzado | tree de widgets, `lib/app/` | Parcial |
| MediaQuery, LayoutBuilder, breakpoints | `MediaQuery` para tamaño y densidad, `LayoutBuilder` para decidir columnas dentro de la lista, breakpoints declarados como constantes con nombre | `lib/core/theme/`, `lib/shared/ui/`, PR-10 | Sí |
| BLoC, Provider o Riverpod | Riverpod con `NotifierProvider`, `AsyncNotifier` y `StreamProvider`; `AsyncValue` como estado de la UI | `breeds/application/` | Sí |
| Consumo de API REST con JSON, sync y asíncrono | Un `GET` asíncrono con `Future`, decodificación síncrona del JSON, y la key leída de forma síncrona en build con `String.fromEnvironment` | `breeds/data/breeds_api.dart`, `core/env_keys.dart` | Sí |
| FutureBuilder y StreamBuilder | **`FutureBuilder` no se usa**: `AsyncValue` ocupa su lugar y expone carga, dato y error sin construir un widget por futuro. La mitad de Stream **sí se usa**: la búsqueda con debounce se construye sobre `StreamController` + `StreamProvider` | cadena de búsqueda y su test | Parcial |
| Isolates y Workers | **No.** El payload medido es de ~88 KB / 107 registros y `jsonDecode` sobre ese tamaño no sostiene un frame largo; el spawn del isolate puede costar más que el parseo. El disparador es el profiler | `plans/stack.md` ADR-06 y §7 | No |
| Platform Channels | Un `MethodChannel` crudo con wrapper tipado en Dart que reporta el estado de ahorro de energía, implementado en Swift y en Kotlin; la app lo usa para no prefetchear imágenes mientras el sistema ahorra batería | `lib/core/platform/`, `ios/Runner/`, `android/app/src/main/` | Sí |
| flutter_secure_storage, Keychain, Keystore | **No.** El mockup fija las pantallas y la key se inyecta en build con `--dart-define-from-file=.env` y `String.fromEnvironment`: no hay secreto que la app guarde ni código dedicado a Keychain/Keystore. Volvería a considerarse en una demo instalable donde una persona no técnica tenga que pegar su key | `plans/stack.md` §5, `core/env_keys.dart` | No |
| Pruebas unitarias con cobertura lcov | `flutter test --coverage` produce `lcov.info`, `genhtml` el HTML y `cover check` el gate: global ≥ 80 %, `lib/core/` y `breeds/{data,application}` ≥ 90 % | `plans/test_coverage.md` | Sí |
| Pruebas de widgets | Suite de widgets con `FakeBreedsRepository` y una factory de imágenes falsa: los cuatro estados de la landing, el detalle con y sin foto, y el canal nativo sustituido | `test/` | Sí |
| Flutter Web (plus) | **No.** El alcance no lo incluye y la app depende de `dart:io`; la razón está escrita para que la decisión no parezca un olvido | `plans/stack.md` §6 | No |
| Atomic Design (plus) | Aplicado sólo dentro de `lib/shared/ui/` (atoms / molecules / organisms), con estructura global feature-first: Atomic Design es una convención de nombres para un sistema de diseño, no una arquitectura de aplicación | `lib/shared/ui/` | Parcial |
| Gestión de tiendas (plus) | **No.** Sin build firmado, fichas ni proceso de revisión; media página de README explica qué exigiría cada tienda | README, sección de publicación | No |
| Amplify / Firebase (plus) | **No.** No hay backend propio ni servicio en la nube que consumir; agregarlos agrega credenciales y configuración de plataforma sin cubrir un requisito | `plans/stack.md` §6 | No |
| Desarrollo seguro según OWASP (plus) | Sin código dedicado. Media página de README: qué se aplicó (secreto fuera del bundle y del control de versiones, key leída de un solo archivo con `String.fromEnvironment`, sin logs de la key, errores que no exponen payloads) y qué queda fuera (certificate pinning, ofuscación). La sección explica además cómo obtener una key propia (BYOK) y configurarla | README, sección OWASP | Parcial |
| Observabilidad (plus) | Sin código dedicado. Media página de README: qué se registra (errores de red y de parseo con su tipo, sin datos sensibles) y qué no se agrega (APM, crash reporting, analytics) ni por qué | README, sección de observabilidad | Parcial |
| Experiencia nativa Java/Kotlin/Swift (plus) | El canal nativo se implementa en Swift y en Kotlin con la configuración de cada plataforma que necesita (permiso de red y lectura del estado de ahorro de energía). No se escribe una app nativa aparte | `ios/Runner/`, `android/app/src/main/`, PR-13 | Parcial |
| Disposición a aprender e innovar | No es verificable por artefacto. Se manifiesta en que cada decisión de stack declara el disparador que la revertiría, y en que los tres huecos de la API se documentan en vez de disimularse | `plans/stack.md` §3 y §5, README | Parcial |

Resumen del mapeo: **once requisitos cubiertos completos, siete parciales con la parte no cubierta nombrada, cinco no cubiertos con razón escrita**. Ningún `No` es un olvido: todos tienen su porqué en §4 o en `plans/stack.md`.

### Requisitos que no se fuerzan, y por qué

Cinco argumentos merecen el desarrollo completo, porque son los que un evaluador puede querer discutir.

**`FutureBuilder` no aparece en el código.** No es una omisión: `AsyncValue` de Riverpod ocupa exactamente su lugar y devuelve tres casos explícitos (carga, dato, error) en vez de un `Future` que la UI vuelve a interpretar en cada build. Agregar un `FutureBuilder` al lado de un `AsyncNotifier` sería dos fuentes de verdad para el mismo estado. La mitad del requisito que sí se ejerce es la de Stream: la búsqueda se alimenta de un `StreamController` con debounce y se consume con `StreamProvider`, y esa cadena tiene test propio.

**No se escribe un `InheritedWidget` propio.** El único que existe es el que provee el framework (`ProviderScope`), y en la app no hay ningún dato que necesite cruzar el árbol por debajo de los providers sin pasar por ellos. Escribir uno para cumplir la casilla sería código sin consumidor: se documenta como concepto comprendido, con el caso de uso que lo justificaría (un valor de layout que muchas hojas leen y que cambia en caliente), y no se implementa.

**Isolates: no.** El payload medido es de ~88 KB y 107 registros, y `jsonDecode` sobre ese tamaño no sostiene un frame largo. El costo del isolate no es sólo el spawn: es el canal, la copia del mensaje y el costo de testear el borde. La decisión queda con su medición al lado y con un disparador objetivo —el profiler, no la intuición— para moverla si el payload crece.

**Atomic Design se aplica donde tiene sentido y no como arquitectura.** La estructura global es feature-first: cada feature tiene sus capas y sus widgets con nombres de dominio. El vocabulario atómico (atoms / molecules / organisms) vive sólo en `lib/shared/ui/`, que es donde describe algo real: piezas sin dominio que varias features componen. Aplicarlo a toda la app habría duplicado en carpetas la jerarquía que ya expresan los widgets.

**OWASP, observabilidad y tiendas no son código en este alcance.** Cada una tiene media página de README con lo aplicado, lo no aplicado y la razón. Un requisito de conocimiento se demuestra explicando el criterio —qué se protege y qué queda expuesto—, no agregando un paquete que nadie configuró.

## 6. Criterio de "terminado"

Checklist que un evaluador puede verificar sin leer el código:

- [ ] La app arranca en simulador iOS y en emulador Android desde el mismo commit, con el `.env` creado a mano y `--dart-define-from-file`.
- [ ] Las tres pantallas existen y se navega entre ellas con `go_router`: splash → landing → detalle → volver, con el `id` de la raza como path parameter de `/breeds/:id`.
- [ ] Las tres pantallas coinciden con las cuatro vistas del mockup —incluido el detalle con la información scrolleada— en jerarquía, color y tipografía, con cero literales de color fuera de `app_colors.dart`.
- [ ] La búsqueda consulta el endpoint con 500–1000 ms de debounce, tiene un estado propio de "sin resultados" y no filtra nada en memoria.
- [ ] El listado pagina de a 25 con carga automática al scrollear, y la lista no se vacía si falla una página siguiente.
- [ ] Abrir una tarjeta pinta al instante con lo que trajo la lista y se refresca con `GET /v1/breeds/{id}`; si el request falla, sigue mostrando lo de la lista.
- [ ] El detalle mantiene la foto en zona fija y la información con scroll por debajo, con placeholder en las razas sin foto y **sin filas para los campos ausentes** (PR-20).
- [ ] Los cuatro estados de la landing son alcanzables y cada uno tiene su mensaje: carga, datos, vacío por búsqueda y error.
- [ ] `flutter analyze` termina sin hallazgos.
- [ ] `flutter test` pasa en verde y `cover check` cumple los umbrales por ámbito (global ≥ 80 %, `lib/core/` y `breeds/{data,application}` ≥ 90 %).
- [ ] El README explica instalación, creación del `.env`, cómo correr en cada plataforma, las decisiones con su disparador, los tres huecos de la API y las tres secciones de plus (OWASP, observabilidad, tiendas).
- [ ] Ningún secreto aparece en el repositorio ni en el historial: `.env` ignorado, ejemplo con la variable vacía, key leída de un único archivo.
- [ ] El arranque en frío sin red no rompe la primera pintura: la tipografía degrada a la de la plataforma y el estado de error de la landing es el que corresponde.
- [ ] El canal nativo responde en ambas plataformas con el wrapper tipado —estado de ahorro de energía— y su test corre sin dispositivo.
- [ ] Los umbrales de cobertura por ámbito se cumplen con el `lcov.info` del último `flutter test --coverage`, no con un reporte viejo.

## 7. Orden de entrega

Los **veintidós** PR del plan se agrupan en **cuatro** hitos: los catorce de la primera cola y los ocho de la segunda. El índice completo, la cobertura de FR y la trazabilidad del enunciado están en `plans/plan/00-index.md`; el detalle por PR, en `plans/plan/01-pr-01-05.md`, `plans/plan/02-pr-06-12.md`, `plans/plan/03-pr-13-14.md` y **`plans/plan/04-pr-15-21.md` (PR-15 a PR-22)**. Cada hito deja la app en un estado que se puede correr, aunque no esté completa.

### M1 · Funcional (PR-01 a PR-09)

- **PR-01** Bootstrap y dependencias, con el SDK y el lock fijados (`plans/architecture/01-bootstrap.md`).
- **PR-02** `core`: tema y tokens del design system, constantes de layout y excepciones de dominio.
- **PR-03** `core`: modelo `Breed` y cliente HTTP, con el test contra el payload real de 107 razas.
- **PR-04** Repositorio remoto y `FakeBreedsRepository` con datos de semilla.
- **PR-05** Estado de razas y búsqueda con debounce sobre Riverpod.
- **PR-06** Navegación con `go_router` y splash con su timer.
- **PR-07** UI compartida con Atomic Design (`shared/ui/`).
- **PR-08** Landing: grilla, búsqueda y sus estados.
- **PR-09** Detalle: foto en zona fija e información scrollable.

Al cerrar M1 la app muestra las 107 razas, filtra por nombre y abre cada una, sin el pulido de estados ni el icono. Es el hito donde se validan el contrato de la API, la arquitectura de carpetas y la navegación de `go_router` (`plans/architecture/03-navigation-ui.md`).

### M2 · Señales del perfil (PR-10 a PR-12)

- **PR-10** Adaptativo Material / Cupertino y breakpoints con `MediaQuery` y `LayoutBuilder`.
- **PR-11** Estados, accesibilidad y pulido: semántica, tamaños táctiles, contraste y los estados de la landing.
- **PR-12** README de entrega y verificación final, con la suite completa, la cobertura y el gate por ámbito (`plans/test_coverage.md`).

Al cerrar M2 el alcance está completo salvo el cierre nativo, y cada requisito del perfil tiene su artefacto o su razón escrita.

### M3 · Cierre técnico (PR-13 y PR-14)

- **PR-13** Canal nativo con `MethodChannel`: modo de ahorro de energía y su efecto sobre el prefetch de imágenes.
- **PR-14** Icono de app generado desde el placeholder del enunciado y animación de entrada del splash.

### M4 · App robusta y escalable (PR-15 a PR-22)

- **PR-15** Re-medición del contrato de la API y reescritura de `plans/api_reference.md`.
- **PR-16** Codegen: `freezed` y `riverpod_generator` (migración sin cambio de comportamiento).
- **PR-17** Capa de datos: página, búsqueda, detalle por `id` y caché de 1 h.
- **PR-18** Estado paginado, búsqueda en el servidor con debounce y detalle sembrado.
- **PR-19** Listado: scroll infinito, esqueletos, landscape con 2 columnas y fallback de imagen.
- **PR-20** Detalle por `id` y datos vacíos ocultos.
- **PR-21** Auditoría de tests, comentarios al grano, checklist SOLID y README.
- **PR-22** Paleta cálida decidida, aplicada en un solo archivo.

**El primer hito que se revisa es M1**, completo y corriendo en ambas plataformas: es el que decide si el contrato de la API, la arquitectura de carpetas y la navegación son los correctos. Revisar M1 tarde convierte un error de contrato en un retrabajo de tres capas. M3 no se negocia antes de M2: el pulido sobre una base que va a cambiar es trabajo que se tira.

## 8. Riesgos de alcance

- **La key viaja en el cliente.** Cualquier `--dart-define` termina dentro del binario: es extraíble por quien tenga el artefacto. Aceptable para una clave pública de evaluación; inaceptable para una clave con valor. No hay backend que la esconda y el alcance no incluye uno.
- **`intelligence` y `adaptability` no llegan.** Con la key del plan free esas claves no aparecen en ninguno de los 107 registros. Desde **PR-20** la UI oculta esas filas en vez de escribir `—`: el detalle simplemente no las dibuja. Si un evaluador espera ver esos campos poblados, el motivo está en el README y no en un valor inventado.
- **41 de 107 razas no traen foto.** El diseño depende de la foto en la tarjeta y en el detalle: el placeholder es parte del alcance, no un detalle de pulido.
- **El evaluador puede esperar `dio`, BLoC o codegen (`freezed`, `riverpod_generator`).** **El codegen ya se adoptó (PR-16)**: `freezed` para los modelos data-only y `riverpod_generator` para los providers, con `build_runner` en el ciclo, que es la opción que el perfil espera. `dio` y BLoC siguen declinados con razón escrita y disparador de cambio en `plans/stack.md` §3 y §5. `go_router` **sí** se usa: la navegación se resolvió con la opción que el perfil espera. El riesgo de las otras no se elimina argumentando en el código: se mitiga con las ADR escritas.
- **No hay pantalla de configuración de la key.** Cambiarla exige recompilar con `--dart-define-from-file=.env`, que es el precio del corte de §4; el README lo explica y el `.env.example` queda versionado. Quien espere pegar la key dentro de la app no lo va a encontrar, y el motivo está escrito en vez de disimulado.
- **Los tres huecos de la API son del enunciado, no de la implementación.** Mostrarlos con honestidad cuesta menos credibilidad que taparlos, pero el alcance no puede resolverlos: la app no puede devolver campos que la key no entrega.
- **Tres hitos con un solo hito de revisión declarado.** M2 y M3 heredan las decisiones de M1; si M1 se aprueba con reservas, esas reservas no se resuelven solas en M2.
- **El alcance depende de que la key del enunciado siga vigente.** Toda la verificación de contrato se hizo con esa key; si deja de servir, la app queda en `403` y la evidencia de los 107 registros pasa a ser histórica, no reproducible en vivo.
- **El límite de 10 requests por minuto es del plan free.** Una sola llamada por carga lo respeta con margen; cualquier funcionalidad futura que consulte por tecla o por pantalla lo rompe sin que nada lo avise en tiempo de desarrollo.
- **El diseño asume datos que la key pública no entrega.** `intelligence` y `adaptability` existen en el modelo para no tocar código cuando haya plan completo, pero la pantalla de detalle no puede mostrar más de lo que recibe: desde **PR-20** el diseño se ve completo con esas filas **ocultas**, no con `—` en su lugar.
