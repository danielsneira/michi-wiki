# Cola de implementación — Michi Wiki (`michi_wiki`)

> Nombre visible del producto: **Michi Wiki**. El mockup y el enunciado lo llaman `Catbreeds`: el cambio es decisión de producto explícita, no un bug, y el paquete Dart sigue siendo `michi_wiki`.

## 1. Qué es esto y cómo se lee

Este archivo es la cola: dice qué se hace a continuación y cuándo detenerse.
La especificación es `AGENTS.md` más `plans/`; este archivo no la reemplaza, la referencia.

## 2. Estado del repo

`main` trae el scaffold de Flutter y el corpus de `plans/` (índice, arquitectura, contrato de la API, cobertura). La implementación se hizo en la rama `feat/implementation`, creada desde `main`.

**El código de producto existe y PR-01 a PR-14 están `hecho`** (§7): las tres pantallas (splash, landing y detalle), la búsqueda con debounce sobre la lista ya cargada, el tema con tokens, el canal nativo de ahorro de energía, el icono y el splash animado. La app ya no es el contador del template.

**La segunda cola, PR-15 a PR-22, también está `hecho`**, especificada en `plans/plan/04-pr-15-21.md`: reagrupó el codegen (`freezed` + `riverpod_generator`), la paginación y la búsqueda contra el endpoint, el detalle por `id`, la caché de 1 h y la regla nueva de ocultar los datos vacíos. Después del cierre quedaron dos seguimientos, los dos `hecho`: **PR-23**, la ilustración del gato en el esqueleto de tarjeta y en el estado de carga de la foto (commit `9d3c2ea`), y **PR-24**, el aviso de fallo en la búsqueda, la página siguiente y el refresco del detalle en vez de tragárselos (commits `c5de8f1` y `b479ff9`). La verificación en dispositivo la hizo la persona y su resultado está en §11.

## 3. Entorno de trabajo — la restricción del server es histórica

La implementación de PR-01 a PR-14 se hizo en un server de 2 cores, sin simulador, sin emulador y sin dispositivo conectado, y las restricciones de abajo valían **ahí**. **Hoy el trabajo se hace en la Mac y ya no rigen esas prohibiciones**: simulador iOS, emulador Android, `fvm flutter run`, `fvm flutter build` y `fvm flutter devices` están permitidos, y son la forma de cerrar las entradas de §10 que quedaron esperando dispositivo.

| Permitido en la Mac | Prohibido siempre |
| --- | --- |
| `fvm install` (una vez) · `fvm flutter pub get` · `fvm flutter analyze` · `fvm dart format lib test` · `fvm flutter test` · `fvm flutter test --coverage` · `fvm dart run cover check --min-coverage 80 --exclude-generated` · el script de cobertura por ámbito `fvm dart run tool/coverage_scope_check.dart` (`plans/test_coverage.md`, Fase 3) · `fvm flutter run` · `fvm flutter build` (apk, appbundle, ios) · simulador y emulador · `fvm flutter devices` · `fvm flutter doctor` | `flutter` sin `fvm` desde el PATH · leer, imprimir o commitear `.env` · commitear la key |

- SDK: siempre `fvm flutter` / `fvm dart`; `.fvmrc` fija `3.50.2` y un `flutter` global es otra versión.
- La key vive en `.env`, en la raíz, como `THECATAPIKEY`: **nunca la imprimas, nunca la commitees y nunca la pegues en una sesión de agente**; se crea copiando `.env.example` y se pasa sólo con `--dart-define-from-file=.env` cuando un comando la pida. `.env` está en `.gitignore`.
- Las dependencias se fijaron en PR-01 con `fvm flutter pub add`, como manda su documento; ningún PR posterior toca `pubspec.yaml` salvo lo que ese PR enumere.
- Las entradas de `## Bloqueos` (§10) que sólo pedían dispositivo o build **ya no son bloqueos de host**: son la lista de trabajo de la Mac. Lo que sigue sin cerrar por falta de Mac es verificación, no permiso.
- **La persona corre la app en el dispositivo local.** El agente verifica con `fvm flutter analyze`, la suite y los dos gates; el recorrido visual en simulador iOS y emulador Android —y en un teléfono real cuando haga falta— lo hace la persona, que es quien tiene los dispositivos. Ningún PR se marca `hecho` apoyado en una verificación visual que el agente no puede observar: se reporta como pendiente de la Mac, igual que en la primera cola. **La lista única de esas verificaciones vive en §11** («Lista única para la Mac») y no se reparte por el documento.

