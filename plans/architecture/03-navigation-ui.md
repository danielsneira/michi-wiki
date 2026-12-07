# 03 · Navegación y UI

`go_router` para la navegación, widgets adaptativos por plataforma, tokens de tema en tres archivos y un layout que depende del ancho, no del dispositivo. El idioma de la documentación y del código se decide al final, porque aplica a todo el repo.

## Navegación con `go_router`

La navegación es una **tabla de rutas por path**, declarada en un solo archivo: cada pantalla tiene un path y un builder, y `MaterialApp.router` entrega esa tabla con `routerConfig`. Los paths son `/`, `/breeds` y `/breeds/:id`.

| Path | Pantalla | Helper de `AppRoutes` | Cómo se llega |
|---|---|---|---|
| `/` | `SplashScreen` | `AppRoutes.splash` | `initialLocation` del router |
| `/breeds` | `LandingScreen` | `AppRoutes.breeds` | desde el splash: `context.go(AppRoutes.breeds)` |
| `/breeds/:id` | `BreedDetailScreen` | `AppRoutes.breedDetail(id)` | al abrir una tarjeta: `context.push(...)` |

Tres archivos, cada uno con una responsabilidad:

| Archivo | Responsabilidad |
|---|---|
| `lib/core/navigation/app_routes.dart` | Paths tipados (constantes) y **un helper por destino**. Nadie escribe un path con strings sueltos |
| `lib/core/navigation/app_router.dart` | El `GoRouter` con `routes:`: la única tabla que mapea path → pantalla |
| `lib/core/navigation/app_router_provider.dart` | `Provider<GoRouter>`: el router se inyecta, se puede overridear en tests y no se reconstruye por rebuild |

```dart
// lib/core/navigation/app_routes.dart
/// Paths tipados: la ÚNICA fuente de verdad de las rutas.
abstract final class AppRoutes {
  static const String splash = '/';
  static const String breeds = '/breeds';

  /// Un helper por destino. Los ids del payload son slugs ASCII.
  static String breedDetail(String id) => '/breeds/${Uri.encodeComponent(id)}';
}
```

```dart
// lib/core/navigation/app_router.dart
GoRouter buildAppRouter() => GoRouter(
      initialLocation: AppRoutes.splash,
      routes: [
        GoRoute(
          path: AppRoutes.splash,
          builder: (context, state) => const SplashScreen(),
        ),
        GoRoute(
          path: AppRoutes.breeds,
          builder: (context, state) => const LandingScreen(),
          routes: [
            GoRoute(
              path: ':id', // /breeds/:id
              builder: (context, state) =>
                  BreedDetailScreen(breedId: state.pathParameters['id']!),
            ),
          ],
        ),
      ],
    );
```

```dart
// lib/core/navigation/app_router_provider.dart
final appRouterProvider = Provider<GoRouter>((ref) => buildAppRouter());
```

```dart
// lib/app.dart
import 'package:material_ui/material_ui.dart';

class MichiWikiApp extends ConsumerWidget {
  const MichiWikiApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp.router(
        title: AppStrings.appTitle,
        routerConfig: ref.watch(appRouterProvider),
        theme: AppTheme.light,
      );
}
```

**Propiedad de diseño, explícita:** agregar un destino toca **sólo `app_routes.dart` y `app_router.dart`**. Ninguna pantalla conoce un path, ninguna arma una ruta a mano y ninguna se entera de que existe una tabla: pide `context.go(AppRoutes.breeds)` o `context.push(AppRoutes.breedDetail(id))` y ya. Por eso no hay rutas nombradas, ni un `switch` de navegación repartido, ni builders de página en las pantallas.

- `context.go` **reemplaza** la ubicación actual (splash → landing: no se vuelve al splash con back). `context.push` **apila** (landing → detalle: el back vuelve a la lista). `context.pop()` vuelve. Sólo hay paths: el router traduce un path a una pantalla y el argumento tipado llega como **path parameter** (`:id`), nunca como un `Object?` reconstruido.
- **El back funciona en las dos plataformas**: go_router mantiene el stack de páginas, así que en Android el botón del sistema vuelve y en iOS el gesto de swipe-back y el botón del `CupertinoNavigationBar` también, porque cada destino es una página real del stack. No se dibuja ningún botón de volver a mano.

