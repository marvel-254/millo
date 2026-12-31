# Millo

> AI-assisted mobile email client with a real backend.

Millo is an email client built for startup founders and operators who want clarity
over inbox noise. The app uses its **Warm Glass** design language; the landing
page is a separate, darker, tech-forward presentation.

Built with **Flutter** (Dart) and **FastAPI** (Python). The app now talks to a real
backend for accounts, mailbox connections, IMAP sync, and SMTP replies instead of
using an in-memory mock thread store.

## Status

- **Done:** FastAPI backend with scrypt password hashing, JWT bearer auth,
  mailbox CRUD, IMAP sync, and SMTP replies. Flutter sign-in, inbox, thread
  detail, replies, drafts, settings, and mailbox connection are wired to it.
- **Done:** backend API tests and Flutter widget/unit tests pass; a release web
  build succeeds.
- **Pending:** a production backend deployment, a real IMAP/SMTP account login,
  and an end-to-end device smoke test.
- **Not wired:** passkey sign-in (visible but explicitly unavailable). Google was
  removed.

## Architecture

```
Flutter app
  lib/services/millo_api.dart   HttpMilloApi (JWT in flutter_secure_storage)
  lib/state/mail_store.dart     mailbox/thread/draft state
        |
        v
FastAPI backend
  /api/auth/*                   signup, signin, refresh-free bearer JWT
  /api/mailboxes/*              connect/list/sync/test mailbox
  /api/threads/*                list/detail/read/reply
        |
        +-- SQLAlchemy (SQLite locally, Postgres via DATABASE_URL)
        +-- IMAP fetch + SMTP send
        +-- Fernet encryption for mailbox credentials
```

Mailbox passwords and IMAP/SMTP credentials are encrypted at rest and never
returned by the API. Mailbox sync reads recent messages; replies are sent through
the configured SMTP server with `In-Reply-To` and `References`.

## Backend

The backend lives in `backend/`.

```bash
cd backend
python3 -m venv .venv
. .venv/bin/activate
pip install -r requirements.txt

# Development: SQLite is created automatically
uvicorn app.main:app --reload
```

Production environment variables:

| Variable | Required | Notes |
| :--- | :--- | :--- |
| `APP_ENV` | Yes in production | Set to `production`; missing secrets fail at boot |
| `DATABASE_URL` | Yes in production | SQLAlchemy URL, e.g. Postgres |
| `JWT_SECRET` | Yes in production | Long random secret |
| `MAIL_ENCRYPTION_KEY` | Yes in production | Fernet key |
| `WEB_ORIGIN` | Recommended | App origin(s) allowed by CORS; default `*` for development |
| `JWT_EXPIRE_DAYS` | No | Default 7 |

Generate production secrets:

```bash
python3 -c "import secrets; print(secrets.token_urlsafe(48))"
python3 -c "from cryptography.fernet import Fernet; print(Fernet.generate_key().decode())"
```

The default SQLite file is for local development only. Use Postgres for a
multi-user deployment.

### Render

A `render.yaml` blueprint is included for the API and a Postgres database. In
the Render dashboard, create the project from the repository and apply the
blueprint, or create the two resources manually with these settings:

- Web service root: `backend`
- Build: `pip install -r requirements.txt`
- Start: `uvicorn app.main:app --host 0.0.0.0 --port $PORT`
- Health check: `/api/health`
- Environment: `APP_ENV=production`, `PYTHON_VERSION=3.13`,
  `WEB_ORIGIN=https://marvel-254.github.io`
- `DATABASE_URL`: linked Postgres connection string
- `JWT_SECRET` and `MAIL_ENCRYPTION_KEY`: generated values stored as Render
  environment secrets

Generate secrets with:

```bash
python3 -c "import secrets; print(secrets.token_urlsafe(48))"
python3 -c "from cryptography.fernet import Fernet; print(Fernet.generate_key().decode())"
```

Keep `MAIL_ENCRYPTION_KEY` stable. Rotating it makes existing mailbox credentials
unreadable. The free Render tiers have limits and may sleep or expire; check the
current Render terms before relying on them for production mail data.

The service needs outbound access to IMAP port 993 and SMTP ports 587/465. Some
host plans block these; verify with a real mailbox connection after deploy.

API tests:

```bash
cd backend
python3 -m pytest -q tests/test_api.py
```

## Flutter app

```bash
flutter pub get
flutter analyze
flutter test
flutter build web --release
```

The API base URL defaults to `https://millo-api.onrender.com`. Override it for
local builds:

```bash
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000
flutter build web --release --dart-define=API_BASE_URL=http://localhost:8000
```

`10.0.2.2` is the Android emulator host for the machine running the backend.

## Android builds

Local Android builds on this machine are not reliable because the Android SDK is
incomplete. The canonical build is GitHub Actions, which builds a signed arm64
release APK on `main` and `v*` tags and attaches it to a GitHub Release for tags.
Signing secrets are repository secrets; see [`handoff.md`](handoff.md).

## Repo layout

```
backend/
  app/                 FastAPI routes, models, mail parsers, sync service
  tests/test_api.py    API tests with in-memory SQLite
lib/
  main.dart            App entry and auth/mail bootstrap
  screens/             welcome, AI brief, login, shell, inbox, thread detail,
                       assistant, drafts, settings, connect mailbox
  services/            MilloApi interface and HttpMilloApi
  state/               AuthSession and MailStore
  models/              user, mailbox, thread, message, draft
  theme/               design tokens and vendored Phosphor icons
test/                  widget and unit tests
docs/                  GitHub Pages landing page
```

## Getting help

- Open issues or PRs against this repository.
- See [`handoff.md`](handoff.md) for CI, signing, and environment details.