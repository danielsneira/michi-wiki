# Design System Specification: The Naturalist's Register

## 1. Overview & Creative North Star

Un catálogo de razas no es una tienda: es una ficha de museo. La metáfora que gobierna el sistema es **"The Naturalist's Register"**: el registro prolijo de un naturalista, donde cada espécimen ocupa una entrada y nada compite con el animal.

- **El espécimen manda.** La foto del gato es el único elemento saturado de la pantalla; todo lo demás es tinta, papel y aire.
- **Estructura por plano, no por línea.** La separación la producen el espacio y el salto de tono, nunca un borde dibujado.
- **Austeridad funcional.** Crema, marrón de pupila y ginger: sin gradientes, sin glassmorphism, sin sombras decorativas. ~~Blanco, negro y gris: sin acentos decorativos. Un único croma: `error`.~~ **PR-22 aplica la paleta cálida decidida** (ginger tabby sobre crema, §2): el sistema sigue sin gradientes ni glassmorphism, pero gana un acento cálido (`primary`) y un verde de ojo (`secondary`), los dos medidos. `error` sigue siendo el único croma de estado de fallo.

**Alcance cromático: un único tema claro.** El sistema entrega una sola paleta clara y no define tokens oscuros. El mockup del cliente es exclusivamente claro, así que el modo oscuro queda **fuera de alcance para v1**: especificarlo sería especulación, no diseño verificado.

**Contraste accesible, no negociable.** Texto de cuerpo sobre superficie exige **≥ 4.5:1**; títulos grandes (≥ 24px) exigen **≥ 3:1**. **PR-22** cumple con la paleta cálida: `on_surface` (`#2C1F18`) sobre `surface` (`#FFF4E6`) da **14.69:1**, `on_surface_variant` (`#644C3D`) **7.32:1**, `primary` (`#9B4A1C`) **5.70:1**, `secondary` (`#30601D`) **6.86:1**, `error` (`#B3261E`) **6.02:1** y `on_primary` (`#FFFFFF`) sobre `primary` **6.19:1**. `on_disabled` (`#A8917C`, 2.76:1) queda exento por ser estado deshabilitado. La tabla completa, par por par, está en §2.

## 2. Color & Tonal Architecture

> **Paleta aplicada en PR-22 (decisión del usuario).** La dirección del rediseño es **ginger tabby sobre crema**: acento primario **`#9B4A1C`** (ginger deep) y fondo **`#FFF4E6`**. El resto de los tokens —`on_surface`, `on_surface_variant`, `secondary`, la jerarquía de superficies sobre crema, `primary_pressed`, `on_disabled`, `outline` y `shadow`— está **derivado y validado** en esta sección, con la tabla completa de contrastes más abajo. `app_colors.dart` es el único archivo con hex y el guard de tokens (`Color(0x`) no se toca: cambiar la paleta es editar un archivo y correr el test.

### Core Palette — PR-22

| Token | Hex | Nombre | Uso | Razón de la derivación |
|-------|-----|--------|-----|------------------------|
| `primary` | `#9B4A1C` | Ginger Deep | Acciones primarias, `Más...` en pressed y foco | **Decidido por el usuario.** 5.70:1 sobre `surface` |
| `primary_pressed` | `#7A3814` | Ginger Deep Pressed | Único desplazamiento permitido al presionar un control primario | `primary` oscurecido en el mismo tono; 8.74:1 con `on_primary` encima |
| `on_primary` | `#FFFFFF` | Paper | Texto e íconos sobre `primary` | **Decidido por el usuario.** 6.19:1 sobre `primary` |
| `on_surface` | `#2C1F18` | Pupil Brown | Nombre de raza, títulos y valores de datos | Marrón de pupila propuesto: 14.69:1 sobre `surface`, 12.54:1 sobre el plano más oscuro. No compite con el acento |
| `on_surface_variant` | `#644C3D` | Bark | Etiquetas, metadatos, placeholder, texto secundario | `on_surface` aclarado en el mismo tono cálido: 7.32:1 sobre `surface` y **6.25:1 sobre el plano más oscuro**, así que cumple en los cinco planos |
| `on_disabled` | `#A8917C` | Sand | Texto e íconos deshabilitados | Tono apagado derivado de `on_surface_variant`. Exento del 4.5:1 por estado: 2.76:1 sobre `surface` y 2.46:1 sobre `surface_container_high`, el plano del primario deshabilitado (v1: 2.45:1) |
| `outline` | `#7B5F4D` | Bark Outline | Anillo de foco e íconos neutros | Marrón cálido; además de anillo es color de ícono, así que cumple contraste de texto: 5.39:1 sobre `surface` y 4.60:1 sobre el plano más oscuro |
| `outline_variant` | `#9B4A1C` @ 12% | Ghost | Cabello de borde permitido (§4) | `primary` teñido: el cabello se lee cálido sobre crema, no gris |
| `secondary` | `#30601D` | Eye Green | Marca, chips o estado; admite texto porque está medido | El verde de ojo propuesto `#6AA84F` dio **2.64:1** sobre crema y **falló**: se oscureció en el mismo tono (102° → 103°) hasta `#30601D`, que da 6.86:1 sobre `surface` y 5.86:1 sobre el plano más oscuro |
| `error` | `#B3261E` | Brick | Fallo de búsqueda o de carga | **Sin cambio.** Único croma de estado: 6.02:1 sobre `surface`, 5.14:1 sobre el plano más oscuro, 6.54:1 con blanco encima |
| `shadow` | `#2C1F18` | Pupil Brown | Sombra ambiental al 4% (§4) | Sigue a `on_surface` para que el 4% quede cálido en vez de gris |

