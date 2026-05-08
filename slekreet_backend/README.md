# SlekReet Backend

Express + TypeScript backend for the SlekReet chatbot. It supports **two pluggable LLM providers**, switchable with one line in `.env`:

- **`ollama`** — local model, free, offline (default)
- **`anthropic`** — Claude API, paid

Same SSE contract for the Flutter client either way; the app doesn't change when you switch.

## Switching provider

Edit `.env`:

```env
PROVIDER=ollama        # or "anthropic"
```

Restart `npm run dev` (or let `ts-node-dev` reload). That's it.

## Quick start — Ollama (free, recommended for development)

1. Install Ollama: [ollama.com/download](https://ollama.com/download) — or `brew install ollama` on macOS.
2. Start the daemon (it usually starts automatically after install):
   ```bash
   ollama serve            # leave running, or use the menu-bar app
   ```
3. Pull a model (one-time):
   ```bash
   ollama pull llama3.2:3b
   ```
4. Run the backend:
   ```bash
   cd slekreet_backend
   cp .env.example .env    # PROVIDER=ollama is the default
   npm install
   npm run dev             # http://localhost:3000
   ```

That's it — no API key, no billing.

## Quick start — Anthropic (paid)

1. Create a key at [console.anthropic.com](https://console.anthropic.com) → **Settings → API Keys**.
2. Add credits at [console.anthropic.com/settings/billing](https://console.anthropic.com/settings/billing) (separate from Claude.ai Pro).
3. Edit `.env`:
   ```env
   PROVIDER=anthropic
   ANTHROPIC_API_KEY=sk-ant-...
   ANTHROPIC_MODEL=claude-haiku-4-5
   ```
4. Restart `npm run dev`.

## Endpoints

`GET /health` → `{ "ok": true, "provider": "ollama", "model": "llama3.2:3b" }`

`POST /chat` — Server-Sent Events stream.

Request body:

```json
{
  "messages": [
    { "role": "user", "content": "Hello!" }
  ]
}
```

Server emits:

- `event: token`  →  `{ "content": "..." }` (one per streamed delta)
- `event: done`   →  `{ "finish_reason": "stop" | ... }`
- `event: end`    →  `{ "ok": true }`
- `event: error`  →  `{ "error": "..." }`

## Adding another provider

Implement the `LlmProvider` interface in `src/providers.ts` and add a case to `createProvider()`. The HTTP layer (`server.ts`) is provider-agnostic.

## Production build

```bash
npm run build
npm start
```