## 4. La cola

`Depende de` es estricto: no empieces un PR cuyas dependencias no estén `hecho`.

### `plans/plan/01-pr-01-05.md`

| PR | Documento que lo especifica | Depende de | Gate de salida |
| --- | --- | --- | --- |
| PR-01 | `01-pr-01-05.md` § PR-01 | — | § PR-01, *Acceptance criteria* |
| PR-02 | `01-pr-01-05.md` § PR-02 | PR-01 | § PR-02, *Acceptance criteria* |
| PR-03 | `01-pr-01-05.md` § PR-03 | PR-02 | § PR-03, *Acceptance criteria* |
| PR-04 | `01-pr-01-05.md` § PR-04 | PR-03 | § PR-04, *Acceptance criteria* |
| PR-05 | `01-pr-01-05.md` § PR-05 | PR-04 | § PR-05, *Acceptance criteria* |

### `plans/plan/02-pr-06-12.md`

| PR | Documento que lo especifica | Depende de | Gate de salida |
| --- | --- | --- | --- |
| PR-06 | `02-pr-06-12.md` § PR-06 | PR-02 | § PR-06, *Acceptance criteria* |
| PR-07 | `02-pr-06-12.md` § PR-07 | PR-02 | § PR-07, *Acceptance criteria* |
| PR-08 | `02-pr-06-12.md` § PR-08 | PR-05, PR-06, PR-07 | § PR-08, *Acceptance criteria* |
| PR-09 | `02-pr-06-12.md` § PR-09 | PR-05, PR-06, PR-07 | § PR-09, *Acceptance criteria* |
| PR-10 | `02-pr-06-12.md` § PR-10 | PR-08, PR-09 | § PR-10, *Acceptance criteria* |
| PR-11 | `02-pr-06-12.md` § PR-11 | PR-10 | § PR-11, *Acceptance criteria* |
| PR-12 | `02-pr-06-12.md` § PR-12 | PR-11 | § PR-12, *Acceptance criteria* |

### `plans/plan/03-pr-13-14.md`

| PR | Documento que lo especifica | Depende de | Gate de salida |
| --- | --- | --- | --- |
| PR-13 | `03-pr-13-14.md` § PR-13 | PR-01, PR-02 | § PR-13, *Acceptance criteria* |
| PR-14 | `03-pr-13-14.md` § PR-14 | PR-01, PR-06 | § PR-14, *Acceptance criteria* |

### `plans/plan/04-pr-15-21.md` — la segunda cola (hecha)

| PR | Documento que lo especifica | Depende de | Gate de salida |
| --- | --- | --- | --- |
| PR-15 | `04-pr-15-21.md` § PR-15 | — (PR-01 a PR-14 `hecho`) | § PR-15, *Acceptance criteria* |
| PR-16 | `04-pr-15-21.md` § PR-16 | PR-15 | § PR-16, *Acceptance criteria* |
| PR-17 | `04-pr-15-21.md` § PR-17 | PR-15, PR-16 | § PR-17, *Acceptance criteria* |
| PR-18 | `04-pr-15-21.md` § PR-18 | PR-17 | § PR-18, *Acceptance criteria* |
| PR-19 | `04-pr-15-21.md` § PR-19 | PR-18 | § PR-19, *Acceptance criteria* |
| PR-20 | `04-pr-15-21.md` § PR-20 | PR-18 | § PR-20, *Acceptance criteria* |
| PR-21 | `04-pr-15-21.md` § PR-21 | PR-19, PR-20 | § PR-21, *Acceptance criteria* |
| PR-22 | `04-pr-15-21.md` § PR-22 | — | § PR-22, *Acceptance criteria* |