### Surface Hierarchy — 5 Unified Tiers (PR-22)

| Tier | Hex | Luminancia relativa | Uso |
|------|-----|---------------------|-----|
| `surface` | `#FFF4E6` | 0.9167 | Lienzo base de splash, landing y detalle |
| `surface_container_low` | `#FDF0E0` | 0.8858 | Tarjetas de raza y campo de búsqueda |
| `surface_container` | `#FAEBDA` | 0.8480 | Barra superior del detalle, bloques agrupados |
| `surface_container_high` | `#F7E6D4` | 0.8112 | Controles deshabilitados y placeholders de carga |
| `surface_container_highest` | `#F4E1CE` | 0.7754 | Tarjeta presionada (estado activo) |

**La rampa se detiene en `#F4E1CE` a propósito.** La primera derivación bajaba hasta `#EACDB4`; con ese plano el texto `primary` de `Más...` en una tarjeta presionada caía a **4.10:1** y `error` a 4.32:1. Como `primary` y `surface` están decididos, el único grado de libertad es la rampa: comprimida entre L 0.9167 y 0.7754, `primary` da **4.87:1** y `error` **5.14:1** sobre el plano más oscuro. Los saltos entre planos adyacentes quedan en **1.033 / 1.042 / 1.043 / 1.043**, el mismo orden que la rampa v1 aceptada (1.033–1.049), así que la regla «No-Line» sigue funcionando sin borde.

### Tabla de contrastes medida (PR-22)

Calculada con la fórmula de luminancia relativa de WCAG 2.1 — `L = 0.2126·R + 0.7152·G + 0.0722·B` sobre canales linealizados (`c ≤ 0.03928 → c/12.92`, si no `((c+0.055)/1.055)^2.4`), y `ratio = (L_claro + 0.05) / (L_oscuro + 0.05)`. Reproducible con cualquier calculadora WCAG: no hay valores «pendientes de medir».

| Token de texto | `surface` | `_container_low` | `_container` | `_container_high` | `_container_highest` |
|---|---|---|---|---|---|
| `on_surface` `#2C1F18` | 14.69:1 | 14.22:1 | 13.64:1 | 13.09:1 | 12.54:1 |
| `on_surface_variant` `#644C3D` | 7.32:1 | 7.08:1 | 6.80:1 | 6.52:1 | 6.25:1 |
| `primary` `#9B4A1C` | 5.70:1 | 5.52:1 | 5.30:1 | 5.08:1 | 4.87:1 |
| `secondary` `#30601D` | 6.86:1 | 6.65:1 | 6.38:1 | 6.12:1 | 5.86:1 |
| `error` `#B3261E` | 6.02:1 | 5.83:1 | 5.59:1 | 5.36:1 | 5.14:1 |
| `outline` `#7B5F4D` | 5.39:1 | 5.22:1 | 5.01:1 | 4.80:1 | 4.60:1 |
| `on_disabled` `#A8917C` | 2.76:1 | 2.67:1 | 2.56:1 | 2.46:1 | 2.36:1 |

| Par fijo | Ratio | Mínimo |
|---|---|---|
| `on_primary` `#FFFFFF` sobre `primary` `#9B4A1C` | **6.19:1** | 4.5:1 ✓ |
| `on_primary` `#FFFFFF` sobre `primary_pressed` `#7A3814` | **8.74:1** | 4.5:1 ✓ |
| `on_primary` `#FFFFFF` sobre `error` `#B3261E` | **6.54:1** | 4.5:1 ✓ |
| `on_disabled` sobre `surface_container_high` (primario deshabilitado) | 2.46:1 | exento por estado |

