# Catbreeds · michi_wiki

App móvil Flutter (iOS y Android) que consume `GET https://api.thecatapi.com/v1/breeds` de TheCatAPI y muestra las 107 razas de gatos como fichas con foto, con búsqueda por nombre. Es la prueba técnica para Pragma: una sola llamada autenticada con `x-api-key`, fidelidad a un mockup de 4 pantallas, componentes nativos por plataforma y repositorio público.

## Qué hace la app

- Lista las 107 razas que devuelve la API en una sola llamada, con foto y nombre.
- Filtra por nombre en el cliente, sin volver a llamar a la API.
- Abre una pantalla de detalle con la foto fija en la parte superior y los datos de la raza en scroll.
- Muestra `—` cuando un campo no viene en el payload. Nunca inventa ni deriva valores.
- Usa el placeholder del design system cuando la raza no trae imagen.
- Se configura en el build: la API key entra por `--dart-define-from-file=.env` leyendo `THECATAPIKEY`. No hay pantalla de ajustes ni entrada de key dentro de la app.
- Consulta el estado de ahorro de energía del dispositivo por un único `MethodChannel` (iOS y Android) y, cuando está activo, no precarga la foto siguiente.

## Stack

| Pieza | Versión o decisión |
| --- | --- |
| Flutter | 3.50.2 |
| Dart | 3.14.2 |
| Widgets Material / Cupertino | `material_ui ^1.1.0` y `cupertino_ui ^1.1.7`, los dos como dependencias directas: los imports son `package:material_ui/material_ui.dart` y `package:cupertino_ui/cupertino_ui.dart`, nunca `package:flutter/material.dart` (deprecado desde Flutter 3.47) |
| Gestión de versión del SDK | FVM, con `.fvmrc` versionado y el pin exacto `3.50.2` |
| Estado | `flutter_riverpod ^3.5.0`, sin codegen |
| HTTP | `http ^1.6.0`, un solo GET (no dio) |
| Navegación | `go_router ^18.1.5`, rutas centralizadas en `lib/core/navigation/` |
| Imágenes | `cached_network_image ^4.1.1` con `memCacheWidth` |
| Tipografías | `google_fonts`: Source Serif 4 para títulos, Inter para cuerpo |
| Tema | tres archivos de tokens en `lib/core/theme/`, expuestos como `ThemeExtension` |
| Canal nativo | un `MethodChannel` con wrapper tipado en Dart |
| Lints | `very_good_analysis ^11.1.0` con `analysis_options.yaml` curado, archivos generados excluidos |
| Herramientas de desarrollo | `flutter_launcher_icons`, `cover` + `genhtml` |
| Tests | `flutter_test` con fakes escritos a mano, sin paquetes de mocking |

Fuera de alcance: Flutter Web, Firebase/Amplify, tema oscuro, i18n, persistencia offline, publicación en stores, Isolates y codegen.

## Requisitos previos

- macOS con Xcode y simulador iOS, y/o Android Studio con SDK y emulador.
- FVM instalado globalmente: `dart pub global activate fvm`.
- Una API key gratuita de TheCatAPI: te registrás en `https://thecatapi.com`, creás tu key y la guardás en el `.env` local (paso 1 de la instalación).
- Dart disponible para `genhtml` y `cover` cuando se corre la cobertura.

La app corre únicamente en iOS y Android.
El plan gratuito de TheCatAPI alcanza para el uso normal: las 107 razas llegan en una sola llamada.

## Instalación y ejecución

### 1. Traé tu propia API key (BYOK)

TheCatAPI autentica cada request con una key personal. La app **no** te la pide en pantalla: se configura en el build, porque el cliente definió las cuatro pantallas del mockup y una quinta pantalla de configuración es alcance que el enunciado no pidió.

1. Entrá a `https://thecatapi.com` y registrate. El plan gratuito alcanza: 10 peticiones por minuto.
2. En tu cuenta, creá o copiá tu API key.
3. Copiá el ejemplo y completá el valor:

```bash
cp .env.example .env
```

4. Abrí `.env` y dejá tu key en la variable:

```dotenv
THECATAPIKEY=tu_key_de_thecatapi
```

`.env.example` solo declara el nombre de la variable; el valor es tuyo y `.env` no se versiona.

### 2. Instalá el SDK y corré la app

```bash
fvm install
fvm flutter pub get
fvm flutter analyze
fvm flutter test
fvm flutter run --dart-define-from-file=.env -d <id>
```

`<id>` es el dispositivo que lista `fvm flutter devices` (un simulador iOS o un emulador Android).

`fvm install` descarga el SDK que el repo pinnea en `.fvmrc` (`3.50.2`, sin comodines); `fvm use` es el comando que escribe ese pin y ya está aplicado en el repo. Todos los comandos van con prefijo `fvm`, porque un `flutter` sin prefijo usa el SDK global de la máquina, que puede no ser el del proyecto.

La key se inyecta en tiempo de compilación con `--dart-define-from-file`. No es un asset y no se lee con `flutter_dotenv`. Para compilar también hace falta el flag:

```bash
fvm flutter build ios --dart-define-from-file=.env
fvm flutter build apk --dart-define-from-file=.env
```

El flag es obligatorio para autenticar. Sin él la app arranca, pero no puede traer datos: la capa de configuración no encuentra la key y falla antes de la primera petición. Un clon limpio, sin `.env`, compila igual: solo no autentica.

### Troubleshooting

| Síntoma | Causa | Solución |
| --- | --- | --- |
| `EnvConfigException: Falta THECATAPIKEY` | No existe `.env`, o la variable está vacía | `cp .env.example .env`, completá la key y ejecutá con `--dart-define-from-file=.env` |
| Error de autenticación y la API responde **403** | Key ausente, inválida o inactiva | Revisá la key en el panel de TheCatAPI. 403 significa "sin key", no 401 |
| `Demasiadas solicitudes` / **429** | El plan gratuito permite 10 peticiones por minuto | Esperá la cuenta regresiva; el botón de reintento queda deshabilitado durante el enfriamiento |
| Una raza muestra `—` en `Inteligencia` o `Adaptabilidad` | Es esperado: esos campos no vienen en el payload del plan gratuito | Nada que corregir, no se inventan valores |
| Una raza no tiene foto | Es esperado: 41 de las 107 razas no traen imagen | La ficha muestra el placeholder del design system |

## La API y sus tres huecos

Documentación oficial: `https://developers.thecatapi.com/`. Endpoint que usa la app: `https://api.thecatapi.com/v1/breeds`.

El contrato real, medido sobre las 107 razas:

1. **Faltan dos campos.** `intelligence` y `adaptability` no existen en el payload con la key gratuita: 0 de 107 razas los traen. Pertenecen a un esquema pago ("full breed schema"). La UI muestra el valor cuando está presente y `—` cuando no.
2. **Falta la imagen.** El campo `image` está ausente en 41 de 107 razas. La ficha cae en el placeholder del design system, nunca en un hueco.
3. **Los datos son irregulares.** `life_span` es texto libre (`"14-17"`, y 7 razas traen un valor suelto como `"1"`, `"4"` o `"5"`), se muestra crudo y no se parsea a número. `origin` es `null` en 7 de 107 razas.

Dos hechos más que condicionan el cliente: una sola llamada devuelve todo (`limit` viene en 1000, `page=1` devuelve `[]`), así que no hace falta paginar; y un campo numérico opcional se decodifica como `(json['x'] as num?)?.toInt()`, porque un único `5.0` con `as int?` lanza excepción y se cae la lista completa de 107 razas.

La app muestra lo que la API devuelve y nunca fabrica datos. Si un valor no está, se ve `—`.

## Arquitectura

Feature-first con capas dentro de cada feature, y lo transversal en `lib/core/`:

```text
lib/
├── app.dart               # MaterialApp.router con el router y el tema
├── core/                  # configuración, logger, cliente HTTP, navegación, tema, canal nativo
│   ├── navigation/        # app_routes.dart, app_router.dart, app_router_provider.dart
│   └── theme/             # app_colors.dart, app_typography.dart, app_spacing.dart, app_theme.dart
├── shared/ui/
│   ├── atoms/             # texto, botón, chip, placeholder
│   ├── molecules/         # campo de búsqueda, tarjeta de raza
│   └── organisms/         # grilla de razas, panel de detalle
├── features/
│   ├── breeds/
│   │   ├── data/          # DTOs, cliente de la API, repositorio
│   │   ├── application/   # providers de Riverpod y estado de la feature
│   │   └── presentation/  # pantallas y widgets de la feature
│   └── splash/
│       └── presentation/  # splash de arranque
└── main.dart
```

La dirección de dependencias es `presentation → application → data → core`. `data` nunca importa `presentation`. Atomic Design se aplica solo dentro de `lib/shared/ui/`, no como estructura global del proyecto.

Dos piezas concentran lo que se toca seguido:

- **Rutas en un solo lugar.** `lib/core/navigation/app_router.dart` es la única tabla path → pantalla (`/`, `/breeds`, `/breeds/:id`), `app_routes.dart` tiene los paths tipados y `app_router_provider.dart` expone el `GoRouter` que consume `MaterialApp.router`. Ninguna pantalla arma un path a mano: agregar un destino son dos archivos y nada más.
- **Tokens en tres archivos.** `app_colors.dart`, `app_typography.dart` y `app_spacing.dart` son la única fuente de color, tipografía y espaciado, expuestos como `ThemeExtension`. Cero literales de color fuera de `app_colors.dart`, y un test guardián lo verifica escaneando `lib/`.

El detalle de las dos está en `plans/architecture/03-navigation-ui.md`.

## Tests y cobertura

```bash
fvm flutter test
fvm flutter test --coverage
genhtml coverage/lcov.info -o coverage/html
dart run cover check --min-coverage 80
```

Dos umbrales, ambos obligatorios:

- Cobertura global de líneas ≥ 80 %.
- `lib/core/` y `breeds/{data,application}` ≥ 90 %.

Los tests usan `flutter_test` y fakes escritos a mano. Los widget tests no abren red: el proveedor de imágenes se reemplaza en el test, y la API key entra por constructor en vez de leerse de un archivo. Los umbrales son un corte obligatorio; la cantidad de casos es informativa.

`genhtml` genera el reporte HTML en `coverage/html`; conviene abrir `coverage/html/index.html` para ver qué líneas quedan sin cubrir antes de tocar el umbral.

## Decisiones que conviene conocer

La regla que explica todo el stack en una línea: **cada elección se clasifica por el ancho de su futura migración.** Lo que migra de a una pieza —un provider, un modelo— se posterga hasta que el problema aparezca; lo que obliga a tocar todos los call sites a la vez tiene que estar bien ahora.

**Se decide ahora, porque migrarlo después es ancho:**

- **`go_router ^18.1.5`, con las rutas declaradas en un solo archivo.** `app_routes.dart` tiene los paths tipados, `app_router.dart` la única tabla path → pantalla y `app_router_provider.dart` publica el `GoRouter`; `MaterialApp.router` lo consume. Agregar una ruta toca esos dos archivos y ninguna pantalla, porque ninguna arma un path a mano. La alternativa descartada es `Navigator` 1.0 con `MaterialPageRoute`: tres pantallas y sin deep links lo permiten, pero pasar de `push` dispersos a una tabla central toca cada call site y cada test de navegación, así que esa migración se paga hoy.

**Se posterga a propósito, porque migrarlo es angosto:**

- **`http` en vez de dio.** Hay una sola petición GET; dio suma interceptor, cancelación y cliente propio que hoy no se usan. Cambiaría a dio el día que haga falta cancelación real, refresh de tokens o reintentos por política.
- **Riverpod sin codegen.** Los providers se escriben a mano: no hay ningún paso de generación de código en el proyecto. Migrar a providers generados sería provider por provider, sin tocar los call sites.
- **Modelos escritos a mano.** Son clases de datos: `final class`, `const`, con igualdad por valor escrita a mano con `Object.hash`. Se revisa la decisión cuando los modelos lleguen a 4 o 6, o cuando aparezca mutación con `copyWith` encadenados.
- **Sin Isolates.** El payload completo pesa unos 88 KB: parsearlo en el hilo principal no se nota. Se justifica cuando el JSON crezca o cuando haya procesamiento pesado sobre la lista.

