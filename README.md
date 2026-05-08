# SlekReet — AI-Powered Chatbot

A bilingual-aware AI chatbot following the architecture in `docs/architecture.png`:

```
Flutter Client  ──HTTP──▶  Express + TS Backend  ──Streaming──▶  Anthropic Claude
       ▲                            │
       └──────── SSE tokens ────────┘
```

| Layer | Folder | Stack |
|-------|--------|-------|
| Frontend | [`slekreet_app/`](./slekreet_app) | Flutter (FVM 3.41.9), `flutter_bloc`, `hydrated_bloc`, `go_router`, `path_provider`, `http` |
| Backend  | [`slekreet_backend/`](./slekreet_backend) | Node.js + Express + TypeScript, `@anthropic-ai/sdk`, SSE |

## Quick start

In two terminals.

### 1. Backend

```bash
cd slekreet_backend
cp .env.example .env        # fill in ANTHROPIC_API_KEY (from console.anthropic.com)
npm install
npm run dev                 # http://localhost:3000
```

### 2. Flutter app

```bash
cd slekreet_app
fvm use 3.41.9
fvm flutter create --project-name slekreet --org com.slekreet \
  --platforms=android,ios,macos,web,windows,linux .
fvm flutter pub get
fvm flutter run
```

For an Android emulator the app auto-targets `http://10.0.2.2:3000`. Override with `--dart-define=API_BASE_URL=...` for a real device.

## What's inside

- **Streaming chat** — backend pipes Anthropic Claude tokens straight to the client over Server-Sent Events. Cancellation propagates to the upstream call when the client disconnects.
- **Persistent history** — `ChatBloc` is a `HydratedBloc`; the conversation is restored on app launch.
- **Khmer manuscript-inspired theme** — palm-leaf parchment palette honoring _Sastra Slëk Rëet_.
- **Cancel mid-stream** — the send button turns into a stop button while a response is streaming.
- **Error surfacing** — server errors and connectivity issues show in an inline banner without nuking the conversation.

## Configuration

| Variable | Where | Purpose |
|---|---|---|
| `ANTHROPIC_API_KEY` | backend `.env` | Required. Used server-side only — never sent to the client. |
| `ANTHROPIC_MODEL`   | backend `.env` | Defaults to `claude-sonnet-4-5`. |
| `MAX_TOKENS`        | backend `.env` | Maximum response length (defaults to `1024`). |
| `SYSTEM_PROMPT`     | backend `.env` | Persona/style for the assistant. |
| `PORT`              | backend `.env` | Backend port (defaults to `3000`). |
| `CORS_ORIGIN`       | backend `.env` | Defaults to `*` for local dev. |
| `API_BASE_URL`      | flutter `--dart-define` | Backend URL the app connects to. |

## Project structure

```
ChatBot/
├── README.md                ← you are here
├── slekreet_backend/        ← Express + TypeScript + Anthropic SSE
│   ├── package.json
│   ├── tsconfig.json
│   ├── .env.example
│   └── src/server.ts
└── slekreet_app/            ← Flutter app
    ├── pubspec.yaml
    ├── analysis_options.yaml
    └── lib/
        ├── main.dart
        ├── app/
        ├── core/
        └── features/chat, features/splash
```
