# Stack — Michi Wiki (michi_wiki)

> Este documento fija **qué tecnología usa el proyecto, con qué versión y bajo qué condición se cambia**. Cada versión que aparece acá proviene de pub.dev o de docs.flutter.dev a la fecha indicada: Flutter stable **3.50.2** publicada el **2026-12-04**, verificación de paquetes el **2026-12-05**. Ninguna versión se estima ni se recuerda de memoria; cuando un paquete no tiene número verificado, se escribe sin versión y se anota "versión a resolver en PR-01". El stack no es una preferencia personal: es la consecuencia del alcance que fija `plans/scope.md` (una app nativa, un endpoint REST y las tres pantallas del mockup: splash, landing y detalle). Cada pieza se eligió con un criterio que está escrito en §3 —**el ancho de la migración futura**—, no con el gusto por la novedad. El modelo y la capa de red están detallados en `plans/architecture/02-model-and-network.md`; la navegación, los tokens y los breakpoints, en `plans/architecture/03-navigation-ui.md`.

## 1. Resumen del stack

| Capa | Elección | Versión |
|---|---|---|
| SDK | Flutter + Dart | Flutter `3.50.2` / Dart `3.14.2` |
| Gestión del SDK | FVM con `.fvmrc` versionado y **pin exacto** (no `"stable"`); `.fvm/` ignorado | `3.50.2` |
| Widgets Material / Cupertino | `material_ui` + `cupertino_ui`, los dos como dependencias **directas** (split del SDK desde Flutter 3.47) | `^1.1.0` / `^1.1.7` |
| HTTP | `http` | `^1.6.0` |
| Modelos | `freezed` (`@freezed` + `fromJson` tolerante escrito a mano) | `4.0.3` (`freezed_annotation` `3.1.0`) |
| Estado | `flutter_riverpod` + `riverpod_generator` (`@riverpod` sobre `AsyncNotifier`, `Notifier` y familias) | `^3.5.0` / `4.0.10` (`riverpod_annotation` `4.0.8`) |
| Codegen | `build_runner` (genera `*.g.dart` y `*.freezed.dart`, versionados) | `2.17.1` |
| Navegación | `go_router` (`app_router.dart` + `app_routes.dart`) | `^18.1.5` |
| Imágenes de red | `cached_network_image` (delega en `flutter_cache_manager`) | `^4.1.1` |
| Tipografía | `google_fonts` (Source Serif 4 + Inter, con fallback de plataforma) | versión a resolver en PR-01 |
| Design tokens | `ThemeExtension` en `lib/core/theme/{app_colors,app_typography,app_spacing}.dart` | sin dependencia |
| Clave de la API | `--dart-define-from-file=.env` + `String.fromEnvironment` (sin pantalla que la pida) | core del SDK |
| Integración nativa | un `MethodChannel` crudo con wrapper tipado (modo de ahorro de energía) | core del SDK |
| Lints | `very_good_analysis` como base, con las reglas de estilo recortadas (`analysis_options.yaml` curado) | `^11.1.0` |
| Formato | `dart format` (el linter no discute layout) | core del SDK |
| Cobertura y gate | `flutter test --coverage` + `genhtml` + `cover check` | `cover` `0.9.0` |
| Icono de app | `flutter_launcher_icons` (dev) sobre el activo de origen | versión a resolver en PR-01 |
| Parseo de JSON | `jsonDecode` en el isolate principal | core del SDK |

## 2. Versiones verificadas

Todas las filas salen de las fuentes citadas, no de una resolución local de `pub`. La columna **Estado** distingue lo que se instala de lo que se documenta sólo para saber cuándo volver.

