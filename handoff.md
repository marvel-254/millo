# Handoff — Millo

**Purpose:** working state of every track in the Millo project, required secrets,
and the immediate next steps. Read this before continuing the build.

Last updated: 2026-12-26

---

## 1. Mission (user requirements)

1. Build the **Millo** app in **Flutter**. All visual/content source: `prototype.zip`
   (contents extracted to `stitch_threadmymail_ai_client/`).
2. Create a **GitHub repo** named **`millo`**.
3. Prepare **CI/CD** — builds happen in **GitHub Actions** because this machine
   does not have enough RAM/CPU to build locally.
4. Host the **product landing page** on **Vercel** — static HTML/CSS (no framework).
5. Distribute the app via **GitHub Releases** — artifact is **Android APK only**
   (no AAB, no iOS).
6. Scope: **all 6 flows / 12 screens** (Light + Dark) per the Flutter spec.
7. Deliverables in this repo: this `handoff.md` + `README.md` (both done).

---

## 2. Repo layout

```
/home/marvel/millo/
├── prototype.zip                     # source archive (28 MB, do not commit)
├── stitch_threadmymail_ai_client/    # extracted HTML/Tailwind prototype (do not commit)
│   ├── millo_design_system.md        # design-system tokens
│   ├── millo_flutter_design_spec.md  # Flutter-specific spec (AUTHORITATIVE)
│   ├── <screen>/code.html            # per-screen HTML, light + _dark variants
│   └── millo_logo/screen.jpeg
├── lib/                              # Flutter app source (still scaffold, screens TBD #2)
├── test/
├── web/
├── android/  ios/
├── pubspec.yaml                      # deps: google_fonts ^6.2.1, phosphor_flutter ^2.1.0
├── README.md                         # done
└── handoff.md                        # this file
```

`millo_flutter_design_spec.md` is authoritative for Flutter work — color tokens,
typography, Phosphor icons, glassmorphism table, nav behavior, motion table.

## 3. Environment notes

| Tool | Version / status |
| :--- | :--- |
| Flutter | 3.47.9 stable, Dart `sdk: ^3.13.7` constraint |
| `flutter pub get` | OK (deps resolved, `package_config.json` exists) |
| `gh` CLI | authed as `marvel-254` (scopes: `repo`, `workflow`, ...) |
| git | 2.56.1 — repo `millo` NOT yet created, working dir not in a git repo |
| Vercel CLI | 69.1.0 — present but **unauthenticated / offline** (see 5) |

Local machine: **insufficient RAM/CPU for `flutter build`** — never rely on local
builds; CI is the build path of record.

## 4. Task board (from the original run)

| # | Task | Status |
| :--- | :--- | :--- |
| 1 | Create GitHub repo `millo`, commit, push, Vercel deploy | Blocked on Vercel auth (5) |
| 2 | Implement app screens (6 flows, 12 screens) | Pending |
| 3 | Build Vercel static landing page | Pending |
| 4 | Scaffold Flutter project + design tokens | Done (pubspec + deps) |
| 5 | Verify: `flutter analyze` + build APK | Pending (verify via CI) |
| 6 | GitHub Actions CI/CD (build APK → Releases) | Pending |
| 7-8 | `handoff.md` + `README.md` | Done |

## 5. Blockers & gotchas

### Vercel auth (blocker)
- `vercel whoami` fails: `network_error, "Couldn't reach api.vercel.com ... timed out"`.
  The local `~/.config/vercel/auth.json` is not a valid login. The environment is
  offline to api.vercel.com.
- **Owner action:** supply a `VERCEL_TOKEN` (from vercel.com → Account → Tokens).
- Deploy options once the token exists:
  1. **CI Git-integration route (recommended):** import the `millo` repo in Vercel,
     set root to `landing/` (or repo root if landing is there), Vercel auto-builds
     a static site. No token needed in CI.
  2. **CLI route:** `vercel --prod` with `VERCEL_TOKEN` stored as GitHub secret
     `VERCEL_TOKEN`, referenced by a deploy workflow.
- `vercel whoami` exit code may still be nonzero even when a token IS set in the
  environment — judge success by the deploy output, not by `whoami`.

### Build sandbox
- CI must run the Android build. Default `subosito/flutter-action` +
  `actions/setup-java` is the standard path (see next steps for the workflow).

## 6. Secrets (GitHub → Settings → Secrets → Actions)

Set all of these before the first release run:

| Secret | Needed for | Notes |
| :--- | :--- | :--- |
| `ANDROID_KEYSTORE` | signing release APK | base64 of `upload-keystore.jks` |
| `ANDROID_KEYSTORE_PASSWORD` | signing | |
| `ANDROID_KEY_ALIAS` | signing | |
| `ANDROID_KEY_PASSWORD` | signing | |
| `VERCEL_TOKEN` | Vercel CLI deploy (optional if using Git import) | |

Keystore source of truth (until you replace it): any JKS you generate, e.g.
`keytool -genkey -v -keystore millo-upload.jks -alias upload -keyalg RSA -keysize 2048`.
Never commit the keystore or passwords.

## 7. Next steps (recommended order)

1. **Init git + create repo `millo`.** `git init`, commit current tree, then
   `gh repo create millo --private --source=. --push` (or `--public` per preference).
2. **Write the CI/CD workflow** in `.github/workflows/`:
   - `build.yml` on push/tag: `flutter build apk --release` → upload artifact.
   - On tag `v*`: create a GitHub **Release** with the APK attached
     (`softprops/action-gh-release`), signing with the keystore secrets above.
3. **Implement the screens** (task 2) — port from `*_dark`/`code.html` per
   `millo_flutter_design_spec.md`. Wire screens 1→6, collapsible nav, Ambient
   Stack, glass tokens, Phosphor icons.
4. **Landing page** (task 3) — static `landing/index.html` (+ CSS) matching
   Warm Glass; deploy via Vercel Git import or the token route.
5. **Verify via CI** (task 5) — `flutter analyze`, `flutter test`, and the APK
   build all happen on GitHub runners; confirm green on first push.

## 8. Trusted token paths for future work

- Design tokens: `stitch_threadmymail_ai_client/millo_flutter_design_spec.md`
  (colors §3, typography §4, radii/glass §5, icons §6, nav §7, motion §8).
- Logo source: base64 in `stitch_threadmymail_ai_client/sign_in/code.html`
  (`<img src="data:image/png;base64,...">`) — extracted copy: `/tmp/millo_logo.png`.
