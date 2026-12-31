# Millo

> AI-assisted mobile email client with a real backend.

Millo is an email client built for startup founders and operators who want clarity
over inbox noise. The app uses a dark, restrained interface; the landing page
is a separate, darker, tech-forward presentation.

Built with **Flutter** (Dart) and **FastAPI** (Python). The app talks to a real
backend for accounts, mailbox connections, IMAP sync, and SMTP replies. AI
analysis, drafting, and chat run on the backend; Composio is the gateway for
Gmail, GitHub, and Drive actions.

## Status

- **Done:** FastAPI backend with scrypt password hashing, JWT bearer auth,
  mailbox CRUD, IMAP sync, and SMTP replies. Flutter sign-in, inbox, thread
  detail, replies, drafts, settings, and mailbox connection are wired to it.
- **Done:** backend API tests and Flutter widget/unit tests pass; a release web
  build succeeds.
- **Done:** server-side AI analysis, replies, chat, and compose; Composio agent
  endpoint with previews, permissions, and an action log.
- **Pending:** a production backend deployment with AI/Composio secrets, a real
  IMAP/SMTP account login, and an end-to-end device smoke test.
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
| `AI_API_KEY` | For AI features | Server-side provider key; never sent to the app |
| `AI_MODEL` | No | Default `gpt-4o-mini` |
| `AI_BASE_URL` | No | OpenAI-compatible chat endpoint |
| `AI_EMBEDDING_MODEL` | No | Default `text-embedding-3-small` |
| `AI_EMBEDDING_BASE_URL` | No | OpenAI-compatible embeddings endpoint |
| `COMPOSIO_API_KEY` | For Composio actions | Composio project API key, not a user CLI key |
| `COMPOSIO_USER_ID` | Optional | Restricts connected accounts to one user |
| `COMPOSIO_GMAIL_ACCOUNT_ID` | For Gmail actions | Connected account ID from Composio |
| `COMPOSIO_GOOGLEDRIVE_ACCOUNT_ID` | For Drive actions | Connected account ID from Composio |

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

## AI and Composio

Millo's AI layer is server-side. The Flutter app calls the backend; provider
keys are never placed in the app or in the browser build.

- `backend/app/ai.py` calls an OpenAI-compatible chat/embeddings API.
- `backend/app/composio.py` calls Composio's REST API to execute tools for a
  connected account.
- `backend/app/main.py` exposes the AI routes and enforces per-tool permissions.
- `memories`, `permissions`, and `agent_actions` tables store personal memory,
  tool permissions, and an audit log in Postgres.

Routes:

| Route | Purpose |
| :--- | :--- |
| `POST /api/ai/analyze-inbox` | Summarize and prioritize the newest threads |
| `POST /api/ai/analyze-thread` | Summarize one thread, including meetings and spam signals |
| `POST /api/ai/reply` | Draft a reply; does not send |
| `POST /api/ai/compose` | Draft a new email from instructions |
| `POST /api/ai/search` | Semantic search over the mailbox; keyword fallback |
| `POST /api/ai/agent` | Choose a Composio tool, preview it, and execute with `confirm: true` |
| `GET/POST/DELETE /api/ai/memory` | Read/write persistent personal memory |
| `GET /api/ai/composio/accounts` | List connected Composio accounts |
| `GET /api/ai/status` | Show whether AI/Composio are configured |

The agent is deliberately two-step. `confirm: false` returns the chosen tool and
arguments. `confirm: true` executes only if a permission row allows the tool, and
writes an `agent_actions` row. The current tool catalog is `GMAIL_SEND_EMAIL`,
`GMAIL_CREATE_EMAIL_DRAFT`, `GITHUB_CREATE_ISSUE`, and
`GOOGLEDRIVE_CREATE_FILE`. Gmail and Drive are the personal-use path; GitHub is
included for completeness.

Composio is the integration gateway, not the reasoning layer. Millo chooses the
tool and arguments from the email context; Composio authenticates and executes
against the connected account. Connect Gmail and Drive in Composio for the project
that owns `COMPOSIO_API_KEY`, then set the matching connected account IDs.

The Flutter app uses the backend for inbox/thread analysis, replies, chat, and
compose. Settings no longer asks for an AI key.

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