| Pieza | Artefacto / API | Versión | Estado | Fuente |
|---|---|---|---|---|
| Flutter stable | SDK | `3.50.2` / Dart `3.14.2`, publicada `2026-12-04` | en uso | `releases_macos.json` — https://storage.googleapis.com/flutter_infra_release/releases/releases_macos.json |
| Flutter stable (base de la rama) | SDK | `3.50.0` / Dart `3.14.0`, publicada `2026-11-11` | referencia | mismo `releases_macos.json` |
| SDK instalado en la máquina de desarrollo | SDK | `3.44.8` / Dart `3.12.2`, publicada `2026-07-23` | a actualizar | mismo `releases_macos.json` |
| Flutter beta | SDK | `3.51.0-0.3.pre` / Dart `3.15.0` | no se usa | mismo `releases_macos.json` |
| HTTP | `http` | `1.6.0`, publicada `2025-11-10` | en uso | https://pub.dev/packages/http/versions |
| HTTP alternativo | `dio` | `5.11.1` | descartado | https://pub.dev/packages/dio/versions |
| Modelos | `final class` / `fromJson` | modificadores de clase de Dart 3 | base de la primera cola | https://dart.dev/language/class-modifiers |
| Modelos | `freezed` + `freezed_annotation` | `4.0.3` + `3.1.0`, resueltas con `fvm flutter pub add` en **PR-16** | en uso (PR-16) | https://pub.dev/packages/freezed |
| Modelos alternativos | `json_serializable` | `6.15.2` | **no se usa** | https://pub.dev/packages/json_serializable/versions |
| Estado | `flutter_riverpod` | `3.5.0` | en uso | https://pub.dev/packages/flutter_riverpod/versions · https://riverpod.dev/docs/whats_new |
| Codegen de Riverpod | `riverpod_generator` + `riverpod_annotation` | `4.0.10` + `4.0.8`, resueltas con `fvm flutter pub add` en **PR-16** | en uso (PR-16) | https://riverpod.dev/docs/concepts/about_code_generation |
| Build | `build_runner` | `2.17.1`, resuelta con `fvm flutter pub add` en **PR-16** | en uso (PR-16) | https://pub.dev/packages/build_runner |
| Navegación | `go_router` | `18.1.5` | en uso | https://pub.dev/packages/go_router/versions |
| Navegación alternativa | `Navigator` + `MaterialPageRoute` | core del SDK | descartado | https://docs.flutter.dev/ui/navigation |
| Imágenes de red | `cached_network_image` | `4.1.1` | en uso | https://pub.dev/packages/cached_network_image/versions · .../changelog |
| Cache en disco | `flutter_cache_manager` (transitiva) | `3.5.0` | en uso | https://pub.dev/packages/flutter_cache_manager/versions |
| Integración nativa alternativa | `pigeon` | `30.0.4` | descartado | https://pub.dev/packages/pigeon/versions · https://docs.flutter.dev/interop/pigeon |
| Canal nativo | `MethodChannel` | core del SDK | en uso | https://docs.flutter.dev/platform-integration/platform-channels |
| Lints | `very_good_analysis` | `11.1.0` | en uso | https://pub.dev/packages/very_good_analysis/versions |
| Lints alternativo | `flutter_lints` | `6.0.0` | descartado | https://pub.dev/packages/flutter_lints/versions |
| Gate de cobertura | `cover` (`check --min-coverage`) | `0.9.0` | en uso | https://pub.dev/packages/cover |
| Reporte HTML de cobertura | `lcov` / `genhtml` | herramienta de sistema, no paquete Dart | en uso | `flutter_tools/lib/src/commands/test.dart` (`--coverage`, `--coverage-path`, `--merge-coverage`, `--branch-coverage`) |
| Parseo en background | `Isolate.run` / `compute` | core del SDK | no se usa | https://api.dart.dev/dart-isolate/Isolate/run.html · https://api.flutter.dev/flutter/foundation/compute.html |
| Tipografía | `google_fonts` | versión a resolver en PR-01 | en uso | no figura en la verificación de paquetes; se fija con `flutter pub add` |
| Icono de app | `flutter_launcher_icons` | versión a resolver en PR-01 | en uso (dev) | ídem |
| Gestor del SDK | `fvm` | versión a resolver en PR-01 | en uso | ídem |
| Clave en build | `--dart-define-from-file` | flag de `flutter run`/`flutter build` | en uso | core del SDK, sin dependencia externa |

**Cómo se fija una versión.** Este documento declara el rango, no el lock. `pubspec.yaml` lleva el rango (`^x.y.z`) y `pubspec.lock` queda versionado con la resolución exacta; PR-01 corre `flutter pub add` y commitea el resultado. Los tres paquetes sin número verificado (`google_fonts`, `flutter_launcher_icons`, `fvm`) se resuelven ahí mismo y quedan anotados en el mensaje del PR: no se inventa un número para completar la tabla. `cover` y `lcov`/`genhtml` no son dependencias Dart del proyecto: son herramienta de CI y de máquina de desarrollo, y se instalan fuera del `pubspec.yaml`.

