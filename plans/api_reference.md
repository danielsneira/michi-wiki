# API Reference — TheCatAPI (verificado)

> Este documento no resume la documentación de TheCatAPI: registra lo que **medimos** contra el endpoint real. Las mediciones se hicieron en **tres rondas**: la primera, del **2026-12-05** (la fecha sale de los headers `date` de las respuestas), con la key pública del enunciado; la segunda, con una **key independiente, de otra cuenta**, y **las dos keys dieron resultados idénticos**; la tercera, del **2026-12-07**, que es la que fija §6 ter, §6 quater y §6 quinquies —paginación, búsqueda y detalle por `id`— y repite el payload completo. Las dos cuentas son de **plan free**, y eso es exactamente lo que mide §7a: el gate es el **plan de la cuenta**, no la existencia de una credencial. §9 deja escrito qué cambia si la cuenta sube de plan. La segunda ronda sólo re-midió lo que §3 y §7a citan como confirmado en las dos: status, total de razas, `intelligence`/`adaptability` y el conjunto de claves. La tercera volvió a dar **107** razas, el **mismo conjunto de 18 claves** de nivel superior y **66/107 con `image`**. Los números que se midieron una sola vez (7/107 con `origin` nulo, el formato de `life_span` y el `403` sin key) quedan como se midieron ahí. Cada número de acá es **observado en el payload**, no leído de la doc: cuando la doc y la medición difieren, gana la medición y la diferencia se anota. El payload completo de 107 razas quedó guardado en `/tmp/michi-api/breeds.json` y es el fixture canónico de los tests.
>
> La key nunca se escribe en este archivo ni en ningún otro: donde hace falta se usa el placeholder `<la key>`. En el repo vive sólo en el `.env` local, bajo la variable `THECATAPIKEY`, fuera del control de versiones, y entra en la compilación con `--dart-define-from-file=.env`.
>
> **Estado de este documento después de PR-15.** **Paginación** (§6 ter), **búsqueda** (§6 quater) y **detalle por `id`** (§6 quinquies) están **medidos el 2026-12-07**, con el comando y la salida recortada al lado de cada afirmación; las filas de §6 se reescribieron con esa medición. Lo que sólo está en la documentación del proveedor se marca **«documentado, no medido»** (§6 bis). La contradicción que tenía este documento —`page=1` → `[]`, y la conclusión de que el cliente no paginaba— está resuelta: **`page` es cero-based**, la segunda página existe, y la fila vieja **no se reprodujo** (§6 ter, última subsección).

---

## 1. Cómo se autentica

TheCatAPI acepta la credencial por dos vías, y las dos funcionan:

| Forma | Ejemplo | Resultado medido |
|---|---|---|
| Header | `x-api-key: <la key>` | `200`, payload completo |
| Query param | `?api_key=<la key>` | `200`, **byte-idéntico** al anterior |

**Usamos el header.** La credencial sale de `THECATAPIKEY`, que `--dart-define-from-file=.env` inyecta en la compilación: existe en una sola copia (`String.fromEnvironment('THECATAPIKEY')` en `env_keys.dart`) y llega a `BreedsApi` por constructor, que es el único punto que setea `x-api-key`. El query param obligaría a construir la URL con la key adentro, y eso la mete en logs, en `etag` de caché y en cualquier `toString()` de un request.

Sin credencial la API **no** responde `401`: responde **`403`**.

```http
HTTP/2 403
{"statusCode":403,"timestamp":"…","path":"/v1/breeds?limit=1",
 "message":"Authentication required. Please provide a valid API key.","error":"Forbidden"}
```

Ese `403` es la razón por la que el mapeo de §5 no puede tratar la falta de key como "sesión expirada": la app no tiene login ni sesión, así que un `403` es siempre un problema de configuración (key ausente o inválida), no un flujo de usuario.

**Plan free: 10 requests por minuto** (documentado en `https://docs.thecatapi.com/docs/authorization`). No es un número medido — es el límite declarado. Desde PR-17 la app hace **varias** llamadas (una por página, una por búsqueda estabilizada, una por detalle), así que el diseño las raciona con caché de 1 h, debounce de 500–1000 ms y una request por página (§6).

---

## 2. Endpoints que usamos

| Endpoint | Forma de la respuesta | Status observados | ¿Lo usamos? |
|---|---|---|---|
| `GET /v1/breeds` | **array** JSON de **107** objetos en total; con `limit`/`page` devuelve el bloque pedido (`limit=5&page=0` → 5 objetos) | `200`; `400` con `limit` fuera de `1..1000`; `403` sin key | **Sí**, paginado desde PR-17: `limit=25&page=N`, con `N` desde `0` (§6 ter) |
| `GET /v1/breeds/search` | array JSON con los **mismos objetos completos** que `/breeds` (18 claves, `image` cuando la raza la tiene); default **10** ítems; **sin headers `pagination-*` observados** | `200`; `400` con `q` vacío o de más de 30 caracteres, y con `limit` > 100 | **Sí desde PR-17**: es la búsqueda de la app (FR-11), §6 quater |
| `GET /v1/breeds/{id}` | **objeto suelto**, no array (`abys` → un objeto con las mismas 18 claves, `image` incluida) | `200`; `404` `"Breed not found"` | **Sí desde PR-17**: el detalle arranca con la lista y se refresca con esta llamada (FR-12), §6 quinquies |
| cualquier otro path | objeto de error | `404` `"Cannot GET /v1/…"` | No |

Consecuencias que fija el contrato:

- `GET /v1/breeds/{id}` devuelve un **objeto**, no un array de un elemento. Cualquier código que espere lista sobre ese endpoint está mal. ~~No lo consumimos: el detalle resuelve la raza desde la lista ya cargada, así que no hay `fetchBreedById`.~~ **Superado por PR-17/PR-20:** el detalle pide el objeto por `id` y pinta primero lo que trajo la lista (FR-12). El parseo del objeto suelto es responsabilidad de `BreedsApi.fetchById`.
- La búsqueda es un endpoint aparte, no un parámetro de `/breeds`: `GET /v1/breeds/search?q=`. Los parámetros y límites están medidos en §6 quater; los que sólo figuran en la documentación del proveedor están en §6 bis.
- **Los cuerpos de error comparten forma** en `400`, `403` y `404`: objeto con `error`, `message` (**string o array de strings**), `path`, `statusCode` y `timestamp`. Un `message` como lista es lo normal en los `400` de validación de query params.
- Un `404` con body `{"message":"Breed not found"}` y un `404` con `{"message":"Cannot GET /v1/…"}` son distinguibles sólo por el `message`; para la app son el mismo caso (`ServerException(404)`). Con el detalle por `id` el primero sí puede ocurrir, y la UI lo trata como «raza no encontrada».

---

## 3. Esquema real de `Breed` (107 razas medidas)

Payload de `GET /v1/breeds` medido el 2026-12-05: **107 razas**, 107 `id` únicos, 18 claves distintas en total. La columna "Nulo/ausente" distingue las dos cosas, porque la API las usa distinto: `null` es una clave presente con valor nulo; **ausente** es una clave que no está en el objeto.

