import { ApiError } from '../errors.js';

// Upper bound for the answer, including the model's reasoning. A 7-day plan
// with 3 meals needs roughly 3,000 tokens; the limit keeps one request inside
// the free plan's 8,000 tokens per minute.
const maxCompletionTokens = 6000;

/**
 * Creates the function that asks Groq for a JSON answer.
 *
 * This is the only module that knows the AI provider. Groq exposes an
 * OpenAI-compatible chat completions API, so replacing the provider means
 * changing this file (and the `AI_*` settings), not the rest of the backend
 * or the mobile app. The API key never leaves the server.
 */
export function createGroqClient({ apiKey, baseUrl, model, timeoutMs }) {
  /**
   * Sends `messages` and returns the answer text, which follows `schema`.
   */
  return async function completeJson({ messages, schema }) {
    if (!apiKey) {
      throw new ApiError(
        503,
        'ai_not_configured',
        'The AI service is not configured on the server.',
      );
    }

    let response;
    try {
      response = await fetch(`${baseUrl}/chat/completions`, {
        method: 'POST',
        headers: {
          Authorization: `Bearer ${apiKey}`,
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({
          model,
          messages,
          response_format: {
            type: 'json_schema',
            json_schema: { name: 'meal_plan', strict: true, schema },
          },
          reasoning_effort: 'low',
          max_completion_tokens: maxCompletionTokens,
        }),
        signal: AbortSignal.timeout(timeoutMs),
      });
    } catch (error) {
      if (error.name === 'TimeoutError') {
        throw new ApiError(
          504,
          'ai_timeout',
          'The AI service took too long to respond.',
        );
      }
      console.error('AI provider request failed:', error.message);
      throw new ApiError(
        503,
        'ai_unavailable',
        'The AI service could not be reached.',
      );
    }

    if (!response.ok) {
      const detail = await response.text().catch(() => '');
      console.error(
        `AI provider responded with ${response.status}: ${detail.slice(0, 500)}`,
      );
      if (response.status === 429) {
        throw new ApiError(
          503,
          'ai_busy',
          'The AI service is busy. Try again in a minute.',
        );
      }
      throw new ApiError(
        503,
        'ai_unavailable',
        'The AI service is not available right now.',
      );
    }

    const body = await response.json();
    const content = body?.choices?.[0]?.message?.content;
    if (typeof content !== 'string' || content === '') {
      throw new ApiError(
        502,
        'invalid_ai_response',
        'The AI returned an empty answer.',
      );
    }
    return content;
  };
}

