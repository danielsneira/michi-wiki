# 01 · Bootstrap

Receta para dejar el proyecto compilando, analizado y corriendo en un clon limpio. Los otros tres documentos del set (`00-overview.md`, `02-model-and-network.md`, `03-navigation-ui.md`) describen la arquitectura; este describe cómo se llega a ella.

## FVM: el SDK del proyecto

La versión del SDK es parte del stack, así que se fija antes de crear nada: **Flutter 3.50.2 / Dart 3.14.2**, resuelta con **FVM**. Se salta directo a `3.50.2` y no a `3.50.0` porque el CHANGELOG de stable registra como defecto de `3.50.0` la omisión de los assets cuyo nombre empieza con punto (y el fallo de Gradle con `buildType` personalizado).

```bash
fvm install 3.50.2        # descarga e instala el SDK (esto es lo que instala)
fvm use 3.50.2            # escribe el pin en .fvmrc y linkea .fvm/flutter_sdk
fvm flutter --version     # debe informar 3.50.2 / Dart 3.14.2
```

`.fvmrc` queda versionado con la versión **exacta**, sin comodines:

```json
{ "flutter": "3.50.2" }
```

- **`fvm use` escribe el pin; `fvm install` es lo que instala el SDK.** Correr sólo `fvm use` en una máquina nueva deja el proyecto apuntando a una versión que no está descargada; correr sólo `fvm install` no cambia el pin del repo. Los dos pasos, en ese orden, y después `fvm flutter --version` como verificación.
- **`.fvmrc` se versiona y `.fvm/` se ignora**: el primero hace reproducible la versión entre máquinas y en CI (no se escribe a mano: lo genera `fvm use`); el segundo contiene el SDK descargado y el symlink, no es contenido del repo, y entra al `.gitignore` junto con el bloque de secretos (`.env`). Si alguien edita el pin a `"stable"`, la máquina de desarrollo y el servidor pueden quedar en versiones distintas y el bug aparece sólo en una de las dos.
- **Todo comando se prefija con `fvm`** —`fvm flutter pub get`, `fvm flutter run`, `fvm flutter test`, `fvm dart run …`—. Un `flutter` sin prefijo usa el SDK global de la máquina, que no es el del proyecto: mientras `fvm flutter --version` no informe `3.50.2`, el proyecto no está en el stack declarado y ningún PR se considera verificable.

## Crear el proyecto

Se crea en el directorio actual, sin subcarpeta, con plataformas explícitas y sin web ni desktop:

```bash
fvm flutter create --platforms=ios,android --org com.danielsneira --project-name michi_wiki .
```

- `--platforms=ios,android` es la decisión, no un default: no se generan `web/`, `linux/`, `macos/` ni `windows/`. Si alguna vez se agrega web, hay que revisar el uso de `dart:io` (`03-navigation-ui.md`, widgets adaptativos).
- `--org com.danielsneira` fija el bundle id de iOS (`com.danielsneira.michiWiki`) y el application id de Android.
- Nombre de paquete Dart: `michi_wiki`. Nombre visible en el sistema: **Michi Wiki** (el mockup y el enunciado lo llaman `Catbreeds`; el cambio es decisión de producto explícita, no un bug). El template deja el display name con el nombre del proyecto, así que PR-01 lo ajusta en `ios/Runner/Info.plist` (`CFBundleDisplayName`) y en `android/app/src/main/AndroidManifest.xml` (`android:label`).
- `minSdk`, deployment target de iOS y demás valores de plataforma: **valor por defecto del template, no se modifica**.
- El proyecto se inicializa con git (`git init`) antes del primer commit; el repo no se publica.

## Dependencias (`pubspec.yaml`)

Siete dependencias de runtime y tres de desarrollo, con los rangos que fija `plans/stack.md` §2. El `pubspec.yaml` lleva el rango (`^x.y.z`) y `pubspec.lock` queda versionado con la resolución exacta; **PR-01** corre `fvm flutter pub add` y commitea el resultado, que es la única fuente de verdad del lock.

