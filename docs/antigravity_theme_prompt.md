# Antigravity prompt: Workout Tracker theme & design system

Copy everything below the line into Antigravity.

---

You are working on my Flutter workout tracker app. Apply (or keep) the following design system **exactly**. Do not invent new colors, fonts or radii; use only the tokens below. Keep all theme values centralized in `lib/core/theme/` (`app_colors.dart`, `app_tokens.dart`, `app_typography.dart`, `app_theme.dart`) and never hard-code colors in screens.

## 1. Overall look

- Clean, premium, light, mobile-first fitness dashboard (Android phones first, 360 px wide and up).
- Off-white page background, pure-white rounded cards with a thin light border and a soft diffused shadow, one royal-blue accent, dark navy/slate text.
- Calm and minimal: no gradients on surfaces, no heavy shadows, no all-caps clutter, no neon colors.
- Material 3 (`useMaterial3: true`), system font (no custom font family).

## 2. Two theme modes

The app has a **Light** theme (default) and a **Black & White** theme (a pure grayscale dark mode with zero color) toggled from Settings. Every color token has both values. Colors are read through getters, such as `AppColors.primary`, that check `ThemeNotifier.instance.isBlackAndWhite`, so the whole app re-themes instantly when the toggle changes.

### Color tokens (Light → Black & White)

| Token | Light | Black & White | Use |
|---|---|---|---|
| background | `#F6F8FC` | `#0A0A0A` | Page/scaffold background |
| surface | `#FFFFFF` | `#141414` | Cards, nav bar, sheets |
| surfaceElevated | `#F1F5F9` | `#1F1F1F` | Inputs, elevated cards |
| surfaceHighlight | `#E2E8F0` | `#2A2A2A` | Progress-bar track, neutral chips |
| border | `#E2E8F0` | `#2E2E2E` | Card and chip borders |
| borderSubtle | `#EAEFF7` | `#242424` | Dividers, chart grid lines |
| shadowColor | `#140F172A` (8% navy) | `#66000000` | All shadows |
| primary | `#1D63EB` (royal blue) | `#F5F5F5` | Accent, buttons, selected states |
| onPrimary | `#FFFFFF` | `#0A0A0A` | Text/icons on primary |
| primaryLight | `#2563EB` | `#FFFFFF` | |
| primaryDark | `#1E40AF` | `#D4D4D4` | |
| secondary | `#0284C7` (sky) | `#B3B3B3` | |
| secondaryDark | `#0369A1` | `#808080` | |
| primaryContainer | `#EFF6FF` | `#242424` | Soft blue icon tiles, chips, selected nav pill, highlighted rows |
| secondaryContainer | `#F0F9FF` | `#1E1E1E` | |
| textPrimary | `#0F172A` (navy) | `#FAFAFA` | Titles, values |
| textSecondary | `#475569` (slate) | `#A3A3A3` | Body text |
| textMuted | `#64748B` | `#737373` | Captions, labels, inactive icons |
| success | `#059669` (emerald) | `#E5E5E5` | Improvements, PRs, completed |
| successContainer | `#ECFDF5` | `#242424` | |
| warning | `#D97706` (amber) | `#BDBDBD` | |
| warningContainer | `#FFFBEB` | `#202020` | |
| error | `#DC2626` (red) | `#D4D4D4` | Decreases, delete |
| errorContainer | `#FEF2F2` | `#242424` | Swipe-to-delete background |

ThemeData brightness is `light` for the Light theme and `dark` for Black & White.

## 3. Spacing, radius, shadows

- **Spacing scale:** 4, 8, 12, 16, 20, 24, 32 (`spaceXs` … `space3xl`).
- **Page padding:** 16 px left/right on phones (24 px at ≥600 px, 40 px at ≥900 px), 12 px top, 28 px bottom.
- **Card padding:** 16 (compact: 16 horizontal × 14 vertical).
- **Corner radii:**
  - 8 (small chips, table rows)
  - 12 (buttons, icon tiles, inputs, snackbars)
  - 16 (cards)
  - 20 (bottom-sheet top corners)
  - 999 (pills)
- **Sizes:** buttons 50 px tall, minimum touch target 48 px, bottom navigation bar 64 px tall.
- **Shadows** (all use `shadowColor`):
  - card: blur 16, y 4
  - subtle (default on cards): blur 10, y 2
  - nav bar: blur 14, y −3, plus a 1 px `borderSubtle` top border

## 4. Typography (system font, tight negative tracking on big text)

