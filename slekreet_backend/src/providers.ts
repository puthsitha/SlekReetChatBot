/**
 * Pluggable LLM providers.
 *
 * Adding a new provider:
 *   1. Implement `LlmProvider.stream(...)` — yield `TokenEvent` for each
 *      text delta, then a single `DoneEvent` when finished.
 *   2. Add a branch in `createProvider()`.
 *   3. Document its env vars in `.env.example`.
 *
 * The HTTP layer (server.ts) is provider-agnostic — it only consumes the
 * `ProviderEvent` async iterator and re-emits each event as an SSE frame.
 */
import 'dotenv/config';
import Anthropic from '@anthropic-ai/sdk';

// ---------------------------------------------------------------------------
// Public types
// ---------------------------------------------------------------------------

export type ChatRole = 'user' | 'assistant' | 'system';

export interface ChatMessage {
  role: ChatRole;
  content: string;
}

export interface TokenEvent {
  type: 'token';
  text: string;
}

export interface DoneEvent {
  type: 'done';
  finishReason: string;
}

export type ProviderEvent = TokenEvent | DoneEvent;

export interface StreamOptions {
  signal: AbortSignal;
  systemPrompt: string;
  maxTokens: number;
}

export interface LlmProvider {
  readonly name: string;
  readonly model: string;
  stream(
    messages: ChatMessage[],
    opts: StreamOptions,
  ): AsyncIterable<ProviderEvent>;
}

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

/**
 * Anthropic and Ollama both require user/assistant messages to alternate.
 * Strip system messages (they're sent separately) and merge consecutive
 * same-role messages so the upstream call always validates.
 */
function normalizeMessages(
  messages: ChatMessage[],
): { role: 'user' | 'assistant'; content: string }[] {
  const filtered = messages.filter((m) => m.role !== 'system') as Array<{
    role: 'user' | 'assistant';
    content: string;
  }>;

  while (filtered.length > 0 && filtered[0].role !== 'user') {
    filtered.shift();
  }

  const merged: { role: 'user' | 'assistant'; content: string }[] = [];
  for (const msg of filtered) {
    const last = merged[merged.length - 1];
    if (last && last.role === msg.role) {
      last.content = `${last.content}\n\n${msg.content}`;
    } else {
      merged.push({ role: msg.role, content: msg.content });
    }
  }
  return merged;
}

// ---------------------------------------------------------------------------
// Anthropic provider
// ---------------------------------------------------------------------------

class AnthropicProvider implements LlmProvider {
  readonly name = 'anthropic';
  readonly model: string;
  private readonly client: Anthropic;

  constructor() {
    if (!process.env.ANTHROPIC_API_KEY) {
      throw new Error(
        'ANTHROPIC_API_KEY is not set. Add it to .env, or set PROVIDER=ollama.',
      );
    }
    this.model = process.env.ANTHROPIC_MODEL ?? 'claude-haiku-4-5';
    this.client = new Anthropic({
      apiKey: process.env.ANTHROPIC_API_KEY,
      maxRetries: 0,
      timeout: 60_000,
    });
  }

  async *stream(
    messages: ChatMessage[],
    opts: StreamOptions,
  ): AsyncIterable<ProviderEvent> {
    const upstream = normalizeMessages(messages);
    if (upstream.length === 0) {
      throw new Error('Conversation must include at least one user message.');
    }

    const stream = this.client.messages.stream(
      {
        model: this.model,
        max_tokens: opts.maxTokens,
        system: opts.systemPrompt,
        messages: upstream,
      },
      { signal: opts.signal },
    );

    let finishReason = 'stop';
    for await (const event of stream) {
      if (
        event.type === 'content_block_delta' &&
        event.delta.type === 'text_delta'
      ) {
        const text = event.delta.text;
        if (text) yield { type: 'token', text };
      }
      if (event.type === 'message_delta' && event.delta.stop_reason) {
        finishReason = event.delta.stop_reason;
      }
    }

    yield { type: 'done', finishReason };
  }
}

// ---------------------------------------------------------------------------
// Ollama provider (local, free)
// ---------------------------------------------------------------------------

class OllamaProvider implements LlmProvider {
  readonly name = 'ollama';
  readonly model: string;
  private readonly baseUrl: string;

  constructor() {
    this.baseUrl = (
      process.env.OLLAMA_BASE_URL ?? 'http://localhost:11434'
    ).replace(/\/+$/, '');
    this.model = process.env.OLLAMA_MODEL ?? 'llama3.2:3b';
  }

  async *stream(
    messages: ChatMessage[],
    opts: StreamOptions,
  ): AsyncIterable<ProviderEvent> {
    const upstream = normalizeMessages(messages);
    if (upstream.length === 0) {
      throw new Error('Conversation must include at least one user message.');
    }

    const ollamaMessages: ChatMessage[] = [
      { role: 'system', content: opts.systemPrompt },
      ...upstream,
    ];

    let response: Response;
    try {
      response = await fetch(`${this.baseUrl}/api/chat`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          model: this.model,
          messages: ollamaMessages,
          stream: true,
          options: { num_predict: opts.maxTokens },
        }),
        signal: opts.signal,
      });
    } catch (err) {
      const msg = err instanceof Error ? err.message : String(err);
      throw new Error(
        `Could not reach Ollama at ${this.baseUrl}. Is it running? (ollama serve)\n  ${msg}`,
      );
    }

    if (!response.ok || !response.body) {
      const body = await response.text().catch(() => '');
      throw new Error(
        `Ollama returned ${response.status}: ${body || response.statusText}`,
      );
    }

    const reader = response.body.getReader();
    const decoder = new TextDecoder();
    let buffer = '';
    let finishReason = 'stop';

    while (true) {
      const { done, value } = await reader.read();
      if (done) break;

      buffer += decoder.decode(value, { stream: true });
      let nl: number;
      while ((nl = buffer.indexOf('\n')) >= 0) {
        const line = buffer.slice(0, nl).trim();
        buffer = buffer.slice(nl + 1);
        if (!line) continue;

        let frame: {
          message?: { content?: string };
          done?: boolean;
          done_reason?: string;
          error?: string;
        };
        try {
          frame = JSON.parse(line);
        } catch {
          continue;
        }

        if (frame.error) {
          throw new Error(`Ollama: ${frame.error}`);
        }
        const content = frame.message?.content;
        if (content) yield { type: 'token', text: content };
        if (frame.done) {
          if (frame.done_reason) finishReason = frame.done_reason;
        }
      }
    }

    yield { type: 'done', finishReason };
  }
}

// ---------------------------------------------------------------------------
// Factory
// ---------------------------------------------------------------------------

export function createProvider(): LlmProvider {
  const name = (process.env.PROVIDER ?? 'ollama').toLowerCase().trim();
  switch (name) {
    case 'ollama':
      return new OllamaProvider();
    case 'anthropic':
      return new AnthropicProvider();
    default:
      throw new Error(
        `Unknown PROVIDER "${name}". Use "ollama" or "anthropic".`,
      );
  }
}