**El split de widgets de Flutter 3.47, en una frase:** desde esa versión los widgets Material y Cupertino dejaron de vivir en el SDK y se publican como paquetes independientes, así que un proyecto recién creado con `flutter create` sobre `3.50.2` ya **no** importa `package:flutter/material.dart`: trae `material_ui: ^1.1.0` como dependencia y su entry point es `import 'package:material_ui/material_ui.dart';`. La ruta vieja todavía compila, pero el analizador la marca deprecada (`'package:flutter/material.dart' is deprecated… Use package:material_ui/material_ui.dart instead. This feature was deprecated after v3.47.0-0.0.pre.`) y en este repo no se usa.

Cómo se importan los widgets, sin excepciones:

- **Material** → `import 'package:material_ui/material_ui.dart';`
- **Cupertino** → `import 'package:cupertino_ui/cupertino_ui.dart';`
- Los dos son **dependencias directas** de `pubspec.yaml`: `material_ui: ^1.1.0` y `cupertino_ui: ^1.1.7`. Declararlos es obligatorio, no una preferencia: `cupertino_ui` llega como transitiva de `material_ui`, e importar una transitiva viola `depend_on_referenced_packages`.
- **`package:flutter/material.dart` y `package:flutter/cupertino.dart` no aparecen en el código del repo.** El resto del framework no cambió: `package:flutter/foundation.dart`, `package:flutter/widgets.dart`, `dart:io`, `dart:ui` y `package:flutter_test/flutter_test.dart` se importan igual que siempre. `cupertino_icons` es otra cosa y sigue siendo la fuente de íconos, no los widgets.

Los dos paquetes que no figuran en la verificación de paquetes de `plans/stack.md` (`google_fonts` y `flutter_launcher_icons`) se escriben como **versión a resolver en PR-01** y se fijan ahí con `fvm flutter pub add`, no antes ni de memoria. `fvm`, el tercer elemento del stack sin número, no es una dependencia del proyecto: es la herramienta que fija el SDK en `3.50.2`.

```bash
fvm flutter pub add material_ui:^1.1.0 cupertino_ui:^1.1.7 \
  flutter_riverpod:^3.5.0 http:^1.6.0 go_router:^18.1.5 \
  cached_network_image:^4.1.1 google_fonts
fvm flutter pub add dev:very_good_analysis:^11.1.0 dev:cover:^0.9.0 dev:flutter_launcher_icons
```

