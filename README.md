# Millo

> AI-assisted mobile email client. **Warm Glass** design.

Millo is an email client built for startup founders and operators who want clarity
over inbox noise. It pairs **translucent frosted glass** with warm, sunlit ambient
backgrounds — soft peach, sand, and coral radial washes that give floating cards
physical depth without heavy drop shadows or dark-mode neon clichés.

Built with **Flutter** (Dart), targeting **Android** (APK distribution via GitHub
Releases) with a **GitHub Pages landing page**.

## Download

Current build: [v0.1.4](https://github.com/marvel-254/millo/releases/tag/v0.1.4) or [latest releases](https://github.com/marvel-254/millo/releases/latest) on GitHub Releases. The landing page is [marvel-254.github.io/millo](https://marvel-254.github.io/millo/).

- Android, arm64 APK.
- Install: allow unknown apps, then open the APK.
- Updates: use the release page and install the new APK over the existing one (same signing key).

---

## AI assistant

The assistant calls an OpenAI-compatible chat completions endpoint using the API key saved in Settings. Set the endpoint and model there; the key stays on the device. If no key is saved, the assistant asks you to add one.

---

## Design — Warm Glass

Project tokens live in the design reference:

- `stitch_threadmymail_ai_client/millo_design_system.md` — design-system tokens
  (color, typography, spacing, elevation, shapes, motion, voice).
- `stitch_threadmymail_ai_client/millo_flutter_design_spec.md` — Flutter-specific
  spec: color tokens, Google Fonts typography, Phosphor icons, glassmorphism
  (`BackdropFilter`) blur/border table, and the collapsible bottom-navigation
  behavior.

| Area | Spec |
| :--- | :--- |
| Primary / accent | Burnt Coral `#9B2F00` / Crimson Rose `#BA0035` |
| Canvas (light) | Sunlit Sand `#FDF9F5` |
| Canvas (dark) | Warm espresso-charcoal `#141311` |
| Display fonts | Plus Jakarta Sans |
| Body fonts | Rubik |
| Mono fonts | Geist Mono (`tabular-nums` for timestamps, ports, API keys) |
| Icons | Vendored Phosphor icons in `lib/theme/phosphor.dart` (regular for inactive, fill for active) |
| Glass | `ClipRRect` + `BackdropFilter`, blur σ 20–28, 1px translucent borders |
| Radii | 8 / 12 / 16 / 20 / 28 / `9999` (pill) |
| Motion | Warm spring `Cubic(0.22, 1.0, 0.36, 1.0)`, 120–500 ms |

## Screens

The prototype covers **6 flows / 12 screens**, each with a Light and Dark variant:

| Flow | Screens |
| :--- | :--- |
| Onboarding | Welcome (3D hero + value prop), AI Brief (3D visual + value prop) |
| Login | Email + password with show/hide, passkey entry point |
| Inbox | Search, unread filter, thread list, collapsible floating nav |
| AI Assistant | Millo chat sheet, thread summaries, quick-reply composer |
| Settings | Theme (Light / Dark / System), BYOK AI provider keys, SMTP config |
| Compose | Drafting and replying within threads |

Built and shipped in v0.1.4: welcome, AI brief, login, inbox, thread detail,
assistant, settings, and drafts. Email/password sign-in mints a one-hour HS256
JWT and stores it locally through `AuthService`. Google is removed. Passkey is
kept as a visible entry point but is not wired yet. There is no auth backend
yet; `AuthService.signIn` is the seam for a real token issuer.

## Project structure

```
lib/
  main.dart              # App entry point
  screens/               # welcome, AI brief, login, shell, inbox, thread detail,
                         # assistant, drafts, settings
  state/                 # app settings and thread store
  services/              # JWT auth (`auth_service.dart`)
  models/                # thread, message, draft
  data/                  # mock seed data
  theme/                 # Warm Glass tokens and vendored Phosphor icons
  widgets/               # glass card, ambient background
assets/
  logos/                 # Millo brand mark
  images/                # onboarding 3D brief render
```

The HTML/Tailwind prototype that this app is ported from lives in
`stitch_threadmymail_ai_client/` (one `code.html` per screen, light + `_dark`).

## Repo layout & automation

| Piece | Where | Status |
| :--- | :--- | :--- |
| App source | `lib/` | In progress |
| CI / CD (build + release APK) | `.github/workflows/` | See handoff |
| Distributable APK | GitHub Releases | v0.1.4 (arm64-v8a) |
| Landing page | GitHub Pages (`/docs`) | Live at marvel-254.github.io/millo |

## Local development

Prerequisites: Flutter `>= 3.13` Dart SDK constraint (project pins `sdk: ^3.13.7`).

```bash
# Get dependencies
flutter pub get

# Static analysis
flutter analyze

# Run tests
flutter test

# Run on a connected device / emulator
flutter run

# Build a release APK
flutter build apk --release
```

> **Note:** this machine's Android SDK is incomplete, so local APK builds fail
> with a missing build-tools error. CI builds the APK on GitHub hosted runners
> and attaches it to Releases; that's the canonical build pipeline.

Generated APK: `build/app/outputs/flutter-apk/app-release.apk`

## Configuration & secrets

Secrets are configured in GitHub repository settings (Settings → Secrets and
variables → Actions) and are required for the release workflow. Details,
names, and where each secret is consumed are documented in
[`handoff.md`](handoff.md).

- Android signing keystore + passwords — release build signing
- Optional: `GH_TOKEN` for release automation

## Getting help

- Open issues/PRs against this repository.
- See [`handoff.md`](handoff.md) for the working state of each track.
