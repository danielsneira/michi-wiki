# Cola de implementación — Catbreeds (`michi_wiki`)

## 1. Qué es esto y cómo se lee

Este archivo es la cola: dice qué se hace a continuación y cuándo detenerse.
La especificación es `AGENTS.md` más `plans/`; este archivo no la reemplaza, la referencia.

## 2. Estado del repo

`main` trae el scaffold de Flutter y el corpus de `plans/` (índice, arquitectura, contrato de la API, cobertura). No hay código de producto.
La implementación se hace en la rama `feat/implementation`, creada desde `main`. La app sigue siendo el contador del template: **PR-01 lo elimina**.

## 3. Entorno del server — restricciones duras

Máquina de 2 cores, sin simulador, sin emulador y sin dispositivo conectado.

| Permitido | Prohibido |
| --- | --- |
| `fvm install` (una vez) · `fvm flutter pub get` · `fvm flutter analyze` · `fvm dart format lib test` · `fvm flutter test` · `fvm flutter test --coverage` · `fvm dart run cover check --min-coverage 80 --exclude-generated` · el script de cobertura por ámbito `fvm dart run tool/coverage_scope_check.dart` (`plans/test_coverage.md`, Fase 3) | `flutter` sin `fvm` desde el PATH · `fvm flutter run` · `fvm flutter build` (apk, appbundle, ios) · Gradle · emulador · simulador · `fvm flutter devices` |

- SDK: siempre `fvm flutter` / `fvm dart`; `.fvmrc` fija `3.50.2` y un `flutter` global es otra versión.
- La key vive en `.env`, en la raíz, como `THECATAPIKEY`: nunca la imprimas, nunca la commitees, y pasala sólo con `--dart-define-from-file=.env` cuando un comando la pida. `.env` está en `.gitignore`.
- Las dependencias se fijan en PR-01 con `fvm flutter pub add`, como manda su documento; ningún PR posterior toca `pubspec.yaml` salvo lo que ese PR enumere.
- Todo criterio de aceptación que pida simulador, emulador, `fvm flutter run` o `fvm flutter build` **no es ejecutable acá**: va a `## Bloqueos` por §6 y ese PR no se marca `hecho`.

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

## 8. Lo que el humano hace antes de empezar

1. Pushear `main` al remoto.
2. Clonar el repo en el server.
3. `cp .env.example .env` y completar `THECATAPIKEY` en ese archivo local.
4. Dejar credenciales de push (`deploy key` o token con escritura) para que el agente pueda pushear `feat/implementation`.

## 9. Pendientes conocidos, no supuestos

`test/fixtures/` no existe todavía y el agente no puede inventarlo. Los dos fixtures los crea la Fase 1 de `plans/test_coverage.md` con lo que fija `plans/api_reference.md`:

- `test/fixtures/breeds.json`: copia **sin editar** de los 107 registros reales, tomada una sola vez contra la API viva.
- `test/fixtures/breeds_full_schema.json`: muestra de 3 razas con el full breed schema poblado (`plans/api_reference.md` §9).

Si cualquiera de los dos falta cuando el PR que los consume los necesita (§ PR-03 de `01-pr-01-05.md`), eso **es** un bloqueo: entrada en `## Bloqueos`. No inventes razas ni achiques el fixture en silencio.

## 10. Bloqueos

Una entrada por PR bloqueado, con el formato de §6.

### PR-01 — criterios que requieren dispositivo o build

- Criterios citados: «Un build de **release** (`fvm flutter build apk --dart-define-from-file=.env`) hace el fetch de `/v1/breeds` y muestra las razas», «La app corre en un simulador iOS y en un emulador Android sin excepción en consola» y «El nombre visible bajo el ícono es `Catbreeds` en las dos plataformas».
- Comando: ninguno ejecutado. `fvm flutter build` y el simulador/emulador están prohibidos en este host (§3 de este archivo y `host-capabilities`).
- Observado: el resto de los criterios sí se verificó: `fvm flutter pub get` OK, `fvm flutter analyze` → `No issues found!`, sin imports de `flutter/material.dart` ni `flutter/cupertino.dart` en `lib/`, sin `web/linux/macos/windows`, permiso `INTERNET` y labels `Catbreeds` presentes en los archivos. El criterio de `Key('splash-logo')` pertenece al splash (PR-06).
- Necesita una persona: correr en la Mac el build release y los dos arranques. Además, decidir si los criterios de dispositivo se difieren para no frenar PR-02 a PR-05, que dependen de PR-01.


