import 'dotenv/config';
import express, { Request, Response } from 'express';
import cors from 'cors';

import {
  ChatMessage,
  createProvider,
  LlmProvider,
} from './providers';

// ---------------------------------------------------------------------------
// Config
// ---------------------------------------------------------------------------

const PORT = parseInt(process.env.PORT ?? '3000', 10);
const MAX_TOKENS = parseInt(process.env.MAX_TOKENS ?? '1024', 10);
const SYSTEM_PROMPT =
  process.env.SYSTEM_PROMPT ??
  'You are SlekReet, a thoughtful assistant inspired by traditional Khmer palm-leaf manuscripts.';

const corsOriginEnv = process.env.CORS_ORIGIN ?? '*';
const corsOrigin =
  corsOriginEnv === '*'
    ? '*'
    : corsOriginEnv.split(',').map((o) => o.trim()).filter(Boolean);

let provider: LlmProvider;
try {
  provider = createProvider();
} catch (err) {
  // eslint-disable-next-line no-console
  console.error(
    '[slekreet] Failed to initialize provider:',
    err instanceof Error ? err.message : err,
  );
  process.exit(1);
}

// ---------------------------------------------------------------------------
// App
// ---------------------------------------------------------------------------

const app = express();
app.use(cors({ origin: corsOrigin }));
app.use(express.json({ limit: '1mb' }));

app.get('/health', (_req: Request, res: Response) => {
  res.json({
    ok: true,
    provider: provider.name,
    model: provider.model,
  });
});

// ---------------------------------------------------------------------------
// Request validation
// ---------------------------------------------------------------------------

interface ChatRequestBody {
  messages: ChatMessage[];
}

function isValidMessage(m: unknown): m is ChatMessage {
  if (typeof m !== 'object' || m === null) return false;
  const obj = m as Record<string, unknown>;
  return (
    (obj.role === 'user' || obj.role === 'assistant' || obj.role === 'system') &&
    typeof obj.content === 'string'
  );
}

// ---------------------------------------------------------------------------
// SSE helpers
// ---------------------------------------------------------------------------

function sseInit(res: Response): void {
  res.setHeader('Content-Type', 'text/event-stream');
  res.setHeader('Cache-Control', 'no-cache, no-transform');
  res.setHeader('Connection', 'keep-alive');
  res.setHeader('X-Accel-Buffering', 'no');
  res.flushHeaders?.();
}

function sseSend(res: Response, event: string, data: unknown): void {
  res.write(`event: ${event}\n`);
  res.write(`data: ${JSON.stringify(data)}\n\n`);
}

// ---------------------------------------------------------------------------
// /chat — streaming endpoint
// ---------------------------------------------------------------------------

app.post('/chat', async (req: Request, res: Response) => {
  // eslint-disable-next-line no-console
  console.log(`[slekreet] /chat ← ${req.ip ?? 'unknown'}`);

  const body = req.body as Partial<ChatRequestBody>;
  if (!body || !Array.isArray(body.messages) || body.messages.length === 0) {
    res.status(400).json({ error: 'Body must include a non-empty `messages` array.' });
    return;
  }
  if (!body.messages.every(isValidMessage)) {
    res.status(400).json({
      error: 'Each message must be { role: "user" | "assistant" | "system", content: string }.',
    });
    return;
  }

  sseInit(res);

  const abortController = new AbortController();
  req.on('close', () => abortController.abort());

  const t0 = Date.now();
  // eslint-disable-next-line no-console
  console.log(
    `[slekreet] calling ${provider.name} (model=${provider.model}, msgs=${body.messages.length})`,
  );

  try {
    let firstEvent = true;
    for await (const event of provider.stream(body.messages, {
      signal: abortController.signal,
      systemPrompt: SYSTEM_PROMPT,
      maxTokens: MAX_TOKENS,
    })) {
      if (firstEvent) {
        firstEvent = false;
        // eslint-disable-next-line no-console
        console.log(
          `[slekreet] first event from ${provider.name} in ${Date.now() - t0}ms`,
        );
      }
      if (event.type === 'token') {
        sseSend(res, 'token', { content: event.text });
      } else if (event.type === 'done') {
        sseSend(res, 'done', { finish_reason: event.finishReason });
      }
    }

    // eslint-disable-next-line no-console
    console.log(`[slekreet] /chat done in ${Date.now() - t0}ms`);
    sseSend(res, 'end', { ok: true });
    res.end();
  } catch (err: unknown) {
    if (abortController.signal.aborted) {
      // eslint-disable-next-line no-console
      console.log('[slekreet] client disconnected mid-stream');
      return;
    }
    const e = err as {
      message?: string;
      status?: number;
      error?: { error?: { message?: string; type?: string } };
    };
    const status = e?.status ?? 'n/a';
    const apiMsg = e?.error?.error?.message;
    const message = apiMsg ?? e?.message ?? 'Unknown error';
    // eslint-disable-next-line no-console
    console.error(
      `[slekreet] /chat error after ${Date.now() - t0}ms (status=${status}):`,
      message,
    );
    try {
      sseSend(res, 'error', { error: `${status}: ${message}` });
      res.end();
    } catch {
      // headers already flushed
    }
  }
});

// ---------------------------------------------------------------------------
// Boot
// ---------------------------------------------------------------------------

app.listen(PORT, () => {
  // eslint-disable-next-line no-console
  console.log(`[slekreet] Backend listening on http://localhost:${PORT}`);
  // eslint-disable-next-line no-console
  console.log(
    `[slekreet] Provider: ${provider.name}  Model: ${provider.model}`,
  );
});