PR-13 y PR-14 quedan como historia cerrada. Las dos únicas ramas paralelas de la cola vigente son PR-19 y PR-20, las dos después de PR-18. **PR-22 (paleta) no depende de nada**: la decisión ya está tomada (`04-pr-15-21.md` § Log, L3) y toca un solo archivo, así que puede tomarse en cualquier momento.

**Riesgo alto declarado** (`04-pr-15-21.md`, «Riesgo por PR»): PR-16 revierte una regla de `AGENTS.md` e introduce el paso de build; PR-18 reescribe la máquina de estados que comparten lista, búsqueda y detalle; PR-20 cambia una regla global (`—` → ocultar) y el contrato del detalle. En esos tres, el gate de salida se revisa con más cuidado y no se acepta un check en rojo.

PR-06 y PR-07 son independientes entre sí; PR-13 sólo necesita PR-02. Esos tres son los únicos que se pueden tomar fuera del orden del índice.

## 5. Ciclo de trabajo por PR — el bucle exacto

1. Leé el documento del rango hasta el final (no sólo la sección del PR) y `AGENTS.md` antes de escribir.
2. Implementá **sólo** los archivos que ese PR enumera. Nada fuera de esa lista.
3. Corré sus comandos de verificación, con los permitidos de §3, y mirá la salida: sin criterio observado no hay PR.
4. Commit con Conventional Commits, en inglés, con los tests y la doc de ese comportamiento en el mismo commit.
5. `git push` de `feat/implementation`. Nunca a `main`. Nunca `git push --force`.
6. Un PR por commit, salvo que el documento del PR diga otra cosa. Actualizá la tabla de §7 después del push.
7. Si volvés a `main` por cualquier motivo, no mergees ni rebasees la rama: reportá y detenete.

## 6. Protocolo de bloqueo

Dos intentos máximo por criterio de aceptación que falla. Si sigue fallando: parás ese PR, agregás una entrada en `## Bloqueos` (PR id, criterio citado textual, comando exacto y salida observada, qué intentaste) y seguís con el próximo PR que no dependa de él.
Nunca marques un PR `hecho` con un check en rojo. Nunca debilites un test para que pase.

## 7. Tabla de estado

El agente la actualiza después de cada PR: `pendiente` / `en curso` / `hecho (<hash>)` / `bloqueado`.

| PR | Estado |
| --- | --- |
| PR-01 | hecho (8ed6d63) — criterios de dispositivo diferidos, ver Bloqueos |
| PR-02 | hecho (e0b99ee) |
| PR-03 | hecho (f4cbb6b) |
| PR-04 | hecho (48eb79b) |
| PR-05 | hecho (db21a84) |
| PR-06 | hecho (fcdbacf) |
| PR-07 | hecho (78fb9ae) |
| PR-08 | hecho (5173b29) |
| PR-09 | hecho (fd34e38) |
| PR-10 | hecho (ca4cc64) — paso 5 (simulador/emulador) diferido, ver Bloqueos |
| PR-11 | hecho (8c44412) — paso 7 (recorrido manual) diferido a la Mac, ver Bloqueos |
| PR-12 | hecho (cc20f78) — checklist de dispositivo diferida a la Mac, ver Bloqueos |
| PR-13 | hecho (83befaf) — Swift/Kotlin sin compilar, ver Bloqueos |
| PR-14 | hecho (7c6606f) — íconos y animación sin ver en dispositivo, ver Bloqueos |
| PR-15 | hecho (4285537) |
| PR-16 | hecho (7766f08) — verificado de forma independiente |
| PR-17 | hecho (87e870b) — verificado de forma independiente |
| PR-18 | hecho (b75e1bc) — verificado de forma independiente |
| PR-19 | hecho (4c5b84d) — verificado de forma independiente; 2 columnas apaisadas y scroll largo verificados en dispositivo, los esqueletos y la carga perezosa siguen sin verificar (§11) |
| PR-20 | hecho (ee983c8) |
| PR-21 | hecho (88e554b, db0600d, 02b0b03) — primera mitad verificada de forma independiente |
| PR-22 | hecho (0fcb803) — verificado en dispositivo |
| PR-23 | hecho (9d3c2ea) |
| PR-24 | hecho (c5de8f1, b479ff9) — verificado en dispositivo |

