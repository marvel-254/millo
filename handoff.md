# Handoff — Millo

**Purpose:** working state of every track in the Millo project, required secrets,
and the immediate next steps. Read this before continuing the build.

Last updated: 2026-12-26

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

## 2. Current state (verified 2026-12-26)

- Repo `marvel-254/millo` is **public**, `main` clean and in sync with origin.
- **v0.1.0 released**: `app-arm64-v8a-release.apk`, signed with the release key,
  app label `Millo`, launcher icon from the brand logo. The release was re-cut
  after fixing the label and icon.
- **Landing page live**: https://marvel-254.github.io/millo/ (GitHub Pages,
  `/docs` on `main`). Hero, this build, coming next, install steps, footer.
- `lib/main.dart` mounts the Warm Glass theme and the welcome screen. Theme
  tokens, ambient background, glass card, and the welcome hero are in.
- Phosphor icons and fonts are vendored in `assets/fonts` with a small
  `lib/theme/phosphor.dart` registry: `phosphor_flutter 2.1.0` does not compile
  against Flutter 3.47 because it extends `IconData`, which is final.
- `test/widget_test.dart` has two passing tests (phone and small-phone layout).
- Landing page is static HTML/CSS: hero, build scope, coming next, install steps.
  The download button points at `releases/latest`.
- Prototype source and both design `.md` files are local-only and gitignored.
  The authoritative spec is
  `stitch_threadmymail_ai_client/millo_flutter_design_spec.md`.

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

1. **Navigation shell:** routing plus the dock that collapses to a pill on
   scroll. Bundle Plus Jakarta Sans, Rubik, and Geist Mono as assets rather
   than runtime `google_fonts` fetches.
2. **Screens** in prototype order with mock data: AI brief, sign in,
   inbox, thread detail/reply, assistant sheet, settings. Replace the counter
   test with real smoke tests as screens land.
3. **Landing page:** live now. Add a `latest.json` for in-app update prompts and
   a short changelog if the release page is not enough.
4. **Verify:** install v0.1.0 on a device, confirm the icon/label, then build
   the next release with a bumped version and a green CI run.