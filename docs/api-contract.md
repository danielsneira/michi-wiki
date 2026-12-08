# API contract

What TheCatAPI actually returns, measured against the live endpoint with free-plan accounts, and what the app does with it. This file wins over any summary elsewhere in the repo.

Do not re-derive it by probing the API on every change, and do not "improve" it from memory of other endpoints. When it changes, re-measure and update this file.

## Authentication

| Form | Result |
| --- | --- |
| Header `x-api-key: <key>` | `200`, full payload |
| Query param `?api_key=<key>` | `200`, byte-identical body |

The app uses the header. The query param would put the key inside the URL, and from there into logs, cache keys and any `toString()` of a request.

A missing or invalid key is **`403`**, not `401`:

```http
HTTP/2 403
{"statusCode":403,"message":"Authentication required. Please provide a valid API key.","error":"Forbidden"}
```

The app has no login and no session, so a `403` is always a configuration problem: the key is missing or invalid. It is mapped to `ServerException(403, 'auth')` and the UI shows the authentication text with no retry action.

The key comes from `THECATAPIKEY`, compiled in with `--dart-define-from-file=.env`, and exists in exactly one Dart file. Nothing in the repo prints it; when a shell command needs it, the `.env` is loaded with `set -a; . ./.env; set +a` inside that command.

## Endpoints

| Endpoint | Response shape | Observed status | Used by |
| --- | --- | --- | --- |
| `GET /v1/breeds` | JSON array; 107 objects total, or the requested block with `limit`/`page` | `200`; `400` with `limit` outside `1..1000`; `403` without a key | The paginated list |
| `GET /v1/breeds/search` | JSON array of **complete** records (same 18 keys) | `200`; `400` with `q` empty or over 30 characters, and with `limit` > 100 | The search |
| `GET /v1/breeds/{id}` | A **single object**, not an array | `200`; `404` `"Breed not found"` | The detail refresh |
| Any other path | Error object | `404` `"Cannot GET /v1/…"` | Not used |

Error bodies share a shape across `400`, `403` and `404`: `error`, `message` (a string **or an array of strings**), `path`, `statusCode`, `timestamp`. A `404` for an unknown breed and a `404` for an unknown path differ only by `message`; for the app both are `ServerException(404)`.

### Localisation: `?lang=` is premium-only

Measured 2026-12-07 on the free plan: `?lang=es`, `?lang=it` and `?lang=xx` all answer `403` `"Translations and localisations are available for premium accounts only"`, while `?lang=en` answers `200`. The API cannot localise on this plan, so the client **never sends `lang`** and the product is English-only: UI copy and breed data are both English, with no language switch and no l10n framework.

### Pagination on `/v1/breeds`

**`page` is zero-based.** `limit=5&page=0` returns the first five breeds; `page=1` returns the next five, and they are different, consecutive blocks.

| Fact | Value |
| --- | --- |
| Page size used by the app | 25 (`breedsPageSize`), so 107 breeds are five pages |
| Past the end | `200` with `[]` and the usual headers. The end is never a status code |
| `limit` out of range | `400` with a validation message, never a clamp: `limit must not be less than 1`, `limit must not be greater than 1000` |
| Defaults | Without parameters the server reports `pagination-page: 0` and `pagination-limit: 1000`. A missing `page` equals `page=0` |

Headers on every `/v1/breeds` response, including the past-the-end one:

| Header | Measured value | Use in the app |
| --- | --- | --- |
| `pagination-count` | `107` | `BreedsPage.totalCount`, and the only source of `hasMore` on the list: `items.length < totalCount` |
| `pagination-page` | the `page` that was sent, unnormalized | Parsed; not used to compute `hasMore` |
| `pagination-limit` | the **effective** limit (`5`, `1`, `1000` when not sent) | Parsed; the app compares against the limit it asked for, not against this header |
| `cache-control` | `public, max-age=600, s-maxage=3600` | The server caches 10 minutes at the edge. The app's 1-hour in-memory cache is its own decision |
| `access-control-expose-headers` | `Pagination-Count, Pagination-Page, Pagination-Limit` | Why the three headers are readable at all |

A header that is absent or negative degrades to what was requested and leaves `totalCount` in `null`; the app never invents a total.

### Search on `/v1/breeds/search`

- **`q` is 1 to 30 characters.** `?q=` → `400`; 31 characters → `400`. A partial, **case-insensitive substring** match on the name: `q=eng` finds `beng`, `sere` and `suph`; `q=BENG` returns the same as `q=beng`.
- **A missing `q` is `200` with 10 breeds.** That is the trap: those ten are not a result. The app never calls the search without a non-empty `q`; an empty field goes back to the paginated list.
- **`q=zzzz` is `200` with `[]`.** An empty result is data, not an error, and the UI renders the empty state.
- **`limit` is 1 to 100, default 10.** `limit=101` → `400`. The app sends its own page size.
- **`page` is zero-based and paginates**, with the same semantics as `/breeds`.
- **No `pagination-*` headers were observed on the search.** The client therefore cannot depend on them: the end of a search is a page that came back short (`items.length < limit`), and `totalCount` stays unknown.
- **`order` has no observable effect on the free plan** (`desc` and `random` returned the same ids) and is not sent.
- **`breed_groups` filters** (`q=a&breed_groups=Rex` → three breeds) and is not used. `exclude_breed_groups` is documented but unmeasured.
- Results are **complete records**: the card can paint from them and seed the detail without an extra request.