| Campo | Tipo JSON | Nulo/ausente (de 107) † | ¿Lo modelamos? | Por qué |
|---|---|---|---|---|
| `id` | `String` | 0 ausente, 0 null | **Sí** → `String` | Identificador de la raza; es el `:id` de `/breeds/:id` (`AppRoutes.breedDetail(id)`), el path parameter con el que se abre el detalle |
| `name` | `String` | 0 ausente, 0 null | **Sí** → `String` | Encabezado de tarjeta y de detalle; también es lo que filtra la búsqueda |
| `description` | `String` | 0 ausente, 0 null | **Sí** → `String` | Texto largo del detalle (78–188 caracteres medidos) |
| `temperament` | `String` | 0 ausente, 0 null | **Sí** → `String` | Lista de temperamentos separada por comas; se muestra como viene |
| `origin` | `String` | 0 ausente, **7 null** | **Sí** → `String?` | País de origen. Nullable de verdad: un `String` requerido con `?? ''` convertiría "no sé el país" en "país vacío" |
| `life_span` | `String` | 0 ausente, 0 null | **Sí** → `String` | Texto libre: `"14-17"` (100/107) y sin separador en 7/107 (`"1"` ×4, `"5"` ×2, `"4"` ×1). Se muestra crudo (§7c) |
| `intelligence` | **no existe con estas cuentas** | **ausente en 107/107** | **Sí** → `int?` | Cero ocurrencias de la clave en el payload. **No falta por la key: falta por el plan.** El full breed schema lo habilita el **plan de la cuenta**, no la credencial (§7a) |
| `adaptability` | **no existe con estas cuentas** | **ausente en 107/107** | **Sí** → `int?` | Ídem: 0 ocurrencias, por la misma razón. Se declara `int?` para que una cuenta de plan pago no requiera tocar el modelo ni migrar nada (§9) |
| `image` | `Object` | **ausente en 41/107**, 0 null | **Sí** (anidado) | Cuando no hay foto, la clave **no está**: no llega `null`, no llega `{}`. Un `map['image']['url']` lanza; `map['image']?['url']` es seguro |
| `image.url` | `String` | 0 null cuando `image` viene | **Sí** → `imageUrl: String?` | `https://cdn2.thecatapi.com/images/{id}.jpg`; es la URL que consume `cached_network_image` |
| `image.width` | `int` | 0 null cuando `image` viene | **Sí** → `imageWidth: int?` | 3114 en la foto medida; permite reservar la proporción antes de descargar |
| `image.height` | `int` | 0 null cuando `image` viene | **Sí** → `imageHeight: int?` | 2609 en la foto medida; mismo uso |
| `image.id` | `String` | 0 null cuando `image` viene | No | Redundante: ya está dentro de `image.url`. Modelarlo agrega un campo que nadie lee |
| `reference_image_id` | `String` | **null en las mismas 41** que no traen `image` | **No** | Verificado: `reference_image_id == null` **siempre** que `image` falta (0 discrepancias). No es un fallback: cuando falta la foto faltan las dos cosas |
| `bred_for` | `null` | **null en 107/107** | **No** | No aporta un solo valor con esta key: modelarlo sería un campo muerto en todo el payload |
| `perfect_for` | `null` | **null en 107/107** | **No** | Ídem |
| `weight` | `Object` de strings | 0 null | **No** | `{"imperial":"8-12","metric":"3.6-5.4"}`: dos strings con rango. Fuera del modelo y de la UI; quien lo necesite sabe que es un objeto, no un número |
| `height` | `Object` de strings | 0 null | **No** | `{"imperial":"10-12","metric":"25-30"}`, mismo caso que `weight` |
| `breed_group` | `String` | 0 ausente, **7 null** | **No** | Disponible y poblado en 100/107 (`"Short-haired"`), pero no hay lugar en el diseño de la tarjeta ni del detalle. Fuera del modelo |
| `country_code` | `String` | 0 ausente, **7 null** | **No** | `"EG"`; `origin` ya cubre el dato que la UI muestra |
| `country_codes` | `String` | 0 ausente, **7 null** | **No** | **Es un `String`, no un array** (`"EG"`), a pesar del plural. Trampa de nombre |
| `history` | `String` | 0 ausente, **7 null** | **No** | Texto largo sin lugar en el diseño actual |
| `alt_names` | `String` | **ausente en 52/107** | **No** | `"Aby"`: alias, no entra en la búsqueda ni en la ficha |
| `species_id` | `String` | 0 ausente, 0 null | **No** | `"1"` en las 107: es un número serializado como string y no discrimina nada |

> **†** La columna "Nulo/ausente" se confirmó **idéntica en las dos rondas** en lo que la segunda re-midió: el **mismo conjunto de 18 claves** de nivel superior y **ausencia total** de `intelligence` y `adaptability` (ausentes en 107/107 con las dos keys). Las dos cuentas son de plan free, y por eso las dos dan lo mismo: **el gate es el plan, no la key** (§7a). Los conteos de `image` (41/107) y `origin` (7 null) se midieron sólo en la primera ronda y no se re-midieron; ver §8.

> **Regla del modelo:** el modelo de dominio tiene **11 campos** (§4). Todo lo de la columna "No" queda listado acá con su tipo real para que, si alguna pantalla futura lo pide, se sepa qué hay y cómo viene; agregarlo al modelo es una decisión nueva, no un "ya estaba".

---

## 4. Contrato de `BreedsApi` y `Breed.fromJson`

Reglas de decodificación, en orden de importancia:

1. **El endpoint devuelve un array en la raíz.** `BreedsApi` hace un `GET` con `package:http`, decodifica con `jsonDecode(response.body)` y mapea cada elemento. Si el body no decodifica o un elemento no es un `Map`, es `ParseException` (nunca un `TypeError` que escape de `core/network/`).
2. **`image` se lee como `Map?`, no como `Map<String, dynamic>`.** La clave está **ausente** en 41/107; el acceso encadenado `json['image']?['url']` es el único seguro. Un `json['image']['url']` lanza `NoSuchMethodError` en el 38% de las razas.
3. **`lifeSpan` se lee como `String?` con fallback `''`.** Viene `"14-17"` o `"1"`. No se parsea a número, no se parte por `-`, no se valida (§7c).
4. **`origin` se lee como `String?` y queda nullable.** Null en 7/107; no cae a `''`.
5. **Los cuatro numéricos se leen como `(json['x'] as num?)?.toInt()`.** `intelligence`, `adaptability`, `imageWidth` e `imageHeight` aceptan `int`, `double` (`5.0`), `String` numérico o `null`/ausente, y ninguno lanza. Con esta key `intelligence` y `adaptability` están ausentes en 107/107, así que el resultado normal es `null`; pero un `as int?` se rompe el día que la API mande `5.0` y, como la lista se decodifica entera, **un solo registro que lance mata los 107**. Los textos se leen con `json['x']?.toString()` por la misma razón.
6. **`toJson` emite las mismas claves** que lee `fromJson` (`image_*` anidados bajo `image`), para que el round-trip de test sea real.

```dart
// lib/core/models/breed.dart
factory Breed.fromJson(Map<String, dynamic> json) {
  final image = json['image'] as Map?; // ausente en 41/107; nunca null
  return Breed(
    id: json['id']?.toString() ?? '',
    name: json['name']?.toString() ?? '',
    description: json['description']?.toString() ?? '',
    temperament: json['temperament']?.toString() ?? '',
    origin: json['origin']?.toString(),                    // null en 7/107
    lifeSpan: json['life_span']?.toString() ?? '',         // "14-17", "1": texto crudo
    intelligence: (json['intelligence'] as num?)?.toInt(),  // int, double o ausente
    adaptability: (json['adaptability'] as num?)?.toInt(),
    imageUrl: image?['url']?.toString(),
    imageWidth: (image?['width'] as num?)?.toInt(),
    imageHeight: (image?['height'] as num?)?.toInt(),
  );
}
```