### Splash → landing

`SplashScreen` espera un delay fijo y corto (**1,2 s**) y redirige con `go`, para que el back no vuelva al splash:

```dart
@override
void initState() {
  super.initState();
  _timer = Timer(AppDurations.splash, () {
    if (!mounted) return;          // cancela el efecto si la pantalla ya no está
    context.go(AppRoutes.breeds);
  });
}

@override
void dispose() {
  _timer?.cancel();               // el timer se cancela siempre al desmontar
  super.dispose();
}
```

- El delay es una constante (`AppDurations.splash` en `shared/utils/`), no un número suelto.
- La navegación es **cancelable**: `_timer.cancel()` en `dispose` más el chequeo de `mounted`. Un splash que navega después de que la pantalla murió es un crash.
- No se espera ninguna carga de datos en el splash: la carga la hace `BreedsNotifier` cuando `LandingScreen` lo escucha.

### Detalle por `id`: semilla de la lista + `GET /v1/breeds/{id}` (PR-18 y PR-20)

`BreedDetailScreen` recibe **sólo el `id`**, que el builder del router saca de `state.pathParameters['id']` y pasa por constructor. Desde PR-18 lee `breedDetailProvider(breedId)`, que **siembra con lo que ya está en la lista** y refresca contra el endpoint:

```dart
@riverpod
Future<Breed> breedDetail(Ref ref, String id) async {
  final seeded = ref.watch(breedsNotifierProvider).valueOrNull?.items
      .where((b) => b.id == id).firstOrNull;
  try {
    return await ref.watch(breedsRepositoryProvider).getById(id);
  } on AppException {
    if (seeded != null) return seeded; // el request falló: se conserva lo de la lista
    rethrow;
  }
}
```

- Con semilla, la pantalla **pinta al instante** y el request la confirma: no hay spinner a pantalla completa ni salto de layout.
- Si el request falla y hay semilla, **no** hay `error_view`: se sigue mostrando la raza que ya se tenía, que es lo que el usuario pidió al tocar la tarjeta.
- Sin semilla (deep link a `/breeds/:id` en frío), el estado es carga y después dato o error con reintento; un `404` muestra `notFoundMessage` (`Raza no encontrada`) con acción de volver.
- El `getById` lo cachea `CachedBreedsRepository` (1 h, PR-17): entrar, salir y volver a entrar dentro de la hora no genera tráfico.

**Lo que sigue sin existir:** una segunda ruta de error, rutas nombradas ni navegación armada con strings sueltos. Todo destino se pide con un helper de `AppRoutes`, y la única tabla que los mapea es `app_router.dart`. ~~Sin segundo fetch~~ → **superado por FR-12**.

### Estados de la landing: carga, datos, vacío y error

La pantalla escucha el **estado paginado** (`AsyncValue<BreedsState>`, PR-18) y resuelve los casos con `AsyncValue.when(data:, loading:, error:)`; dentro de `AsyncData` decide entre lista y vacío:

| Momento | Estado | Qué muestra la UI |
|---|---|---|
| Arranque | `AsyncLoading` (sin valor previo) | Esqueletos de tarjeta con la altura real (PR-19) |
| Respuesta con datos | `AsyncData(state)` con `items.isNotEmpty` | Listado de `breed_card`; al acercarse al final se pide la página siguiente |
| Página siguiente en vuelo | `isLoadingMore == true` | La lista intacta + esqueletos en el footer |
| Respuesta vacía (búsqueda sin coincidencias) | `AsyncData(state)` con `items.isEmpty` y query no vacía | `empty_view.dart` con el texto de búsqueda — estado de datos, **no** de error |
| Error de la primera página | `AsyncError(AppException)` | `error_view.dart` con mensaje por tipo y botón reintentar |
| Error de una página siguiente | `AsyncData` con `error != null` | La lista sigue en pantalla; el `429` activa su cooldown y no borra nada |
| Reintento | vuelve a `AsyncLoading` | Esqueletos |

> **Regla:** vacío y error son estados distintos. Una búsqueda sin resultados es `AsyncData([])`; sólo un fallo del repositorio es `AsyncError`. Nunca se convierte "no encontrado" en excepción.