**Valores propuestos que se descartaron, con su medición:** `secondary` `#6AA84F` → **2.64:1** (falla, se oscureció a `#30601D`); `on_surface_variant` v1 `#5C5C5C` → 6.16:1 pero es un gris frío, fuera de la familia cálida (se reemplazó por `#644C3D`, 7.32:1); `outline` v1 `#8A8A85` → **3.19:1**, gris frío y por debajo del contraste de texto que necesita un ícono (se reemplazó por `#7B5F4D`, 5.39:1); `on_disabled` v1 `#9E9E9A` → 1.94:1 sobre el plano de deshabilitado, un gris frío además (se reemplazó por `#A8917C`, 2.46:1).

**Registro v1 (neutra, superada en PR-22).** `primary` `#1A1A1A`, `primary_pressed` `#000000`, `on_surface` `#111111`, `on_surface_variant` `#5C5C5C`, `on_disabled` `#9E9E9A`, `outline` `#8A8A85`, `outline_variant` `#1A1A1A` @ 12%, `surface` `#FFFFFF`, tiers `#F7F7F5` / `#F2F2F0` / `#EDEDEA` / `#E8E8E4`, `shadow` `#1A1A1A`. Se conserva sólo como historia: ninguna pantalla los usa.

### The "No-Line" Rule

**Está prohibido usar bordes sólidos de 1px para seccionar.** El límite entre planos se define con el salto de tono y con el espacio, no con una línea: la tarjeta se lee porque se apoya sobre `surface_container_low`, no porque tenga contorno.

## 3. Typography

### Font Pairing

- **Display & Headlines:** `Source Serif 4` (token `font_display`) — peso editorial, tono de ficha de archivo
- **Titles, Body & Labels:** `Inter` (token `font_body`) — neutralidad técnica, legibilidad a tamaños chicos
- **Ninguna otra familia se permite.** Los datos de raza (nombre, país, temperamento) llegan en inglés y se muestran tal cual; los labels de interfaz son en español.

**Implementación de §3 (la fuente de estas dos familias):** se materializan con `google_fonts` — `GoogleFonts.sourceSerif4()` para display/headline y `GoogleFonts.inter()` para title/body/label —, la dependencia de runtime que declaran PR-01 y PR-02 de `plans/plan/01-pr-01-05.md`. La primera pintura **no espera ninguna descarga**: si la fuente no está disponible (sin red, sin caché, primer arranque en frío) la tipografía degrada sola a la familia de la plataforma y el layout no se rompe ni cambia de alto. No se versionan archivos `.ttf` propios ni se declara una segunda familia de reemplazo: el fallback es el de la plataforma.

### Type Scale

| Style | Tamaño | Font | Peso | Uso |
|-------|--------|------|------|-----|
| `type_display` | 2.5rem | Source Serif 4 | 600 | Wordmark `Michi Wiki` del splash |
| `type_headline` | 1.5rem | Source Serif 4 | 600 | Nombre de la raza en la barra del detalle |
| `type_title` | 1.125rem | Inter | 600 | `Nombre Raza` en el encabezado de tarjeta |
| `type_body` | 1rem | Inter | 400 | Descripción de la raza |
| `type_body_sm` | 0.875rem | Inter | 400 | Valores de datos: país, inteligencia, adaptabilidad |
| `type_label` | 0.75rem | Inter | 600 | Etiquetas `País de origen`, `Inteligencia`, `Adaptabilidad`; mayúsculas +8% tracking |
| `type_action` | 0.875rem | Inter | 500 | Acción `Más...` del encabezado de tarjeta |

### Line Height

- `type_body` / `type_body_sm`: `1.6` (prosa de lectura continua) · `type_label` / `type_action`: `1.4`
- `type_display`: `1.15` · `type_headline`: `1.25` · `type_title`: `1.35`

## 4. Elevation & Depth

La profundidad se logra con **estratificación tonal**, no con sombras. Una tarjeta no flota: se apoya en un plano distinto.

### Ambient Shadows

- **Valor:** `shadow_color` (`#2C1F18`, marrón de pupila: PR-22 lo alinea con `on_surface` para que el 4% quede cálido sobre crema) con `shadow_blur` (`24px`) y `shadow_opacity` (`4%`). Nunca negro puro; prohibida en tarjetas, listas, campos y hojas. Único uso permitido: la barra superior del detalle, cuando la información scrollea por debajo.

### Ghost Border (Fallback)

Cuando un límite es estructuralmente inevitable:

- **Token:** `outline_variant` (`#9B4A1C` al 12%, `ghost_border_opacity`, PR-22: teñido con el acento para que el cabello lea cálido sobre crema), grosor 1px, nunca más.
- **Lugares permitidos, exhaustivos:** (a) perímetro de tarjeta solo cuando se apoya sobre un plano ya teñido; (b) separador inferior entre filas de datos del detalle.
- **Principio:** se intuye, no se ve. Si se nota la línea, está mal.

