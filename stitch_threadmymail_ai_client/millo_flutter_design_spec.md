# Millo — Flutter Design Specification

**Aesthetic Direction:** Warm Glass  
**Target Platform:** Mobile (`390px` baseline width, iOS & Android)  
**Screens Covered:** 12 canonical screens (6 Light + 6 Dark)

---

## 1. Pubspec Dependencies

```yaml
dependencies:
  flutter:
    sdk: flutter
  google_fonts: ^6.2.1
  phosphor_flutter: ^2.1.0
```

---

## 2. Screen Inventory

| Flow | Light Screen | Dark Screen | Purpose |
| :--- | :--- | :--- | :--- |
| **1. Onboarding Welcome** | `OnboardingWelcome` | `OnboardingWelcomeDark` | 3D visual hero, Millo brand mark, value prop |
| **2. Onboarding AI Brief** | `OnboardingAIBrief` | `OnboardingAIBriefDark` | 3D AI visual, morning brief preview |
| **3. Login** | `Login` | `LoginDark` | Google SSO, passkey/biometric, email & password |
| **4. Inbox** | `Inbox` | `InboxDark` | Search, unread filter, thread list, collapsible bottom nav |
| **5. AI Assistant** | `AIAssistant` | `AIAssistantDark` | Millo chat sheet, thread summary, quick-reply composer |
| **6. Settings (BYOK & SMTP)** | `Settings` | `SettingsDark` | Theme preferences (Light/Dark/System), AI provider keys, SMTP |

---

## 3. Color Tokens (`Warm Glass`)

Avoid pure `#000000` backgrounds and cool purple/blue neon gradients. Both themes use warm tinted surfaces layered with frosted glass over subtle radial ambient washes.

### Light Mode (`Brightness.light`)

| Token | Hex | Flutter Usage |
| :--- | :--- | :--- |
| `primary` | `#9B2F00` | Primary buttons, active nav icon/label, focus rings |
| `onPrimary` | `#FFFFFF` | Text/icons on `primary` |
| `primaryContainer` | `#C2410C` | Hover/pressed primary state, warm accent |
| `surface` | `#FDF9F5` | Root scaffold background |
| `surfaceContainerLowest` | `#FFFFFF` | Glass card & input fill (at `0.85`–`0.90` alpha) |
| `surfaceContainerLow` | `#F7F3EF` | Secondary container / subtle card |
| `surfaceContainer` | `#F1EDE9` | Segmented pills, secondary buttons |
| `onSurface` | `#1C1C19` | Primary body & headline text |
| `surfaceVariant` | `#FFDBD0` | Active tab pill fill (at `0.70` alpha) |
| `onSurfaceVariant` | `#59413A` | Secondary labels, inactive icons, metadata |
| `outlineVariant` | `#E1BFB5` | Glass borders & dividers (at `0.50`–`0.60` alpha) |
| `scrim` | `#1C1C19` | Modal backdrop |

### Dark Mode (`Brightness.dark`)

| Token | Hex | Flutter Usage |
| :--- | :--- | :--- |
| `primary` | `#FFB59D` | Primary buttons, active nav icon/label, focus rings |
| `onPrimary` | `#5D1800` | Text/icons on `primary` |
| `primaryContainer` | `#C2410C` | Warm accent container |
| `surface` | `#141311` | Root scaffold background (warm espresso-charcoal) |
| `surfaceContainerLowest` | `#0F0E0C` | Input fields & recessed wells (at `0.90` alpha) |
| `surfaceContainerLow` | `#1C1C19` | Glass cards (at `0.85` alpha) |
| `surfaceContainer` | `#20201D` | Floating dock / pill / secondary surfaces (at `0.85`–`0.90` alpha) |
| `surfaceContainerHigh` | `#2B2A28` | Secondary buttons & elevated chips |
| `onSurface` | `#E5E2DE` | Primary body & headline text |
| `surfaceVariant` | `#59413A` | Active tab pill fill (at `0.70` alpha) |
| `onSurfaceVariant` | `#E1BFB5` | Secondary labels, inactive icons, metadata |
| `outlineVariant` | `#59413A` | Glass borders & dividers (at `0.60`–`0.70` alpha) |
| `scrim` | `#000000` | Modal backdrop |