Fuera de la cola quedaron dos cambios del cierre: el renombre visible del producto a **Michi Wiki** (`ede8f3a`) y la alineación de Gradle, AGP y Kotlin con la plantilla de Flutter 3.50.2 (`12a650e`).

## 8. Lo que el humano hace antes de empezar

1. Pushear `main` al remoto.
2. Clonar el repo en el server.
3. `cp .env.example .env` y completar `THECATAPIKEY` en ese archivo local.
4. Dejar credenciales de push (`deploy key` o token con escritura) para que el agente pueda pushear `feat/implementation`.

## 9. Pendientes conocidos, no supuestos

**Resuelto: los dos fixtures existen y están versionados.** La Fase 1 de `plans/test_coverage.md` quedó completa y ninguna sección de la Fase 2 quedó esperándolos:

- `test/fixtures/breeds.json` — copia **sin editar** de los 107 registros reales (verificado: `107` elementos), con `image` ausente en 41, `origin` null en 7 y `life_span` sin separador en 7.
- `test/fixtures/breeds_full_schema.json` — muestra **sintética** de 3 razas con el full breed schema poblado (verificado: `3` elementos), documentada como sintética en `test/fixtures/README.md`.

Regla que sigue vigente: el fixture real no se recorta, no se reformatea y no se regenera en runtime; si el contrato cambia se reemplaza a mano y se revisan los casos que lo leen (2a, 2b y 2g). No se inventan razas ni se achica el fixture en silencio.

## 10. Bloqueos

Una entrada por PR bloqueado, con el formato de §6.

### PR-01 — criterios que requieren dispositivo o build

- Criterios citados: «Un build de **release** (`fvm flutter build apk --dart-define-from-file=.env`) hace el fetch de `/v1/breeds` y muestra las razas», «La app corre en un simulador iOS y en un emulador Android sin excepción en consola» y «El nombre visible bajo el ícono es `Michi Wiki` en las dos plataformas».
- Comando: ninguno ejecutado. `fvm flutter build` y el simulador/emulador están prohibidos en este host (§3 de este archivo y `host-capabilities`).
- Observado: el resto de los criterios sí se verificó: `fvm flutter pub get` OK, `fvm flutter analyze` → `No issues found!`, sin imports de `flutter/material.dart` ni `flutter/cupertino.dart` en `lib/`, sin `web/linux/macos/windows`, permiso `INTERNET` y labels `Michi Wiki` presentes en los archivos. El criterio de `Key('splash-logo')` pertenece al splash (PR-06).
- Necesita una persona: correr en la Mac el build release y los dos arranques. Además, decidir si los criterios de dispositivo se difieren para no frenar PR-02 a PR-05, que dependen de PR-01.


### PR-18 — el valor del debounce se ajusta en dispositivo