## 5. Motion & Feedback

Sobrio: el movimiento confirma la acción, nunca la celebra. Duraciones `motion_fast` (`120ms`) para respuesta al toque, `motion_base` (`200ms`) para cambios de estado y foco, `motion_slow` (`320ms`) para transiciones de pantalla. Curvas: `easing_standard` (`cubic-bezier(0.2, 0, 0, 1)`), `easing_decelerate` (`cubic-bezier(0, 0, 0.2, 1)`), `easing_accelerate` (`cubic-bezier(0.4, 0, 1, 1)`).

- **Splash → Landing:** el wordmark entra por opacidad con `easing_decelerate` en `motion_base` y `space_xs` de desplazamiento; la ilustración entra con `motion_fast` de retardo. Sin rebote, sin escala, sin giro.
- **Toque en tarjeta:** fondo a `surface_container_highest` en `motion_fast` y vuelta al soltar; sin escala ni ripple expansivo. `Más...` y la flecha de volver pasan a `primary` en `motion_fast`, sin subrayado. Háptica: impacto liviano al abrir una tarjeta y al presionar `Más...`; selección al tocar el botón de limpiar.
- **Scroll del detalle:** la foto **no se mueve**. Cero parallax, cero zoom, cero transformación ligada al scroll; solo scrollea el bloque de información, sin animación de revelado.
- **Carga:** placeholders estáticos en `surface_container_high`; prohibido el shimmer pulsante, y el indicador de búsqueda no aparece antes de `motion_slow`. **Movimiento reducido:** se eliminan desplazamientos y retardos; quedan solo opacidades de hasta `motion_fast`.

## 6. Components

Todo control respeta `touch_target_min` (`44px`) de área táctil efectiva y `control_height` (`48px`) de alto visible. El anillo de foco es de `focus_ring_width` (`2px`) con `focus_ring_offset` (`2px`) en `outline`.

### Atomic Design

Los componentes se nombran con la jerarquía atómica, y sólo dentro de `lib/shared/ui/` (`plans/stack.md` ADR-11): un **átomo** es un widget de propósito único sin estado de app, una **molécula** compone átomos, y un **organismo** compone moléculas y es el único nivel que puede leer providers.

| Nivel | Componente | Por qué |
|---|---|---|
| **Átomo** | la foto (`app_network_image`) | una sola responsabilidad: pintar la imagen con placeholder y proporción reservada |
| **Molécula** | la fila de datos (`info_row`), el estado vacío (`empty_view`), la vista de error (`error_view`) y el aviso de fallo (`app_notice_bar`) | cada una combina etiqueta/valor o texto/acción en una unidad con significado propio |
| **Organismo** | la tarjeta de raza (`breed_card`) | compone la fila de datos con la foto y con la acción `Más...` |

Los pares de botones, el campo de búsqueda y la barra superior **no** son piezas atómicas: son ramas de plataforma del helper adaptativo (`plans/architecture/03-navigation-ui.md`, «Widgets adaptativos»), no partes del sistema de composición.

### Buttons

**Primary (filled):** alto `control_height`, padding horizontal `space_2xl`, fondo `primary`, texto `on_primary` en `type_body_sm`, radio `radius_sm`; sin borde. Aparece solo como `Reintentar` en el estado de error de la landing.

**Secondary (ghost icon button):** lo usa la flecha de volver del detalle. Caja de `touch_target_min` centrada en la barra de `top_bar_height`, fondo `surface_container` o transparente, ícono en `on_surface`, radio `radius_sm`, Ghost Border solo si se apoya sobre plano teñido.

**Tertiary (text action):** `Más...` del encabezado de tarjeta. Sin fondo, sin borde, sin subrayado; `type_action` en `on_surface_variant`, con área táctil ampliada a `touch_target_min`.

- **Default:** según lo anterior. **Pressed:** primary → `primary_pressed` con escala `0.98` en `motion_fast`; secondary → `surface_container_highest`; tertiary → texto `primary`.
- **Focused:** anillo `outline` de `focus_ring_width` con offset `focus_ring_offset`, radio `radius_sm`. **Disabled:** primary → fondo `surface_container_high` con texto `on_disabled`; tertiary → `on_disabled` e inerte.
- **Loading:** solo primary: ancho y alto fijos, label oculto, indicador circular de 16px en `on_primary` girando cada `motion_slow`, control inerte.

### Cards & Lists

**Anatomía exacta de la tarjeta de raza**, de arriba hacia abajo:

1. **Fila de encabezado** — altura mínima `touch_target_min`. `Nombre Raza` a la izquierda en `type_title` / `on_surface`; `Más...` a la derecha en `type_action` / `on_surface_variant`, al mismo baseline. Sin ícono, sin flecha, sin subrayado.
2. **Foto** — ancho completo de la tarjeta, proporción fija `card_photo_aspect` (`3:2`), recorte centrado sobre el sujeto. Sin overlay, sin degradado, sin texto encima; no toca ninguna esquina, así que el radio de la tarjeta no la recorta.
3. **Fila de pie** — dos columnas de igual ancho: `País de origen` a la izquierda, `Inteligencia` a la derecha. En cada columna, etiqueta en `type_label` / `on_surface_variant` arriba y valor en `type_body_sm` / `on_surface` abajo, separados por `space_xs`. **El vacío oculta (PR-20):** una celda sin valor no se dibuja y la otra ocupa el ancho completo; con las dos vacías la fila de pie no se dibuja y la tarjeta **conserva su alto de rejilla** reservando el alto de una fila llena (medido, no sumado a mano), para que una tarjeta sin datos no rompa la línea de la grilla.

**Métricas:** padding horizontal y vertical `space_xl`, `space_sm` entre encabezado y foto, `space_lg` entre foto y pie. Fondo `surface_container_low`, radio `radius_md`, separación entre tarjetas `space_2xl`. Sin divisores internos: nunca se dibuja una línea entre encabezado, foto y pie.

**Grilla del listado (FR-9):** el ancho lógico del viewport decide cuántas columnas, con `LayoutBuilder` + `GridView` y las constantes de breakpoint de §8. `compact` (<600) → **1** columna; `medium` (600–1024) → **2**; `expanded` (>1024) → **3**. **Landscape sube el piso a 2 (PR-19):** `columns = max(columnsForWidth(width), orientation == Orientation.landscape ? 2 : 1)`. Un teléfono apaisado de 568 lógicos —`compact` por ancho— pasa de 1 a 2 columnas; uno de 852 (medium) ya estaba en 2 y no cambia; una tablet apaisada conserva las 3 que le da su ancho, porque el piso es un mínimo y nunca un techo. La anatomía de la tarjeta no cambia entre anchos: `card_photo_aspect` (`3:2`) y `space_2xl` de separación se mantienen en las tres ramas, así que la tarjeta se achica en ancho, nunca en proporción.

- **Default:** `surface_container_low` sobre `surface`, sin sombra. **Pressed:** fondo `surface_container_highest` en `motion_fast`, sin escala.
- **Focused:** anillo `outline` de `focus_ring_width` con offset `focus_ring_offset` sobre el perímetro `radius_md`. **Disabled:** no aplica; una raza sin datos se muestra completa, sin atenuar y **sin `—`** (PR-20): se dibuja lo que trae y lo que falta simplemente no está.
- **Loading:** esqueletos de tarjeta (`breed_card_skeleton`, PR-19): tres por tanda, con la **misma altura que una tarjeta real** —barra de encabezado, bloque de foto en `card_photo_aspect` y barra de pie— todo en `surface_container_high`, **sin animación y sin shimmer** (§5). Las fotos no aparecen hasta tener la imagen real. El mismo esqueleto hace de footer cuando se carga la página siguiente. **PR-23:** el bloque de foto del esqueleto y el estado de carga de la foto (`app_network_image`, mientras descarga) pintan el gato del splash (`assets/images/gato-splash.png`) centrado y en baja opacidad, igual que el placeholder del design system; la ilustración va en la decoración del plano, es estática y no se anima.
- **Error de imagen (PR-19):** si la foto tiene URL y la descarga falla, el `errorBuilder` del `Image` que dibuja `AppNetworkImage` muestra el **logo del splash** (`assets/images/gato-splash.png`) sobre `surface_container_high`, con la proporción reservada intacta. El `ImageProvider` entra por constructor: por defecto es el `CachedNetworkImageProvider` del paquete `cached_network_image`, y en los widget tests es un `MemoryImage` inyectado, así que el paquete sólo aporta el proveedor por defecto y nunca decide el estado de error. Es un estado distinto de «la raza no tiene foto»: ése sigue siendo el placeholder del design system —la misma ilustración en baja opacidad— y nunca intenta descargar.

### Input Fields

**Campo de búsqueda de la landing:** alto `control_height`, padding horizontal `space_lg`, fondo `surface_container_low`, radio `radius_md`, sin borde por defecto. Placeholder `Buscar por raza` en `type_body` / `on_surface_variant`; texto ingresado en `type_body` / `on_surface`. El placeholder **no promete búsqueda por país**: desde **PR-18** la coincidencia la resuelve el endpoint (`q` es substring del nombre, sin distinguir mayúsculas) y no hay filtro local; `origin` y `temperament` quedan fuera igual.