**Actualización del SDK.** La máquina tiene Flutter `3.44.8`; el proyecto requiere `3.50.2`. El salto es un paso humano previo a PR-01: `fvm install 3.50.2`, `fvm use 3.50.2`, `.fvmrc` con **`3.50.2` exacto** —no `"stable"`— y `.fvm/` en `.gitignore`. El pin es exacto a propósito: con `"stable"` la máquina de desarrollo y el servidor resolverían versiones distintas sin que nadie lo hubiera decidido, y el valor de FVM es justamente que la versión sea un dato del repo. Ninguna tanda de trabajo asume el upgrade hecho: mientras `fvm flutter --version` no informe `3.50.2`, el proyecto no está en el stack declarado. Se salta directo a `3.50.2` y no a `3.50.0` porque el CHANGELOG de stable registra como defecto de `3.50.0` la omisión de assets cuyo nombre empieza con punto y el fallo de Gradle con `buildType` personalizado (https://github.com/flutter/flutter/blob/stable/CHANGELOG.md).

## 3. El ancho de la migración futura

El criterio con el que se eligió cada pieza no es "qué es lo mejor en abstracto" sino **cuánto hay que tocar si mañana se revierte esa elección**. Es la única pregunta que separa una decisión que se puede patear de una que hay que acertar hoy, y es el lente con el que se decidió este stack completo: cada ADR de §4 y cada fila de §5 se puede leer con esta vara.

**Ancha.** Revertirla no toca un archivo, toca cada punto de uso: el patrón está repartido y la migración es un barrido. No se puede hacer de a una pieza, no se puede revertir sin dejar cicatriz, y no hay forma de convivir con las dos versiones a la vez. Una decisión ancha se toma bien de entrada o se paga dos veces.

**Estrecha e incremental.** Revertirla se hace pieza por pieza, conviviendo con lo que ya existe: el cambio queda contenido en un archivo o en un provider, se puede deshacer borrando esa pieza y no hace falta que hoy esté la versión final.

| Elección de este stack | Ancho | Qué hay que tocar si se revierte | Consecuencia |
|---|---|---|---|
| Navegación: `go_router` | **ancha** | El punto de navegación de **cada pantalla**: volver de `go_router` a `Navigator` reescribe el `push` de las tres pantallas y todo builder que reciba el `id` | Se decide ahora (ADR-04) |
| Modelos: `final class` a mano | estrecha | **Un archivo por modelo**, más agregar el paso de build; el `fromJson` escrito a mano se reemplaza por la anotación | Se postergó en la primera cola y **se adoptó en PR-16** (ADR-02 revisada), cuando el modelo dejó de ser uno solo |
| Estado: Riverpod sin codegen | estrecha | **Provider por provider**: `riverpod_generator` y los providers a mano conviven en el mismo grafo | Se postergó en la primera cola y **se adoptó en PR-16** (ADR-03 revisada), con el grafo ya crecido por paginación y búsqueda |
| Capa de red: `http` sobre un cliente propio | estrecha | Un decorador sobre `http.Client`: el repositorio no cambia de forma | Se puede postergar (ADR-01) |
| Imágenes, tipografía, lints | estrecha | Un paquete más o menos, detrás de un widget o de un archivo de configuración | Se puede postergar (ADR-08, ADR-09) |
| Design tokens como `ThemeExtension` | estrecha | Los tres archivos de `core/theme/`: los widgets ya leen del tema | Se decide ahora por barato, no por ancho (ADR-10) |

**Los dos casos que se adoptaron, y por qué no fue un acantilado.** `riverpod_generator` no exigió reescribir: se anotó un provider por vez, los generados y los manuales convivieron en el mismo grafo y cada paso se revertía borrando la anotación. `freezed` tampoco: el modelo era un archivo, sus campos son sólo datos y su igualdad de valor ya estaba implementada a mano, así que adoptarlo fue anotar la clase y borrar el cuerpo. **Los dos se adoptaron en PR-16** cuando el disparador escrito acá se cumplió —el catálogo pasó a tener `Breed`, `BreedsPage`, `BreedsState` y el estado mutó con `copyWith`— y esa es exactamente la razón por la que el precio de haberlos postergado fue bajo.

**Lo que sí se pagó hoy.** La navegación: aunque hoy alcancen tres rutas, migrarla después toca todas las pantallas, así que entra `go_router` desde el primer commit. El stack queda desparejo a propósito —navegación resuelta como si fuera a crecer, modelos y providers resueltos como si no—, y esa asimetría es la decisión, no un descuido.

## 4. Decisiones y por qué (ADR)

Cada ADR es compacto a propósito: contexto, decisión y la consecuencia que hay que aceptar. El disparador para revisarla está en §5.

### ADR-01 · `http` en lugar de `dio`

- **Contexto.** Tres lecturas sobre la misma base URL (`/breeds` paginado, `/breeds/search`, `/breeds/{id}` desde PR-17), sin login ni refresh de token, y errores de red que la app traduce a excepciones de dominio en un único punto. Con paginación, la cancelación por request deja de ser un lujo: cada cambio de búsqueda puede descartar la página anterior (ver §7).
- **Decisión.** `http ^1.6.0`: `get` + `Uri`, timeout con `Future.timeout()`, header `x-api-key` dentro del cliente propio.
- **Consecuencia.** No hay interceptores ni cancelación por request: el mapeo status → `AppException` se escribe a mano en un decorador sobre `http.Client`. El costo es unas pocas líneas; el beneficio es una dependencia del equipo de Dart en vez de una de terceros.

### ADR-02 · Modelos con `freezed` (revisada en PR-16; antes: escritos a mano)

- **Contexto.** La primera cola tenía un solo modelo (`Breed`) de 11 campos, sin uniones selladas y sin necesidad real de `copyWith`. El disparador para revisar esta ADR era explícito: 4–6 modelos, o en cuanto apareciera mutación. **La segunda cola cumple las dos condiciones:** `Breed`, `BreedsPage` y `BreedsState`, y un estado que se transforma con `copyWith` en cada página, en cada búsqueda y en cada refresh.
- **Decisión.** `@freezed` para los tres modelos data-only y **`json_serializable` fuera**: el `fromJson` de `Breed` se queda escrito a mano, visible, con `(json['x'] as num?)?.toInt()`, porque es el código que tolera `int`, `double`, `String` numérico y `null` y el que impide que un `5.0` se lleve las 107 filas. Los generados se versionan.
- **Consecuencia.** `==`, `hashCode`, `toString` y `copyWith` son generados: los tests de igualdad escritos a mano se borraron en PR-16. Hay un paso de build en el ciclo de desarrollo (`fvm dart run build_runner build`) y archivos generados en el repo, ambos excluidos del análisis y del gate de cobertura. Lo que **no** cambió: el constructor de `Breed` conserva su firma, así que ningún call site se tocó.
- **Punto de cambio.** Si el codegen empieza a costar más de lo que ahorra (builds lentos sin otro consumidor, conflictos de generados en cada merge), se revierte modelo por modelo borrando la anotación, igual que se adoptó.

### ADR-03 · Riverpod con `riverpod_generator` (revisada en PR-16; antes: sin codegen)

- **Contexto.** La primera cola tenía tres pantallas y tres providers de estado, y el codegen era opcional. Con la segunda cola el grafo pasa a tener paginación, búsqueda con debounce, detalle por `id` con semilla, caché con reloj inyectable y el cooldown del `429`: la escritura manual de cada provider pasó a ser el costo dominante, que es el disparador que la propia documentación de Riverpod nombra.
- **Decisión.** `riverpod_generator` + `riverpod_annotation` + `build_runner`, con `@riverpod` sobre los notifiers y las familias (`breedDetailProvider(id)`), conservando los **nombres** que los widgets ya leen.
- **Consecuencia.** El tipo del provider y el `Ref` los escribe el generador: menos ceremonia por provider y menos oportunidad de declarar un tipo que no coincide. La contrapartida es el paso de build compartido con `freezed` (ADR-02) y los `.g.dart` versionados.
- **Receta de reversión, para que no sea un acantilado.** Se borra la anotación de **un** provider, se escribe su versión manual con el mismo nombre y se corre el build: los dos estilos conviven en el mismo grafo y cada paso se revierte solo.

### ADR-04 · `go_router` adoptado; `Navigator` 1.0 rechazado

- **Contexto.** Tres destinos: `/` (splash), `/breeds` (landing con búsqueda) y `/breeds/:id` (detalle). El detalle necesita un parámetro y el árbol de destinos va a crecer. La navegación es una decisión **ancha** (§3): el punto de navegación vive en cada pantalla, así que migrarla después reescribe todas las pantallas y no un archivo. `go_router` es la tabla de rutas declarativa mantenida por el equipo de Flutter (https://pub.dev/packages/go_router).
- **Decisión.** `go_router ^18.1.5` con `MaterialApp.router` y `routerConfig`. Los paths son constantes tipadas en `lib/core/navigation/app_routes.dart` (`/`, `/breeds`, `/breeds/:id` y el helper `breedDetail(id)`) y la tabla vive en `lib/core/navigation/app_router.dart`. El `id` entra como path parameter (`state.pathParameters['id']`). **Antes de PR-17** se resolvía contra la lista ya cargada; **desde PR-17/PR-20** el detalle pide `/v1/breeds/{id}` y pinta primero lo que trajo la lista (FR-12).
- **Consecuencia.** Agregar un destino toca **dos archivos y ninguna pantalla**: una entrada en `routes:` más una constante. Ninguna pantalla conoce un path ni arma una ruta a mano: pide `context.go(AppRoutes.breeds)` o `context.push(AppRoutes.breedDetail(id))`. La contrapartida es que `core/navigation/app_router.dart` importa las tres pantallas —la única excepción declarada a la dirección de dependencias— y que hay un archivo de infraestructura más. `Navigator` 1.0 queda como alternativa rechazada (§5): con `go_router` el árbol de rutas es un dato declarado y no un efecto de `push` repartido por los widgets. Tabla de rutas, builders, transición y breakpoints en `plans/architecture/03-navigation-ui.md`.

### ADR-05 · `MethodChannel` crudo en lugar de `pigeon`

- **Contexto.** Una sola llamada nativa chica, sin contrato cambiante. `pigeon` existe justamente para reducir strings mágicos cuando hay un contrato de mensajes que crece; el codegen del proyecto (PR-16) cubre modelos y providers, no canales nativos.
- **Decisión.** Un `MethodChannel` con nombre explícito, encapsulado en un wrapper tipado de Dart. El resto del código no ve `String` ni `Map` del canal. FFI y JNI no se consideran.
- **Consecuencia.** El nombre del método y la forma del payload son un acuerdo manual entre Dart y la plataforma; vive en un solo archivo por lado y en un test de widget que sustituye el canal. Aceptable para un método; insostenible si el contrato pasa de tres o cuatro mensajes, que es el disparador de §5.

### ADR-06 · Sin isolates

- **Contexto.** El payload medido del único endpoint es de ~88 KB y 107 registros. `jsonDecode` sobre ese tamaño es del orden de pocos milisegundos, y el propio spawn del isolate más la copia del mensaje pueden costar más que el parseo. No hay número oficial para el umbral: la documentación de `compute` habla de "más de unos pocos milisegundos" y deja la decisión abierta (https://api.flutter.dev/flutter/foundation/compute.html).
- **Decisión.** `jsonDecode` permanece en el isolate principal. La medición queda documentada como evidencia de la decisión.
- **Consecuencia.** No se paga el costo de un canal entre isolates para un payload que no lo justifica. El disparador para `Isolate.run` es el profiler, no la intuición: si una traza muestra que el decode sostiene un frame largo, se mueve; también si el payload crece a un orden de magnitud distinto.

### ADR-07 · `--dart-define-from-file` en lugar de dotenv como asset

- **Contexto.** La clave de TheCatAPI llega en el enunciado y no puede quedar versionada. Hay dos formas habituales de inyectarla: un asset leído en runtime o una definición de compilación. La app no tiene pantalla que pida una key propia, así que la clave es un dato de compilación y no un valor de usuario que haya que persistir.
- **Decisión.** `.env` fuera del control de versiones, `.env.example` versionado con la variable vacía, y `--dart-define-from-file=.env` para leer `THECATAPIKEY` con `String.fromEnvironment` en un único archivo (`env_keys.dart`). El `.env` nunca entra al bundle como asset.
- **Consecuencia.** La clave no viaja como recurso inspeccionable dentro del paquete y un build sin el flag falla de forma explícita en vez de arrancar sin credencial. La contrapartida es que cambiar la clave exige recompilar, y que quien corre el proyecto debe crear el `.env` antes del primer `flutter run`.

### ADR-08 · `analysis_options.yaml` curado sobre `very_good_analysis`

- **Contexto.** Un `flutter create` trae `flutter_lints`; acá la base es `very_good_analysis`, un superset estricto con release reciente. Pero un set de lints mezcla dos familias: reglas que cuidan **calidad** (tipos, nulabilidad, uso correcto de APIs, `const`) y reglas que imponen **un estilo de escritura** (largo de línea, comas finales, orden de directivas, imports de paquete vs relativos, comillas). Las de la segunda familia no detectan defectos y en un proyecto de tres pantallas compiten con lo que importa.
- **Decisión.** `very_good_analysis ^11.1.0` como base y `analysis_options.yaml` **curado**: se apagan unas quince reglas de estilo —`lines_longer_than_80_chars`, `public_member_api_docs`, `require_trailing_commas`, `directives_ordering`, `sort_constructors_first`, `always_use_package_imports`, `prefer_single_quotes`, `omit_local_variable_types`, `cascade_invocations`, `flutter_style_todos`, `comment_references`, `always_put_required_named_parameters_first`, `avoid_redundant_argument_values`, `one_member_abstracts` y `avoid_positional_boolean_parameters`— y se mantienen explícitas las de calidad. `flutter_lints` no se usa. El archivo completo, regla por regla, está en `plans/architecture/01-bootstrap.md`.
- **La división de responsabilidades.** El **linter impone calidad**; **`dart format` es el dueño del layout**. Ninguna regla discute formato, así que el diff de formato y el diff de lógica nunca se mezclan.
- **Consecuencia.** `flutter analyze` queda sin hallazgos con reglas que alguien eligió y con una razón por cada excepción, en vez de con el default heredado. El riesgo a gestionar es de lectura, no de análisis: un archivo de lints recortado puede parecer laxo, y lo que se apagó es estilo, no control.

### ADR-09 · Imágenes con downscale explícito

- **Contexto.** Una foto medida de 1.8 MB y 3114×2609 se decodificaría a tamaño completo en memoria si se le pasa la URL tal cual. `Image.network` cachea en memoria y pierde la caché al cerrar la app.
- **Decisión.** `cached_network_image ^4.1.1` con `memCacheWidth` y `maxWidthDiscCacheWidth` calculados como ancho lógico × `devicePixelRatio`, con tope de 1080 px.
- **Consecuencia.** El costo de decodificación queda acotado por el ancho real de la pantalla, no por el de la foto original, y la caché sobrevive entre arranques. A cambio hay una dependencia que trae `flutter_cache_manager` y un cálculo que debe repetirse en cada lugar que pinte una foto.

### ADR-10 · Design tokens swappable en un archivo

- **Contexto.** El design system define paleta, escala tipográfica y espaciado, y un cambio de paleta no puede ser un `sed` sobre `lib/`. Si los colores viven repartidos por los widgets, cambiar uno es buscar literales en todo el árbol y cualquier olvido deja un hex huérfano que nadie ve hasta comparar con el mockup.
- **Decisión.** Tres archivos de tokens —`lib/core/theme/app_colors.dart`, `app_typography.dart` y `app_spacing.dart`— expuestos a los widgets como `ThemeExtension` y registrados en `ThemeData`/`CupertinoThemeData`. `app_colors.dart` es el **único** archivo del repo con literales `Color(0x...)`, y un test de guardia escanea `lib/` buscando `Color(0x` fuera de él y falla si aparece.
- **Consecuencia.** Cambiar la paleta es editar un archivo y se propaga por el tema, incluidos los overrides de test y de plataforma; el guardián convierte el olvido en un test rojo en vez de un hex invisible. La contrapartida es que todo widget lee su color del tema y no de una constante importada, lo que agrega un `context` a cualquier helper que pinte. Archivos, extensiones y valores en `plans/architecture/03-navigation-ui.md`.

### ADR-11 · Estructura feature-first con Atomic Design acotado a `lib/shared/ui/`

- **Contexto.** La guía oficial de arquitectura recomienda una separación por capas (Views / ViewModels / Repositories / Services) y aclara que son pautas, no reglas; no menciona átomos, moléculas ni organismos (https://docs.flutter.dev/app-architecture/guide). Atomic Design en Flutter no tiene convención oficial: circula como vocabulario de la comunidad y no aparece en la documentación del framework, así que es una convención de nombres aplicable a un sistema de diseño, no una arquitectura de aplicación.
- **Decisión.** La estructura global es feature-first (`lib/app/`, `lib/core/`, `lib/breeds/`, `lib/shared/`), con la dirección de dependencias declarada en `plans/architecture/00-overview.md`: `core` no conoce features y el único archivo de `core/` que importa pantallas es `core/navigation/app_router.dart`, que las construye a propósito. Dentro de `lib/shared/ui/` los widgets compartidos se nombran con la jerarquía atómica (atoms / molecules / organisms); los widgets específicos de una feature quedan dentro de su feature con nombres de dominio.
- **Consecuencia.** El vocabulario atómico describe el design system sin imponerle a la app una carpeta por nivel de composición, y no hay dos lugares donde buscar un widget. Lo que se evita es la versión global de Atomic Design, que duplica la jerarquía de widgets en la jerarquía de carpetas sin agregar información.

### ADR-12 · Icono de app generado, no dibujado por plataforma

- **Contexto.** Hacen falta el `AppIcon` de iOS en todas sus resoluciones y un icono adaptativo de Android, y el activo de origen ya existe: `assets/images/icono-app.png`, la ilustración del enunciado. **Ese activo es un placeholder**, no una pieza de diseño definitiva.
- **Decisión.** `flutter_launcher_icons` como dependencia de desarrollo, generando ambas plataformas desde `assets/images/icono-app.png` con una entrada única en `pubspec.yaml`, en PR-14.
- **Consecuencia.** No se versionan decenas de PNG por plataforma ni se editan catálogos de assets a mano; el origen es un archivo y la configuración queda en el repo. La contrapartida es que el resultado es un artefacto generado: cambiar el icono exige volver a correr el generador, no sólo reemplazar un archivo.
- **Reemplazable sin tocar código.** Sustituir el icono es reemplazar el archivo de origen y, si cambia la forma, ajustar el bloque de `flutter_launcher_icons` en `pubspec.yaml`; ningún archivo de `lib/` conoce la imagen. Es la razón por la que el placeholder no es una deuda.

## 5. Alternativas descartadas y cuándo se reconsideran

| Alternativa | Por qué se descartó | Cuándo volvería a considerarse |
|---|---|---|
| `dio` | Un endpoint no necesita interceptores, cancelación por request ni jerarquía tipada de errores; el mapeo a `AppException` cabe en un decorador sobre `http.Client` | Cancelación de requests (búsqueda, salida de pantalla), refresh-token en interceptor, o errores tipados por status en varios endpoints a la vez |
| `Navigator` 1.0 + `MaterialPageRoute` | La navegación es una decisión ancha (§3): el punto de navegación vive en cada pantalla, y migrar después reescribe todas. Una tabla central hace que agregar un destino toque dos archivos, y el `id` entra como path parameter tipado en `/breeds/:id` en lugar de como argumento de constructor | No se reconsidera por comodidad: sólo si `go_router` dejara de mantenerse, o si hiciera falta una navegación imperativa fuera de la tabla (un flujo por pasos con estado propio) |
| `json_serializable` | El `fromJson` de `Breed` es la pieza tolerante del contrato (`as num?`, `image` ausente, `life_span` crudo) y se quiere leer en el archivo, no en un generado | Si el número de modelos con `fromJson` crece y el decode deja de ser ajustable a mano. **`freezed` sí se adoptó en PR-16** (ADR-02) |
| `riverpod_generator` | ~~La documentación oficial lo condiciona a que el proyecto ya use codegen~~ | **Adoptado en PR-16** (ADR-03) junto con `freezed`: un solo paso de build sirve a los dos |
| `pigeon` | Contrato de un solo método; `pigeon` cobra codegen y una herramienta más | Cuando el canal nativo pase de tres o cuatro mensajes o necesite tipos anidados |
| `drift` / `Hive` | No hay persistencia offline en el alcance: la caché en memoria del provider y la caché de disco de imágenes alcanzan | Si se pide catálogo disponible sin red o historial local |
| `BLoC` | Tres pantallas de lectura no necesitan el aparato evento/estado; `AsyncValue` ya expone carga, dato y error | Flujos con muchos eventos concurrentes o equipos que ya trabajan con BLoC |
| `provider` / `StateNotifierProvider` | APIs heredadas frente a `Notifier`/`AsyncNotifier`; además no hay `AsyncValue` | Nunca dentro de este proyecto: migrar hacia atrás no se justifica |
| `Image.network` | Caché sólo en memoria y sin control de tamaño en disco | Si se acepta re-descargar en cada arranque y el downscale se hace con `cacheWidth` |
| `Isolate.run` / `compute` | ~88 KB y 107 registros no lo justifican; el spawn puede costar más que el decode | Si el profiler muestra un frame largo por el decode, o si el payload crece a un orden de magnitud distinto |
| `flutter_lints` | 18 meses sin release y un subconjunto de reglas frente a `very_good_analysis`; correr dos sets en paralelo no aporta | Si `very_good_analysis` deja de publicar o si `public_member_api_docs` resulta innegociable de bajar |
| rutas nombradas (`onGenerateRoute`) | La tabla de rutas se resuelve con `go_router`, que es la vía mantenida por el equipo de Flutter; las rutas nombradas harían viajar el `id` como un `Object?` reconstruido a mano | No aplica: ya hay tabla de rutas y es `go_router` |
| `flutter_secure_storage` + pantalla de configuración de la key | El mockup del enunciado fija las pantallas y una quinta fuera del contrato suma estado, persistencia segura y errores de Keychain/Keystore a un alcance que no los pide. Un lector técnico configura el entorno: la key entra por `--dart-define-from-file=.env` y el README explica cómo obtenerla (BYOK) y configurarla | Una demo instalable donde una persona no técnica tenga que pegar su key: ahí el secreto sí necesita un lugar donde vivir |
| ninguna (seguir sin gestor del SDK) | La versión de Flutter es parte del stack y debe ser reproducible entre máquinas | No aplica: FVM queda como parte del bootstrap |

## 6. Lo que NO usamos y por qué

- **Isolates y Workers.** El payload medido es de ~88 KB / 107 registros: el decode no bloquea un frame de forma observable y el spawn cuesta. La medición es la justificación; el profiler es el disparador.
- **Flutter Web.** El alcance pide componentes nativos y la app depende de `dart:io` para el canal nativo. Agregar Web cambia el runtime de esa pieza y obliga a revisar la navegación y los widgets adaptativos, no sólo el build.
- **`flutter_dotenv`.** Resuelve el mismo problema que `--dart-define-from-file` pero leyendo un asset: la clave terminaba empaquetada e inspeccionable, y expuesta además al defecto de assets con nombre que empieza con punto (ver §7).
- **Pantalla de configuración y almacenamiento seguro de la key.** El mockup fija las pantallas y la key es un dato de compilación: sin pantalla no hay secreto que guardar, ni `Keychain`/`Keystore` que configurar, ni errores de descifrado que manejar. Lo que se pierde es cambiar la key sin recompilar; el disparador para recuperar la pantalla está en §5.
~~**`build_runner`.** Sin codegen no hay nada que generar: ni modelos, ni providers, ni canales. El primer consumidor real de codegen es el disparador de §5.~~ **Adoptado en PR-16:** `build_runner` genera `*.g.dart` (providers `@riverpod`) y `*.freezed.dart` (modelos data-only). Los generados se versionan para que un clon limpio compile sin un paso extra, y el análisis y la cobertura los excluyen.
- **Firebase / Amplify.** No hay backend propio, ni auth, ni analytics en el alcance. Sumarlos agrega configuración de plataforma y credenciales sin cubrir un requisito.
- **Tema oscuro.** El design system define una sola jerarquía de superficies sobre fondo claro; un segundo tema duplica la paleta y obliga a validar contraste dos veces.
- **Framework de i18n.** Los labels de interfaz son en español y fijos, y los datos de raza llegan en inglés y se muestran tal cual. Un `intl` con archivos de traducción no tiene un segundo idioma que servir.
- **Persistencia offline.** La caché en memoria del provider más la caché de disco de imágenes cubren el caso de uso; una base local exige política de invalidación y migraciones que el alcance no pide.
- **`ffigen` / `jnigen`.** Escriben bindings nativos y arrastran toolchains de C y de JNI para una sola llamada. En `3.50` pasaron a stable, así que la puerta queda abierta sin usarla ahora.
- **Rutas nombradas.** No se usan ni como paso intermedio: la tabla existe y es `go_router` (ADR-04), así que el `id` del detalle llega como path parameter tipado en `/breeds/:id` y no como un `Object?` reconstruido en un `onGenerateRoute`.

## 7. Riesgos conocidos del stack

- **Assets con nombre que empieza con punto.** Flutter `3.50.0` publicó el defecto de omitir del APK/AAB los assets cuyo nombre empieza con punto. Es una razón adicional, independiente del gusto, para que el `.env` no sea un asset. Sólo se fija `3.50.2`, que trae la corrección.
- **El split de widgets de la 3.47 dejó `flutter/material.dart` deprecado.** Desde Flutter 3.47 los widgets Material y Cupertino se publican como paquetes independientes, así que `package:flutter/material.dart` y `package:flutter/cupertino.dart` quedaron deprecados. El proyecto adopta `material_ui` y `cupertino_ui` como dependencias directas (`^1.1.0` / `^1.1.7`) e importa `package:material_ui/material_ui.dart` y `package:cupertino_ui/cupertino_ui.dart` en vez de las rutas viejas. El riesgo es que los paquetes standalone son jóvenes (van por 1.x) y que todavía hay paquetes de terceros que importan la ruta vieja: eso no rompe nada, porque las dos rutas conviven —son la misma librería—, pero una dependencia nueva puede seguir arrastrando el import deprecado sin que sea un error del proyecto. `package:flutter/foundation.dart`, `widgets.dart`, `dart:io`, `dart:ui` y `package:flutter_test/flutter_test.dart` no se movieron.
- **`google_fonts` necesita red la primera vez.** La primera pintura no puede esperar la descarga: si la fuente no está disponible (sin red, sin caché, arranque en frío) la tipografía degrada a la familia de la plataforma y el layout no cambia de alto. Cualquier verificación visual de tipografía debe hacerse sabiendo si la descarga ocurrió.
- **El `analysis_options.yaml` curado parece más laxo de lo que es.** Se apagaron unas quince reglas, todas de estilo; ninguna de calidad. El riesgo es de lectura: quien mire el archivo sin contexto puede creer que hay menos controles. La respuesta es el archivo mismo, donde cada excepción tiene su razón y las reglas de calidad quedaron explícitas.
- **`http` no cancela requests.** Una navegación que descarta la respuesta no puede abortar la conexión; el resultado se ignora cuando llega. Aceptable con una llamada por carga; deja de serlo con una request por tecla, y por eso la búsqueda va contra el endpoint con debounce (`AppDurations.searchDebounce`, 600 ms inicial dentro de la ventana de 500–1000 ms) y no con una request por pulsación (FR-11). Si en la práctica una búsqueda descartada molesta, el disparador para cambiar de cliente está en la primera fila de §5 (`dio`).
- **El codegen mete un paso de build en el ciclo.** Cambiar un `@freezed` o un `@riverpod` sin correr `fvm dart run build_runner build` deja el árbol compilando contra archivos viejos, y un merge puede traer conflictos en los generados. Mitigación: los generados se versionan, se regeneran con un comando único y no se editan a mano.
- **`cached_network_image` arrastra `flutter_cache_manager`.** La política de expiración por defecto no se configura en este alcance: si una foto cambia en el origen, la caché puede seguir mostrando la anterior.
- **Cambiar la API key exige recompilar.** Sin pantalla de configuración la key es un dato de compilación: rotarla implica editar el `.env` y volver a lanzar con `--dart-define-from-file`. Es el precio de no tener una pantalla que el mockup no pide, y además el valor termina dentro del binario y es extraíble por quien tenga el artefacto (`plans/scope.md` §8).
- **Un modelo escrito a mano se puede desincronizar del payload.** La mitigación no es "tener cuidado": el test de `fromJson` corre contra el payload real de 107 razas y falla si un registro deja de decodificar.
- **El gate de cobertura depende de una herramienta de autor único.** `cover` es la más mantenida para `check --min-coverage`, pero no es oficial de Dart ni de Flutter. Mitigación: el `lcov.info` crudo queda en el repo de CI y los umbrales por ámbito se declaran explícitos, de modo que reemplazar la herramienta no cambie el criterio.
- **Dos herramientas escriben sobre el estilo.** `dart format` es el dueño del layout y el linter el de la calidad; un diff puede traer reflow y comas que ningún humano escribió. Revisar formato y lógica como cosas distintas evita atribuir al cambio un ruido que viene del formatter.
- **El pin de `.fvmrc` es exacto por decisión.** `"stable"` haría que la máquina de desarrollo y el servidor resolvieran versiones distintas sin que nadie lo eligiera; el costo es que subir de versión sea un cambio explícito del repo y no un efecto de haber corrido `fvm use`.
- **El upgrade de SDK es un paso humano pendiente.** Flutter `3.50.2` no está instalado en la máquina; hasta que lo esté, el proyecto corre degradado y ninguna de las versiones de §2 está ejercitada localmente.