## Widgets adaptativos (requisito de "componentes nativos")

El enunciado pide componentes nativos por plataforma. **No se construye un `AdaptiveScaffold` genérico ni una capa de widgets paralela**: eso deriva en un tercer look que no es ni Material ni Cupertino. La regla es más chica y más explícita:

- La decisión de plataforma se toma **en el widget que dibuja**, no en un tema global ni en un flag de configuración.
- Cada pieza adaptativa tiene **dos ramas concretas**: la de Material y la de Cupertino. Nada de "un widget que se parece a los dos".
- La duplicación se evita con **un único helper** en `shared/ui/adaptive.dart`, que expone el chequeo de plataforma y los pares de widgets repetidos. Ningún otro archivo de `shared/` hace chequeos de plataforma.

```dart
// lib/shared/ui/adaptive.dart
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

bool isCupertino(BuildContext context) =>
    Theme.of(context).platform == TargetPlatform.iOS;
```

Las dos ramas importan de los paquetes del split de la 3.47: la Material de `package:material_ui/material_ui.dart` y la Cupertino de `package:cupertino_ui/cupertino_ui.dart`. Los dos son **dependencias directas** de `pubspec.yaml` (`^1.1.0` y `^1.1.7`), no transitivas importadas de refilón: `cupertino_ui` llega como transitiva de `material_ui`, así que usarlo sin declararlo viola `depend_on_referenced_packages`. `package:flutter/material.dart` y `package:flutter/cupertino.dart` no se importan en ningún archivo del repo (deprecados desde `v3.47.0`; el detalle está en `01-bootstrap.md`).

`Theme.of(context).platform` es la vía preferida dentro de widgets (respeta overrides de tema en tests); `Platform.isIOS` se usa sólo fuera del árbol de widgets, por ejemplo en factories de `core/`. Esto último es seguro porque **no hay build web**: si algún día se agrega web, hay que reemplazar `dart:io` por `defaultTargetPlatform`.

| Pieza | Material (Android) | Cupertino (iOS) | Dónde |
|---|---|---|---|
| Barra de navegación + botón volver | `AppBar` con back automático de `Scaffold` | `CupertinoNavigationBar` + `CupertinoNavigationBarBackButton` | helper `adaptive.dart` |
| Campo de búsqueda | `SearchBar` (o `TextField` con `InputDecoration`) | `CupertinoSearchTextField` | `landing_screen.dart` vía helper |
| Pull to refresh | `RefreshIndicator` | `CupertinoSliverRefreshControl` | `landing_screen.dart` |
| Indicador de carga | `CircularProgressIndicator` | `CupertinoActivityIndicator` | helper `adaptive.dart` |
| Diálogo / alerta de error | `AlertDialog` (o `SnackBar` de error) | `CupertinoAlertDialog` | `error_view.dart` |
| Transición entre páginas | transición de Material | `CupertinoPageTransitionsBuilder` en el `PageTransitionsTheme` | `core/theme/app_theme.dart` |

Notas:

- El **back button** en iOS lo aporta la propia página Cupertino del stack; no se dibuja un `IconButton` a mano.
- Pull to refresh sólo se implementa si `LandingScreen` puede refrescar: desde PR-18 el gesto llama a `refresh()` del notifier, que **limpia la caché de 1 h** y vuelve a la página 0 — con `ref.invalidate` solo, la caché de PR-17 haría que el gesto no cambiara nada durante una hora. Ambas ramas llaman a la misma acción; ninguna habla con `http`.
- `cached_network_image` es multiplataforma y no requiere rama: lo que se adapta es su `placeholder`/`errorWidget` dentro de `app_network_image.dart`. El `ImageProvider` **no se construye adentro**: sale de `networkImageFactoryProvider`, que los tests overridean con un `MemoryImage` de un PNG 1×1 (cero red, cero platform channels), y se pide con `memCacheWidth` = ancho lógico × `devicePixelRatio` con tope 1080, porque el CDN no acepta parámetros de tamaño y una foto real pesa 1.87 MB / 3114×2609.
- Los textos de diálogos y botones salen de `core/constants/`, no de los widgets, para no duplicar copy entre las dos ramas.

## Tema y tokens: baratos de cambiar

