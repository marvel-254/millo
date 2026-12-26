---
name: "Millo — Warm Glass"
description: "A sunlit glassmorphic design system with warm coral-terracotta accents, ambient depth, and sculpted squircle surfaces for Millo."
---

## Overview

Millo is an AI-assisted mobile email client built for startup founders and operators who want clarity over inbox noise. The visual language pairs **translucent frosted glass** with **warm, sunlit ambient backgrounds**—soft peach, sand, and coral radial washes that give floating cards physical depth without heavy drop shadows or dark-mode neon clichés.

## Colors

The palette is anchored by a rich **Burnt Coral** (`#9B2F00` / `#C2410C`) primary and a crisp **Crimson Rose** (`#BA0035`) secondary accent over a warm **Sunlit Sand** (`#FDF9F5`) canvas. Glassmorphic surfaces use semi-transparent `surface-container-lowest` (`#FFFFFF`) layers over soft ambient color washes, preserving high contrast for text and actions.

```yaml
colors:
  success: "#15803D"
  on-success: "#FFFFFF"
  warning: "#B45309"
  on-warning: "#FFFFFF"
  light:
    primary: "#9B2F00"
    on-primary: "#FFFFFF"
    primary-container: "#C2410C"
    on-primary-container: "#FFECE7"
    secondary: "#BA0035"
    on-secondary: "#FFFFFF"
    secondary-container: "#E21E49"
    on-secondary-container: "#FFFBFF"
    tertiary: "#0051AF"
    on-tertiary: "#FFFFFF"
    tertiary-container: "#0069DE"
    on-tertiary-container: "#ECF0FF"
    error: "#BA1A1A"
    on-error: "#FFFFFF"
    error-container: "#FFDAD6"
    on-error-container: "#93000A"
    background: "#FDF9F5"
    on-background: "#1C1C19"
    surface: "#FDF9F5"
    surface-dim: "#DDD9D6"
    surface-bright: "#FDF9F5"
    surface-container-lowest: "#FFFFFF"
    surface-container-low: "#F7F3EF"
    surface-container: "#F1EDE9"
    surface-container-high: "#EBE7E4"
    surface-container-highest: "#E5E2DE"
    on-surface: "#1C1C19"
    surface-variant: "#FFDBD0"
    on-surface-variant: "#59413A"
    outline: "#8D7168"
    outline-variant: "#E1BFB5"
    inverse-surface: "#31302E"
    inverse-on-surface: "#F4F0EC"
    inverse-primary: "#FFB59D"
    shadow: "#000000"
    scrim: "#000000"
  dark:
    primary: "#FFB59D"
    on-primary: "#5D1800"
    primary-container: "#C2410C"
    on-primary-container: "#FFECE7"
    secondary: "#FFB3B6"
    on-secondary: "#68001A"
    secondary-container: "#CC003C"
    on-secondary-container: "#FFDCDC"
    tertiary: "#ADC6FF"
    on-tertiary: "#002E69"
    tertiary-container: "#0069DE"
    on-tertiary-container: "#ECF0FF"
    error: "#FFB4AB"
    on-error: "#690005"
    error-container: "#93000A"
    on-error-container: "#FFDAD6"
    background: "#141311"
    on-background: "#E5E2DE"
    surface: "#141311"
    surface-dim: "#141311"
    surface-bright: "#3A3937"
    surface-container-lowest: "#0F0E0C"
    surface-container-low: "#1C1C19"
    surface-container: "#20201D"
    surface-container-high: "#2B2A28"
    surface-container-highest: "#363532"
    on-surface: "#E5E2DE"
    surface-variant: "#59413A"
    on-surface-variant: "#E1BFB5"
    outline: "#A88A81"
    outline-variant: "#59413A"
    inverse-surface: "#E5E2DE"
    inverse-on-surface: "#31302E"
    inverse-primary: "#AC3400"
    shadow: "#000000"
    scrim: "#000000"
```

## Typography

**Plus Jakarta Sans** anchors headlines and screen titles with clean geometric warmth. **Rubik** handles email previews, chat messages, and UI controls with effortless mobile legibility. **Geist Mono** formats timestamps, thread counts, and AI token/latency indicators with `tabular-nums`.

