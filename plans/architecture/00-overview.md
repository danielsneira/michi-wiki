# 00 · Overview — Michi Wiki (michi_wiki)

App Flutter mobile (**solo iOS y Android**) para explorar razas de gatos. Consume la API pública de TheCatApi (`GET /v1/breeds` paginado, `GET /v1/breeds/search` y `GET /v1/breeds/{id}`, desde PR-17), muestra el listado **paginado de a 25 con carga automática**, busca **contra el endpoint** y abre una pantalla de detalle por raza. No hay backend propio, ni autenticación, ni persistencia: el estado vive en memoria mientras la app corre, con una **caché de 1 hora** por delante del repositorio (PR-17).

Tres pantallas: **splash**, **landing** (listado + búsqueda) y **detalle**. Un solo modelo de dominio (`Breed`), un solo repositorio, un solo notifier y un solo archivo de router. Estos cuatro documentos son la receta de bootstrap de una sola pasada y el baseline de reglas de arquitectura: si el código se aparta de acá, se corrige el código, no el documento.

Toolchain fijado: **Flutter 3.50.2 / Dart 3.14.2**, canal stable, administrado con **FVM**. La versión no es una preferencia local: `.fvmrc` versiona el número exacto en el repo y todo comando de Flutter se prefija con `fvm`, así que la máquina de desarrollo y el servidor no pueden correr el proyecto con SDK distintos. Un pin `"stable"` deja que cada máquina resuelva su propia versión sin que nadie lo note; por eso el pin es exacto (`01-bootstrap.md`).

## Hechos de la app

| Hecho | Valor |
|---|---|
| Plataformas | iOS y Android. Sin web, sin desktop, sin deep links entrantes: la app no tiene barra de URL |
| Endpoints | Tres, sobre la misma base URL: `GET /v1/breeds` **paginado** (`limit=25&page=N`), `GET /v1/breeds/search?q=` y `GET /v1/breeds/{id}` (PR-17) |
| Persistencia | Ninguna: el estado vive en memoria mientras la app corre |
| Pantallas | Tres: splash, landing y detalle. **No hay pantalla de configuración** |
| Modelo | Uno: `Breed`, tolerante a `null`, a claves ausentes y a tipos numéricos distintos |
| Navegación | `go_router` con tabla de rutas por path: `/`, `/breeds`, `/breeds/:id` |
| Codegen | `freezed` para modelos data-only y `riverpod_generator` para providers, con `build_runner`; **sin `json_serializable`** (el `fromJson` tolerante se escribe a mano). Generados versionados (PR-16) |

## Mapa de documentos

| Documento | Qué contiene |
|---|---|
| `00-overview.md` | Propósito, hechos de la app, resumen del stack, árbol de carpetas y dirección de dependencias |
| `01-bootstrap.md` | Crear el proyecto, dependencias, `analysis_options.yaml`, FVM, assets y comandos para correr |
| `02-model-and-network.md` | Modelo `Breed`, excepciones, capa HTTP, repositorio, fakes y estado con Riverpod |
| `03-navigation-ui.md` | `go_router`, widgets adaptativos, tema y tokens, breakpoints y convenciones de idioma |

Documentos de alcance que estos cuatro no repiten: `plans/scope.md` (requisitos), `plans/stack.md` (ADRs y verificación de versiones), `plans/api_reference.md` (contrato medido contra el payload), `plans/test_coverage.md` (estrategia y gates) y `plans/design_system.md` (mockup y tipografía).

## Resumen del stack

Rangos exactos. El rol de cada paquete, la justificación y el comando de `pub add` están en `01-bootstrap.md`.

Runtime: `flutter_riverpod ^3.5.0` (estado), `http ^1.6.0` (cliente HTTP), `go_router ^18.1.5` (tabla de rutas), `cached_network_image ^4.1.1` (imágenes) y `google_fonts` (tipografía, versión a resolver en PR-01). Desarrollo: `very_good_analysis ^11.1.0` (único linter), `cover ^0.9.0` (gate de cobertura) y `flutter_launcher_icons` (iconos, versión a resolver en PR-01). FVM no es una dependencia del proyecto: es la herramienta que fija el SDK en `3.50.2`.

**Ninguna versión se estima.** Cuando un paquete no tiene número verificado se escribe "versión a resolver en PR-01" y se fija ahí con `fvm flutter pub add`; un número inventado en la documentación es peor que un hueco declarado.

## Árbol de carpetas

**Feature-first + capas.** Cada feature tiene `data/`, `application/` y `presentation/`. Lo transversal vive en `lib/core/` y la UI compartida en `lib/shared/ui/`, único lugar donde aplica Atomic Design (`plans/stack.md` ADR-11).