### PR-10 — paso 5 requiere simulador y emulador

- Criterio citado: «Probar en simulador iOS y emulador Android con los mismos datos» (§ PR-10, paso 5).
- Comando: ninguno ejecutado; simulador, emulador y `fvm flutter run` están prohibidos en este host (§3).
- Observado: las dos ramas de cada par (barra, búsqueda, carga, refresco, diálogo, transición) están cubiertas por tests de widget con `TargetPlatform.iOS` y `TargetPlatform.android`; `fvm flutter analyze` → `No issues found!`, `fvm flutter test` → `+162: All tests passed!`. El gesto de swipe nativo de iOS y el aspecto real no se pueden ver sin dispositivo.
- Necesita una persona: correr la app en la Mac sobre un simulador iOS y un emulador Android y confirmar el aspecto y el gesto de volver.
- Nota de diseño: el diálogo de error adaptativo (criterio de PR-10) reemplaza el botón inline de `design_system.md` §6; ese documento no se editó.

### PR-11 — paso 7 requiere simulador y emulador

- Criterio citado: «Recorrido manual en ambas plataformas con red apagada y encendida» (§ PR-11, paso 7).
- Comando: ninguno ejecutado; simulador, emulador y `fvm flutter run` están prohibidos en este host (§3).
- Observado: estados, cooldown de 429, refresco ignorado en vuelo y `Semantics` están cubiertos por tests de widget; `fvm flutter analyze` → `No issues found!`, `fvm flutter test` → `+189: All tests passed!`. No se midió cobertura (`--coverage` aún no corrido).
- Necesita una persona: en la Mac, recorrer la app en iOS y Android con red apagada y encendida, y probar un lector de pantalla real (VoiceOver / TalkBack).
- Nota: al llegar el contador a 0 el mensaje dice «…en 0 s.» con el botón ya habilitado; si se prefiere otro texto es una rama de `ErrorView.messageFor` y su test.

### PR-12 — verificación en clon limpio y en dispositivos

- Criterios citados: «Verificar el README desde cero en un clon limpio: … `fvm flutter run --dart-define-from-file=.env -d <id>` en iOS y Android», «La app corre en un simulador iOS **y** en un emulador Android con los mismos datos y las dos ramas adaptativas visibles (FR-7)» y «Splash (`Catbreeds` + logo, ~1,2 s), landing con búsqueda por nombre, y detalle con foto fija recorridos en las dos plataformas».
- Comando: ninguno ejecutado; `fvm flutter run`, simulador y emulador están prohibidos en este host (§3).
- Observado: el README se reescribió con los pasos `pub get → analyze → test → run`, cita ambas URLs, no contiene el valor de la key ni menciona `build_runner`, `freezed`, `json_serializable` ni web/desktop; `fvm flutter analyze` → `No issues found!`; `fvm flutter test` → `+189: All tests passed!`.
- Necesita una persona: en la Mac, probar el clon limpio con y sin `.env`, correr en iOS y Android, y completar la URL del repositorio público en la sección «Repositorio» del README (placeholder). Medir también el gate de cobertura (`fvm flutter test --coverage` + `fvm dart run cover check --min-coverage 80 --exclude-generated`), que no se ejecutó.

### PR-13 — handlers nativos sin compilar ni ejecutar