### Detail on `/v1/breeds/{id}`

- Returns a **single object** with the same 18 top-level keys as the list, `image` included when the breed has one. Any code that expects a list is wrong.
- An unknown id is `404` `{"message":"Breed not found"}`.
- It carries nothing the list does not: seeding the screen from memory and refreshing with this call is a UX and freshness decision, not a data need.
- The object is parsed by `BreedsApi.fetchById`; a body that is a list is a `ParseException`.

## The `Breed` payload

Measured over all 107 breeds. "Null/absent" distinguishes the two: `null` is a present key with a null value, **absent** is a key that is not in the object.

| Field | JSON type | Null/absent (of 107) | Modelled | Why |
| --- | --- | --- | --- | --- |
| `id` | `String` | 0 / 0 | Yes → `String` | Identity; it is the `:id` of the detail route |
| `name` | `String` | 0 / 0 | Yes → `String` | Card and detail heading; also what the search matches |
| `description` | `String` | 0 / 0 | Yes → `String` | Detail body text |
| `temperament` | `String` | 0 / 0 | Yes → `String` | Comma-separated list, shown as it arrives; the card's second foot cell, because it is present in 107/107 while `intelligence` is present in 0/107 |
| `origin` | `String` | **7 null**, 0 absent | Yes → `String?` | A missing country is `null`, never `''` |
| `life_span` | `String` | 0 / 0 | Yes → `String` | Free text: `"14-17"` in 100 records and a bare `"1"`, `"4"`, `"5"` in 7 |
| `intelligence` | absent | **absent in 107/107** | Yes → `int?` | The key does not exist on a free-plan account; see below |
| `adaptability` | absent | **absent in 107/107** | Yes → `int?` | Same reason |
| `image` | `Object` | **absent in 41/107**, 0 null | Yes (nested) | When there is no photo the key is simply not there |
| `image.url` | `String` | 0 null when present | Yes → `imageUrl` | The image the app downloads |
| `image.width` / `image.height` | `int` | 0 null when present | Yes → `imageWidth` / `imageHeight` | Lets the UI reserve the ratio before downloading |
| `image.id` | `String` | — | No | Redundant with `image.url` |
| `reference_image_id` | `String` | null in the same 41 | No | Verified: it is null whenever `image` is absent, so it is **not** a fallback |
| `bred_for`, `perfect_for` | `null` | null in 107/107 | No | No value in the payload |
| `weight`, `height` | object of strings | 0 null | No | Ranges as strings, with no place in the design |
| `breed_group` | `String` | 7 null | No | Available in 100, no slot in the UI |
| `country_code`, `country_codes` | `String` | 7 null | No | `origin` already covers the displayed data. `country_codes` is a **String**, not an array |
| `history`, `alt_names` | `String` | 7 null / absent in 52 | No | No place in the design |
| `species_id` | `String` | 0 / 0 | No | `"1"` in all 107; discriminates nothing |

Everything in the "No" column is listed with its real type so a future screen knows what is there. Adding one to the model is a new decision, not a discovery.

### Why `intelligence` and `adaptability` are absent

The gate is the **account plan**, not the credential. Two independent free-plan keys, from two different accounts, both returned `200` with 107 breeds, the same 18 top-level keys and **0/107** occurrences of either field. A valid free-plan key will never return them.

Consequences, all of which the current code already respects:

- The model declares them `int?`, so a paid account needs no migration and no recompile.
- The UI decides **per record**, not per account: a value means the row is drawn; no value means the row, its label and its space do not exist.
- They are never invented, never derived from `temperament`, never hardcoded per breed.
- The card foot therefore pairs `origin` with `temperament` (107/107) rather than with `intelligence` (0/107): the free plan would otherwise leave the foot of a breed without origin empty.
- The other eleven 1–5 scores and the booleans of the "full breed schema" are not modelled; they reach the map, get discarded, and showing them would be a new product decision.

### Missing, corrupt and free-form data

1. **41 of 107 breeds have no photo.** The key is absent, not `null`, not `{}`. Rendering: a breed without `image` gets the design-system placeholder (the cat illustration, static, low opacity); a photo that exists and fails to download shows the splash logo. Two different states, never a hole, never a shorter card.
2. **`origin` is `null` in 7 of 107.** The row is not drawn.
3. **`life_span` is free text.** Seven breeds carry a bare `"1"`, `"4"` or `"5"`. It is shown raw: not parsed to an int, not split into a range, not "fixed".
4. **One record is corrupt.** `Caracat`'s `description` ends with the numeric tail of the columns that follow it in the payload, and its `weight`/`height` carry shifted phrases. The app trims that numeric tail from the description and shows the rest; `weight` and `height` are not modelled, so the shifted values never reach the screen. Nothing else is repaired.

## Limits: 10 requests per minute