### Semantic Status Colors (Shared)

| Token | Hex | Usage |
| :--- | :--- | :--- |
| `success` | `#15803D` | Verified API key, connected SMTP badge |
| `warning` | `#B45309` | Pending sync, rate-limit warning |

### Ambient Background Washes

Layer a `Stack` behind the `Scaffold` body with soft radial gradients:
- **Light:** `#FDF9F5` base with radial `Color(0xFFFFDBD0).withOpacity(0.45)` top-right and `Color(0xFFFDE8D7).withOpacity(0.40)` bottom-left.
- **Dark:** `#141311` base with radial `Color(0xFF5D1800).withOpacity(0.28)` top-right and `Color(0xFF3A241C).withOpacity(0.22)` bottom-left.

---

## 4. Typography (`google_fonts`)

Millo pairs **Plus Jakarta Sans** for display/titles, **Rubik** for body/labels, and **Geist Mono** for ports, timestamps, and API keys.

| Role | Font Family | Weight | Size | Line Height | Letter Spacing | Flutter Helper |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `display-lg-mobile` | `Plus Jakarta Sans` | `700` (Bold) | `30.0` | `1.15` (`34.5`) | `-0.02` | `GoogleFonts.plusJakartaSans(...)` |
| `headline-lg` | `Plus Jakarta Sans` | `700` (Bold) | `28.0` | `1.20` (`33.6`) | `-0.015` | `GoogleFonts.plusJakartaSans(...)` |
| `headline-md` | `Plus Jakarta Sans` | `600` (SemiBold) | `22.0` | `1.25` (`27.5`) | `-0.01` | `GoogleFonts.plusJakartaSans(...)` |
| `title-md` | `Plus Jakarta Sans` | `600` (SemiBold) | `17.0` | `1.30` (`22.1`) | `0.0` | `GoogleFonts.plusJakartaSans(...)` |
| `body-lg` | `Rubik` | `400` (Regular) | `16.0` | `1.50` (`24.0`) | `0.0` | `GoogleFonts.rubik(...)` |
| `body-md` | `Rubik` | `400` (Regular) | `14.0` | `1.45` (`20.3`) | `0.0` | `GoogleFonts.rubik(...)` |
| `label-lg` | `Rubik` | `500` (Medium) | `14.0` | `1.25` (`17.5`) | `0.01` | `GoogleFonts.rubik(...)` |
| `label-sm` | `Rubik` | `500` (Medium) | `12.0` | `1.20` (`14.4`) | `0.02` | `GoogleFonts.rubik(...)` |
| `mono-sm` | `Geist Mono` | `500` (Medium) | `12.0` | `1.30` (`15.6`) | `0.0` | `GoogleFonts.geistMono(fontFeatures: [FontFeature.tabularFigures()])` |

---

## 5. Spacing, Radii & Frosted Glass

### Spacing Scale
- `pageMargin`: `20.0`
- `gutterXs`: `4.0`
- `gutterSm`: `8.0`
- `gutterMd`: `16.0`
- `gutterLg`: `20.0`
- `gutterXl`: `24.0`
- `section`: `32.0`

### Border Radii
- `sm`: `8.0` (badges, small chips)
- `default`: `12.0` (buttons, inputs)
- `md`: `16.0` (nested panels, provider tiles)
- `lg`: `20.0` (glass cards)
- `xl`: `28.0` (expanded bottom navigation dock, modal sheets)
- `full`: `9999.0` (collapsed nav pill, avatars, pills)

### Glassmorphism Spec (`BackdropFilter`)

Wrap glass containers in `ClipRRect` + `BackdropFilter`:

| Surface | Blur (`sigmaX` / `sigmaY`) | Light Fill | Dark Fill | Border (`1.0 px`) |
| :--- | :--- | :--- | :--- | :--- |
| **Sticky Header** | `24.0` | `#FDF9F5` @ `0.80` | `#141311` @ `0.80` | Bottom `#E1BFB5` @ `0.50` / `#59413A` @ `0.60` |
| **Standard Glass Card** | `20.0` | `#FFFFFF` @ `0.85` | `#1C1C19` @ `0.85` | `#E1BFB5` @ `0.60` / `#59413A` @ `0.60` |
| **Expanded Bottom Dock** | `28.0` | `#FFFFFF` @ `0.85` | `#20201D` @ `0.85` | `#E1BFB5` @ `0.60` / `#59413A` @ `0.70` |
| **Collapsed Nav Pill** | `28.0` | `#FFFFFF` @ `0.90` | `#20201D` @ `0.90` | `#E1BFB5` @ `0.60` / `#59413A` @ `0.70` |

---

## 6. Phosphor Icons Inventory (`phosphor_flutter`)

All icons use `phosphor_flutter` (`PhosphorIconsRegular` for inactive/outline states, `PhosphorIconsFill` for active/accent states).

| UI Element | Screen(s) | Web Class (`@phosphor-icons/web`) | Flutter (`phosphor_flutter`) | Size |
| :--- | :--- | :--- | :--- | :--- |
| **Next / Continue** | Onboarding Welcome | `ph ph-arrow-right` | `PhosphorIconsRegular.arrowRight` | `18.0` |
| **Google SSO** | Login | `ph-bold ph-google-logo` | `PhosphorIconsBold.googleLogo` | `18.0` |
| **Passkey / Biometric** | Login | `ph ph-fingerprint` | `PhosphorIconsRegular.fingerprint` | `18.0` |
| **Email Field** | Login | `ph ph-envelope-simple` | `PhosphorIconsRegular.envelopeSimple` | `18.0` |
| **Password Field** | Login | `ph ph-lock-simple` | `PhosphorIconsRegular.lockSimple` | `18.0` |
| **Show Secret** | Login, Settings | `ph ph-eye` | `PhosphorIconsRegular.eye` | `18.0` |
| **Hide Secret** | Login, Settings | `ph ph-eye-slash` | `PhosphorIconsRegular.eyeSlash` | `18.0` |
| **Search Threads** | Inbox | `ph ph-magnifying-glass` | `PhosphorIconsRegular.magnifyingGlass` | `18.0` |
| **Thread Count** | Inbox | `ph ph-chat-circle-text` | `PhosphorIconsRegular.chatCircleText` | `15.0` |
| **Nav: Inbox (Active)** | Inbox | `ph-fill ph-tray` | `PhosphorIconsFill.tray` | `20.0` |
| **Nav: Inbox (Inactive)** | Settings | `ph ph-tray` | `PhosphorIconsRegular.tray` | `20.0` |
| **Nav: Millo / Ask Millo** | Inbox, Settings | `ph ph-sparkle` | `PhosphorIconsRegular.sparkle` | `20.0` / `16.0` |
| **Nav: Drafts** | Inbox, Settings | `ph ph-note-pencil` | `PhosphorIconsRegular.notePencil` | `20.0` |
| **Nav: Settings (Active)** | Settings | `ph-fill ph-sliders-horizontal` | `PhosphorIconsFill.slidersHorizontal` | `20.0` |
| **Nav: Settings (Inactive)** | Inbox | `ph ph-sliders-horizontal` | `PhosphorIconsRegular.slidersHorizontal` | `20.0` |
| **Expand Nav Pill** | Inbox, Settings | `ph ph-caret-up` | `PhosphorIconsRegular.caretUp` | `16.0` |
| **Close Assistant** | AI Assistant | `ph ph-x` | `PhosphorIconsRegular.x` | `18.0` |
| **Send Prompt** | AI Assistant | `ph ph-arrow-up` | `PhosphorIconsRegular.arrowUp` | `18.0` |
| **Theme Section** | Settings | `ph-fill ph-palette` | `PhosphorIconsFill.palette` | `18.0` |
| **Theme: Light** | Settings | `ph ph-sun` | `PhosphorIconsRegular.sun` | `18.0` |
| **Theme: Dark** | Settings | `ph ph-moon` | `PhosphorIconsRegular.moon` | `18.0` |
| **Theme: System** | Settings | `ph ph-circle-half` | `PhosphorIconsRegular.circleHalf` | `18.0` |
| **BYOK Section / Key** | Settings | `ph-fill ph-key` / `ph ph-key` | `PhosphorIconsFill.key` / `PhosphorIconsRegular.key` | `18.0` |
| **SMTP Section** | Settings | `ph-fill ph-hard-drives` | `PhosphorIconsFill.hardDrives` | `18.0` |

