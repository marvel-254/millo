# Handoff — Millo

**Purpose:** working state of every track in the Millo project, required secrets,
and the immediate next steps. Read this before continuing the build.

Last updated: 2026-12-31

---

## 1. Mission (user requirements)

1. Build the **Millo** app in **Flutter**. All visual/content source:
   `prototype.zip` (extracted to `stitch_threadmymail_ai_client/`, local only).
2. GitHub repo **`millo`** — **public**, branch `main`.
3. CI/CD in **GitHub Actions**. Builds run on CI, not locally (this machine has
   2 cores / 7.7 GB and an incomplete Android SDK).
4. Static landing page on **GitHub Pages**, source `/docs` on `main`:
   **https://marvel-254.github.io/millo/** (live). Vercel is dropped; Cloudflare
   is dropped in favor of GitHub Pages per the user.
5. Distribute an **Android APK** via **GitHub Releases** on tags `v*`. No AAB, no iOS.
6. Scope: the prototype's 7 flows (onboarding welcome, AI brief, sign in, inbox,
   thread detail, AI assistant, settings BYOK/SMTP), light + dark. Thread detail
   is in scope because reply/compose live there.
7. Deliverables: this `handoff.md` + `README.md`, the app, the first release APK,
   and the live landing page.

---

## 2. Current state (verified 2026-12-27)

- Repo `marvel-254/millo` is **public**, `main` clean and in sync with origin.
- **v0.1.4 released**: `app-arm64-v8a-release.apk`, signed with the release key,
  app label `Millo`, launcher icon from the brand logo.
- **Onboarding flow**: Welcome -> AI Brief -> Login -> app shell. The AI Brief
  screen carries the 3D render (`assets/images/ai_brief_3d.png`) with Back and
  Get started. Login has email + password (show/hide, Forgot password snackbar)
  and a Passkey entry point. Google has been removed.
  Email/password mints a one-hour HS256 JWT through
  `lib/services/auth_service.dart` and stores it in `SharedPreferences`.
  Passkey is kept visible but is not wired yet (shows a "not wired yet"
  snackbar). There is no auth backend; `AuthService.signIn` is the seam for a
  real issuer.
- **Landing page live**: https://marvel-254.github.io/millo/ (GitHub Pages,
  `/docs` on `main`). Hero, this build, coming next, install steps, footer.
- `lib/main.dart` mounts the Warm Glass theme and the welcome screen. Theme
  tokens, ambient background, glass card, and the welcome hero are in.
- Phosphor icons and fonts are vendored in `assets/fonts` with a small
  `lib/theme/phosphor.dart` registry: `phosphor_flutter 2.1.0` does not compile
  against Flutter 3.47 because it extends `IconData`, which is final.
- `test/widget_test.dart` has 10 passing widget tests, including the onboarding
  flow, JWT email sign-in, password visibility, and the no-Google assertion.
  `test/ai_service_test.dart` has 3 passing tests,
  `test/auth_service_test.dart` has 4 (mint/verify, validation, session check,
  logout), and `test/assistant_test.dart` has 2. Total 19.
- Landing page is static HTML/CSS: hero, build scope, coming next, install steps.
  The download button points at `releases/latest`.
- Prototype source and both design `.md` files are local-only and gitignored.
  The authoritative spec is
  `stitch_threadmymail_ai_client/millo_flutter_design_spec.md`. The AI Brief
  3D render is copied into `assets/images/` and ships in the app.

---

## 2b. AI and Composio (current)

Millo's AI is server-side. The Flutter app calls FastAPI for inbox/thread
analysis, reply drafts, chat, and compose. `backend/app/ai.py` talks to an
OpenAI-compatible provider; `backend/app/composio.py` calls Composio's REST API.
`/api/ai/agent` returns a preview with `confirm: false` and executes only with
`confirm: true`, after checking a `permissions` row and writing an `agent_actions`
log.

Added tables: `memories`, `permissions`, `agent_actions`. Backend tests cover
analysis, reply, chat, agent preview/execution, and memory (9 tests total).

Render must have `AI_API_KEY`, `COMPOSIO_API_KEY`, and the connected-account IDs.
The Composio project API key must come from the same project that owns the Gmail/
Drive connections; the local CLI's `uak_...` user key is rejected by the project
REST endpoint. Set `COMPOSIO_GMAIL_ACCOUNT_ID` and
`COMPOSIO_GOOGLEDRIVE_ACCOUNT_ID` from that project.