```text
lib/
  main.dart                     # EnvKeys.ensureConfigured() + runApp + ProviderScope
  app.dart                      # MaterialApp.router + routerConfig + theme
  core/
    constants/                  # base URL, textos de UI, duraciones
    exceptions/                 # AppException y subtipos
    models/                     # breed.dart (modelo único de dominio)
    navigation/                 # app_routes.dart, app_router.dart, app_router_provider.dart
    network/                    # api_headers, error_mapper, breeds_api, http_client_provider
    platform/                   # power_save_service.dart (MethodChannel, PR-14)
    theme/                      # app_colors, app_typography, app_spacing, app_theme
  features/
    breeds/
      data/                     # i_breeds_repository, remote_breeds_repository, cached_breeds_repository,
                                # breeds_page, breeds_repository_provider
      application/              # breeds_notifier, breeds_state, breeds_search_provider,
                                # breed_detail_provider, rate_limit_cooldown (PR-16 a PR-20)
      presentation/             # landing_screen.dart, breed_detail_screen.dart, widgets/
    splash/
      presentation/             # splash_screen.dart
  shared/
    ui/
      atoms/                    # app_network_image.dart
      molecules/                # info_row.dart, empty_view.dart, error_view.dart
      organisms/                # breed_card.dart
      adaptive.dart             # helper de plataforma (no es un widget del sistema de diseño)
      network_image_factory.dart# typedef + factory + provider del ImageProvider
    utils/                      # duraciones, formateadores
```

Reglas de la estructura:

- **`data/`** expone siempre una interfaz abstracta (`I*Repository`) y una implementación concreta (`Remote*Repository`). Cambiar de origen de datos = nueva implementación + una línea en el provider (`02-model-and-network.md`).
- **`application/`** contiene notifiers y providers derivados. Nunca importa `presentation/`.
- **`presentation/`** es la única capa que conoce widgets y `BuildContext`. Nunca importa `data/` directamente: sólo lee providers de `application/` y de `data/` (el provider del repositorio).
- **`core/models/`** es para el modelo compartido. Con un solo modelo (`Breed`) vive ahí y no dentro de `features/breeds/domain/`: no se crea una capa `domain/` para un archivo.
- **Splash es presentation-only**: no tiene `data/` ni `application/`, no lee datos, sólo espera y navega.
- **`core/navigation/`** es lo único que conoce rutas: los paths tipados y sus helpers en `app_routes.dart`, y la tabla de rutas en `app_router.dart` (`03-navigation-ui.md`). Ninguna pantalla arma un path a mano más allá de pedir el helper de `AppRoutes`.
- **`core/network/`** separa cuatro responsabilidades: el header (`api_headers.dart`), el mapeo de errores (`error_mapper.dart`), las tres llamadas y el parseo de headers de paginación (`breeds_api.dart`, PR-17) y la instancia del cliente (`http_client_provider.dart`). Ninguno de los cuatro conoce Riverpod salvo el provider. El reloj para la caché vive en `core/time/clock.dart` (PR-17).

### Atomic Design, sólo dentro de `lib/shared/ui/`

La estructura global es **feature-first**; el vocabulario atómico describe el sistema de diseño, no la app (`plans/stack.md` ADR-11). Los widgets específicos de una feature se quedan dentro de su feature con nombres de dominio.

- **`atoms/`** — una pieza de propósito único, sin estado de app y sin componer otras piezas del sistema. Ejemplo: `app_network_image.dart`.
- **`molecules/`** — compone átomos en una unidad con significado propio. Ejemplos: `info_row.dart` (etiqueta + valor), `empty_view.dart`, `error_view.dart` (texto + acción).
- **`organisms/`** — compone moléculas y es el único nivel que **puede** leer providers. Ejemplo: `breed_card.dart`. En este proyecto ninguno lo hace: la tarjeta y las vistas reciben datos y callbacks por constructor, así que no hay dos formas de testear el mismo widget.

**El criterio, en una línea:** un átomo es un widget de propósito único sin estado de app; una molécula compone átomos; un organismo compone moléculas y es el único nivel que puede leer providers.

## Dirección de dependencias entre features

Regla dura: **un feature puede importar de otro feature sólo su `application/` o su `data/` (interfaz y providers). Nunca su `presentation/`.** `core/` y `shared/` los puede importar cualquiera; `core/` y `shared/` no importan `features/`.

```text
feature/breeds   → owns IBreedsRepository, BreedsNotifier, BreedsState y BreedDetail
                 → imports: core/models, core/network, core/exceptions,
                            core/constants, core/theme, core/navigation, shared/ui
feature/splash   → presentation only, no data, no application
                 → imports: core/navigation, core/theme, core/constants
                 → navega con context.go(AppRoutes.breeds); no lee providers de datos
core/*           → no importa features/* ni shared/*
shared/*         → no importa features/*
```

- **Dos excepciones, declaradas:** `core/navigation/app_router.dart` importa las tres pantallas porque es el archivo que las construye, y `core/network/breeds_api.dart` importa `features/breeds/data/breeds_page.dart` porque `BreedsPage` es la forma que devuelve toda lectura paginada y los headers se parsean en un solo lugar. Ningún otro archivo de `core/` importa `features/`; una tercera excepción necesita la misma decisión explícita.
- Los widgets de `shared/ui/{atoms,molecules,organisms}` no leen providers: reciben datos y callbacks. Sólo los `*_screen.dart` y el nivel `organisms/` conocerían Riverpod, y en este proyecto ningún organismo lo hace. Eso mantiene `shared/ui/` reutilizable y testeable sin `ProviderScope`.