> **Invariante de decodificación:** `Breed.fromJson` sobrevive a `int`, `double`, `String` numérico y `null` en **cada campo opcional**. Nunca `as int?` sobre un numérico: un `5.0` lanza, y un solo registro que lance deja la lista de 107 sin mostrar.

> **Invariante:** `Breed.fromJson` **no puede lanzar con ningún registro de los 107 reales**. El test lo prueba con el payload completo (`test/fixtures/breeds.json`), no con un objeto inventado: recorre las 107 y verifica que ninguna lanza y que `id`, `name`, `description` y `temperament` salen no vacíos en todas. La tolerancia es para `null` y claves ausentes; un **tipo** cambiado (`name: 42`) sí lanza, y traducirlo a `ParseException` es responsabilidad de `BreedsApi`, no del modelo.

---

## 5. Códigos de estado y mapeo a `AppException`

El mapeo vive en **un solo lugar**: `lib/core/network/error_mapper.dart` (`mapStatus` y `mapTransportError`). Ni el repositorio, ni el notifier, ni la UI ven un `http.ClientException`, un `SocketException` ni un código HTTP.

| Situación real | Status | `AppException` | Mensaje de UI |
|---|---|---|---|
| Respuesta correcta del endpoint | `200` | — | — |
| Falta la key o es inválida | **`403`** | `ServerException(403)` con `message: 'auth'` | Texto de autenticación (`errorAuthMessage`). **Nunca se trata como `401`** |
| `id` o path inexistente | `404` | `ServerException(404)` | Texto genérico de servidor |
| Demasiadas requests (límite de 10/min) | `429` | `ServerException(429)` | Mensaje propio `Demasiadas solicitudes. Probá de nuevo en {n} s.`, con reintento deshabilitado y contador (§6) |
| Cualquier otro status `>= 400` (incluidos los `5xx`) | `4xx` / `5xx` | `ServerException(statusCode)` | Texto genérico de servidor |
| `TimeoutException` del `.timeout(...)` de la llamada | — | `NetworkException` | Texto de red |
| `SocketException` o `http.ClientException` (sin red, DNS, conexión cortada) | — | `NetworkException` | Texto de red |
| Body que no decodifica (`jsonDecode` lanza `FormatException`) | — | `ParseException` | Texto genérico de datos |
| Forma inesperada del payload (no es un array, o un elemento no es un objeto) | — | `ParseException` | Texto genérico de datos |

`http` no tiene tipos de error propios que enumerar: los fallos de transporte llegan como `SocketException` (de `dart:io`), `http.ClientException` (el que lanza el paquete) o `TimeoutException` (de `dart:async`), y los tres se mapean a `NetworkException` en `mapTransportError`.

Decisiones de esta tabla:

- **El set de excepciones no crece.** `AppException` sigue siendo `sealed` con tres subtipos (`NetworkException`, `ServerException`, `ParseException`). `429` llega como `ServerException(429)`: un cuarto subtipo obligaría a una rama nueva en cada `switch` exhaustivo sin cambiar el mensaje que ve el usuario. El tratamiento distinto del `429` (mensaje propio, cooldown de 60 s) vive en la UI, no en la jerarquía de excepciones (§6).
- **`403` no es `401`.** No existe flujo de sesión en la app: un `403` significa key ausente o inválida, y se comunica como problema de configuración. Tratarlo como `401` sugeriría un login que no existe.
- **`403` sí lleva mensaje distinto.** `ServerException` acepta un `message` opcional (`'auth'`) que la UI usa como clave de texto; la UI sigue sin mirar `statusCode`. Es la única excepción con mensaje propio, y por eso vale documentarlo acá.

---

## 6. Límites, caché y paginación

Todo lo de esta sección está **medido el 2026-12-07** contra la API viva, salvo la fila del rate limit, que es documentado. Los comandos completos están en §8; acá cada valor va con la salida recortada que lo prueba.

| Ítem | Valor medido | Qué implica en el código |
|---|---|---|
| Rate limit del plan free | **10 requests/minuto** (documentado, **no medido**: en las tres tandas —unas 25 requests con 65 s de espera entre ellas— no apareció ningún `429`) | Caché de 1 h (PR-17), debounce de 500–1000 ms en la búsqueda (PR-18), un request por página al scrollear (PR-19) |
| Base de `page` | **cero-based**: `limit=5&page=0` → `[abys, aege, abob, acur, amer]`; `limit=5&page=1` → `[asho, awir, aphr, amau, asia]` (§6 ter) | El primer request sale con `page: 0`. Recorrer el catálogo son 5 páginas de 25 (25·4 + 7) |
| `pagination-count` | `107` en toda respuesta de `/breeds`, incluso con `page=107` | Es el `totalCount` de `BreedsPage` y la fuente de `hasMore` en la lista: `items.length < totalCount` |
| `pagination-page` | Repite el `page` **enviado**, sin normalizar: `0` con `page=0`, `1` con `page=1`, `107` con `page=107`, y `0` cuando no se envía | Confirma la base cero. No se usa para calcular `hasMore` |
| `pagination-limit` | Repite el `limit` **efectivo**: `5`, `1`, y `1000` cuando no se envía (default del servidor) | Se parsea; el valor que usa la app es el que pide, no el que reporta |
| `cache-control` | `public, max-age=600, s-maxage=3600` en `/breeds` | 10 minutos de caché de borde. **La caché de 1 h en memoria es una decisión de la app, no una consecuencia de este header** |
| `access-control-expose-headers` | `Pagination-Count, Pagination-Page, Pagination-Limit` (medido 2026-12-05) | Se parsean en **un solo lugar** (`BreedsApi`) para construir `BreedsPage` |
| `limit` como query param | `1..1000` en `/breeds`, `1..100` en `/breeds/search` (§6 ter, §6 quater) | `breedsPageSize = 25`; la búsqueda sale con el default de 10 o con un `limit` explícito |
| `attach_image` | **No está documentado** como parámetro de breeds | No se envía. Las fotos se resuelven por `image.url` |

Consecuencias que fija el contrato:

- **Una `page` más allá del final no es un error:** `limit=1&page=107` → `200` con `[]` y los headers de siempre (`pagination-count: 107`, `pagination-page: 107`). El final se detecta por el conteo o por el cuerpo vacío, nunca por un status.
- **El final de la lista se detecta con `pagination-count`**, no con una constante de 107: el header viene en cada respuesta de `/breeds`.
- **`limit` fuera de rango sí es un error, no un clamp:** `400` con el mensaje de validación (§6 ter).
- **La app pagina**: `limit=25` con `page` incremental desde `0`, scroll infinito y acumulación de páginas en `BreedsState`. Pedir el catálogo entero con `limit=1000` gasta una request por la totalidad y deja sin margen la búsqueda y el detalle dentro de las 10 por minuto.
- **El servidor ya cachea 10 minutos.** La caché en memoria de 1 h existe para que volver de una búsqueda a la lista no gaste un request; por eso es un decorador con TTL propio (PR-17) y no una apuesta al `cache-control`.

## 6 bis · Lo que dice la documentación de TheCatAPI, contra lo medido

Los valores de la columna «documentado» salen de `https://docs.thecatapi.com` y **no** de una medición propia; los de la columna «medido» salen de §6 ter, §6 quater y §6 quinquies. Esta tabla existe para que se vea de un vistazo qué confirmó la medición del 2026-12-07 y qué no.