- Criterio citado: «La búsqueda se dispara una vez por query estabilizada (`AppDurations.searchDebounce`, ventana de 500–1000 ms) … El valor exacto se ajusta en dispositivo y queda como **parámetro de ajuste abierto** del PR, con su número final anotado en el PR y en `plans/design_system.md`».
- Comando: ninguno ejecutado; probar los extremos de la ventana requiere dispositivo o emulador (§3).
- Observado: el token vive en un solo lugar (`AppDurations.searchDebounce`, **600 ms**), ningún test fija el número —todos leen el token— y `plans/design_system.md` §8 registra el valor inicial, la ventana objetivo y que es parámetro de ajuste. Lo que falta es la sensación real de tecleo en iOS y Android para elegir el número final.
- Necesita una persona: en la Mac, probar 500 ms y 1000 ms en las dos plataformas, elegir el valor y anotarlo en `plans/design_system.md` §8 y en la tabla de estado.
- **Cerrado en dispositivo (2026-12-07):** el usuario probó la búsqueda en las dos plataformas y **600 ms se sintió correcto**, así que ese es el número final y no se corren los extremos 500 ms/1000 ms. El valor vive en el token `AppDurations.searchDebounce` y `plans/design_system.md` §8 lo registra como valor final y decidido; la verificación queda anotada en el punto 9 de §11.

### PR-10 — paso 5 requiere simulador y emulador

- Criterio citado: «Probar en simulador iOS y emulador Android con los mismos datos» (§ PR-10, paso 5).
- Comando: ninguno ejecutado; simulador, emulador y `fvm flutter run` están prohibidos en este host (§3).
- Observado: las dos ramas de cada par (barra, búsqueda, carga, refresco, diálogo, transición) están cubiertas por tests de widget con `TargetPlatform.iOS` y `TargetPlatform.android`; `fvm flutter analyze` → `No issues found!`, `fvm flutter test` → `+162: All tests passed!`. El gesto de swipe nativo de iOS y el aspecto real no se pueden ver sin dispositivo.
- Necesita una persona: correr la app en la Mac sobre un simulador iOS y un emulador Android y confirmar el aspecto y el gesto de volver.
- Nota de diseño: el diálogo de error adaptativo (criterio de PR-10) reemplaza el botón inline de `design_system.md` §6; ese documento no se editó.

### PR-11 — paso 7 requiere simulador y emulador

- Criterio citado: «Recorrido manual en ambas plataformas con red apagada y encendida» (§ PR-11, paso 7).
- Comando: ninguno ejecutado; simulador, emulador y `fvm flutter run` están prohibidos en este host (§3).
- Observado: estados, cooldown de 429, refresco ignorado en vuelo y `Semantics` están cubiertos por tests de widget; `fvm flutter analyze` → `No issues found!`, `fvm flutter test` → `+189: All tests passed!`.
- Cobertura: **global 91.12 %**, medido con el gate global (`cover check --min-coverage 80`) sobre `coverage/lcov.info`. El gate estricto por ámbito `fvm dart run tool/coverage_scope_check.dart` (creado en esta pasada, `plans/test_coverage.md` Fase 3) se corrió sobre la última corrida de `fvm flutter test --coverage` (248 casos, `+248: All tests passed!`) y dio:

  | Ámbito | Líneas | Cubiertas | Cobertura | Mínimo | Resultado |
  | --- | --- | --- | --- | --- | --- |
  | global (`lib/`) | 935 | 853 | 91.23 % | 80 % | pasa |
  | `lib/core/` | 260 | 192 | **73.85 %** | 90 % | **falla** |
  | `lib/features/breeds/{data,application}/` | 45 | 41 | 91.11 % | 90 % | pasa |

  El script sale con código 1 mientras `lib/core/` siga por debajo. Los archivos que hundan ese ámbito, de menor a mayor cobertura: `http_client_provider.dart` 0/3, `env_keys.dart` 1/7, `app_exceptions.dart` 4/10, `app_spacing.dart` 12/22, `app_colors.dart` 23/40, `breed.dart` 42/57 y `app_typography.dart` 33/42. **No se tocó `lib/` en esta pasada**: cerrar ese 90 % es trabajo pendiente (tests sobre los tokens de tema, `app_exceptions` y los caminos de error de `env_keys`/`http_client_provider`), no un cambio de umbral.