The free plan allows **10 requests per minute**; excess answers `429`. This is documented for the plan, not measured, and a paid plan raises it.

Every data-layer decision is read against that number:

| Decision | Effect |
| --- | --- |
| One request per page, 25 breeds each | Five requests walk the whole catalog |
| One request per stabilized query | A debounce is cheaper than a request per keystroke |
| 1-hour cache for pages and details | Returning from a search or reopening a detail costs nothing |
| No polling, no automatic retry, no backoff | At most one request per user action |
| Pull to refresh ignored while a request is in flight | Two gestures cannot become two requests |

### `429` handling

- The message is its own: "too many requests, try again in {n} s", not the generic server text.
- The exception stays `ServerException(429)`; the set of exceptions does not grow.
- A shared cooldown of 60 seconds opens from the list, the search, the pagination and the detail. The counter is the single source of the seconds and lives in `rateLimitCooldownProvider`.
- `Retry` stays disabled while the counter runs, and reaching zero only re-enables the action: nothing retries on its own.
- 60 seconds is a conservative, configurable default (the worst case of 10 requests in a 60-second window), kept in one place. A paid plan simply never triggers it.

## Status and transport mapping

Mapping lives in `core/network/error_mapper.dart` and nowhere else. Neither the repository, the notifier nor the UI sees an HTTP status or a transport error.

| Situation | Status | `AppException` |
| --- | --- | --- |
| Success | `200` | — |
| Missing or invalid key | `403` | `ServerException(403, 'auth')` |
| Unknown id or path | `404` | `ServerException(404)` |
| Rate limit exceeded | `429` | `ServerException(429)` |
| Any other status ≥ 400, including `5xx` | `4xx` / `5xx` | `ServerException(statusCode)` |
| Call timeout | — | `NetworkException` |
| `SocketException` or `http.ClientException` | — | `NetworkException` |
| Body that does not decode (`FormatException`) | — | `ParseException` |
| Payload of an unexpected shape | — | `ParseException` |

`http` has no error types of its own to enumerate: transport failures arrive as `SocketException`, `http.ClientException` or `TimeoutException`, and all three map to `NetworkException`.

## Payload facts that affect the client

- The CDN accepts **no size parameters** in the URL. A real photo is 1.87 MB at 3114×2609, so the app passes `memCacheWidth` (logical width × device pixel ratio, capped at 1080) when it builds the `ImageProvider`. Without that, a three-column grid decodes three full-size bitmaps.
- The `test/fixtures/breeds.json` fixture is a byte-for-byte copy of the real payload; `breeds_full_schema.json` is **synthetic** and says so in `test/fixtures/README.md`. The real payload never exercises the present-value path, because a free account does not send those fields.

## Re-measuring

One-time setup, with the key loaded by the shell and never printed:

```bash
mkdir -p /tmp/michi-api
set -a; . ./.env; set +a    # exports THECATAPIKEY; never echo it
```

```bash
# 1. Full payload: 107 breeds, pagination and cache headers
curl -sS -D /tmp/michi-api/breeds-full.http -H "x-api-key: $THECATAPIKEY" \
  'https://api.thecatapi.com/v1/breeds' -o /tmp/michi-api/breeds.json
python3 -c 'import json;print(len(json.load(open("/tmp/michi-api/breeds.json"))))'   # 107

# 2. Zero-based pagination and consecutive blocks
curl -sS -H "x-api-key: $THECATAPIKEY" 'https://api.thecatapi.com/v1/breeds?limit=5&page=0'
curl -sS -H "x-api-key: $THECATAPIKEY" 'https://api.thecatapi.com/v1/breeds?limit=5&page=1'

# 3. Past the end: 200 with []
curl -sS -H "x-api-key: $THECATAPIKEY" 'https://api.thecatapi.com/v1/breeds?limit=1&page=107'

# 4. Search: substring, case-insensitive, empty result is 200
curl -sS -H "x-api-key: $THECATAPIKEY" 'https://api.thecatapi.com/v1/breeds/search?q=eng'
curl -sS -H "x-api-key: $THECATAPIKEY" 'https://api.thecatapi.com/v1/breeds/search?q=zzzz'

# 5. Detail: an object with the same 18 keys
curl -sS -H "x-api-key: $THECATAPIKEY" 'https://api.thecatapi.com/v1/breeds/abys'

# 6. The keys the free plan does not send
python3 -c 'import json;rs=json.load(open("/tmp/michi-api/breeds.json"));print(sum("intelligence" in r for r in rs), sum("adaptability" in r for r in rs))'
grep -o '"image"' /tmp/michi-api/breeds.json | wc -l                  # 66, so 41 without a photo
grep -o '"reference_image_id":null' /tmp/michi-api/breeds.json | wc -l # 41
```

Steps 1–5 are about 25 requests, and the plan allows 10 per minute: run them in three batches with `sleep 65` between batches. If a `429` appears, wait and repeat the batch; never raise the pace.

When the payload for the two modelled-but-absent fields is needed, a paid account is the only way to observe it. There is no runtime plan check: the plan is not exposed by any header, field or endpoint, and the UI already adapts per record, so gating on it would add a state that can be wrong without changing a pixel.