| Parámetro | Endpoint | Documentado | Medido 2026-12-07 | Veredicto |
|---|---|---|---|---|
| `page` | `/breeds`, `/breeds/search` | `>= 0`, cero-based, default `0` | Bloques consecutivos, y `pagination-page` repitiendo el valor enviado | **Confirmado**: cero-based |
| `limit` | `/breeds` | `1..1000`, default `1000` | `limit=1` aceptado; `0` y `1001` → `400` con «must not be greater than 1000»; default reportado `1000` | **Confirmado** |
| `limit` | `/breeds/search` | `1..100`, default `10` | Default `10`; `limit=101` → `400` | **Confirmado** |
| `q` | `/breeds/search` | `1..30` caracteres; coincidencia **parcial** sobre el nombre | `?q=` → `400`; 31 caracteres → `400`; `q=eng` encuentra `beng`, `sere` y `suph`; `BENG` devuelve lo mismo que `beng` | **Confirmado**, y además **ignora mayúsculas** |
| `order` | `/breeds/search` | `ASC`/`DESC`/`RANDOM` | `order=desc` y `order=random` devolvieron **los mismos `id`** que el default | **Sin efecto observable en plan free** |
| `breed_groups` / `exclude_breed_groups` | `/breeds/search` | filtros por grupo de raza | `q=a&breed_groups=Rex` → `3` ítems: `[germ, lape, skoo]` | `breed_groups` **existe y filtra**; `exclude_breed_groups` **documentado, no medido** |
| headers | `/breeds` y `/breeds/search` | `pagination-count`, `pagination-page`, `pagination-limit` | Presentes en `/breeds`; **no observados** en `/breeds/search` (tampoco se capturó `cache-control` ahí) | **Parcial**: confirmado en `/breeds`, no observado en la búsqueda |

Dos cosas que la documentación **no** dice y la medición sí:

- **`q` ausente devuelve `200` con 10 razas**, no un error; sólo `?q=` vacío da `400`. Es la razón de una regla de cliente: **la app nunca llama a `/breeds/search` sin `q`**; una caja de búsqueda vacía vuelve a la lista paginada de `/breeds`.
- **`q=zzzz` es `200` con `[]`**: el estado vacío de la búsqueda es un 200 sin ítems, no un error, y la UI lo pinta como «no se encontraron razas».

**Qué cambia para el código con esto confirmado:** `page` arranca en `0` (no en `1`), el catálogo completo son 5 páginas de 25, la búsqueda pagina con la misma semántica que `/breeds`, y `order` no se adopta.

## 6 ter · Paginación de `/v1/breeds` (medido)

### `page` es cero-based y los bloques son consecutivos

```bash
curl -sS -D /tmp/h0 -H "x-api-key: <la key>" 'https://api.thecatapi.com/v1/breeds?limit=5&page=0' -o /tmp/p0.json
curl -sS -D /tmp/h1 -H "x-api-key: <la key>" 'https://api.thecatapi.com/v1/breeds?limit=5&page=1' -o /tmp/p1.json
python3 -c 'import json;print([r["id"] for r in json.load(open("/tmp/p0.json"))])'
python3 -c 'import json;print([r["id"] for r in json.load(open("/tmp/p1.json"))])'
grep -i 'pagination-' /tmp/h0 /tmp/h1
```

- `page=0` → `['abys','aege','abob','acur','amer']`, con `pagination-page: 0`, `pagination-limit: 5`, `pagination-count: 107`.
- `page=1` → `['asho','awir','aphr','amau','asia']`, con `pagination-page: 1`, `pagination-limit: 5`.
- Son bloques distintos y consecutivos: **la segunda página existe**.

### El final de la lista es `200` con `[]`, no un error

```bash
curl -sS -D /tmp/h107 -H "x-api-key: <la key>" 'https://api.thecatapi.com/v1/breeds?limit=1&page=107' -o /tmp/p107.json
cat /tmp/p107.json; grep -i 'pagination-' /tmp/h107
```

→ `200` con body `[]`; `pagination-count: 107`, `pagination-page: 107`, `pagination-limit: 1`. Los headers de conteo siguen llegando, así que el cliente puede distinguir «se acabó» de «el servidor no contestó» sin mirar el status.

Dentro del rango, una página de un solo ítem devuelve ese ítem: `limit=1&page=20` → `[bure]` y `limit=1&page=22` → `[burm]`. El registro de `page=22` **no trae `image`** y sí el resto de las claves: la ausencia de foto no depende de la paginación (§7b).

### `limit` fuera de rango: `400` con mensaje, no clamp

```bash
curl -sS -w '\n%{http_code}\n' -H "x-api-key: <la key>" 'https://api.thecatapi.com/v1/breeds?limit=0'
curl -sS -w '\n%{http_code}\n' -H "x-api-key: <la key>" 'https://api.thecatapi.com/v1/breeds?limit=1001'
```

→ `400` `{"statusCode":400,"message":["limit must not be less than 1"],"error":"Bad Request"}` y `400` `{"statusCode":400,"message":["limit must not be greater than 1000"],"error":"Bad Request"}`. El `message` llega como **array** de strings. El cliente no manda valores fuera de rango: una constante mal escrita se ve como excepción, no como lista vacía silenciosa.

### Defaults del servidor

```bash
curl -sS -D /tmp/hdef -H "x-api-key: <la key>" 'https://api.thecatapi.com/v1/breeds' -o /tmp/def.json
curl -sS -D /tmp/h1n -H "x-api-key: <la key>" 'https://api.thecatapi.com/v1/breeds?limit=1' -o /tmp/p1n.json
```

- Sin parámetros → `107` objetos, `pagination-page: 0`, `pagination-limit: 1000` (el default del servidor), `pagination-count: 107`.
- `?limit=1` sin `page` → `[abys]`, `pagination-page: 0`, `pagination-limit: 1`: **`page` ausente equivale a `page=0`**.

### La fila vieja de este documento: no reproducida, y borrada

La versión anterior de §6 afirmaba que `page=1` devolvía `[]`. **Esa fila no se reprodujo** el 2026-12-07 en ninguna de sus formas: `?limit=5&page=1` devuelve el segundo bloque de cinco y `?limit=1&page=1` devuelve el segundo registro. No se puede reconstruir qué la produjo, y por eso se **borra** en vez de anotarla al lado (regla del PR-15); queda sólo este registro de que era falsa, para que nadie la re-derive de memoria. Lo que sí es cierto: `page` es cero-based y una página más allá del final es `200` con `[]`.

## 6 quater · Búsqueda: `GET /v1/breeds/search` (medido)

### Cada resultado es un registro completo

El conjunto de claves es **el mismo de 18** que en `/breeds` (`alt_names` opcional) y la raza trae su `image` cuando la tiene: **3 de 4** en `q=ab` y **2 de 2** en `q=a&limit=2`.

```bash
curl -sS -H "x-api-key: <la key>" 'https://api.thecatapi.com/v1/breeds/search?q=ab' -o /tmp/sab.json
python3 -c 'import json;rs=json.load(open("/tmp/sab.json"));print([r["id"] for r in rs]);print(sum("image" in r for r in rs), len(rs));print(sorted({k for r in rs for k in r}))'
```

→ `['abys','amau','sinp','soma']`, `3 4` y las mismas 18 claves de nivel superior.

**Consecuencia para la UI:** un resultado de búsqueda puede pintar la tarjeta y **sembrar el detalle** sin request extra. El detalle por `id` sigue existiendo para refrescar y por la decisión L1.4, no porque al resultado le falte un dato.

### `q`: `1..30` caracteres, parcial y case-insensitive