| Paquete | Versión | Rol en la app | Por qué este y no otro |
|---|---|---|---|
| `material_ui` | `^1.1.0` | Widgets Material en la rama Android: `Scaffold`, `AppBar`, `SearchBar`, `AlertDialog`, `MaterialApp.router`, `ThemeData` | Desde la 3.47 los widgets Material salieron del SDK: `package:flutter/material.dart` está deprecado y su reemplazo es este paquete. Va declarado como dependencia directa porque el código lo importa directo, e importar una transitiva viola `depend_on_referenced_packages` |
| `cupertino_ui` | `^1.1.7` | Widgets Cupertino en la rama iOS: `CupertinoNavigationBar`, `CupertinoSearchTextField`, `CupertinoActivityIndicator`, `CupertinoAlertDialog`, `CupertinoThemeData` | Mismo split: `package:flutter/cupertino.dart` está deprecado y su reemplazo es este paquete. Llega como transitiva de `material_ui`, pero se declara explícito porque el código lo importa directo |
| `flutter_riverpod` | `^3.5.0` | Estado y composición de dependencias (`Provider`, `NotifierProvider`, `AsyncNotifierProvider`) | Un solo grafo de providers para repositorio, notifier y query de búsqueda; sin `InheritedWidget` a mano ni `setState` en pantallas |
| `http` | `^1.6.0` | Cliente HTTP contra TheCatApi | Un endpoint, una llamada por carga y sin refresh de token: alcanza con `get` + `Future.timeout()`. El header `x-api-key` y el mapeo de errores se escriben a mano en dos archivos de `core/network/`, en vez de sumar interceptores de una dependencia de terceros |
| `go_router` | `^18.1.5` | Tabla de rutas y navegación declarativa | Tres destinos con path (`/`, `/breeds`, `/breeds/:id`) y una sola tabla que los mapea. Agregar una ruta toca `app_routes.dart` y `app_router.dart`, nada más (`03-navigation-ui.md`) |
| `cached_network_image` | `^4.1.1` | Imágenes de raza con placeholder y caché en disco | El listado trae imágenes remotas; evita reventar el scroll y requests repetidos con un widget propio |
| `google_fonts` | **versión a resolver en PR-01** | Tipografía del design system: Source Serif 4 en display/headline, Inter en title/body/label | Es la única forma de cumplir el design system sin versionar archivos `.ttf` en el repo. Si la fuente no está disponible (sin red, sin caché) degrada sola a la familia de la plataforma: ninguna pantalla bloquea su primera pintura esperando una descarga |
| `very_good_analysis` (dev) | `^11.1.0` | Reglas de lint del proyecto | Es el único linter del proyecto |
| `cover` (dev) | `^0.9.0` | Gate de cobertura global (`dart run cover check --min-coverage 80 --exclude-generated`) | Es la herramienta mantenida para un umbral numérico de cobertura; `lcov`/`genhtml` siguen siendo herramientas de sistema fuera del `pubspec.yaml` (`plans/test_coverage.md` Fase 3) |
| `flutter_launcher_icons` (dev) | **versión a resolver en PR-01** | Icono de iOS y adaptativo de Android generados desde `assets/images/icono-app.png` (PR-14) | Un archivo de origen y una entrada de configuración, en vez de decenas de PNG versionados por plataforma |

`analysis_options.yaml` del template incluye `package:flutter_lints/flutter.yaml`. **PR-01 reemplaza ese `include` por `package:very_good_analysis/analysis_options.yaml`** y saca `flutter_lints` del `pubspec.yaml`: `very_good_analysis` es el único linter, no se corren dos sets en paralelo.

### `analysis_options.yaml`

La estrategia es una sola: **el linter se queda con la calidad, `dart format` se queda con el layout.** Por eso se apagan las reglas que opinan sobre formato y presentación —ancho de línea, comas finales, orden de imports, comillas, `cascade_invocations`— porque son ruido que el formateador o el criterio del revisor resuelve mejor, y se dejan **explícitas** las reglas de calidad que importan, incluidas las que hoy ya vienen heredadas: así la intención sobrevive a un upgrade de `very_good_analysis` que decida bajarlas o moverlas.

Archivo completo, listo para pegar en la raíz del repo:

```yaml
include: package:very_good_analysis/analysis_options.yaml

analyzer:
  exclude:
    # Código generado por build_runner (PR-16): no se toca a mano.
    - build/**
    - lib/**/*.g.dart
    - lib/**/*.freezed.dart

linter:
  rules:
    # --- Estilo y ruido: los apaga el formateador, no una discusión en el PR ---
    lines_longer_than_80_chars: false
    public_member_api_docs: false
    require_trailing_commas: false
    directives_ordering: false
    sort_constructors_first: false
    always_use_package_imports: false
    prefer_single_quotes: false
    omit_local_variable_types: false
    cascade_invocations: false
    flutter_style_todos: false
    comment_references: false
    always_put_required_named_parameters_first: false
    avoid_redundant_argument_values: false
    one_member_abstracts: false
    avoid_positional_boolean_parameters: false

    # --- Calidad: explícitas aunque ya vengan heredadas, para que la intención
    #     sobreviva a un upgrade de very_good_analysis ---
    unawaited_futures: true
    close_sinks: true
    cancel_subscriptions: true
    use_build_context_synchronously: true
    avoid_dynamic_calls: true
    only_throw_errors: true
    throw_in_finally: true
    avoid_print: true
    prefer_final_locals: true
    prefer_const_constructors: true
    avoid_catches_without_on_clauses: true
```

`flutter analyze` con este archivo es el gate estático del proyecto: PR-01 no lo mergea con hallazgos, y `very_good_analysis` es el único set de reglas que se corre.

