# Michi Wiki · michi_wiki

App móvil Flutter (**iOS y Android**) para explorar razas de gatos con TheCatAPI. Es la prueba técnica para Pragma: consume la API con `x-api-key`, respeta el mockup de cuatro vistas, usa los componentes nativos de cada plataforma y vive en un repositorio público.

Tres pantallas: **splash**, **landing** (listado + búsqueda) y **detalle**. UI en español; los datos de raza llegan en inglés y se muestran tal cual.

## Qué hace la app

- **Listado paginado de a 25** contra `GET /v1/breeds`, con **carga automática al acercarse al final**: la página siguiente se pide cuando la fila que se está construyendo deja tres ítems o menos por delante, una sola vez por página.
- **Búsqueda en el servidor** con `GET /v1/breeds/search?q=`: coincidencia parcial sobre el nombre, sin distinguir mayúsculas, con debounce de 600 ms y un request por consulta estabilizada. No hay filtrado en memoria.
- **Detalle por `id`** (`GET /v1/breeds/{id}`): la pantalla pinta la raza que el listado ya trajo y la confirma con el endpoint, así que abrir una tarjeta no parpadea. Si el request falla, se queda con el registro que ya tenía; sólo un `404` sin datos previos muestra «Raza no encontrada».
- **Caché en memoria de 1 hora** para las páginas del listado y para el detalle, con reloj inyectable. No cachea búsquedas ni errores, y el gesto de refresco la vacía.
- **Un dato ausente no se dibuja.** Ni fila, ni celda, ni etiqueta, ni un guion de relleno: el bloque simplemente no existe. En la grilla la tarjeta conserva el alto de su fila de pie para que la cuadrícula no se descuadre.
- **Grilla de 1, 2 o 3 columnas** según el ancho lógico, con **piso de 2 columnas en landscape**.
- **Esqueletos** con la altura de una tarjeta real mientras carga la primera página y mientras llega la siguiente, en lugar de un spinner de pantalla completa.
- **Fotos:** una raza sin `image` muestra el placeholder del sistema de diseño con la ilustración del gato; una foto que existe y falla al descargar muestra el logo del splash a plena opacidad. Son dos estados distintos y se distinguen.
- Barra, campo de búsqueda, indicador de carga, refresco y diálogo de error se dibujan con **Cupertino en iOS y Material en Android**; en iOS la transición de página es la nativa, así que el gesto de volver desde el borde funciona.
- Splash con el nombre y la ilustración animados (~1,2 s), respetando la preferencia de movimiento reducido.
- **Modo ahorro de energía**: la app pregunta por un `MethodChannel` si el sistema lo tiene activo y, mientras lo esté, no precalienta la foto siguiente.
- **`429`**: el reintento queda deshabilitado con una cuenta regresiva de 60 segundos. Nada reintenta solo.

## Cómo correrla

### Requisitos

- macOS con Xcode y simulador iOS, y/o Android Studio con SDK y emulador.
- FVM instalado: `dart pub global activate fvm`.
- Una API key gratuita de TheCatAPI (`https://thecatapi.com`). El plan free alcanza: 10 requests por minuto.

### Pasos

```bash
# 1. SDK del proyecto (pin exacto 3.50.2 en .fvmrc)
fvm install
fvm flutter pub get

# 2. La key, sólo en el build (BYOK)
cp .env.example .env          # y completar THECATAPIKEY en ese archivo local

# 3. Análisis y suite
fvm flutter analyze
fvm flutter test

# 4. Correr en un simulador iOS y en un emulador Android
fvm flutter devices
fvm flutter run --dart-define-from-file=.env -d <id>

# 5. Build de release
fvm flutter build apk --dart-define-from-file=.env
fvm flutter build ios --dart-define-from-file=.env
```

**Codegen.** El proyecto usa `freezed` y `riverpod_generator`. Los `*.g.dart` y `*.freezed.dart` están versionados, así que un clon limpio compila sin un paso extra; cuando se toca un modelo `@freezed` o un provider `@riverpod` hay que regenerarlos y commitearlos:

```bash
fvm dart run build_runner build
```

Todos los comandos van con el prefijo `fvm`: un `flutter` sin prefijo usa el SDK global de la máquina, que puede no ser el del proyecto.

Sin `--dart-define-from-file=.env` la app **compila y arranca**, pero no autentica: `EnvKeys.ensureConfigured()` corta en `main()` con `EnvConfigException` antes de la primera request. Un clon limpio, sin `.env`, se comporta igual.

## Tests y cobertura

```bash
fvm flutter test                                   # 353 casos
fvm flutter test --coverage                        # escribe coverage/lcov.info
fvm dart run cover check --min-coverage 80 --exclude-generated
fvm dart run tool/coverage_scope_check.dart
genhtml --output-directory coverage/html coverage/lcov.info   # reporte navegable
```

| Ámbito | Mínimo | Última medición |
| --- | --- | --- |
| Global (`lib/`) | 80 % de líneas | 98.14 % |
| `lib/core/` | 90 % | 98.11 % |
| `lib/features/breeds/{data,application}/` | 90 % | 97.66 % |

`cover check` no acepta mínimos por directorio, y por eso el 90 % por ámbito vive en `tool/coverage_scope_check.dart`: lee el mismo `lcov.info`, agrupa por prefijo, salta los archivos generados y sale con código ≠ 0 si algún ámbito queda corto. Los umbrales no se bajan para que un cambio pase.

La suite no abre red ni necesita dispositivo: los repositorios se sustituyen por dobles escritos a mano, el cliente HTTP por el `MockClient` de `package:http/testing.dart` y las imágenes por un `MemoryImage` de 1×1. Qué se prueba, qué se decidió no probar y por qué está en `plans/test_coverage.md`.

## Arquitectura

Feature-first con capas dentro de cada feature; lo transversal en `lib/core/`.

```text
lib/
├── main.dart                  # EnvKeys.ensureConfigured() + ProviderScope
├── app.dart                   # MaterialApp.router: router + tema
├── core/
│   ├── constants/             # base URL, textos de UI, duraciones, key
│   ├── exceptions/            # AppException sellada y sus tres subtipos
│   ├── models/                # Breed (@freezed, fromJson a mano)
│   ├── navigation/            # app_routes, app_router, app_router_provider
│   ├── network/               # breeds_api, api_headers, error_mapper, http_client_provider
│   ├── platform/              # power_save_service (MethodChannel)
│   ├── theme/                 # app_colors, app_typography, app_spacing, app_theme
│   └── time/                  # clock (reloj inyectable de la caché)
├── features/
│   ├── breeds/
│   │   ├── data/              # i_breeds_repository, remote, cached, breeds_page, provider
│   │   ├── application/       # breeds_notifier, breeds_state, búsqueda, detalle, cooldown
│   │   └── presentation/      # landing_screen, breed_detail_screen, widgets/
│   └── splash/presentation/
└── shared/ui/                 # atoms, molecules, organisms, adaptive.dart, factory de imágenes
```

Dirección de dependencias: `presentation → application → data → core`, nunca al revés. `data/` no importa widgets; `core/` no importa features, con **dos excepciones declaradas**: `app_router.dart` (construye las pantallas) y `breeds_api.dart` (devuelve `BreedsPage`).

Dos piezas concentran lo que se toca seguido:

- **Rutas:** `app_router.dart` es la única tabla (`/`, `/breeds`, `/breeds/:id`), `app_routes.dart` los paths tipados, `app_router_provider.dart` el `GoRouter` que consume `MaterialApp.router`. Agregar un destino toca esos dos archivos y ninguna pantalla.
- **Tokens:** `app_colors.dart` es el único archivo con literales de color; `app_typography.dart` y `app_spacing.dart` guardan la escala y el espaciado. Un test guardián falla si aparece un `Color(0x` fuera de `app_colors.dart`.

Detalle en `plans/architecture/`.

## Decisiones, con su razón

