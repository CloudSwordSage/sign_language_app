# Design System: Claude (Anthropic) — Adapted for Sign Language Translator

Applied to 手语翻译 App V3.0. Based on [Anthropic Claude Design System](https://claude.ai).

## 1. Visual Theme & Atmosphere

Warm, unhurried, quietly intellectual. A parchment-toned canvas (`#f5f4ed`) evoking premium paper rather than a digital surface. The serif headlines breathe with editorial gravitas. The terracotta brand accent (`#c96442`) says "thoughtful companion" rather than "powerful tool."

**Applied Philosophy**: For a sign language translation app, this warmth communicates accessibility and trust — critical for a product bridging communication gaps.

## 2. Color Palette

### Primary
| Name | Hex | Role |
|------|-----|------|
| Terracotta Brand | `#c96442` | CTA buttons, brand accent, hand skeleton |
| Coral Accent | `#d97757` | Secondary highlights, lighter brand variant |
| Near Black | `#141413` | Primary text, dark camera background |

### Surface (Light)
| Name | Hex | Role |
|------|-----|------|
| Parchment | `#f5f4ed` | Page background |
| Ivory | `#faf9f5` | Cards, elevated containers |
| Warm Sand | `#e8e6dc` | Button backgrounds, chip unselected |
| Border Cream | `#f0eee6` | Standard borders |
| Border Warm | `#e8e6dc` | Prominent borders |

### Surface (Dark)
| Name | Hex | Role |
|------|-----|------|
| Deep Dark | `#141413` | Camera page background |
| Dark Surface | `#30302e` | Containers on dark, camera overlays |
| Warm Dark | `#3d3d3a` | Camera viewport |
| Warm Silver | `#b0aea5` | Text on dark surfaces |

### Neutrals
| Name | Hex | Role |
|------|-----|------|
| Charcoal Warm | `#4d4c48` | Button text on light surfaces |
| Olive Gray | `#5e5d59` | Secondary body text |
| Stone Gray | `#87867f` | Tertiary text, metadata |

### Semantic
| Name | Hex | Role |
|------|-----|------|
| Error Crimson | `#b53333` | Error states |
| Success Green | `#1D9E75` | Model ready, high confidence |
| Warning Amber | `#F59E0B` | Medium confidence, loading |
| Focus Blue | `#3898ec` | Input focus rings (accessibility only) |

## 3. Typography

| Role | Font | Weight | Notes |
|------|------|--------|-------|
| Headlines | Georgia, serif | 500 | App title, section headers, subtitle text |
| Body / UI | System sans-serif | 400 | All functional text, buttons, labels |
| Subtitle overlay | Georgia, serif | 500 | Camera page gesture display |

**Rule**: Serif for headlines, sans for UI. Weight 500 max for serifs.

## 4. Component Reference

### CTA Button (Start Card)
- Background: `#c96442` solid (no gradient)
- Text: `#faf9f5`
- Radius: 24px
- Decorative circles with `rgba(255,255,255,0.08)` and `0.05`

### Feature Chips
- Background: `#faf9f5` with `1px solid #f0eee6`
- Radius: 12px
- Icon in terracotta, label in olive gray

### Language Selector Chips
- Selected: `#c96442` bg, `#faf9f5` text
- Unselected: `#e8e6dc` bg, `#5e5d59` text
- Radius: 20px (pill)

### Camera Page Controls
- Background: `rgba(20,20,19,0.65)`
- Main button: `#c96442` with `3px solid #faf9f5`
- TTS active: `rgba(201,100,66,0.8)`
- Recording: `#b53333`

### Subtitle Box
- Background: `rgba(20,20,19,0.78)`
- Border: `0.5px solid rgba(250,249,245,0.12)`
- Text: Georgia serif, `#faf9f5`, 22px
- Radius: 16px

### Hand Skeleton Visualization
- Lines: `rgba(201,100,66,0.7)`
- Points: `#d97757`
- Tips: `#c96442`
- Tip ring: `rgba(255,255,255,0.6)`

## 5. Border Radius Scale

- 8px: Standard buttons, small cards
- 12px: Primary buttons, inputs, chips
- 16px: Cards, subtitle box, settings card
- 20px: Language pills, model banner
- 24px: Start card, dialog

## 6. Shadow System

- Ring shadow: `0px 0px 0px 1px #e8e6dc`
- Whisper shadow: `rgba(0,0,0,0.05) 0px 4px 24px`
- No heavy drop shadows

## 7. Do's and Don'ts

### Do
- Use Parchment (`#f5f4ed`) as primary background
- Use Georgia serif weight 500 for all headlines
- Use Terracotta for primary CTAs and hand skeleton
- Keep all neutrals warm-toned
- Use ring shadows instead of drop shadows

### Don't
- No cool blue-grays
- No serif weight above 500
- No saturated colors beyond Terracotta
- No sharp corners below 8px
- No pure white as page background
- No gradients (flat terracotta solid)

## 8. Flutter Implementation Notes

### Theme System (main.dart)

All design tokens are defined in `SignLanguageApp._buildTheme()` method:

```dart
// Light/Dark 主题通过 ColorScheme 手动配置
static const _primary = Color(0xFFC96442);
static const _surface = Color(0xFFE8E6DC);
static const _onSurface = Color(0xFF141413);
```

Key theme customizations:
- **AppBar**: transparent background, no elevation, Georgia serif title
- **TextTheme**: `fontFamily: 'Georgia'` for headlineLarge/medium/small
- **CardTheme**: zero elevation, ring border (`outlineVariant` 1px)
- **SwitchTheme**: terracotta thumb, 30% opacity track
- **DialogTheme**: 20px radius
- **SnackBarTheme**: floating, 12px radius

### Claude Circle Button (camera_screen.dart)

```dart
// 替代传统 Material circular button
Container(
  decoration: BoxDecoration(
    color: isActive ? terracotta.withOpacity(0.2) : overlayBg,
    shape: BoxShape.circle,
    border: Border.all(color: warmWhite.withOpacity(0.12), width: 1),
  ),
)
```

### History Card Ring Border (history_screen.dart)

```dart
Container(
  decoration: BoxDecoration(
    color: colors.surfaceContainerLow,
    borderRadius: BorderRadius.circular(16),
    border: Border.all(color: colors.outlineVariant, width: 1), // Ring shadow
  ),
)
```

### Platform-Specific Colors

The camera page uses hardcoded Claude dark colors (not from ColorScheme) for consistency across light/dark modes:

| Token | Hex | Usage |
|-------|-----|-------|
| cameraBg | `#141413` | Camera page Scaffold background |
| overlayBg | `#E6141413` | Control bar, subtitle container |
| warmWhite | `#FAF9F5` | Text/icons on camera overlay |