```bash
curl -sS -H "x-api-key: <la key>" 'https://api.thecatapi.com/v1/breeds/search?q=beng'
curl -sS -H "x-api-key: <la key>" 'https://api.thecatapi.com/v1/breeds/search?q=BENG'
curl -sS -H "x-api-key: <la key>" 'https://api.thecatapi.com/v1/breeds/search?q=eng'
curl -sS -w '\n%{http_code}\n' -H "x-api-key: <la key>" 'https://api.thecatapi.com/v1/breeds/search?q='
curl -sS -w '\n%{http_code}\n' -H "x-api-key: <la key>" "https://api.thecatapi.com/v1/breeds/search?q=$(printf 'a%.0s' {1..31})"
curl -sS -w '\n%{http_code}\n' -H "x-api-key: <la key>" 'https://api.thecatapi.com/v1/breeds/search?q=zzzz'
```

- `q=beng` → `['beng']`; `q=BENG` → `['beng']`: **ignora mayúsculas**.
- `q=eng` → `['beng','sere','suph']`: es **substring**, no prefijo (`sere` es Serengeti, que contiene `eng` en el medio).
- `?q=` → `400` `{"statusCode":400,"message":["q must be longer than or equal to 1 characters"],"error":"Bad Request"}`.
- `q` de 31 caracteres → `400` con `["q must be shorter than or equal to 30 characters"]`.
- `q=zzzz` → `200` con `[]`.

### `q` ausente: `200` con 10 razas (la trampa)

```bash
curl -sS -H "x-api-key: <la key>" 'https://api.thecatapi.com/v1/breeds/search'
```

→ `200` con `['abys','aege','abob','acur','amer','asho','awir','aphr','amau','asia']`, es decir **10 ítems**, el default de `limit`.

Es una respuesta exitosa a una petición que la app nunca debe hacer: sin `q` no hay búsqueda y esas 10 razas no son un resultado. **Regla de cliente: `/breeds/search` se llama sólo con `q` no vacío**, y eso incluye no llamarlo durante el debounce de una query que todavía está vacía.

### Pagina, con la misma base cero que `/breeds`

```bash
curl -sS -H "x-api-key: <la key>" 'https://api.thecatapi.com/v1/breeds/search?q=a&limit=2&page=0'
curl -sS -H "x-api-key: <la key>" 'https://api.thecatapi.com/v1/breeds/search?q=a&limit=2&page=1'
```

→ `['abys','aege']` y `['abob','acur']`: **la búsqueda pagina**, con `page` cero-based igual que `/breeds`.

**Pero no se observaron headers `pagination-*` en la búsqueda** (tampoco `cache-control`). No se afirma que no existan: se afirma que la medición no los capturó, así que el cliente **no puede depender de ellos**. Consecuencia: el final de una búsqueda se detecta con **`items.length < limit`**, no con un conteo. Es la degradación que queda escrita para PR-17: en búsqueda `BreedsPage.totalCount` es desconocido y `hasMore` se resuelve por tamaño de página.

### Default y rango de `limit`

- Default **10** (medido en la respuesta sin `q`, que devolvió exactamente 10); `q=ab` sin `limit` devolvió sus 4 coincidencias, menos que el default.
- `limit=101` → `400` `{"statusCode":400,"message":["limit must not be greater than 100"],"error":"Bad Request"}`. El rango es `1..100`, más angosto que el de `/breeds`.

### `order` y `breed_groups`: uno no hace nada, el otro sí filtra

- `order=desc` y `order=random` con `q=a&limit=5` devolvieron **los mismos `id`** que el default (`[abys, aege, abob, acur, amer]`): **`order` no tiene efecto observable con la cuenta free**. No se adopta como requisito ni se envía.
- `q=a&breed_groups=Rex` → `200` con `['germ','lape','skoo']`: **`breed_groups` sí filtra**. Existe con la cuenta free y queda documentado; tampoco se adopta en esta cola.
- `exclude_breed_groups`: **documentado, no medido**. No se usa.

## 6 quinquies · Detalle por `id`: `GET /v1/breeds/{id}` (medido)

```bash
curl -sS -D /tmp/habys -H "x-api-key: <la key>" 'https://api.thecatapi.com/v1/breeds/abys' -o /tmp/abys.json
python3 -c 'import json;d=json.load(open("/tmp/abys.json"));print(type(d).__name__, len(d), sorted(d))'
curl -sS -w '\n%{http_code}\n' -H "x-api-key: <la key>" 'https://api.thecatapi.com/v1/breeds/no-existe-123'
```

- `/breeds/abys` → `200` con un **objeto suelto** (`dict`, no `list`), las **mismas 18 claves** de nivel superior que la lista e `image` incluida: **no** es el full breed schema (§7a, §9).
- `/breeds/no-existe-123` → `404` `{"statusCode":404,"message":"Breed not found","error":"Not Found"}`.

Consecuencias:

- **`fetchById` parsea un objeto, no un array.** Un cuerpo que sea lista es `ParseException`, y el código que espere `List` sobre este endpoint está mal.
- **Un `404` de raza y un `404` de path se distinguen sólo por `message`.** Para la app son el mismo `ServerException(404)` (§5); la UI lo trata como «raza no encontrada» y no reintenta.
- **El detalle no trae más que la lista.** Como el objeto es el mismo, sembrar la pantalla con lo que ya está en memoria y refrescar con esta llamada es una decisión de UX y frescura (L1.4), no una necesidad de datos.

## 6 sexies · `429`: un request por acción del usuario

El límite son **10 requests por minuto**. La respuesta de la app no es reintentar, es no gastar:

- **`429` tiene mensaje propio.** La UI muestra `Demasiadas solicitudes. Probá de nuevo en {n} s.` (`AppStrings.rateLimitMessage`), no el texto genérico de servidor. La excepción sigue siendo `ServerException(429)` (§5): el set no crece.
- **Cooldown de 60 s con contador visible.** La acción `Reintentar` queda **deshabilitada** durante 60 s y el número baja en pantalla; el contador vive en `rateLimitCooldownProvider`, no en la pantalla.
- **Cero reintento automático, cero backoff.** Al llegar a 0 el botón se habilita, pero el request sale sólo si el usuario lo toca: **como máximo un request por acción**.
- **Pull-to-refresh deshabilitado mientras hay un request en vuelo.** Con el provider en `AsyncLoading`, el gesto no dispara otro `ref.invalidate`: dos gestos seguidos no pueden convertirse en dos requests.

---

## 7. Los tres huecos del enunciado (y cómo los cubrimos)

El enunciado pide cosas que el endpoint, con estas cuentas, no entrega. Los tres huecos se resuelven mostrando la verdad, no inventando datos, y cada uno queda documentado en el README de entrega (PR-12).

### (a) `Inteligencia` y `Adaptabilidad`: el gate es el **plan de la cuenta**, no la credencial

**Tener una API key no implica el schema completo.** Lo que habilita `intelligence`, `adaptability` y el resto del full breed schema es el **plan de la cuenta**, no el hecho de estar autenticado. Con una key de plan free, autenticarse correctamente devuelve **200** y las 107 razas, pero **sin** esas claves: la credencial es válida y el schema igual no viene.

La evidencia es de dos cuentas, no de dos pruebas de la misma cuenta: **dos keys independientes, de dos cuentas distintas**, devuelven **0/107** en `intelligence` y **0/107** en `adaptability`, con el **mismo conjunto de 18 claves** de nivel superior en las 107 razas (§3). Dos credenciales distintas, el mismo resultado: lo que las iguala no es la key, es el **plan**. Por eso la fila ausente es el camino esperado de una cuenta free, no un caso raro ni un borde del endpoint para una credencial puntual.