- **Default:** solo el plano teñido, sin borde ni subrayado. **Pressed:** el plano pasa a `surface_container` mientras dura el toque.
- **Focused:** Ghost Border de 1px más anillo `outline` de `focus_ring_width`; el placeholder permanece hasta el primer carácter. **Disabled:** fondo `surface_container_high` con texto y placeholder en `on_disabled`.
- **Loading:** el indicador no aparece antes de `motion_slow`. Desde **PR-18** la búsqueda va contra el endpoint (`GET /v1/breeds/search?q=`), así que cada query estabilizada cuesta un request: el texto se estabiliza tras `search_debounce`, una ventana de **500–1000 ms** en un único token (`AppDurations.searchDebounce`) que se ajusta en dispositivo. El valor **inicial es 600 ms** y queda como parámetro de ajuste abierto: se prueban los extremos en dispositivo y el número elegido se anota en §8 con su razón. Sigue siendo un `Stream` con debounce (`StreamController` + `Timer`, sin Rx) el que expone la query estabilizada; ningún test fija el número, todos leen el token.

**Botón de limpiar:** visible solo con al menos un carácter; ícono de cierre de 16px en `on_surface_variant`, caja táctil de `touch_target_min` colgada del borde derecho, sin fondo ni borde. Al tocarlo borra el texto, devuelve el foco al campo, no navega y dispara háptica de selección.

**Cero resultados:** se oculta la lista completa; no se dibujan tarjetas vacías ni ilustraciones. Queda una línea en `type_body` / `on_surface` con `No se encontraron razas para "{consulta}"` y, `space_xs` abajo, una segunda en `type_body_sm` / `on_surface_variant`: `Revisá la ortografía o probá con otra parte del nombre.` La segunda línea **no menciona el país**: desde PR-18 la búsqueda es la del endpoint (`q`, coincidencia parcial sobre el nombre) y `origin` no es un campo buscable, así que sugerir un país sería una promesa que la búsqueda no cumple. El campo conserva su contenido y su foco, y el botón de limpiar sigue disponible.

### Avisos de fallo

El sistema de error tiene dos piezas, y cuál se dibuja depende de si queda algo que valga la pena seguir leyendo:

- **Diálogo de error (`error_view`).** Toma la pantalla cuando no hay datos que conservar: la primera carga, una búsqueda, un refresco. Muestra el mensaje del `AppException` y `Reintentar`. En la landing el campo de búsqueda queda arriba, con el texto que el usuario escribió, y `Reintentar` repite **esa** consulta. Un fallo de búsqueda no deja la lista anterior en pantalla: esa lista responde a otra consulta y mostrarla sin mensaje se lee como una búsqueda rota.
- **Aviso no bloqueante (`app_notice_bar`).** Se dibuja **alrededor** de los datos, nunca en su lugar: plano `surface_container`, una línea en `type_body_sm` / `on_surface` y, si el fallo puede mejorar, `Reintentar` como acción terciaria. No tapa ni mueve la foto ni las filas del detalle. Se usa en dos casos: la página siguiente del listado que no llegó (la lista queda, `hasMore` se cierra para que el scroll no gaste otro request y la salida es el gesto de refresco) y el refresco del detalle que falló sobre una raza que la lista ya tenía (los datos siguen ahí, el aviso dice que no se pudieron confirmar).

El copy del aviso sale del mismo `ErrorView.messageFor` que el del diálogo —red, servidor, parseo, `403` sin acción y `429` con sus segundos y su acción deshabilitada—, así que las dos piezas nunca dicen cosas distintas del mismo fallo. Un `404` sobre una raza que la lista ya tenía no dibuja aviso: la raza ya no existe en el servidor y no hay nada que reintentar.

### Data Rows

Filas de datos del detalle (`Nombre del País`, `Inteligencia`, `Adaptabilidad` y las que sigan), debajo de la descripción y separadas de ella por `space_3xl`.

> **`Nombre del País` es el label del detalle, no el de la tarjeta.** La tarjeta usa `País de origen` en su fila de pie (§6 Cards & Lists); la ficha scrolleada del detalle usa `Nombre del País`. Son dos labels distintos para el mismo campo `origin` y ninguno se reemplaza por el otro: cambiar uno por el otro es un defecto de copy, no una simplificación.

~~**Ninguna fila se esconde.** `InfoRow` dibuja siempre la fila, en la tarjeta y en el detalle: un valor ausente se escribe `—` (`empty_value`, `on_surface_variant`) y la fila conserva su alto `data_row_height`. Un dato que falta degrada el **valor**, nunca la estructura.~~