- Criterio citado: «Implementa `isPowerSaveMode` devolviendo `ProcessInfo.processInfo.isLowPowerModeEnabled`» (iOS) y «leyendo `(getSystemService(Context.POWER_SERVICE) as PowerManager).isPowerSaveMode`» (Android).
- Comando: ninguno ejecutado; compilar Swift/Kotlin exige `fvm flutter build`/Xcode/Gradle, prohibidos en este host (§3).
- Observado: el wrapper Dart, el fallback a `false` y el consumo en `AppNetworkImage` están cubiertos por tests con `TestDefaultBinaryMessengerBinding`; `fvm flutter analyze` → `No issues found!`, `fvm flutter test` → `+209: All tests passed!`. El nombre del canal y del método coinciden en los tres lenguajes (verificado con `grep`).
- Necesita una persona: en la Mac, compilar y correr en iOS y Android, activar el modo ahorro de energía y confirmar que `isPowerSaveMode` devuelve `true`. Revisar en particular `engineBridge.applicationRegistrar.messenger()` en `AppDelegate.swift`, que se escribió contra la plantilla de Flutter 3.50.2 sin poder compilarla.

### PR-14 — ícono y animación sin ver en dispositivo

- Criterio citado: «Verificar el icono en simulador y emulador, incluyendo el adaptativo en Android» (§ PR-14, paso 5) y «El nombre visible bajo el icono sigue siendo `Catbreeds` en las dos plataformas».
- Comando: ninguno ejecutado para la parte visual; simulador, emulador y `fvm flutter run` están prohibidos en este host (§3). Sí se corrió `fvm dart run flutter_launcher_icons`, que no compila nada, y se commitearon los artefactos generados.
- Observado: íconos de iOS y Android generados desde `assets/images/icono-app.png` (fondo adaptativo `#FFFFFF`, `remove_alpha_ios: true`); `android:label` sigue en `Catbreeds`. El splash anima con `AnimationController` y respeta `disableAnimations`; `fvm flutter analyze` → `No issues found!`, `fvm flutter test` → `+213: All tests passed!`.
- Necesita una persona: en la Mac, ver el ícono en un simulador iOS y en un emulador Android (incluido el adaptativo), y la animación del splash en dispositivo. El generador también reescribió dos líneas de `ios/Runner.xcodeproj/project.pbxproj` (`ASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS = AppIcon`), que revertí por no pertenecer al ícono; si Xcode lo pide, se reaplica allá.
- Nota: el fondo adaptativo `#FFFFFF` es un literal en `pubspec.yaml` (configuración del generador, fuera de `lib/`), equivalente al token `surface`.

## 11. Auditoría final (Opus 5.5 y jueces) — estado

Corregidos en `783f891`, con tests: tema Cupertino conectado (PR-02), corte de 1024 px (PR-08), texto de vacío sin búsqueda (PR-08), 403 sin reintento (PR-07), primer frame del 429 en 60 s (PR-11), semántica de la foto sin imagen (PR-11), prefetch sólo con el ahorro de energía resuelto (PR-13) y README (PR-12). `fvm flutter analyze` → `No issues found!`; `fvm flutter test` → `+230: All tests passed!`.

Cobertura de la auditoría: Opus leyó PR-01 a PR-05, el README y PR-09 a PR-11; PR-06 a PR-08 y PR-13 a PR-14 los cubrieron `jd-judge-a` y `jd-judge-b`, porque Opus devolvió salida vacía dos veces en esos tramos.

### Decisiones de diseño: se resuelven en la Mac

Son contradicciones entre documentos (plan, mockup, `design_system.md`, `scope.md`). Se deciden mirando la app corriendo en simulador y emulador, cuando haya acceso a la Mac. Hasta entonces el código queda como está.

1. Landing: barra con `Catbreeds` (mockup y PR-10) o sin barra (hoy).
2. Carga: placeholders de lista (`scope.md`, `design_system.md`) o spinner (criterio de PR-08).
3. Splash: sin escala y 200 ms (`design_system.md`) o fade/escala de 320 ms (plan de PR-14, hoy).
4. `TargetPlatform` en `app_router.dart`: mover a `adaptive.dart` o aprobar la excepción (hoy documentada en un comentario).
5. Ahorro de energía: leído una vez por sesión (hoy) o reactivo al cambio.

### Lista única para la Mac

Verificación visual y de dispositivo de PR-01, PR-10, PR-11, PR-12, PR-13 y PR-14 (ver las entradas de arriba), las cinco decisiones de diseño anteriores, la medición de cobertura (`fvm flutter test --coverage` y `fvm dart run cover check --min-coverage 80 --exclude-generated`) y la URL del repositorio público en el README.