- La evidencia: `grep -o '"intelligence"' breeds.json` → **0** ocurrencias; lo mismo para `adaptability`. No están ausentes en algunas razas: **no existe la clave** en las 107. La segunda ronda, con la key de la otra cuenta, repitió el **0/107** en los dos campos y las mismas 18 claves.
- El motivo: según la documentación (`https://docs.thecatapi.com/docs/examples/breeds`), los puntajes 1–5 y los rasgos booleanos pertenecen al **"full breed schema"**, que se habilita por **plan** (Startup/Enterprise). Ninguna de las dos cuentas medidas es de ese plan, así que el payload no los trae: **una key válida de plan free no los va a traer nunca**, por más que esté bien configurada.
- La decisión: el modelo las declara `int?` porque el contrato del endpoint las admite aunque esta cuenta no las reciba. Si el payload las trae, la fila muestra el valor; si no, **la fila no se dibuja** —ni label, ni relleno—, que es el caso normal de una cuenta free (PR-20). **No se inventan, no se derivan de `temperament`, no se hardcodean por raza.** Y como el corte es el plan, no la credencial, cambiar de plan no requiere ni recompilar: §9.
- Cobertura: **FR-3** (tarjeta del landing, `Inteligencia`) y **FR-5** (detalle, `Inteligencia` y `Adaptabilidad`); **PR-07** (`info_row`), **PR-08** y **PR-09** (la celda sin valor), **PR-20** (vacío oculto) y `test/features/breeds/presentation/` para la regla en las dos pantallas.

### (b) 41 de 107 razas no traen foto

- La evidencia: `image` **ausente** en **41/107** (66 la traen), `image.url` nunca `null` cuando la clave existe, y `reference_image_id` es `null` exactamente en esas mismas 41.
- La consecuencia: `reference_image_id` **no sirve de fallback** — cuando falta la foto faltan las dos cosas. Y un `map['image']['url']` sin null-safety lanza en esas 41.
- La decisión: `imageUrl == null` se renderiza con el **placeholder del design system** (`surface_container_high`, sin shimmer, `pulsating` prohibido), conservando la proporción `3:2` de la tarjeta y la zona fija de la foto en el detalle. Nunca un hueco, nunca un ícono de error, nunca una tarjeta más corta. `imageWidth`/`imageHeight` permiten reservar el espacio antes de descargar.
- Cobertura: **FR-3** (tarjeta) y **FR-5** (detalle); **PR-07** (`app_network_image`), **PR-08** y **PR-09**.

### (c) `life_span` es texto libre, no un rango numérico

- La evidencia: es un `String` en 107/107. 100 traen rango (`"14-17"`, `"10-12"`, hasta 5 caracteres) y **7 no traen separador**: `"1"` ×4, `"5"` ×2, `"4"` ×1. No hay un patrón `min-max` confiable.
- La decisión: se muestra **crudo**, tal como llega. No se parsea a `int`, no se parte en dos, no se corrige el `"1"` a un rango "razonable". Parsear convertiría un dato raro de la API en un crash o en un número inventado.
- Cobertura: **FR-5** (fila `Tiempo de vida` del detalle); **PR-09**; el parseo tolerante se testea en **PR-03** (`breed_test`).

---

## 8. Reproducir la verificación

Los comandos están escritos para devolver exactamente lo que este documento afirma. En todos ellos **`<la key>` es la credencial**: se reemplaza en el shell por `$THECATAPIKEY`, que se carga desde el `.env` local con `set -a; . ./.env; set +a` — **nunca se escribe el literal, nunca se imprime y nunca se copia a un archivo del repo**.

