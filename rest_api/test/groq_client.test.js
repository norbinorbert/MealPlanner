import assert from 'node:assert/strict';
import { createServer } from 'node:http';
import { after, before, test } from 'node:test';

import { ApiError } from '../src/errors.js';
import { createGroqClient } from '../src/meal_plans/groq_client.js';

const servers = [];

/**
 * Starts a fake AI provider and returns its base URL together with the list
 * of requests it received. `respond` writes the provider's answer.
 */
async function fakeProvider(respond) {
  const requests = [];
  const server = createServer((req, res) => {
    let body = '';
    req.on('data', (chunk) => {
      body += chunk;
    });
    req.on('end', () => {
      requests.push({
        url: req.url,
        authorization: req.headers.authorization,
        body: JSON.parse(body),
      });
      respond(res);
    });
  });
  await new Promise((resolve) => server.listen(0, '127.0.0.1', resolve));
  servers.push(server);
  return { baseUrl: `http://127.0.0.1:${server.address().port}`, requests };
}

function json(res, status, payload) {
  res.writeHead(status, { 'Content-Type': 'application/json' });
  res.end(JSON.stringify(payload));
}

function client(baseUrl, overrides = {}) {
  return createGroqClient({
    apiKey: 'test-key',
    baseUrl,
    model: 'test-model',
    timeoutMs: 2000,
    ...overrides,
  });
}

const call = {
  messages: [{ role: 'user', content: '{}' }],
  schema: { type: 'object' },
};

function assertApiError(status, code) {
  return (error) =>
    error instanceof ApiError && error.status === status && error.code === code;
}

const originalError = console.error;
before(() => {
  console.error = () => {};
});
after(() => {
  console.error = originalError;
  for (const server of servers) {
    server.closeAllConnections();
    server.close();
  }
});

test('sends an authenticated structured-output request', async () => {
  const { baseUrl, requests } = await fakeProvider((res) =>
    json(res, 200, { choices: [{ message: { content: '{"days":[]}' } }] }),
  );

  const content = await client(baseUrl)(call);

  assert.equal(content, '{"days":[]}');
  assert.equal(requests.length, 1);
  const [request] = requests;
  assert.equal(request.url, '/chat/completions');
  assert.equal(request.authorization, 'Bearer test-key');
  assert.equal(request.body.model, 'test-model');
  assert.deepEqual(request.body.messages, call.messages);
  assert.deepEqual(request.body.response_format, {
    type: 'json_schema',
    json_schema: { name: 'meal_plan', strict: true, schema: call.schema },
  });
});

test('reports a provider rate limit as a busy AI service', async () => {
  const { baseUrl } = await fakeProvider((res) =>
    json(res, 429, { error: { message: 'Rate limit reached' } }),
  );

  await assert.rejects(client(baseUrl)(call), assertApiError(503, 'ai_busy'));
});

test('reports other provider errors as an unavailable AI service', async () => {
  const { baseUrl } = await fakeProvider((res) =>
    json(res, 401, { error: { message: 'Invalid API Key' } }),
  );

  await assert.rejects(
    client(baseUrl)(call),
    assertApiError(503, 'ai_unavailable'),
  );
});

test('reports an empty answer as an invalid AI response', async () => {
  const { baseUrl } = await fakeProvider((res) =>
    json(res, 200, { choices: [{ message: { content: '' } }] }),
  );

  await assert.rejects(
    client(baseUrl)(call),
    assertApiError(502, 'invalid_ai_response'),
  );
});

test('gives up when the provider does not answer in time', async () => {
  const { baseUrl } = await fakeProvider(() => {
    // Never answers.
  });

  await assert.rejects(
    client(baseUrl, { timeoutMs: 100 })(call),
    assertApiError(504, 'ai_timeout'),
  );
});

test('reports an unreachable provider as an unavailable AI service', async () => {
  // Port 9 (discard) is not listening on the loopback interface.
  await assert.rejects(
    client('http://127.0.0.1:9')(call),
    assertApiError(503, 'ai_unavailable'),
  );
});

test('does not call the provider without an API key', async () => {
  const { baseUrl, requests } = await fakeProvider((res) => json(res, 200, {}));

  await assert.rejects(
    client(baseUrl, { apiKey: '' })(call),
    assertApiError(503, 'ai_not_configured'),
  );
  assert.equal(requests.length, 0);
});

