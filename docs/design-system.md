# Design system

## The Naturalist's Register

A breed catalog is not a shop: it is a museum entry. Each specimen gets one line and nothing competes with the animal.

- **The specimen rules.** The cat photo is the only saturated element on the screen; everything else is ink, paper and air.
- **Structure by plane, not by line.** Separation comes from spacing and a tonal step, never from a drawn border.
- **Functional austerity.** No gradients, no glassmorphism, no decorative shadows.
- **One light theme only.** The system defines a single light palette and no dark tokens. Dark mode is out of scope.

**Accessible contrast, non-negotiable.** Body text on a surface must reach **≥ 4.5:1**; large text (≥ 24 px) must reach **≥ 3:1**. Measured values are in the contrast table below; a disabled-state color is the only documented exemption.

## Color

### Core palette

| Token | Hex | Name | Use |
| --- | --- | --- | --- |
| `primary` | `#9B4A1C` | Ginger Deep | Primary actions, `More...` in pressed and focus |
| `primaryPressed` | `#7A3814` | Ginger Deep Pressed | The only shift allowed when pressing a primary control |
| `onPrimary` | `#FFFFFF` | Paper | Text and icons on `primary` |
| `onSurface` | `#2C1F18` | Pupil Brown | Breed name, headings, data values |
| `onSurfaceVariant` | `#644C3D` | Bark | Labels, metadata, placeholder, secondary text |
| `onDisabled` | `#A8917C` | Sand | Disabled text and icons. Exempt from 4.5:1 by state |
| `outline` | `#7B5F4D` | Bark Outline | Focus ring and neutral icons; also text-contrast compliant |
| `outlineVariant` | `#9B4A1C` @ 12% | Ghost | The only border hairline allowed |
| `secondary` | `#30601D` | Eye Green | Marks, chips, state. Darkened from `#6AA84F`, which measured 2.64:1 and failed |
| `error` | `#B3261E` | Brick | Search or load failure; the only status chroma |
| `shadow` | `#2C1F18` | Pupil Brown | Ambient shadow at 4%, so the tint stays warm |

### Surface hierarchy

| Tier | Hex | Relative luminance | Use |
| --- | --- | --- | --- |
| `surface` | `#FFF4E6` | 0.9167 | Base canvas of splash, landing and detail |
| `surfaceContainerLow` | `#FDF0E0` | 0.8858 | Breed cards and the search field |
| `surfaceContainer` | `#FAEBDA` | 0.8480 | Detail top bar, grouped blocks |
| `surfaceContainerHigh` | `#F7E6D4` | 0.8112 | Disabled controls and loading placeholders |
| `surfaceContainerHighest` | `#F4E1CE` | 0.7754 | Pressed card |

The ramp stops at `#F4E1CE` on purpose: a darker plane drops `primary` text on a pressed card below 4.5:1. Adjacent steps are 1.033 / 1.042 / 1.043 / 1.043 apart, which is enough for the "no line" rule to read as a plane change.

### Measured contrast

Computed with the WCAG 2.1 relative-luminance formula: `L = 0.2126·R + 0.7152·G + 0.0722·B` over linearized channels (`c ≤ 0.03928 → c/12.92`, otherwise `((c+0.055)/1.055)^2.4`), and `ratio = (L_light + 0.05) / (L_dark + 0.05)`.

| Text token | `surface` | `_container_low` | `_container` | `_container_high` | `_container_highest` |
| --- | --- | --- | --- | --- | --- |
| `onSurface` `#2C1F18` | 14.69:1 | 14.22:1 | 13.64:1 | 13.09:1 | 12.54:1 |
| `onSurfaceVariant` `#644C3D` | 7.32:1 | 7.08:1 | 6.80:1 | 6.52:1 | 6.25:1 |
| `primary` `#9B4A1C` | 5.70:1 | 5.52:1 | 5.30:1 | 5.08:1 | 4.87:1 |
| `secondary` `#30601D` | 6.86:1 | 6.65:1 | 6.38:1 | 6.12:1 | 5.86:1 |
| `error` `#B3261E` | 6.02:1 | 5.83:1 | 5.59:1 | 5.36:1 | 5.14:1 |
| `outline` `#7B5F4D` | 5.39:1 | 5.22:1 | 5.01:1 | 4.80:1 | 4.60:1 |
| `onDisabled` `#A8917C` | 2.76:1 | 2.67:1 | 2.56:1 | 2.46:1 | 2.36:1 |