> **Superado en PR-20 — el vacío oculta.** `InfoRow` no se dibuja cuando el valor es `null` o vacío: no hay label, no hay `—`, no hay `data_row_height` reservado. Es la regla («es mejor ocultar los datos que están llegando vacíos») y reemplaza la anterior. En el detalle el bloque simplemente no existe; en la tarjeta, la celda vacía no se dibuja y la otra ocupa el ancho completo, y con las dos vacías la fila de pie no se dibuja pero **la tarjeta conserva su alto de rejilla**: la grilla se compone a alto intrínseco (`SliverList`, nunca una extensión fija), así que la tarjeta reserva el alto de una fila de pie llena —medido con el motor de layout, para que siga valiendo con cualquier escala de texto— y la línea de la grilla no cambia. La descripción vacía tampoco se dibuja, y su separación con ella.

- **Layout:** etiqueta a la izquierda en `type_label` / `on_surface_variant` en mayúsculas; valor a la derecha en `type_body_sm` / `on_surface`, al mismo baseline. Padding horizontal `space_xl`; alto `data_row_height` (`48px`) con el contenido centrado verticalmente.
- **Divisor:** cabello `outline_variant` de 1px en el borde inferior de cada fila; es la única excepción de línea del sistema y jamás se usa entre tarjetas.
- **States:** por defecto la fila no tiene fondo propio; **Pressed / Focused / Disabled** no aplican porque las filas no son interactivas ni enfocables; **Loading** dibuja tres filas placeholder de `data_row_height` con etiqueta de ancho fijo y valor en `surface_container_high`, sin animación.

**Estructura del detalle:** barra superior fija de `top_bar_height` (`56px`) en `surface_container` con la flecha de volver y el nombre en `type_headline`; foto a sangre de altura `detail_photo_fraction`, radio 0 e inmóvil; debajo, descripción en `type_body` con `space_xl` de padding y luego las filas de datos. Solo la zona inferior scrollea; no hay indicador de scroll visible.

**Alto de la foto (nunca un 50% fijo):** en vertical, `min(50% de la altura disponible, detail_photo_max)` = `min(50%, 360 lógicos)`; en landscape (`Orientation.landscape`), `min(40%, detail_photo_max_landscape)` = `min(40%, 280 lógicos)`. La zona informativa scrollable conserva **al menos `detail_info_min` (200 lógicos)**: si el viewport es tan bajo que la fórmula no deja ese mínimo, la foto se recorta antes de comerse la información. En landscape y con escala de texto grande la ficha sigue siendo legible porque la foto cede espacio, no al revés.

## 7. Do's and Don'ts

### Do

- Usá `surface` como base de todo lo que no es espécimen: la crema es el fondo por defecto (PR-22).
- Dejá que la foto del gato sea el único elemento con color libre: el acento `primary` y el `secondary` son dos tonos medidos, no color decorativo, y verificá el contraste de todo par texto/superficie antes de aprobarlo (§2).
- Separá bloques con `space_2xl` entre tarjetas y `space_3xl` entre secciones del detalle.
- Escribí los labels en español (`Nombre Raza`, `Más...`, `País de origen`, `Inteligencia`, `Adaptabilidad`) y los datos de raza en inglés, tal como llegan.
- Alineá encabezado y pie de tarjeta a los mismos márgenes horizontales, y fijá la foto del detalle: el scroll mueve solo la información.

### Don't

- **Está prohibido dibujar bordes de 1px para separar secciones o tarjetas**; el único cabello permitido es el de las filas de datos (§4).
- **Está prohibido usar sombras en tarjetas, listas, campos o hojas.**
- **Está prohibido especificar modo oscuro en v1**; no se agregan tokens oscuros ni variantes por tema.
- **Está prohibido introducir un croma nuevo.** Desde PR-22 la paleta tiene exactamente dos cromas más el de error: `primary` (ginger) y `secondary` (verde de ojo), ambos medidos en §2. ~~`error` es el único croma fuera de la escala neutra.~~ Cualquier otro hex es una violación del design system, y el guard de tokens lo impide dentro de `lib/`.
- **Está prohibido usar un hex fuera de `app_colors.dart`**, incluido un valor «casi igual» para ajustar un contraste a mano: si un par no llega al mínimo, se corrige el token, no el widget.
- **Está prohibido animar la foto del detalle** con parallax, zoom o escala, y superponerle texto, badge o degradado.
- **Está prohibido atenuar datos faltantes con opacidad** y ~~se escribe `—` en `on_surface_variant`~~: **desde PR-20 el dato vacío no se dibuja** (ni valor, ni label, ni fila), porque mostrar `—` comunica menos con más ruido. Tampoco se dibuja una celda vacía. **Está prohibido usar una segunda familia tipográfica** o reemplazar `Source Serif 4` / `Inter`.
- **Está prohibido rellenar con contenido decorativo** una pantalla austera: si sobra espacio, sobra espacio.