- **Cobertura: cerrada en PR-21.** Con los tests que faltaban (tokens de tema, `app_exceptions`, los caminos de error de `env_keys` y `http_client_provider`, y el canal nativo) y **sin bajar ningún umbral**, la última medición del árbol final es:

  | Ámbito | Líneas | Cubiertas | Cobertura | Mínimo | Resultado |
  | --- | --- | --- | --- | --- | --- |
  | global (`lib/`) | 1156 | 1135 | 98.18 % | 80 % | pasa |
  | `lib/core/` | 264 | 259 | **98.11 %** | 90 % | pasa |
  | `lib/features/breeds/{data,application}/` | 132 | 129 | 97.73 % | 90 % | pasa |

  `fvm dart run tool/coverage_scope_check.dart` sale en 0 y `fvm flutter test` cierra en `+339: All tests passed!`. El desglose por archivo y la política de tests están en `plans/test_coverage.md`.
- Necesita una persona: en la Mac, recorrer la app en iOS y Android con red apagada y encendida, y probar un lector de pantalla real (VoiceOver / TalkBack).
- Nota: al llegar el contador a 0 el mensaje dice «…en 0 s.» con el botón ya habilitado; si se prefiere otro texto es una rama de `ErrorView.messageFor` y su test.

### PR-12 — verificación en clon limpio y en dispositivos

- Criterios citados: «Verificar el README desde cero en un clon limpio: … `fvm flutter run --dart-define-from-file=.env -d <id>` en iOS y Android», «La app corre en un simulador iOS **y** en un emulador Android con los mismos datos y las dos ramas adaptativas visibles (FR-7)» y «Splash (`Michi Wiki` + logo, ~1,2 s), landing con búsqueda por nombre, y detalle con foto fija recorridos en las dos plataformas».
- Comando: ninguno ejecutado; `fvm flutter run`, simulador y emulador están prohibidos en este host (§3).
- Observado: el README de esa pasada se reescribió con los pasos `pub get → analyze → test → run` y citaba ambas URLs; **en PR-21 se reescribió otra vez** con el código ya terminado (paginación, búsqueda en el servidor, detalle por `id`, caché, `build_runner` en el ciclo de desarrollo, gates de cobertura y la URL del repositorio). `fvm flutter analyze` → `No issues found!`; `fvm flutter test` → `+339: All tests passed!` en la última corrida.
- Necesita una persona: en la Mac, probar el clon limpio con y sin `.env`, correr en iOS y Android, y **confirmar que `https://github.com/danielsneira/michi-wiki` sea el repositorio público** que se entrega. La URL ya figura en la sección «Repositorio y publicación» del README; lo que falta es la verificación de visibilidad, no pegarla.
- Cobertura: ya no es un pendiente sin medir. Los dos gates se corren con `fvm flutter test --coverage` + `cover check --min-coverage 80 --exclude-generated` + `tool/coverage_scope_check.dart`; la última medición está en la entrada de PR-11 (global 98.18 %, `lib/core/` 98.11 %, `breeds/{data,application}` 97.73 %, los tres por encima de su mínimo).

### PR-13 — handlers nativos sin compilar ni ejecutar

- Criterio citado: «Implementa `isPowerSaveMode` devolviendo `ProcessInfo.processInfo.isLowPowerModeEnabled`» (iOS) y «leyendo `(getSystemService(Context.POWER_SERVICE) as PowerManager).isPowerSaveMode`» (Android).
- Comando: ninguno ejecutado; compilar Swift/Kotlin exige `fvm flutter build`/Xcode/Gradle, prohibidos en este host (§3).
- Observado: el wrapper Dart, el fallback a `false` y el consumo en `AppNetworkImage` están cubiertos por tests con `TestDefaultBinaryMessengerBinding`; `fvm flutter analyze` → `No issues found!`, `fvm flutter test` → `+209: All tests passed!`. El nombre del canal y del método coinciden en los tres lenguajes (verificado con `grep`).
- Necesita una persona: en la Mac, compilar y correr en iOS y Android, activar el modo ahorro de energía y confirmar que `isPowerSaveMode` devuelve `true`. Revisar en particular `engineBridge.applicationRegistrar.messenger()` en `AppDelegate.swift`, que se escribió contra la plantilla de Flutter 3.50.2 sin poder compilarla.