| Decisión | Por qué |
| --- | --- |
| `flutter_riverpod ^3.5.0` + `riverpod_generator` + `freezed` | Listado, búsqueda y detalle comparten una máquina de estados que muta con `copyWith` y crece con páginas: el codegen elimina la ceremonia por provider y por modelo. La migración fue pieza por pieza, y los dos estilos conviven mientras dure una reversión |
| `fromJson` escrito a mano, **sin** `json_serializable` | El decode tolerante es la pieza que evita que un registro raro se lleve los 107. Se quiere leer en el archivo, no en un generado |
| `go_router ^18.1.5` | Es la decisión "ancha" del stack: migrar de `push` dispersos a una tabla de rutas toca cada pantalla y cada test de navegación. Se paga una vez, arriba |
| `http ^1.6.0`, no `dio` | Tres lecturas sobre una base URL y sin refresh de token: no hacen falta interceptores. El header vive en un archivo y el mapeo de errores en otro |
| Búsqueda **en el servidor** | El endpoint devuelve registros completos y pagina; filtrar en memoria sobre una página mostraría resultados incompletos sobre 107 razas paginadas de a 25 |
| Caché de 1 h en memoria, como decorador | Volver de una búsqueda o reabrir un detalle no debe gastar requests del límite de 10 por minuto. Un decorador sobre `IBreedsRepository` mantiene la caché fuera del estado y con reloj inyectable para poder probar el borde del TTL |
| Sin `flutter_dotenv` | La key entra por `--dart-define-from-file` en el build: no se empaqueta como asset, no hace falta que el archivo exista para compilar y no arrastra el defecto de assets con punto inicial |
| Sin pantalla de configuración ni `flutter_secure_storage` | El mockup fija las pantallas y el alcance no incluye persistir una key en el dispositivo. Se configura en el build y el README es el único camino de setup |
| Sin base de datos local | No hay favoritos, historial ni modo offline en el alcance; la caché de 1 h cubre el uso |

## Los huecos de la API

Documentación oficial: `https://developers.thecatapi.com/`. Lo que sigue está medido sobre el payload real de 107 razas; el detalle y los comandos están en `plans/api_reference.md`.

1. **41 de 107 razas no traen foto.** La clave `image` no viene (no viene `null`: no está). La tarjeta reserva la caja y dibuja el placeholder con la ilustración del gato; una foto que falla al descargar muestra el logo del splash. Nunca hay un hueco.
2. **`intelligence` y `adaptability` no existen en el plan free** (0 de 107). Pertenecen al «full breed schema» de los planes pagos. El modelo los declara `int?` para activarse solos el día que lleguen, y mientras no lleguen **la fila no se dibuja** — no se inventan ni se derivan de `temperament`.
3. **Hay registros corruptos.** En `Caracat` la `description` termina con la cola numérica de las columnas que le siguen en el payload, y su `weight`/`height` traen frases corridas de lugar. La app recorta esa cola de la descripción y muestra el resto; `weight` y `height` **no los modela**, así que esos valores corridos nunca llegan a pantalla. No se intenta reparar nada más: el resto del registro se muestra tal cual.
4. **`life_span` es texto libre**: `"14-17"`, y siete razas traen un valor suelto como `"1"`. Se muestra crudo, sin parsear a número ni a rango. `origin` es `null` en 7 de 107, y entonces esa fila no se dibuja.

## Rate limit: 10 requests por minuto

Es el límite del plan free. Toda la capa de datos está leída contra ese número:

- **Una request por página**, con 25 razas por página (cinco páginas para 107 razas).
- **Un request por búsqueda estabilizada**, con debounce de 600 ms y la consulta recortada a 30 caracteres (el máximo que acepta el endpoint).
- **Caché de 1 hora** para páginas y detalle, sin cachear búsquedas ni errores.
- **Cero polling, cero reintento automático.** Un fallo llega a la pantalla con su mensaje y el reintento es una acción del usuario.
- **`429`**: se abre un cooldown de 60 segundos compartido por la lista, la paginación, la búsqueda y el detalle; el contador sólo habilita el botón, nunca dispara la request.
- El refresco por gesto se ignora si ya hay una request en vuelo y vacía la caché antes de volver a leer la página 0.