## Configuración local: `.env` y `--dart-define-from-file`

La key de TheCatApi **no vive en el código**: vive en un archivo `.env` local que nunca se versiona y entra en la compilación con `--dart-define-from-file=.env`. `.env.example` sí se versiona, con las variables esperadas y el valor vacío; su formato es exactamente el que consume ese flag.

```bash
# .env está en .gitignore: se crea desde el ejemplo y se completa a mano
cp .env.example .env
# editar .env y poner THECATAPIKEY=<la key del enunciado> y después correr o compilar
# con el flag (pasos 7 y 9 de «Correr el proyecto»)
fvm flutter run --dart-define-from-file=.env -d <id>
```

La lectura es una sola, en tiempo de compilación, y el archivo que la contiene es **uno solo** en todo el repo:

```dart
// lib/core/constants/env_keys.dart — ÚNICA copia de la clave
const String catApiKey = String.fromEnvironment('THECATAPIKEY');
```

La declaración completa (`EnvKeys.ensureConfigured()`, `EnvConfigException` y su mensaje) y el punto donde la key se inyecta por constructor están en `02-model-and-network.md`.

- **Un clon limpio compila y arranca.** `.env` **no es un asset**, así que el build no depende de un archivo gitignoreado: sin el flag la app abre igual y falla en el arranque con `EnvConfigException('Falta THECATAPIKEY. Corré la app con --dart-define-from-file=.env')`, nunca con un `403` silencioso.
- **Consecuencia, dicha sin maquillaje:** el valor de `THECATAPIKEY` viaja adentro del IPA/APK y es extraíble, igual que cualquier credencial de cliente. No es un secreto de producción: es una key pública de prueba del plan free. Lo que se gana no es ocultarla, es que no esté escrita en un archivo fuente que se publica.
- **Alternativas rechazadas, en una línea cada una:** (a) cargar el `.env` como **asset** de Flutter con un paquete lector de entorno — rompe el build en un clon limpio del repo público, porque el asset declarado no existe al no estar versionado, y suma el defecto de assets con nombre que empieza con punto; (b) un literal en el código (o como `defaultValue` de `String.fromEnvironment`) — se filtra con el primer push a un repo público.
- **Ningún test toca `.env`.** La key llega por constructor, así que los tests pasan un literal falso (`'test-key'`) y nunca leen el archivo ni el entorno de la máquina (`02-model-and-network.md`).

## Code generation: `freezed` + `riverpod_generator` + `build_runner` (PR-16)

**Los modelos y los providers se generan.** `freezed` para los modelos data-only (`Breed`, `BreedsPage`, `BreedsState`) y `riverpod_generator` para los providers `@riverpod`; `build_runner` corre en el ciclo de desarrollo. **`json_serializable` no se usa**: el `fromJson` de `Breed` se escribe a mano porque es la pieza tolerante del contrato (`as num?`, `image` ausente, `life_span` crudo).

```bash
fvm dart run build_runner build
```

- **Los generados se versionan** (`*.g.dart`, `*.freezed.dart`): un clon limpio compila con `fvm flutter pub get` y `fvm flutter analyze`, sin un paso extra ni un CI que descubra un generador desactualizado. No se editan a mano: se regeneran.
- **`analysis_options.yaml` los excluye del análisis** (bloque `analyzer.exclude`, ya escrito antes de que existieran) y el gate de cobertura corre con `--exclude-generated`; `tool/coverage_scope_check.dart` también los ignora. Ese bloque **no se edita** en cada PR.
- **Costo aceptado:** un paso de build más y archivos generados en el diff. **Beneficio:** `==`/`hashCode`/`copyWith`/`toString` sin escribirlos, el tipo del provider y el `Ref` sin declararlos, y un solo paso de build para los dos usos. La migración fue provider por provider y modelo por modelo, sin tocar un call site: el constructor de `Breed` conserva su firma.
- **Receta de reversión:** se borra la anotación de una pieza, se escribe su versión manual con el mismo nombre y se corre el build. Los dos estilos conviven en el mismo grafo.