```bash
# 0. Directorio de trabajo y key cargada sólo desde el shell
mkdir -p /tmp/michi-api
set -a; . ./.env; set +a          # exporta THECATAPIKEY; prohibido hacer echo de la variable
# De acá en adelante, <la key> = $THECATAPIKEY: expandida por el shell, nunca escrita.

# 1. Payload completo: 107 razas, headers de paginación y caché
curl -sS -D /tmp/michi-api/breeds-full.http \
  -H "x-api-key: <la key>" \
  'https://api.thecatapi.com/v1/breeds' -o /tmp/michi-api/breeds.json
python3 -c 'import json;print(len(json.load(open("/tmp/michi-api/breeds.json"))))'   # → 107
grep -i 'pagination-\|cache-control' /tmp/michi-api/breeds-full.http
# → pagination-count: 107 · pagination-page: 0 · pagination-limit: 1000 · cache-control: public, max-age=600, s-maxage=3600

# 2. Paginación: page es CERO-BASED y la segunda página existe (la fila vieja era falsa)
curl -sS -D /tmp/michi-api/p0.http -H "x-api-key: <la key>" \
  'https://api.thecatapi.com/v1/breeds?limit=5&page=0' -o /tmp/michi-api/p0.json
curl -sS -D /tmp/michi-api/p1.http -H "x-api-key: <la key>" \
  'https://api.thecatapi.com/v1/breeds?limit=5&page=1' -o /tmp/michi-api/p1.json
python3 -c 'import json;print([r["id"] for r in json.load(open("/tmp/michi-api/p0.json"))])'
# → ['abys','aege','abob','acur','amer']
python3 -c 'import json;print([r["id"] for r in json.load(open("/tmp/michi-api/p1.json"))])'
# → ['asho','awir','aphr','amau','asia']
grep -i 'pagination-' /tmp/michi-api/p0.http /tmp/michi-api/p1.http
# → pagination-page: 0 y pagination-page: 1

# 2b. Más allá del final: 200 con [] y los headers de conteo intactos
curl -sS -D /tmp/michi-api/p107.http -H "x-api-key: <la key>" \
  'https://api.thecatapi.com/v1/breeds?limit=1&page=107' -o /tmp/michi-api/p107.json
cat /tmp/michi-api/p107.json                     # → []
grep -i 'pagination-' /tmp/michi-api/p107.http   # → pagination-page: 107 · pagination-count: 107

# 2c. limit fuera de rango: 400 con mensaje, no clamp
curl -sS -w '\n%{http_code}\n' -H "x-api-key: <la key>" 'https://api.thecatapi.com/v1/breeds?limit=0'
curl -sS -w '\n%{http_code}\n' -H "x-api-key: <la key>" 'https://api.thecatapi.com/v1/breeds?limit=1001'
# → 400 limit must not be less than 1 · 400 limit must not be greater than 1000

# 2d. Defaults: sin params el servidor reporta 1000; limit sin page equivale a page=0
curl -sS -D /tmp/michi-api/def.http -H "x-api-key: <la key>" 'https://api.thecatapi.com/v1/breeds' -o /tmp/michi-api/def.json
curl -sS -D /tmp/michi-api/one.http -H "x-api-key: <la key>" 'https://api.thecatapi.com/v1/breeds?limit=1' -o /tmp/michi-api/one.json
grep -i 'pagination-' /tmp/michi-api/def.http /tmp/michi-api/one.http
# → pagination-page: 0 y pagination-limit: 1000 · pagination-page: 0 y pagination-limit: 1

# 3. Header vs query param: mismo 200 y mismo body
curl -sS -H "x-api-key: <la key>" 'https://api.thecatapi.com/v1/breeds?limit=1' -o /tmp/michi-api/h.json
curl -sS 'https://api.thecatapi.com/v1/breeds?limit=1&api_key=<la key>' -o /tmp/michi-api/q.json
cmp /tmp/michi-api/h.json /tmp/michi-api/q.json && echo 'byte-idénticos'

# 4. Sin key: 403, no 401
curl -sS -o - -w '\n%{http_code}\n' 'https://api.thecatapi.com/v1/breeds?limit=1'

# 5. Búsqueda: resultados completos, q 1..30 parcial e insensitive, default 10, pagina
curl -sS -D /tmp/michi-api/s-ab.http -H "x-api-key: <la key>" \
  'https://api.thecatapi.com/v1/breeds/search?q=ab' -o /tmp/michi-api/s-ab.json
python3 -c 'import json;rs=json.load(open("/tmp/michi-api/s-ab.json"));print([r["id"] for r in rs]);print(sum("image" in r for r in rs), len(rs));print(sorted({k for r in rs for k in r}))'
# → ['abys','amau','sinp','soma'] · 3 4 · las mismas 18 claves de nivel superior
grep -i 'pagination-' /tmp/michi-api/s-ab.http   # → sin coincidencias: no observados en la búsqueda
curl -sS -H "x-api-key: <la key>" 'https://api.thecatapi.com/v1/breeds/search?q=beng'   # → ['beng']
curl -sS -H "x-api-key: <la key>" 'https://api.thecatapi.com/v1/breeds/search?q=BENG'   # → ['beng']
curl -sS -H "x-api-key: <la key>" 'https://api.thecatapi.com/v1/breeds/search?q=eng'    # → ['beng','sere','suph']
curl -sS -H "x-api-key: <la key>" 'https://api.thecatapi.com/v1/breeds/search'         # → 10 razas: q ausente NO es error
curl -sS -w '\n%{http_code}\n' -H "x-api-key: <la key>" 'https://api.thecatapi.com/v1/breeds/search?q='
# → 400 q must be longer than or equal to 1 characters
curl -sS -w '\n%{http_code}\n' -H "x-api-key: <la key>" \
  "https://api.thecatapi.com/v1/breeds/search?q=$(printf 'a%.0s' {1..31})"
# → 400 q must be shorter than or equal to 30 characters
curl -sS -w '\n%{http_code}\n' -H "x-api-key: <la key>" 'https://api.thecatapi.com/v1/breeds/search?q=zzzz'
# → 200 []
curl -sS -H "x-api-key: <la key>" 'https://api.thecatapi.com/v1/breeds/search?q=a&limit=2&page=0'  # → ['abys','aege']
curl -sS -H "x-api-key: <la key>" 'https://api.thecatapi.com/v1/breeds/search?q=a&limit=2&page=1'  # → ['abob','acur']
curl -sS -w '\n%{http_code}\n' -H "x-api-key: <la key>" 'https://api.thecatapi.com/v1/breeds/search?q=a&limit=101'
# → 400 limit must not be greater than 100
curl -sS -H "x-api-key: <la key>" 'https://api.thecatapi.com/v1/breeds/search?q=a&limit=5&order=random'
# → ['abys','aege','abob','acur','amer']: order no cambia nada en plan free
curl -sS -H "x-api-key: <la key>" 'https://api.thecatapi.com/v1/breeds/search?q=a&breed_groups=Rex'
# → ['germ','lape','skoo']: breed_groups filtra

# 6. By-id devuelve un objeto suelto con las mismas 18 claves, no un array
curl -sS -H "x-api-key: <la key>" 'https://api.thecatapi.com/v1/breeds/abys' -o /tmp/michi-api/abys.json
python3 -c 'import json;d=json.load(open("/tmp/michi-api/abys.json"));print(type(d).__name__, sorted(d))'
# → dict y las mismas 18 claves de nivel superior
curl -sS -o - -w '\n%{http_code}\n' -H "x-api-key: <la key>" 'https://api.thecatapi.com/v1/breeds/no-existe-123'
# → 404 {"statusCode":404,"message":"Breed not found","error":"Not Found", ...}

# 7. Las claves que este documento dice que no existen
python3 -c 'import json;rs=json.load(open("/tmp/michi-api/breeds.json"));print(len(rs));print(sum("intelligence" in r for r in rs), sum("adaptability" in r for r in rs))'
# → 107 · 0 0
grep -o '"intelligence"' /tmp/michi-api/breeds.json | wc -l     # → 0
grep -o '"adaptability"' /tmp/michi-api/breeds.json | wc -l     # → 0
grep -o '"image"' /tmp/michi-api/breeds.json | wc -l            # → 66 (41 sin foto)
grep -o '"reference_image_id":null' /tmp/michi-api/breeds.json | wc -l   # → 41

# 8. Costo real de una foto: no se carga a tamaño completo en una lista
curl -sS -o /dev/null -w '%{http_code} %{content_type} %{size_download}\n' \
  'https://cdn2.thecatapi.com/images/KWdLHmOqc.jpg'   # → 200 image/jpeg 1870612

# 9. Segunda ronda (opcional): repetir 1 y 7 con la key de OTRA cuenta en el .env
python3 -c 'import json;rs=json.load(open("/tmp/michi-api/breeds.json"));print(len(rs));print(sorted({k for r in rs for k in r}))'
# → 107 y las mismas 18 claves de nivel superior; 0 para intelligence y adaptability
```

**Presupuesto de la corrida.** Los pasos 1 a 6 son ~25 requests y el plan free permite **10 por minuto**: se corre en **tres tandas** con `sleep 65` entre ellas. En la medición del 2026-12-07 **no apareció ningún `429`** en las tres tandas. Si aparece, la respuesta correcta es esperar y repetir la tanda, nunca subir el ritmo: `429` llega como `ServerException(429)` con su cooldown (§5, §6).

**Segunda ronda (opcional).** Si querés repetir la verificación con una key propia de otra cuenta, cambiá `THECATAPIKEY` en el `.env` local y volvé a correr los pasos 1 y 7: lo esperado es idéntico a lo que afirma este documento —`200`, **107** razas, **0** ocurrencias de `intelligence` y de `adaptability` (**0/107**) y el **mismo conjunto de 18 claves** de nivel superior—. Es lo que convierte el hueco de §7a en el contrato del endpoint para estas cuentas y no en una rareza de una key.

**La foto no se decodifica a tamaño completo.** El CDN **no acepta parámetros de tamaño** en la URL (medido), así que el recorte se hace al decodificar: `AppNetworkImage` pide el `ImageProvider` con `memCacheWidth` = ancho lógico × `devicePixelRatio`, **con tope de 1080 px**, y lo pasa como `maxWidthDiscCacheWidth` del cache en disco. Sin eso, una grilla de tres columnas decodifica tres imágenes de 3114×2609 px y 1.87 MB cada una, que es memoria de bitmap, no de red. El `ImageProvider` sale de una factory inyectada (`networkImageFactoryProvider`), así que los widget tests la overridean con un `MemoryImage` de 1×1 y no abren un socket.

`set -a; . ./.env; set +a` exporta todo lo que hay en el `.env` local, así que `$THECATAPIKEY` queda disponible para `curl` sin quedar escrito en el historial ni en este documento. Es el **mismo archivo** que la app recibe con `--dart-define-from-file=.env`: el shell lo expande para `curl` y Flutter lo lee como archivo de definiciones de compilación, sin que la clave aparezca nunca en texto plano. El `.env` está en `.gitignore`: si falta, `<la key>` no se expande y el request sale sin credencial válida — un `403` (§1), no un crash.

El payload de `/tmp/michi-api/breeds.json` es el que se copia, sin editar, a **`test/fixtures/breeds.json`**: es el archivo que usan `breed_test` y `breeds_api_test` para probar que los 107 registros decodifican sin lanzar (`plans/test_coverage.md` §2a, §2b). Ese fixture **no** ejercita el camino con valor presente, porque el payload real de una cuenta free trae esos campos ausentes en 107/107: para eso está el segundo fixture, `test/fixtures/breeds_full_schema.json` (`plans/test_coverage.md` §2a y §2g).