| Fixed pair | Ratio | Minimum |
| --- | --- | --- |
| `onPrimary` on `primary` | 6.19:1 | 4.5:1 ✓ |
| `onPrimary` on `primaryPressed` | 8.74:1 | 4.5:1 ✓ |
| `onPrimary` on `error` | 6.54:1 | 4.5:1 ✓ |
| `onDisabled` on `surfaceContainerHigh` | 2.46:1 | exempt by state |

Every token above the exemption passes on all five planes. If a pair ever falls short, the token is corrected, never the widget.

### The "no line" rule

A solid 1 px border must not be used to separate sections. A card reads because it sits on `surfaceContainerLow`, not because it has an outline. The single permitted hairline is the bottom separator between detail data rows; it uses `outlineVariant`.

## Typography

| Role | Font | Token |
| --- | --- | --- |
| Display and headlines | Source Serif 4 | `fontDisplay` |
| Titles, body, labels | Inter | `fontBody` |

No other family is allowed. Both are loaded through `google_fonts`, so the first paint never waits for a download: if the font is unavailable (no network, no cache, cold start) the text degrades to the platform family and the layout keeps its height. No `.ttf` files are vendored and there is no second fallback family.

| Style | Size | Font | Weight | Height | Use |
| --- | --- | --- | --- | --- | --- |
| `typeDisplay` | 2.5 rem | Source Serif 4 | 600 | 1.15 | `Michi Wiki` wordmark on the splash |
| `typeHeadline` | 1.5 rem | Source Serif 4 | 600 | 1.25 | Breed name in the detail bar |
| `typeTitle` | 1.125 rem | Inter | 600 | 1.35 | `Breed name` in the card header |
| `typeBody` | 1 rem | Inter | 400 | 1.6 | Breed description |
| `typeBodySm` | 0.875 rem | Inter | 400 | 1.6 | Data values: country, temperament, the 1–5 scores |
| `typeLabel` | 0.75 rem | Inter | 600 | 1.4 | `Origin`, `Temperament`, `Adaptability`; uppercase, +8% tracking |
| `typeAction` | 0.875 rem | Inter | 500 | 1.4 | The `More...` card action |

Breed data (name, description, temperament) arrives in English and is shown verbatim. UI copy is English too and lives as named constants in `lib/core/constants/app_strings.dart`, never as a literal inside a widget. The free API plan does not localise (`?lang=` is `403`), so there is no language switch.

## Spacing, radii and layout

| Token | Value |
| --- | --- |
| `space4` / `space8` / `space16` / `space20` / `space24` / `space32` | 4 / 8 / 16 / 20 / 24 / 32 |
| `radiusSmall` / `radiusMedium` | 8 / 12 |
| `controlHeight` | 48 |
| `touchTargetMin` | 44 |
| `topBarHeight` | 56 |
| `dataRowHeight` | 48 |
| `cardPhotoAspect` | 3:2 |
| `cardNameMaxLines` | 2 |
| `InfoRow.stackedValueMaxLines` | 2 |
| `detailImageMax` / `detailImageMaxLandscape` | 360 / 280 |
| `detailInfoMin` | 200 |
| `focusRingWidth` / `focusRingOffset` | 2 / 2 |
| `breakpointCompactMax` / `breakpointMediumMax` | 600 / 1024 |
| `shadowBlur` / `shadowOpacity` | 24 / 4% |
| `clearIconSize` | 16 |

## Elevation and motion

Depth is tonal, not shadowed. A card does not float: it rests on a different plane.

- **Ambient shadow:** `shadow` at 4% opacity with a 24 px blur. Never pure black, never on cards, lists, fields or sheets. The one permitted use is the detail top bar when content scrolls under it.
- **Ghost border:** `outlineVariant`, 1 px, never thicker, and only in two exhaustively listed places: a card perimeter resting on an already tinted plane, and the bottom separator between detail data rows. If the line is noticeable, it is wrong.
- **Durations:** `motionFast` 120 ms for touch feedback, `motionBase` 200 ms for state and focus changes, `motionSlow` 320 ms for screen transitions.
- **Curves:** `easingStandard` `cubic-bezier(0.2, 0, 0, 1)`, `easingDecelerate` (0, 0, 0.2, 1), `easingAccelerate` (0.4, 0, 1, 1).