El tema se define con **exactamente tres archivos de tokens** en `lib/core/theme/` y un cuarto que los consume. Cada token tiene nombre semántico; ningún widget escribe un valor crudo.

| Archivo | Contenido |
|---|---|
| `app_colors.dart` | Paleta: fondo, superficie, texto primario/secundario, acento, error. **Único archivo del repo con `Color(0x...)`** |
| `app_typography.dart` | Escala tipográfica (display, title, body, label) y la familia de `google_fonts`. **Una línea** define la familia |
| `app_spacing.dart` | Radios, paddings base, alturas de tarjeta y las constantes de breakpoint |
| `app_theme.dart` | `ThemeData` de Material (de `package:material_ui/material_ui.dart`) y `CupertinoThemeData` (de `package:cupertino_ui/cupertino_ui.dart`) armados con esos tokens, con los `ThemeExtension` registrados en `extensions:` |

Las dos garantías que hacen la paleta y la tipografía **baratas de cambiar**, y que se pueden verificar:

1. **Cambiar la paleta es editar un solo archivo.** Cero literales de color fuera de `app_colors.dart`: ni en pantallas, ni en widgets de `shared/ui/`, ni en el tema. La paleta se edita ahí y se propaga por los `ThemeExtension`.
2. **Cambiar la familia tipográfica es una línea** en `app_typography.dart`: la que arma el `TextTheme`; toda la escala cae con ella porque ningún widget nombra una `fontFamily`.

Los tokens se exponen a los widgets **por `ThemeExtension`**, para que respeten overrides de tema (tests, plataforma) sin dejar de tener un único origen:

```dart
// lib/core/theme/app_colors.dart
/// Los ÚNICOS literales de color del repo.
abstract final class AppColors {
  static const Color surface = Color(0xFFFFFFFF);
  static const Color onSurface = Color(0xFF1C1B1F);
  static const Color primary = Color(0xFF6B4E31);
  static const Color error = Color(0xFFB3261E);
}

/// Publica la paleta como ThemeExtension: `AppTheme.light` la registra en
/// `extensions:` y los widgets leen de acá.
@immutable
class AppColorsExtension extends ThemeExtension<AppColorsExtension> {
  const AppColorsExtension({
    this.surface = AppColors.surface,
    this.onSurface = AppColors.onSurface,
    this.primary = AppColors.primary,
    this.error = AppColors.error,
  });

  static const AppColorsExtension light = AppColorsExtension();

  final Color surface, onSurface, primary, error;

  // copyWith y lerp son el boilerplate estándar de ThemeExtension —un campo
  // por token— para que un override de tema interpole sin salir de la paleta.
}
```

`AppSpacingExtension` y `AppTypographyExtension` son del mismo molde: `ThemeExtension` que publica los `double` de `app_spacing.dart` y el `TextTheme` de `app_typography.dart`. La paleta, el espaciado y la escala se leen por nombre —`AppColors.surface`, `AppTypography.titleLarge`— o, cuando el widget debe respetar un override, desde `Theme.of(context).extension<AppColorsExtension>()!` alimentado por los mismos tokens. Nunca un valor literal.

### Guard de tokens (committed)

La regla "cero colores fuera de `app_colors.dart`" no queda como convención: la verifica un test que escanea `lib/` y falla si encuentra un `Color(0x` fuera del archivo de tokens. Es la forma barata de que la garantía de arriba siga siendo verdad seis meses después.

```dart
// test/theme/app_colors_guard_test.dart
test('la paleta vive sólo en app_colors.dart', () {
  const tokensFile = 'lib/core/theme/app_colors.dart';
  final offenders = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart') && f.path != tokensFile)
      .where((f) => f.readAsStringSync().contains('Color(0x'))
      .map((f) => f.path);
  expect(offenders, isEmpty, reason: 'un color literal fuera de $tokensFile');
});
```

Reglas del tema:

- **Un solo lugar de verdad para color y tamaño**: un widget toma el color del token o del `ThemeExtension`, nunca de un literal. Cero `Color(0x...)` en `features/`. Los radios de borde, paddings base y alturas de tarjeta son constantes nombradas de `app_spacing.dart`, no números mágicos repetidos entre `breed_card.dart` e `info_row.dart`.
- Ningún valor de tema depende de la plataforma: la adaptación es de **widgets**, no de colores. Los mismos tokens alimentan las dos ramas (Material y Cupertino), por eso las ramas Cupertino no se ven de otra app.
- Modo oscuro: no se implementa. Queda un único `theme` claro; agregar oscuro es un `darkTheme` construido a partir de los mismos tokens y una segunda `ThemeExtension`, no una paleta paralela.

### Breakpoints y layout adaptativo (FR-9)

El ancho lógico del viewport es la única entrada del layout adaptativo; la plataforma sigue decidiendo los widgets y no cambia el número de columnas. Las constantes viven junto a los tokens de espaciado (`app_spacing.dart`), no repartidas por las pantallas:

| Constante | Valor | Qué cambia |
|---|---|---|
| `breakpointCompactMax` | `600` lógicos | Por debajo: `compact` → **1** columna en el listado (**2 en landscape**, PR-19) |
| `breakpointMediumMax` | `1024` lógicos | Entre 600 y 1024: `medium` → **2** columnas |
| — | >1024 | `expanded` → **3** columnas |
| `detailPhotoMax` / `detailPhotoMaxLandscape` | `360` / `280` lógicos | Tope del alto de la foto del detalle |
| `detailInfoMin` | `200` lógicos | Mínimo garantizado para la zona informativa scrollable |

Reglas:

- El listado se arma con `LayoutBuilder` + `GridView`: un solo widget para los tres anchos, sin pantallas por dispositivo y sin `MediaQuery.size` disperso por los widgets.
- **Landscape sube el piso a 2 columnas (PR-19):** `columns = max(columnsForWidth(width), orientation == Orientation.landscape ? 2 : 1)`. Un teléfono apaisado de 568 lógicos (compact) pasa de 1 a 2 columnas; uno de 852 (medium) ya estaba en 2 y no cambia; las tablets no se ven afectadas.
- La foto del detalle mide `min(50 % de la altura disponible, 360)` y, en `Orientation.landscape`, `min(40 %, 280)`. **Nunca un 50 % fijo**: en un teléfono apaisado la mitad del alto se come la información.
- La zona scrollable conserva al menos `detailInfoMin`: si el viewport es tan bajo que la fórmula no lo deja, se recorta la foto primero.
- Con `MediaQuery.textScaler` alto las filas crecen en alto y la foto no: el scroll sigue llegando a `Tiempo de vida`.

## Convenciones de idioma

La documentación se escribe en español; el código se escribe en inglés. Es una regla fija del proyecto, no una preferencia, y las excepciones son sólo las que se nombran abajo.

- **Español, sólo dos cosas.** La prosa de los `.md` de `plans/` y del README de entrega, y el **copy de UI** que fija el mockup (`Nombre Raza`, `Inteligencia`, `Demasiadas solicitudes. Probá de nuevo en {n} s.`).
- **Inglés, todo el resto.** Identificadores, nombres de archivo y de carpeta, comentarios y doc comments, nombres y descripciones de tests (`test('...')`, `group('...')`, `reason:`), mensajes de commit. Una tabla de casos escrita en español no se traduce al pasar a código: el nombre del test va en inglés.
- **El copy de UI vive en un solo archivo**, `lib/core/constants/app_strings.dart`, como constantes nombradas (`intelligenceLabel`, `emptySearchMessage(String query)`, `rateLimitMessage(int seconds)`). Un dato ausente no tiene constante de relleno: no se dibuja (PR-20). **Nunca un literal visible dentro de un widget**: un `Text('Inteligencia')` escrito en la pantalla está mal aunque funcione. Por eso el español es el del copy que escribimos, y los datos de raza —`name`, `description`, `temperament`— llegan en inglés y se muestran verbatim, en las dos plataformas y en todos los estados.

| Artefacto | Idioma |
|---|---|
| Prosa de `plans/*.md` y del README de entrega | Español |
| Copy de UI (`app_strings.dart`: labels y mensajes visibles) | Español, como constante nombrada |
| Identificadores, comentarios, nombres de archivo, nombres y `reason:` de tests, mensajes de commit | Inglés |
| Datos de raza de la API (`name`, `description`, `temperament`) | Inglés, verbatim: no se traducen |