---

## 7. Collapsible Bottom Navigation Behavior

The primary shell (`Inbox` and `Settings`) uses a floating bottom bar anchored `16.0 px` above the bottom safe area (`maxWidth: 358.0`):

1. **Expanded Dock (`#navExpanded`):**
   - Full width (`maxWidth: 358.0`), `borderRadius: 28.0`, 4 equal-width tabs (**Inbox**, **Millo**, **Drafts**, **Settings**).
   - Active tab shows `surfaceVariant.withOpacity(0.70)` pill background, `primary` icon (`PhosphorIconsFill`) and `primary` label.
2. **Scroll-to-Pill Transition:**
   - Listen to `ScrollNotification` (`UserScrollNotification` / `ScrollUpdateNotification`).
   - **Collapse:** When scroll offset `> 60.0 px` and scrolling **down** (`delta > 0`), morph to the **Collapsed Floating Pill**.
   - **Expand:** When scrolling **up** (`delta < -12.0 px`) or tapping the collapsed pill's active label/caret, morph back to the **Expanded Dock**.
   - **Timing:** `280 ms` with `Curves.easeOutCubic`.
3. **Collapsed Floating Pill (`#navCollapsedPill`):**
   - Compact `StadiumBorder` (`9999.0` radius) containing:
     - Active tab icon (`PhosphorIconsFill`, `18.0 px`) + label + `PhosphorIconsRegular.caretUp` (`16.0 px`)
     - `1.0 px` vertical divider (`16.0 px` height)
     - **Ask Millo** `StadiumBorder` pill CTA (`primary` fill, `onPrimary` text, `PhosphorIconsRegular.sparkle` `16.0 px`)

---

## 8. Animations & Motion Choreography

Millo uses warm, spring-eased motion (`Cubic(0.22, 1.0, 0.36, 1.0)`) and slow ambient background drift, respecting `MediaQuery.disableAnimations` (`prefers-reduced-motion`).

| Motion Pattern | Screens | Duration & Curve | Flutter Equivalent |
| :--- | :--- | :--- | :--- |
| **`ambientDrift`** | All screens | `14 s` / `18 s`, `Curves.easeInOut`, `repeat(reverse: true)` | `AnimationController` driving `Transform.translate` (`±12 px`, `±16 px`) & `scale(1.0 → 1.06)` on blurred radial orbs |
| **`heroFloat3D`** | Onboarding 1 & 2 | `6 s`, `Curves.easeInOut`, `repeat(reverse: true)` | `SlideTransition` (`0 → -8 px` Y) + slight `Transform.rotate` (`0° → 1.2°` / `-1.2°`) |
| **`fadeUpSpring`** | All screens | `500 ms`, `Cubic(0.22, 1.0, 0.36, 1.0)`, `50–60 ms` stagger | `FadeTransition` + `SlideTransition` (`Offset(0, 0.04)` → `Offset.zero`) with staggered `Interval`s |
| **`sheetSlideUp`** | AI Assistant | `480 ms`, `Cubic(0.22, 1.0, 0.36, 1.0)` | Modal bottom sheet transition (`SlideTransition` `24 px → 0` + `FadeTransition`) |
| **`unreadPulse`** | Inbox (Light/Dark) | `2.6 s`, `Curves.easeInOut`, `repeat(reverse: true)` | `AnimatedBuilder` pulsing unread dot opacity (`1.0 → 0.55`) and scale (`1.0 → 0.88`) |
| **`navMorph`** | Inbox, Settings | `260 ms` opacity / `280 ms` transform, `Cubic(0.22, 1.0, 0.36, 1.0)` | `AnimatedSwitcher` or dual `AnimatedOpacity` + `AnimatedScale` + `AnimatedSlide` between expanded dock and floating pill |
| **Tactile Press** | Cards, pills, buttons | `150 ms` | `AnimatedScale` (`1.0 → 0.985` on cards, `1.0 → 0.95` on pills/buttons) on `onTapDown` / `onTapUp` |