---

## 9. Si la cuenta sube de plan

Todo lo de §7a se midió con **dos cuentas de plan free**. Si la cuenta que corre la app pasa a un plan que incluye el *full breed schema*, el endpoint cambia de forma **sin cambiar de URL, de header ni de versión de la app**: lo que cambia es el payload. Esta sección deja escrito qué pasa entonces, para que nadie confunda "hoy no viene" con "nunca va a venir".

### Qué cambia en el payload

Aparecen los campos que hoy no existen en ninguna de las 107 razas. Son dos grupos:

| Grupo | Campos | Tipo |
|---|---|---|
| Puntajes 1–5 | `intelligence`, `adaptability`, `affection_level`, `energy_level`, `grooming`, `health_issues`, `shedding_level`, `social_needs`, `stranger_friendly`, `vocalisation`, `child_friendly`, `cat_friendly`, `dog_friendly` | entero 1–5 (tolerar `double` y `String` numérico, §4) |
| Rasgos booleanos | `hypoallergenic`, `hairless`, `natural`, `rex`, `suppressed_tail`, `short_legs`, `indoor`, `lap`, `rare`, entre otros | booleano |

Las **18 claves de nivel superior** que hoy medimos (§3) **no desaparecen**: el full schema **agrega** claves, no reemplaza el objeto. `id`, `name`, `description`, `temperament`, `origin`, `life_span`, `image` y compañía siguen llegando igual, con las mismas rarezas (41/107 sin `image`, 7/107 con `origin` null, `life_span` como texto libre).

> **Nota de honestidad:** el conjunto **exacto** de claves del full schema se lee de la documentación (`https://docs.thecatapi.com/docs/examples/breeds`), no de una medición propia: no tuvimos una cuenta de plan pago para medirlo, ni una request con plan pago en las 11 de §8. Lo que sí está medido es lo de §3 y §7a: **con plan free esas claves no vienen**, con dos keys de dos cuentas.

### Qué hace la app

**Nada. Cero cambios de código y cero migración.**

- `Breed` ya declara `intelligence` y `adaptability` como `int?` (§4). El día que lleguen, `Breed.fromJson` los decodifica sin tocar el modelo: el helper `_toInt` acepta `num` y `String` numérico, y los 107 registros se decodifican igual. No hay un campo nuevo que agregar.
- La UI ya decide **por registro**, no por cuenta: sin valor, **la fila no se dibuja** (ni label, ni relleno) —PR-20—; con `intelligence: 5`, la fila muestra `5`. La regla vale en la tarjeta (FR-3) y en el detalle (FR-5).
- Los **otros once puntajes 1–5 y los booleanos no están en el modelo** (§3, columna "¿Lo modelamos?"): llegan al `Map`, se decodifica lo que el modelo declara y el resto se descarta sin lanzar. Mostrarlos es una decisión nueva de producto, no una consecuencia de subir de plan.
- `toJson` sigue emitiendo las mismas claves que lee `fromJson`: el round-trip de test no cambia.

Es decir: **el mismo binario, sin recompilar**, muestra el valor cuando la cuenta lo entrega y **no dibuja la fila** cuando no. Ésa es la única razón por la que el modelo declara nullable un dato que hoy nunca llega: no es un campo muerto, es el campo que se activa solo el día que el plan cambia.

### Cómo detectarlo (2 requests)

Después de cambiar el plan de la cuenta, con la key **de esa cuenta** en el `.env` local (§8, paso 0):

```bash
# 1. ¿Vienen las claves que hoy no vienen?   (hoy: 0 y 0 — con plan pago: > 0)
curl -sS -H "x-api-key: $THECATAPIKEY" 'https://api.thecatapi.com/v1/breeds' -o /tmp/michi-api/breeds.json
grep -o '"intelligence"' /tmp/michi-api/breeds.json | wc -l
grep -o '"adaptability"' /tmp/michi-api/breeds.json | wc -l

# 2. ¿Cuántas razas y cuántas claves de nivel superior?   (hoy: 107 y 18)
python3 -c 'import json;rs=json.load(open("/tmp/michi-api/breeds.json"));print(len(rs));print(sorted({k for r in rs for k in r}))'
```

**Cómo se lee la respuesta.** No se mira el status: va a ser `200` con plan free y con plan pago, así que no distingue nada. Se miran las **dos señales del payload**: las ocurrencias de las dos claves y el tamaño del conjunto de claves de nivel superior.

| Salida | Lectura |
|---|---|
| `0`, `0` y **18** claves por raza | La cuenta sigue en free: el plan no cambió, o se cambió la cuenta pero la key activa en el `.env` todavía no lo refleja |
| `> 0`, `> 0` y **más de 18** claves | La cuenta ya tiene el full schema. La app lo muestra sin tocar nada; lo único pendiente es decidir si se modelan los otros once puntajes |
| `> 0` en **uno solo** de los dos campos | Revisar el parseo antes de tocar el modelo: los dos campos vienen del mismo grupo, y la app no tiene por qué distinguirlos |
| `107` razas pero `0` en los dos campos, con una key nueva | La key activa no es la de la cuenta con plan pago. `--dart-define-from-file` compila la key **del archivo**, no la del dashboard: hay que cambiar `THECATAPIKEY` en el `.env` |

### El rate limit también cambia (y los 60 s son una decisión, no una verdad eterna)

Los **10 requests por minuto** de §1 y §6 son el límite **del plan free**: es un número **documentado para ese plan**, no una constante de la API. Con un plan pago el límite sube; el número exacto depende del plan y no lo medimos, igual que no medimos el payload pago.

Consecuencias de diseño:

- El **cooldown de 60 s** del `429` (§6) queda **sobrando** en una cuenta de plan pago: el `429` deja de llegar y el contador nunca se activa. No rompe nada, pero tampoco es una verdad eterna.
- **60 s es un default conservador y configurable**, elegido porque es el peor caso del plan free (10 requests en una ventana de 60 s): el valor vive en **un solo lugar** —`rateLimitCooldownProvider`, no en la pantalla— y ajustarlo es un cambio de una línea, sin tocar el mapeo de errores (§5) ni el set de excepciones.
- Si el límite real fuera **más bajo** que el que asumimos, la respuesta correcta sigue siendo la misma: **un request por carga, cero polling, cero request por tecla** (§6). El diseño no depende del número, depende de no gastar requests que no hacen falta. Si fuera **más alto**, sobra margen y no hay nada que agregar: la app no usa el margen, lo respeta.

### Por qué la app no consulta el plan en runtime

El **plan es una propiedad de la cuenta**, no un dato del endpoint: no hay header, ni campo del payload, ni endpoint que lo exponga. Inferirlo de la presencia de `intelligence` en una raza sería frágil —el día que una raza traiga el puntaje `null` y otra no, la app concluiría que cambió de plan— y **no cambiaría ninguna decisión de UI**, porque la UI ya se adapta **por registro**: valor si viene, fila ausente si no.

Gatear por plan agregaría un estado de "¿tengo plan pago?" que no habilita ninguna rama nueva: el mismo `InfoRow` resuelve los dos casos. Lo único que agregaría es un **modo de falla** —un provider nuevo que puede estar mal, una pantalla que puede contradecir al payload— sin un solo píxel distinto cuando funciona.

**Regla:** la app se adapta por **registro**, nunca por **cuenta**. Es la misma regla que hace que `origin: null` y `image` ausente no necesiten un caso especial por raza (§7b, §7c).