Still open: deploying the updated service with those secrets, connecting Gmail
and Drive in Composio, and a real mailbox/device smoke test.

---

## 3. Repo layout

```
/home/marvel/millo/
├── prototype.zip                     # source archive (local only, do not commit)
├── stitch_threadmymail_ai_client/    # extracted prototype (local only)
│   ├── millo_design_system.md        # design-system tokens
│   ├── millo_flutter_design_spec.md  # Flutter-specific spec (AUTHORITATIVE)
│   ├── <screen>/code.html            # per-screen HTML, light + _dark variants
│   └── millo_logo/screen.jpeg
├── lib/                              # app source
│   ├── main.dart
│   ├── theme/
│   │   ├── warm_glass.dart
│   │   └── phosphor.dart
│   ├── widgets/
│   │   ├── glass_card.dart
│   │   └── ambient_background.dart
│   └── screens/
│       └── welcome_screen.dart
├── test/widget_test.dart
├── assets/
│   ├── logos/millo.png
│   └── fonts/                        # vendored Phosphor fonts
├── docs/                             # GitHub Pages site
│   ├── index.html
│   ├── styles.css
│   └── logo.png
├── android/
├── .github/workflows/android-release.yml
├── pubspec.yaml
├── README.md
└── handoff.md                        # this file
```

Keystore (outside repo): `~/millo-release/millo-upload.jks` and
`~/millo-release/credentials.txt` (`chmod 600`).

---

## 4. CI/CD

`.github/workflows/android-release.yml`

- Triggers: push to `main`, tag `v*`, pull request, manual dispatch.
- Sets up Java 17 + Flutter 3.47.9, caches Gradle, runs `pub get`, `analyze`,
  `flutter test`, then builds a release arm64-v8a APK with
  `--split-per-abi --target-platform android-arm64`.
- Uploads `build/app/outputs/flutter-apk/app-arm64-v8a-release.apk` as an
  artifact (14 days).
- On a `v*` tag it also creates a GitHub Release with that APK attached.
- The `v0.1.0` run completed and the release APK was verified: release signing
  cert matches the local keystore, label `Millo`, versionName `0.1.0`.

Signing behavior:

- **Tagged releases fail closed.** If any of the four keystore secrets is missing,
  the job errors before building. No debug-signed release can be published.
- Non-tag builds and PRs use debug signing when secrets are absent; the artifact
  is not published. That is intentional.

Remaining pipeline work: none critical. Confirm the next tagged build and check
that the Android `versionCode` increases.

---

## 5. Secrets (GitHub → Settings → Secrets → Actions)

All four are **set**.

| Secret | Needed for | Notes |
| :--- | :--- | :--- |
| `ANDROID_KEYSTORE` | signing release APK | base64 of the JKS |
| `ANDROID_KEYSTORE_PASSWORD` | signing | |
| `ANDROID_KEY_ALIAS` | signing | |
| `ANDROID_KEY_PASSWORD` | signing | |

`VERCEL_TOKEN` is no longer used. Cloudflare is no longer used.

Keystore: generated once, stored outside the repo with `chmod 600`. Back it up
outside the repo and never commit it. If it is lost, updates cannot be signed
over the original.

---

## 6. Environment notes

| Tool | Version / status |
| :--- | :--- |
| Flutter | 3.47.9 stable, Dart `sdk: ^3.13.7` |
| `flutter pub get` | OK, `package_config.json` exists |
| `gh` CLI | authed as `marvel-254` |
| git | 2.56.1, repo on `main`, clean |
| GitHub Pages | Live, `/docs` on `main`, HTTPS enforced |

Local machine is not a build host (2 cores, 7.7 GB, incomplete Android SDK).
CI is the build path of record. `flutter analyze` and `flutter test` are usable
locally for fast feedback.

---

## 7. Next steps (recommended order)

1. **Verify on device**: install v0.1.4, run Welcome -> AI Brief -> Login ->
   inbox, and check light/dark plus the 360x640 layout.
2. **Real auth**: replace `AuthService.signIn` with a call to your auth
   endpoint that returns a JWT, store that token, and verify it server-side.
   Remove the default dev secret and pass `JWT_SECRET` via `--dart-define`.
   Wire Passkey properly (WebAuthn/platform credential) when it is ready.
3. **Real email**: IMAP/SMTP with user credentials, attachments, and search.
4. **Landing**: add a `latest.json` for in-app update prompts if the release
   page is not enough.