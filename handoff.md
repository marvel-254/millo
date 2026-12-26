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
4. Product landing page on **Cloudflare Pages** (static HTML/CSS, no framework).
   Vercel is dropped: Hobby is personal/non-commercial only, and
   `api.vercel.com` is unreachable from this machine.
5. Distribute an **Android APK** via **GitHub Releases** on tags `v*`. No AAB, no iOS.
6. Scope: the prototype's 7 flows (onboarding welcome, AI brief, sign in, inbox,
   thread detail, AI assistant, settings BYOK/SMTP), light + dark. Thread detail
   is in scope because reply/compose live there.
7. Deliverables: this `handoff.md` + `README.md`, the app, and the first release APK.

---

## 2. Current state (verified 2026-12-26)

- Repo `marvel-254/millo` is **public**, `main` clean and in sync with origin.
- Latest commit fixes the APK artifact name (`app-arm64-v8a-release.apk`) and CI
  is green on main.
- `lib/main.dart` now mounts the Warm Glass theme and the welcome screen.
  Theme tokens, ambient background, glass card, and the welcome hero are in.
- Phosphor icons and fonts are vendored in `assets/fonts` with a small
  `lib/theme/phosphor.dart` registry: `phosphor_flutter 2.1.0` does not compile
  against Flutter 3.47 because it extends `IconData`, which is final.
- `test/widget_test.dart` has two passing tests (phone and small-phone layout).
- No landing page. **No releases yet. No signing secrets configured.**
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
├── lib/                              # app source (still scaffold)
├── test/
├── web/
├── android/  ios/
├── .github/workflows/android-release.yml
├── pubspec.yaml                      # google_fonts ^6.2.1, phosphor_flutter ^2.1.0
├── README.md
└── handoff.md                        # this file
```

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

Signing behavior:

- **Tagged releases fail closed.** If any of the four keystore secrets is missing,
  the job errors before building. No debug-signed release can be published.
- Non-tag builds and PRs use debug signing when secrets are absent; the artifact
  is not published. That is intentional.
- `key.properties` is written with `printf` (not a heredoc) and gitignored.
  The old heredoc had an indented terminator, which would have swallowed the
  rest of the script.

Remaining pipeline work: none critical. Confirm the first real tagged run with
secrets set, including that the APK is signed with the release key.

---

## 5. Secrets (GitHub → Settings → Secrets → Actions)

All four are **not set yet**.

| Secret | Needed for | Notes |
| :--- | :--- | :--- |
| `ANDROID_KEYSTORE` | signing release APK | base64 of the JKS |
| `ANDROID_KEYSTORE_PASSWORD` | signing | |
| `ANDROID_KEY_ALIAS` | signing | |
| `ANDROID_KEY_PASSWORD` | signing | |

`VERCEL_TOKEN` is no longer used.

Keystore: generate once, back it up outside the repo, and never commit it.

```bash
keytool -genkey -v -keystore millo-upload.jks -alias upload \
  -keyalg RSA -keysize 2048 -validity 10000
base64 -i millo-upload.jks   # paste into ANDROID_KEYSTORE
```

Until these exist, the first tag will fail by design. That is the guard working.

---

## 6. Environment notes

| Tool | Version / status |
| :--- | :--- |
| Flutter | 3.47.9 stable, Dart `sdk: ^3.13.7` |
| `flutter pub get` | OK, `package_config.json` exists |
| `gh` CLI | authed as `marvel-254` |
| git | 2.56.1, repo on `main`, clean |
| Cloudflare | landing target; no token needed for Git integration |

Local machine is not a build host (2 cores, 7.7 GB, incomplete Android SDK).
CI is the build path of record. `flutter analyze` and `flutter test` are usable
locally for fast feedback.

---

## 7. Next steps (recommended order)

1. **Enable releases:** generate the keystore, back it up, set the four secrets,
   then push a `v0.1.0` tag and confirm a signed release APK appears.
2. **Navigation shell:** routing plus the dock that collapses to a pill on
   scroll. Bundle Plus Jakarta Sans, Rubik, and Geist Mono as assets rather
   than runtime `google_fonts` fetches.
3. **Screens** in prototype order with mock data: AI brief, sign in,
   inbox, thread detail/reply, assistant sheet, settings. Replace the counter
   test with real smoke tests as screens land.
4. **Landing page:** static `landing/` (or repo root) matching Warm Glass, deploy
   via Cloudflare Pages Git integration. One download button pointing at the latest
   release, plus a `latest.json` for in-app update prompts.
5. **Verify:** analyze, tests, green CI, tagged release, install on a device.