**Configuración, datos y assets:**

- **La key se configura en el build (BYOK), no dentro de la app.** No hay pantalla de ajustes ni `flutter_secure_storage`: el cliente definió las pantallas y una quinta es alcance que no se pidió. La key entra solo por `--dart-define-from-file=.env` leyendo `THECATAPIKEY`; el lector se registra en TheCatAPI, copia `.env.example` a `.env` y completa el valor.
- **`--dart-define-from-file` en vez de empaquetar la key como asset.** Un asset con la key vive en el bundle y además obliga a que el archivo exista para compilar: un clon limpio no compilaría. A eso se suma que Flutter 3.50.0 dejó fuera de los builds de Android los assets con punto en el nombre, como `.env`.
- **`memCacheWidth` en las imágenes.** El CDN no acepta parámetros de tamaño y una foto real pesa 1.87 MB (3114×2609). Decodificar a nada cercano a eso en una tarjeta es caro; el ancho de caché se fija al tamaño real en pantalla.
- **La ilustración del gato es la del enunciado, un placeholder.** Reemplazarla es cambiar un asset, sin tocar código.
- **Honestidad sobre la key en el cliente.** Cualquier key que se envíe en un cliente móvil se puede extraer del binario. La única solución real es un proxy propio que guarde la key del lado del servidor; eso queda fuera del alcance de esta prueba.

## Repositorio

URL del repositorio público: `<pendiente: la completa la persona que lo publique>`.

Publicar el repositorio y enviar la URL a Pragma son pasos humanos, fuera del alcance de la implementación (FR-8).

## Estado del proyecto

Los catorce PR están implementados: PR-01 a PR-11 son la app, PR-12 el README de entrega, PR-13 el canal nativo de ahorro de energía y PR-14 el ícono de app y el splash animado. Las comprobaciones que necesitan simulador, emulador o build —íconos, handlers nativos, recorrido manual y gate de cobertura— siguen pendientes de verificación en una Mac y están listadas en `plans/pendientes.md`, sección Bloqueos.

La documentación vive en `plans/`:

- `plans/plan/00-index.md` — índice de PR, cobertura de requisitos y flujos de usuario.
- `plans/plan/01-pr-01-05.md`, `plans/plan/02-pr-06-12.md`, `plans/plan/03-pr-13-14.md` — el detalle de cada PR.
- `plans/architecture/00-overview.md`, `01-bootstrap.md`, `02-model-and-network.md`, `03-navigation-ui.md` — la arquitectura, de arriba hacia abajo.
- `plans/api_reference.md`, `plans/test_coverage.md`, `plans/design_system.md`, `plans/scope.md`, `plans/stack.md` — contrato medido de la API, plan de cobertura, sistema de diseño, alcance y stack con sus ADR.

## Estructura del repo

```text
.
├── lib/                    # código de la app (core/, shared/, features/)
├── test/                   # tests unitarios y de widget
├── plans/
│   ├── plan/               # el plan por PR: índice y los tres tramos, PR-01 a PR-14
│   ├── architecture/       # overview, bootstrap, modelo y red, navegación y UI
│   ├── api_reference.md    # contrato medido de TheCatAPI
│   ├── design_system.md    # sistema de diseño
│   ├── test_coverage.md    # plan de tests y umbrales
│   ├── scope.md            # alcance y fuera de alcance
│   └── stack.md            # stack y ADR
├── android/                # proyecto Android
├── ios/                    # proyecto iOS
├── AGENTS.md               # reglas para agentes de código que trabajen en el repo
└── README.md
```

El proyecto Flutter completo (`pubspec.yaml`, `analysis_options.yaml`, `.fvmrc`) está en la raíz, junto con el código y los planes.