## Assets

- **`assets/images/icono-app.png` es el único asset de origen**: una sola imagen que `flutter_launcher_icons` convierte en el icono de iOS y en el adaptativo de Android (PR-14). No se declara bajo `flutter: assets:` en el `pubspec.yaml` porque la app no la lee en runtime; sólo la consume el generador una vez por cambio de icono. Tampoco hay assets de datos: ni fixtures de razas empaquetados ni seed local (`02-model-and-network.md`).
- **No hay fuentes `.ttf` versionadas**: la tipografía viene de `google_fonts`, con degradación a la familia de la plataforma cuando la descarga no está disponible.
- **`.env` no es un asset.** Declararlo como recurso rompería el build en un clon limpio (el archivo está gitignoreado) y, además, en `3.50.0` los assets cuyo nombre empieza con punto se omitían del APK/AAB: ésa es una razón independiente del gusto para fijar `3.50.2` y para que la key entre sólo por `--dart-define-from-file`.

## Correr el proyecto

Requisitos: **FVM** instalado, `fvm install 3.50.2` corrido una vez (ver arriba), y Xcode + Android Studio con al menos un simulador y un emulador creados. **Todo comando va prefijado con `fvm`**: el `flutter` global de la máquina no es el SDK del proyecto.

```bash
# 1. Crear el .env local y completar THECATAPIKEY (una sola vez; .env está en .gitignore)
cp .env.example .env

# 2. Resolver dependencias (fija el lock; las versiones salen de pubspec.yaml, no de este documento)
fvm flutter pub get

# 3. Análisis estático con very_good_analysis
fvm flutter analyze

# 4. Tests (unitarios de modelo/red/repositorio + widget con FakeBreedsRepository y MockClient)
fvm flutter test

# 5. Cobertura: lcov.info, HTML y los dos gates (plans/test_coverage.md, Fase 3)
fvm flutter test --coverage
fvm dart run cover check --min-coverage 80 --exclude-generated

# 6. Ver los dispositivos disponibles y tomar los ids
fvm flutter devices

# 7. Correr en simulador iOS (reemplazar por el id que devuelve el paso 6)
#    --dart-define-from-file es el ÚNICO canal de la key de build
fvm flutter run --dart-define-from-file=.env -d <id-del-simulador-ios>

# 8. Correr en emulador Android (reemplazar por el id que devuelve el paso 6)
fvm flutter run --dart-define-from-file=.env -d <id-del-emulador-android>

# 9. Build de release: necesita el permiso INTERNET del manifest de src/main
fvm flutter build apk --dart-define-from-file=.env

# 10. Cambiar de key de build: editar THECATAPIKEY en el .env local y volver a correr con el mismo flag
```

- **La key entra con `--dart-define-from-file=.env` y sólo por ahí**: `cp .env.example .env` es el paso 1 para **autenticar**, no para compilar, y no hay archivo de entorno declarado como asset ni dependencia que lea `.env` en runtime. Sin la key la app arranca y falla con `EnvConfigException`; un clon limpio compila y abre igual.
- **Codegen en el ciclo (PR-16):** `fvm dart run build_runner build` después de tocar un modelo `@freezed` o un provider `@riverpod`, y los generados se commitean. `flutter_launcher_icons` (PR-14) sigue siendo el único otro comando de generación y no forma parte del ciclo diario.
- `fvm flutter test` no toca la red: todos los tests inyectan `FakeBreedsRepository`, un `MockClient` de `package:http/testing.dart` donde hace falta el cliente real, y una factory de imágenes que devuelve un `MemoryImage` de 1×1, así que `cached_network_image` nunca llega a HTTP.
- Se validan las dos plataformas antes de dar la feature por terminada: el requisito de componentes nativos sólo se comprueba corriendo en iOS **y** en Android (`03-navigation-ui.md`).
- `fvm flutter run -d chrome`, `-d macos` y cualquier target desktop/web no aplican: esas plataformas no existen en este proyecto.