## Paleta

Ginger tabby sobre crema, decidida por producto: acento **`#9B4A1C`** sobre fondo **`#FFF4E6`**. Los contrastes se midieron con la fórmula de luminancia relativa de WCAG y quedaron por encima del mínimo:

- `#9B4A1C` sobre `#FFF4E6` ≈ **5.7:1** y blanco sobre `#9B4A1C` ≈ **6.2:1**, los dos por encima del 4.5:1 que exige un par texto/superficie.
- El verde de ojo propuesto (`#6AA84F`) medía 2.64:1 sobre crema, así que se oscureció dentro del mismo tono a `#30601D` (6.86:1) para que pueda llevar texto.
- El único valor exento es el color de un control deshabilitado, que WCAG exceptúa por estado.

Toda la paleta vive en `lib/core/theme/app_colors.dart` y ningún widget escribe un color: cambiar el tema es editar un archivo y correr el guard de tokens. La tabla completa está en `plans/design_system.md` §2.

## Seguridad

- **La key no está en el repositorio.** Vive en un `.env` local ignorado por git, entra en la compilación con `--dart-define-from-file=.env` y existe en una sola línea de código (`String.fromEnvironment('THECATAPIKEY')`). `.env.example` documenta el nombre de la variable, nunca el valor.
- **La key no se registra.** La app no loguea la key, ni la URL completa, ni payloads: viaja por constructor hasta el cliente HTTP y sólo se usa para armar el header `x-api-key`.
- **Sólo HTTPS.** La base URL es `https://api.thecatapi.com/v1`; no hay endpoints en claro ni configuración por entorno.
- **Errores sin datos.** Un fallo se convierte en un `AppException` tipado en un único punto y la UI elige dónde mostrarlo según lo que quede en pantalla. Un fallo de búsqueda o de la primera carga toma la pantalla con su mensaje y `Reintentar`, conserva el texto escrito y repite esa misma consulta. Una página siguiente que no llega deja las tarjetas y muestra un aviso que no bloquea la lectura. Un refresco del detalle que falla conserva la raza que ya vino de la lista y avisa con `Reintentar`, deshabilitado mientras dura el cooldown del `429`. El cuerpo de la respuesta no se muestra ni se persiste.
- **Honestidad sobre el alcance.** Cualquier credencial embebida en un cliente móvil se puede extraer del binario. La solución real es un proxy propio que guarde la key del lado del servidor, y eso queda fuera de esta prueba; lo que sí se evita es commitearla, imprimirla o empaquetarla como asset.

## Observabilidad

No hay telemetría remota ni servicio de logs: cada fallo es un valor. La cadena es `error_mapper` (status y errores de transporte a `AppException` sellada) → repositorio → estado de Riverpod → pantalla, que elige el mensaje por tipo de error (`403` de configuración, red, servidor, parseo) y decide si el fallo es un diálogo con `Reintentar` o un aviso sobre los datos que siguen en pantalla. La app no escribe `print` ni registra la key, la URL ni el payload, y el `429` se hace visible con su cuenta regresiva en lugar de esconderse. Por eso el proyecto no tiene un paquete de logging: agregar uno con envío a un backend es una decisión nueva, anotada como sugerencia en `plans/plan/04-pr-15-21.md`.

## Repositorio y publicación

Repositorio: **https://github.com/danielsneira/michi-wiki**

El repo se entrega como proyecto Flutter completo en la raíz (`pubspec.yaml`, `analysis_options.yaml`, `.fvmrc`) con `android/` e `ios/` incluidos. No se publica en App Store ni en Google Play: el canal de entrega es el repositorio y la URL se envía como resultado del ejercicio.

## Documentación

- `AGENTS.md` — reglas de trabajo del repositorio (stack, capas, idioma, testing).
- `plans/` — índice de PR y cobertura de requisitos (`plans/plan/`), arquitectura (`plans/architecture/`), contrato medido de la API (`api_reference.md`), sistema de diseño, alcance, stack con sus ADR, plan de cobertura y cola de trabajo (`pendientes.md`).
