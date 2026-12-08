# Test fixtures — what each file is

## `breeds.json` — the real payload, measured

A byte-for-byte copy of a real `GET /v1/breeds` response: 107 breeds, measured 2026-12-05 and
recorded in [docs/api-contract.md](../../docs/api-contract.md) under "The `Breed` payload".

It is not trimmed, reordered or reformatted, because its value is the oddities of the real
contract: `image` absent in 41 of 107, `reference_image_id` null in the same 41, `origin` null
in 7, `life_span` without a separator in 7, and the one corrupt `Caracat` record.

Read by `test/core/models/breed_test.dart`, `test/core/models/breed_serialization_test.dart`,
`test/core/network/breeds_api_test.dart` and
`test/features/breeds/presentation/breed_detail_info_test.dart`.

## `breeds_full_schema.json` — synthetic, never measured

The three records are **invented**. No paid-plan account was involved and the full breed schema
has never been measured; see "Why `intelligence` and `adaptability` are absent" in
[docs/api-contract.md](../../docs/api-contract.md).

Each record starts from the real breed with the same `id` in `breeds.json` — same fields, same
values — and adds the full-schema fields by hand with plausible values in the 1–5 range:

| `id` | Added | Exercises |
| --- | --- | --- |
| `abys` | the whole schema, 20 extra keys | `intelligence` and `adaptability` both present |
| `amer` | `intelligence` only | one score present, the other absent |
| `cara` | nothing | a real free-plan record, no scores at all |

This file is **never evidence of the live contract**: it exists only to reach the branch where
`intelligence`/`adaptability` arrive with a value, which the free plan never sends. Read by
`test/core/models/breed_test.dart`.