Motion is sober: it confirms an action, it never celebrates one.

- **Splash → landing:** the wordmark fades in with `easingDecelerate` over `motionBase` and a `space4` offset; the illustration follows after `motionFast`. No bounce, no scale, no rotation.
- **Card tap:** background to `surfaceContainerHighest` over `motionFast`, back on release; no scale, no expanded ripple. `More...` and the back arrow turn `primary` over `motionFast` with no underline. Light-impact haptics on opening a card and pressing `More...`; selection haptics on the clear button.
- **Detail scroll:** the photo does not move. No parallax, no zoom, no transform tied to scroll; only the info block scrolls, with no reveal animation.
- **Loading:** static placeholders on `surfaceContainerHigh`; pulsing shimmer is forbidden and the search indicator does not appear before `motionSlow`.
- **Reduced motion:** offsets and delays are dropped; only opacities up to `motionFast` remain.

## Components

Atomic Design applies only inside `lib/shared/ui/`: an **atom** is a single-purpose widget with no app state, a **molecule** composes atoms, and an **organism** composes molecules and is the only level allowed to read providers.

| Level | Component | Responsibility |
| --- | --- | --- |
| Atom | `app_network_image` | Paint the photo with placeholder, reserved ratio and error state |
| Atom | `breed_card_skeleton` | Card-shaped loading placeholder with a real card's height |
| Atom | `photo_illustration` | The cat illustration used as placeholder |
| Molecule | `info_row` | Label + value, and nothing when there is no value |
| Molecule | `empty_view` | Empty state text |
| Molecule | `error_view` | Failure text + action, as a dialog or a full state |
| Molecule | `app_notice_bar` | Non-blocking failure bar drawn around data |
| Organism | `breed_card` | Header, photo and foot row composed together |

The adaptive button pairs, the search field and the top bar are **not** atomic pieces: they are platform branches of the adaptive helper, not part of the composition system.

### Buttons

Every control respects `touchTargetMin` (44) of effective touch area and `controlHeight` (48) of visible height. The focus ring is `focusRingWidth` (2 px) with `focusRingOffset` (2 px) in `outline`.

| Kind | Anatomy | Where |
| --- | --- | --- |
| Primary (filled) | `controlHeight`, horizontal `space32`, `primary` background, `onPrimary` text in `typeBodySm`, `radiusSmall`, no border | Only as `Retry` in the list's error state |
| Secondary (ghost icon) | `touchTargetMin` box centered in a `topBarHeight` bar, `surfaceContainer` or transparent, icon in `onSurface`, `radiusSmall` | The detail back arrow |
| Tertiary (text action) | No background, border or underline; `typeAction` in `onSurfaceVariant`, touch area widened to `touchTargetMin` | The `More...` card action |

States: primary pressed goes to `primaryPressed` with a `0.98` scale over `motionFast`; secondary pressed goes to `surfaceContainerHighest`; tertiary pressed goes to `primary` text. Focus is the `outline` ring. Disabled: primary background `surfaceContainerHigh` with `onDisabled` text; tertiary inert in `onDisabled`. Loading applies to primary only: fixed size, hidden label, 16 px indicator rotating every `motionSlow`, control inert.

### Cards and lists

Card anatomy, top to bottom:

1. **Header row** — minimum height `touchTargetMin`. `Breed name` on the left in `typeTitle` / `onSurface`; `More...` on the right in `typeAction` / `onSurfaceVariant`, same baseline. No icon, no arrow, no underline.
2. **Photo** — full card width, fixed `cardPhotoAspect` (3:2), centered crop on the subject. No overlay, no gradient, no text on top. It touches no corner, so the card radius never clips it.
3. **Foot row** — two equal columns: `Origin` on the left, `Temperament` on the right; label above in `typeLabel` / `onSurfaceVariant`, value below in `typeBodySm` / `onSurface`, `space4` apart. Temperament is the second cell because it arrives in all 107 breeds while `intelligence` arrives in none on the free plan; the equal columns keep the foot one row tall, which a full-width temperament row would double.