## 8. Token Quick Reference

| Category | Token | Value |
|----------|-------|-------|
| **Core** | `primary` | `#9B4A1C` (PR-22) |
| | `primary_pressed` | `#7A3814` (PR-22) |
| | `on_primary` | `#FFFFFF` |
| | `on_surface` | `#2C1F18` (PR-22) |
| | `on_surface_variant` | `#644C3D` (PR-22) |
| | `on_disabled` | `#A8917C` (PR-22) |
| | `outline` | `#7B5F4D` (PR-22) |
| | `outline_variant` | `#9B4A1C` @ 12% (PR-22) |
| | `secondary` | `#30601D` (PR-22) |
| | `error` | `#B3261E` |
| **Surface** | `surface` | `#FFF4E6` (PR-22) |
| | `surface_container_low` | `#FDF0E0` (PR-22) |
| | `surface_container` | `#FAEBDA` (PR-22) |
| | `surface_container_high` | `#F7E6D4` (PR-22) |
| | `surface_container_highest` | `#F4E1CE` (PR-22) |
| **Typography** | `font_display` | Source Serif 4 |
| | `font_body` | Inter |
| | `type_display` | 2.5rem / 1.15 / 600 |
| | `type_headline` | 1.5rem / 1.25 / 600 |
| | `type_title` | 1.125rem / 1.35 / 600 |
| | `type_body` | 1rem / 1.6 / 400 |
| | `type_body_sm` | 0.875rem / 1.6 / 400 |
| | `type_label` | 0.75rem / 1.4 / 600, +8% tracking |
| | `type_action` | 0.875rem / 1.4 / 500 |
| **Radius** | `radius_sm` | 8px |
| | `radius_md` | 12px |
| **Spacing** | `space_xs` | 4px |
| | `space_sm` | 8px |
| | `space_lg` | 16px |
| | `space_xl` | 20px |
| | `space_2xl` | 24px |
| | `space_3xl` | 32px |
| **Layout** | `control_height` | 48px |
| | `touch_target_min` | 44px |
| | `top_bar_height` | 56px |
| | `card_photo_aspect` | 3:2 |
| | `detail_photo_fraction` | `min(50%, 360)` vertical · `min(40%, 280)` landscape |
| | `detail_photo_max` / `detail_photo_max_landscape` | 360 / 280 lógicos |
| | `detail_info_min` | 200 lógicos |
| | `data_row_height` | 48px |
| | `breakpoint_compact_max` | 600 lógicos |
| | `breakpoint_medium_max` | 1024 lógicos |
| | `list_columns` | 1 / 2 / 3 según breakpoint; **piso de 2 en landscape (PR-19)** |
| **Elevation** | `shadow_color` | `#2C1F18` (PR-22) |
| | `shadow_blur` | 24px |
| | `shadow_opacity` | 4% |
| | `ghost_border_opacity` | 12% |
| | `focus_ring_width` | 2px |
| | `focus_ring_offset` | 2px |
| **Motion** | `motion_fast` | 120ms |
| | `motion_base` | 200ms |
| | `motion_slow` | 320ms |
| | `easing_standard` | cubic-bezier(0.2, 0, 0, 1) |
| | `easing_decelerate` | cubic-bezier(0, 0, 0.2, 1) |
| | `easing_accelerate` | cubic-bezier(0.4, 0, 1, 1) |
| | `search_debounce` | **600 ms** inicial (PR-18), dentro de la ventana objetivo de 500–1000 ms; parámetro de ajuste sensible en dispositivo, valor final anotado ahí |

**Cómo se implementan estos tokens.** El sistema vive en exactamente tres archivos — `lib/core/theme/app_colors.dart`, `app_typography.dart` y `app_spacing.dart` —, expuestos a los widgets como `ThemeExtension` y consumidos por un cuarto archivo, `app_theme.dart`. **Cero literales hex fuera de `app_colors.dart`**, y la regla no queda en convención: un test guardián escanea `lib/` buscando `Color(0x` y falla si encuentra uno fuera de ese archivo. Cambiar la paleta es editar un archivo; cambiar la familia tipográfica es una línea de `app_typography.dart`; ninguna pantalla ni widget de `shared/ui/` nombra un color, un radio o una familia a mano. El detalle de la implementación, el código del guard y los breakpoints viven en `plans/architecture/03-navigation-ui.md` («Tema y tokens») y no se duplican acá.