### PR-14 — ícono y animación sin ver en dispositivo

- Criterio citado: «Verificar el icono en simulador y emulador, incluyendo el adaptativo en Android» (§ PR-14, paso 5) y «El nombre visible bajo el icono sigue siendo `Michi Wiki` en las dos plataformas».
- Comando: ninguno ejecutado para la parte visual; simulador, emulador y `fvm flutter run` están prohibidos en este host (§3). Sí se corrió `fvm dart run flutter_launcher_icons`, que no compila nada, y se commitearon los artefactos generados.
- Observado: íconos de iOS y Android generados desde `assets/images/icono-app.png` (fondo adaptativo `#FFFFFF`, `remove_alpha_ios: true`); `android:label` sigue en `Michi Wiki`. El splash anima con `AnimationController` y respeta `disableAnimations`; `fvm flutter analyze` → `No issues found!`, `fvm flutter test` → `+213: All tests passed!`.
- Necesita una persona: en la Mac, ver el ícono en un simulador iOS y en un emulador Android (incluido el adaptativo), y la animación del splash en dispositivo. El generador también reescribió dos líneas de `ios/Runner.xcodeproj/project.pbxproj` (`ASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS = AppIcon`), que revertí por no pertenecer al ícono; si Xcode lo pide, se reaplica allá.
- Nota: el fondo adaptativo `#FFFFFF` es un literal en `pubspec.yaml` (configuración del generador, fuera de `lib/`), equivalente al token `surface`.

## 11. Auditoría final (Opus 5.5 y jueces) — estado

Corregidos en `783f891`, con tests: tema Cupertino conectado (PR-02), corte de 1024 px (PR-08), texto de vacío sin búsqueda (PR-08), 403 sin reintento (PR-07), primer frame del 429 en 60 s (PR-11), semántica de la foto sin imagen (PR-11), prefetch sólo con el ahorro de energía resuelto (PR-13) y README (PR-12). `fvm flutter analyze` → `No issues found!`; `fvm flutter test` → `+230: All tests passed!`.

Cobertura de la auditoría: Opus leyó PR-01 a PR-05, el README y PR-09 a PR-11; PR-06 a PR-08 y PR-13 a PR-14 los cubrieron `jd-judge-a` y `jd-judge-b`, porque Opus devolvió salida vacía dos veces en esos tramos.

### Decisiones de diseño: se resuelven en la Mac

Son contradicciones entre documentos (plan, mockup, `design_system.md`, `scope.md`). Se deciden mirando la app corriendo en simulador y emulador, cuando haya acceso a la Mac. Hasta entonces el código queda como está.

1. Landing: barra con `Michi Wiki` (mockup y PR-10) o sin barra (hoy).
2. Carga: placeholders de lista (`scope.md`, `design_system.md`) o spinner (criterio de PR-08).
3. Splash: sin escala y 200 ms (`design_system.md`) o fade/escala de 320 ms (plan de PR-14, hoy).
4. `TargetPlatform` en `app_router.dart`: mover a `adaptive.dart` o aprobar la excepción (hoy documentada en un comentario).
5. Ahorro de energía: leído una vez por sesión (hoy) o reactivo al cambio.

### Lista única para la Mac

Verificación visual y de dispositivo, en un solo lugar. Todo lo demás está verificado por el agente con `fvm flutter analyze`, la suite y los dos gates de cobertura (§10, PR-11).