**A long value wraps twice, then ellipsizes.** `InfoRow.stackedValueMaxLines` (2) is the cap, and a comma-separated temperament simply ends in `…`. The reserved height below counts those two value lines, so the second line never grows a card.

**The empty hides.** A cell without a value is not drawn and the other cell takes the full width. With both empty the foot row is not drawn, and the card **keeps its grid height** by reserving a full foot row — label plus the value lines `InfoRow.stackedValueMaxLines` keeps — measured with the layout engine (so it still holds at any text scale). The card background is `surfaceContainerLow`, radius `radiusMedium`, padding `space20`, `space8` between header and photo, `space16` between photo and foot, `space24` between cards. No internal dividers: no line is ever drawn between header, photo and foot.

Grid columns: `compact` (<600) → 1, `medium` (600–1024 inclusive) → 2, `expanded` (>1024) → 3, and landscape raises the floor to 2: `max(columnsForWidth(width), orientation == landscape ? 2 : 1)`. A landscape 568-wide phone goes from 1 to 2 columns; a landscape tablet keeps the 3 its width gives it, because the floor is a minimum, never a ceiling. The card anatomy does not change with width.

Card states: default `surfaceContainerLow` on `surface`, no shadow; pressed to `surfaceContainerHighest` over `motionFast`, no scale; focus ring on a `radiusMedium` perimeter. Disabled does not apply: a breed with missing data is shown whole, not dimmed.

**Loading** uses card skeletons, three per batch, with a real card's height (header bar, photo block in `cardPhotoAspect`, foot bar drawn at the same reserved height the card uses), all in `surfaceContainerHigh`, static, no shimmer. The photo block and the in-progress photo state paint the cat illustration centered at low opacity. The same skeleton is the footer while the next page loads, so there is never a full-screen spinner.

**Photo states are three, and they differ:** no `image` → design-system placeholder (the illustration, low opacity, no download attempted); download in progress → static skeleton; download failed → the splash logo over `surfaceContainerHigh`, with the reserved ratio intact. The `ImageProvider` enters by constructor: `CachedNetworkImageProvider` in production, an injected `MemoryImage` in widget tests, so the package never decides the error state.

### Search field

Height `controlHeight`, horizontal padding `space16`, background `surfaceContainerLow`, radius `radiusMedium`, no default border. Placeholder `Search breeds` in `typeBody` / `onSurfaceVariant`; typed text in `typeBody` / `onSurface`. The placeholder does not promise a country search: the endpoint matches a case-insensitive substring of the name and there is no local filtering.

- Focused: 1 px ghost border plus the `outline` ring; the placeholder stays until the first character.
- Disabled: `surfaceContainerHigh` background, text and placeholder in `onDisabled`.
- Loading: the indicator does not appear before `motionSlow`. Each stabilized query costs one request, so the text settles after `AppDurations.searchDebounce` (600 ms).
- **Clear button:** visible with at least one character; a 16 px close glyph in `onSurfaceVariant`, a `touchTargetMin` touch box hung on the right edge, no background or border. Tapping it clears the text, returns focus, does not navigate, and fires selection haptics.
- **Zero results:** the whole list is hidden; no empty cards, no illustration. One line in `typeBody` / `onSurface` reads `No breeds found for "{query}"` and, `space4` below, a second in `typeBodySm` / `onSurfaceVariant` asks to check the spelling or try another part of the name. The second line does not mention a country, because origin is not searchable. The field keeps its text and focus and the clear button stays available.

### Failure pieces

Which piece is drawn depends on whether anything worth reading survives.

| Piece | When | Shape |
| --- | --- | --- |
| `error_view` | Nothing to keep: first load, a search, a refresh | Takes the screen with the `AppException` message and `Retry`. The list keeps the search field and its text above it, and retry repeats that query. A failed search does not leave the previous list on screen, because that list answers a different query |
| `app_notice_bar` | There is data to keep | Drawn **around** the data: `surfaceContainer` plane, one line in `typeBodySm` / `onSurface` and, when the failure can improve, `Retry` as a tertiary action. It does not cover or move the photo or the rows |

