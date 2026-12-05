# Fixtures de test — origen de cada archivo

## `breeds.json` — payload real, medido

Copia **byte a byte** de la respuesta real de `GET /v1/breeds` (107 razas, medido el
2026-12-05, `plans/api_reference.md` §8). No se recorta ni se reformatea: su valor está en
conservar las rarezas del contrato real (`image` ausente en 41/107, `origin` null en 7,
`life_span` sin separador en 7). Lo leen `test/core/models/breed_test.dart` (2a) y
`test/core/network/breeds_api_test.dart` (2b).

## `breeds_full_schema.json` — muestra sintética, NO medida

Los 3 registros son **sintéticos**. No hubo ninguna cuenta de plan pago: el full breed
schema nunca se midió (`plans/api_reference.md` §9). Cada registro parte de una raza real
de `breeds.json` y le agrega los campos del full schema a mano, con valores plausibles del
rango 1–5. **Nunca se cita como evidencia del contrato vivo**: existe sólo para ejercitar
la rama donde `intelligence`/`adaptability` vienen con valor. Lo leen
`test/core/models/breed_test.dart` (2a) y
`test/features/breeds/presentation/breed_detail_screen_test.dart` (2g); los `testBreeds`
con valor presente de `test/helpers/fakes.dart` salen de acá.