**Verificado en dispositivo por la persona el 2026-12-07:** las 2 columnas en un teléfono apaisado y una pasada larga de scroll con esqueletos y el catálogo real (punto 7), la nitidez de la ilustración del gato en el splash a 2x/3x (punto 10), el debounce de 600 ms «como está» (punto 9, que cierra su entrada de §10), el nombre **Michi Wiki** bajo el ícono en Android e iOS (punto 1), los avisos de fallo en la búsqueda, la página siguiente y el refresco del detalle (punto 3) y la paleta ginger tabby sobre crema (punto 8). El resto de la app lo recorrió y lo dio por bueno: «el resto está bien», así que los puntos 2, 4, 5 y 6 quedan por buenos y no se repiten como tarea.

**Pendiente de una persona:**

- **Punto 11** — confirmar que `https://github.com/danielsneira/michi-wiki` sea público antes de enviar la URL.
- Decidir el merge de `develop` → `main`; `main` sigue en `9b1520c`.

**Detalle conocido, aceptado:** `CFBundleName` en `ios/Runner/Info.plist` sigue siendo `michi_wiki`; el nombre que se ve bajo el ícono ya es **Michi Wiki** en las dos plataformas y la persona lo dio por bueno, así que no es una tarea.

1. **PR-01** — build de release (`fvm flutter build apk --dart-define-from-file=.env`), arranque en simulador iOS y emulador Android, y nombre `Michi Wiki` bajo el ícono. **Nombre verificado en dispositivo el 2026-12-07.**
2. **PR-10** — barra, búsqueda, indicador, refresco y diálogo en las dos plataformas, incluido el gesto nativo de volver en iOS. Dado por bueno en el recorrido en dispositivo del 2026-12-07.
3. **PR-11** — recorrido manual con red apagada y encendida, y un lector de pantalla real (VoiceOver / TalkBack). **Los avisos de fallo con la red apagada quedaron verificados el 2026-12-07**; el lector de pantalla real no se revisó y no es un pendiente de esta entrega.
4. **PR-12** — clon limpio con y sin `.env`, y arranque en las dos plataformas. Dado por bueno en el recorrido en dispositivo del 2026-12-07.
5. **PR-13** — compilar y correr con el modo ahorro de energía activo, y confirmar que `isPowerSaveMode` devuelve `true`. Dado por bueno en el recorrido en dispositivo del 2026-12-07.
6. **PR-14** — ícono en simulador y emulador (incluido el adaptativo de Android) y animación del splash. Dado por bueno en el recorrido en dispositivo del 2026-12-07.
7. **PR-19** — scroll infinito con el catálogo real (doble disparo en el borde, salto de alto al llegar los esqueletos) y las 2 columnas de landscape en un teléfono apaisado. **Las 2 columnas y una pasada larga de scroll con esqueletos quedaron verificadas el 2026-12-07.**
8. **PR-22** — paleta ginger tabby sobre crema en dispositivo: fondo, acento y estados de la tarjeta contra el mockup aprobado. **Verificada el 2026-12-07.**
9. **Debounce (PR-18)** — **verificado el 2026-12-07**: 600 ms se siente correcto «como está» en las dos plataformas y queda como número final; los extremos 500 ms/1000 ms no se prueban porque no hacen falta. Cierra la entrada de §10 sobre este ajuste; `plans/design_system.md` §8 registra 600 ms como valor final.
10. **Nitidez de la ilustración del gato** — el splash y el placeholder de foto usan el mismo asset; **el splash quedó verificado el 2026-12-07: se ve nítido a 2x/3x** y no hace falta subir la resolución del asset.
11. **Confirmar que el repositorio público sea `https://github.com/danielsneira/michi-wiki`** y que su visibilidad sea pública antes de enviar la URL.

Las cinco decisiones de diseño de arriba quedaron resueltas como están: la app se vio corriendo en dispositivo y el resultado se dio por bueno el 2026-12-07, así que no se cambia el código por ellas.