```yaml
typography:
  display-lg:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 38px
    fontWeight: 700
    lineHeight: 44px
    letterSpacing: -0.5px
  display-lg-mobile:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 30px
    fontWeight: 700
    lineHeight: 36px
    letterSpacing: -0.4px
  headline-lg:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 28px
    fontWeight: 700
    lineHeight: 34px
    letterSpacing: -0.3px
  headline-md:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 22px
    fontWeight: 600
    lineHeight: 28px
    letterSpacing: -0.2px
  title-md:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 17px
    fontWeight: 600
    lineHeight: 22px
    letterSpacing: -0.1px
  body-lg:
    fontFamily: "Rubik"
    fontSize: 16px
    fontWeight: 400
    lineHeight: 24px
    letterSpacing: 0px
  body-md:
    fontFamily: "Rubik"
    fontSize: 14px
    fontWeight: 400
    lineHeight: 20px
    letterSpacing: 0px
  label-lg:
    fontFamily: "Rubik"
    fontSize: 14px
    fontWeight: 500
    lineHeight: 20px
    letterSpacing: 0.1px
  label-sm:
    fontFamily: "Rubik"
    fontSize: 12px
    fontWeight: 500
    lineHeight: 16px
    letterSpacing: 0.2px
  mono-sm:
    fontFamily: "Geist Mono"
    fontSize: 12px
    fontWeight: 500
    lineHeight: 16px
    letterSpacing: 0px
```

## Layout & Spacing

Designed mobile-first at `390px` width using a fluid single-column grid with `20px` outer page margins and an `8px` base rhythm. Floating glass navigation docks sit `16px` above the bottom safe area, with `96px` bottom scroll clearance on main feeds so content never hides behind the collapsed pill.

```yaml
spacing:
  gutter-xs: 4px
  gutter-sm: 8px
  gutter-md: 16px
  gutter-lg: 20px
  gutter-xl: 24px
  section: 32px
  page-margin: 20px
```

## Elevation & Depth

Hierarchy is expressed through **glassmorphic translucency over ambient washes**:
- **Ambient Layer:** Soft, warm coral, peach, and sky radial gradients sit behind the viewport (`pointer-events-none`) to give frosted surfaces something luminous to refract.
- **Glass Cards & Sheets:** Semi-transparent `surface-container-lowest` (`bg-light-surface-container-lowest/75`) with `backdrop-blur-xl` and a crisp `1px` translucent border (`border-light-outline-variant/40`).
- **Floating Nav & Pill:** Elevated with `backdrop-blur-2xl`, `bg-light-surface-container-lowest/85`, and a soft warm ambient shadow (`shadow-lg`) so the collapsible bottom bar feels suspended above the scrolling inbox.

## Shapes

Sculpted squircle geometry balances friendly approachability with crisp structure. Cards and modal sheets use `20px` (`lg`), inputs and primary buttons use `16px` (`md`), and the collapsible bottom navigation bar transitions into a `9999px` (`full`) floating pill.

```yaml
rounded:
  sm: 8px
  DEFAULT: 12px
  md: 16px
  lg: 20px
  xl: 28px
  full: 9999px
```

## Motion & Micro-interaction

Transitions are fluid and spring-inspired. Interactive taps respond in `120ms`; sheets and AI assistant drawers enter with a decelerating curve in `280ms`; the collapsible bottom navigation bar smoothly morphs between its full-width dock and its compact floating pill on scroll.

```yaml
motion:
  state-change:
    duration: 120ms
    delay: 0ms
    timingFunction: ease-out
  surface-enter:
    duration: 280ms
    delay: 0ms
    timingFunction: cubic-bezier(0.2, 0, 0, 1)
  surface-exit:
    duration: 180ms
    delay: 0ms
    timingFunction: cubic-bezier(0.3, 0, 1, 1)
  nav-collapse:
    duration: 300ms
    delay: 0ms
    timingFunction: cubic-bezier(0.22, 1, 0.36, 1)
```

## Voice & Content Strategy

- **Tone:** Calm, executive, and direct. No filler, no hype ("Reimagine", "Seamlessly").
- **Capitalisation:** Sentence case for headings, buttons, and AI prompts; Title Case only for proper nouns and sender names.
- **Terminology:** Threads (not "conversations"), Briefs (AI summaries), Drafts, and Accounts.
- **Action Labels:** Specific verb phrases (`Connect Google`, `Summarize 4 unread`, `Send reply`, `Continue`).
- **Timestamps & Counts:** Tabular monospace (`10:42 AM`, `3m ago`, `4 unread`).

## Components

Component implementations live as individual HTML sticker sheet files in
`components/`. Each file contains the canonical, styled HTML components with
`<!-- COMPONENT: name -->` comment markers. Read each file before use.

- **Button** → `@components/button.html` — `button-primary`, `button-icon`, `button-with-icon`
- **Card** → `@components/card.html` — `card-elevated`, `card-action`, `card-interactive`, `card-interactive-2`
- **Input Field** → `@components/input-field.html` — `input-field-text`, `input-field-icon`
- **Typography** → `@components/typography.html` — `typography-display`, `typography-body`, `typography-label`