The notice bar is used in exactly two situations: a next page that did not land (the list stays, `hasMore` closes so scrolling cannot spend another request, and the pull gesture is the exit) and a detail refresh that failed over a breed the list already had. A `404` over a breed already on screen draws nothing: the breed no longer exists and there is nothing to retry.

Both pieces take their copy from the same source, so they can never say different things about the same failure. A `403` offers no action; a `429` renders its seconds with the action disabled until the countdown ends.

### Data rows

Below the description, `space32` apart. `Country of origin` is the detail label; the card foot uses `Origin`. They are two labels for the same `origin` field and neither replaces the other.

- **Layout:** label on the left in `typeLabel` / `onSurfaceVariant`, uppercase; value on the right in `typeBodySm` / `onSurface`, same baseline. Horizontal padding `space20`, height `dataRowHeight` (48) with the content vertically centered.
- **Divider:** a 1 px `outlineVariant` hairline at the bottom of each row. This is the system's only permitted line and it is never used between cards.
- **The empty hides:** `InfoRow` is not drawn when the value is null or empty. No label, no `—`, no reserved `dataRowHeight`. `InfoRow.hasValue` is the single definition of "there is something to draw". An empty description is not drawn either, separator included.
- **States:** no own background, not interactive, not focusable. Loading draws three placeholder rows of `dataRowHeight` with a fixed-width label and the value block in `surfaceContainerHigh`, static.

### Detail structure

Fixed top bar of `topBarHeight` (56) in `surfaceContainer` with the back arrow and the name in `typeHeadline`; then a bleed photo with radius 0 that never moves; below it the description in `typeBody` with `space20` padding, then the data rows. Only the lower area scrolls, with no visible scroll indicator.

Photo height is never a fixed 50%: vertical takes `min(50% of the available height, 360)`; landscape takes `min(40%, 280)`. The scrollable info area keeps at least `detailInfoMin` (200): if the viewport is too short, the photo is cropped first. In landscape with a large text scale the detail stays readable because the photo yields space, not the other way round.

## Do and don't

**Do**

- Use `surface` as the base of everything that is not a specimen.
- Let the cat photo be the only element with free color; `primary` and `secondary` are two measured tones, not decoration.
- Separate blocks with `space24` between cards and `space32` between detail sections.
- Write UI copy and breed data in English; the breed data is shown as it arrives.
- Align card header and foot to the same horizontal margins, and pin the detail photo: scrolling moves only the information.

**Don't**

- No 1 px borders to separate sections or cards; the data-row hairline is the only exception.
- No shadows on cards, lists, fields or sheets.
- No dark theme in v1: no dark tokens and no per-theme variants.
- No new chroma. The palette has exactly two plus the error tone, all measured. Any other hex is a violation, and the token guard prevents it inside `lib/`.
- No hex outside `app_colors.dart`, including a "close enough" value used to hand-tune a contrast.
- No animation on the detail photo (parallax, zoom, scale) and no text, badge or gradient on top of it.
- No dimming to signal missing data, and no `—` placeholder: a missing value is simply not drawn.
- No second type family, and no replacing Source Serif 4 or Inter.
- No decorative filler on an austere screen: if there is space left over, there is space left over.

## Implementation

Tokens live in exactly three files and are published as `ThemeExtension`s, consumed by a fourth:

| File | Content |
| --- | --- |
| `lib/core/theme/app_colors.dart` | The palette. **The only file in the repo with `Color(0x`** |
| `lib/core/theme/app_typography.dart` | Type scale and font families; one line defines the family |
| `lib/core/theme/app_spacing.dart` | Spacing, radii, layout sizes and breakpoints; also `listColumns`/`columnsForWidth` |
| `lib/core/theme/app_theme.dart` | `ThemeData` and `CupertinoThemeData` built from those tokens, with the extensions registered |

- Changing the palette is editing one file: the change propagates through the theme including test and platform overrides.
- Changing the font family is one line in `app_typography.dart`; the whole scale follows because no widget names a family.
- No widget in `features/` or `shared/ui/` writes a color, radius or family by hand.
- `test/theme/app_colors_guard_test.dart` scans `lib/` for `Color(0x` outside `app_colors.dart` and fails on a hit. The guarantee is a test, not a convention.
- Tokens never depend on the platform: the same tokens feed both the Material and the Cupertino branch, which is why the Cupertino branch does not look like a different app.