| Style | Size | Weight | Letter spacing | Color |
|---|---|---|---|---|
| displayLarge | 28 | 800 | −0.6 | textPrimary |
| displayMedium (screen titles) | 26 | 800 | −0.5 | textPrimary |
| headlineLarge | 22 | 700 | −0.4 | textPrimary |
| headlineMedium (app bar) | 19 | 700 | −0.3 | textPrimary |
| headlineSmall | 17 | 600 | −0.2 | textPrimary |
| titleLarge | 17 | 700 | −0.15 | textPrimary |
| titleMedium (card titles) | 16 | 700 | −0.15 | textPrimary |
| titleSmall | 14 | 600 | −0.05 | textPrimary |
| bodyLarge | 15 | 400 | 0.05 | textPrimary |
| bodyMedium | 13.5 | 400 | 0.05 | textSecondary |
| bodySmall | 12.5 | 400 | 0.1 | textSecondary |
| labelLarge (buttons) | 14 | 600 | 0.05 | textPrimary |
| labelMedium | 12.5 | 600 | 0.1 | textSecondary |
| labelSmall | 11.5 | 600 | 0.15 | textMuted |
| sectionTitle | 14 | 700 | −0.1 | textPrimary |
| sectionLabel (eyebrows) | 11 | 700 | 0.9 | textMuted |
| metricValue (numbers) | 22 | 800 | −0.4, tabular figures | textPrimary |

## 5. Components

- **Screen header:** small eyebrow in `sectionLabel` style, colored `primary` with letter spacing 1.0, in uppercase (e.g. "TODAY", "HISTORY"). Below it an optional subtitle (labelMedium, w500), then the title in `displayMedium`. An optional trailing widget sits on the right.
- **Card (PremiumCard):** `surface` background, radius 16, 1 px `border`, subtle shadow, padding 16. When tappable, use an InkWell with splash = primary at ~7% alpha and highlight = primary at ~4% alpha.
- **Icon tile:** 40–44 px square, radius 12, `primaryContainer` background, `primary` icon (20 px).
- **Primary button:** full width, 50 px high, radius 12, `primary` background, `onPrimary` text in labelLarge w700, no elevation, optional leading icon (20 px).
  - **Secondary variant:** `surface` background, `textPrimary` text, 1 px `border`.
  - **Completed variant:** `successContainer` background, `success` text, with a success-tinted border.
- **Status chip:** padding 10 × 4, radius 8, `primaryContainer` background with `primary` text (11.5, w600) and an optional small icon. Success/error variants use the matching container color with the matching text color.
- **Selectable chip (filters/options):** pill shape, minimum 52 × 40.
  - Unselected: `surface` background, 1 px `border`, `textPrimary` text.
  - Selected: `primary` background, `onPrimary` text.
  - Animates color (220 ms) and scale (0.96 → 1.0, easeOutBack).
- **Bottom navigation bar:**
  - `surface` background, no elevation, labels always shown.
  - Selected item: indicator pill `primaryContainer`; icon `primary` 22 px; label 11 px w700 `primary`.
  - Unselected item: icon `textMuted` 22 px; label w500 `textMuted`.
  - Tabs: Today, History, Progress, Settings.
- **App bar:** `background` color, no elevation or scroll-under tint, left-aligned title, `textPrimary` icons.
- **Snackbar:** floating, radius 12. Light theme: `textPrimary` (navy) background with white text. Black & White: `surfaceHighlight` background.
- **Bottom sheet:** `surface` background, top radius 20, no elevation.
- **Divider:** 1 px `borderSubtle`.
- **Charts:**
  - Line: `primary`, 2.5 px stroke, rounded caps, smooth curve.
  - Area under the line: vertical gradient from primary at ~27% alpha to transparent.
  - Grid lines: `borderSubtle`. Axis labels: labelSmall at 10 px, `textMuted`.
  - Dots: hollow, with the latest point filled and larger.
- **Change indicators:** increase = `success` with a trending-up icon; decrease = `error` with a trending-down icon; no change = `textMuted`. Show percentages like `+7.1%` / `-9.1%`.
- **Highlighted latest row/column in tables:** `primaryContainer` background with bolder text.

## 6. Motion

Keep animations subtle and quick. Use no timers or Future.delayed: put any stagger into the animation curve with `Interval` so tests stay deterministic.

- **Page transitions:** the new page slides in from 12% to the right while fading in, over 320 ms with easeOutCubic. The previous page drifts 8% to the left. Reverse takes 260 ms. Apply this via `pageTransitionsTheme` for all platforms.
- **Tab switch:** fade plus a 1.5% upward slide, 280 ms, easeOutCubic.
- **List entrance (FadeSlideIn):** items fade in and rise 18 px, over 380 ms with easeOutCubic. Each item is delayed 50 ms after the previous one, capped at index 8.
- **Numbers:** count up from 0 to the value over 900 ms (easeOutCubic) and land exactly on the final value.
- **Progress bars:** grow from 0 over 700 ms, each bar 90 ms after the previous one.
- **Charts:** the line draws itself left to right over 900 ms (easeInOutCubic); dots appear as the line reaches them.
- **State swaps** (e.g. Complete Workout → Completed ✓): AnimatedSwitcher with fade plus scale 0.9 → 1.0, 300 ms, easeOutBack.
- **Content changes after a filter/option change:** cross-fade over 250–280 ms.

## 7. Rules

- Every screen must work in both Light and Black & White modes. In Black & White there must be **no** hue at all, only the grayscale values above.
- No layout overflow on a 320 × 640 phone.
- Reuse the shared widgets (PremiumCard, PremiumButton, StatusChip, SelectableChip, ScreenTopHeader, SectionHeader, EmptyStateView, FadeSlideIn, AnimatedCount) instead of styling widgets ad hoc.
