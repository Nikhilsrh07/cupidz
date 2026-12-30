import assert from 'node:assert/strict';
import { after, before, test } from 'node:test';
import { createServer } from '../src/server.mjs';

const token = 'a-test-token-that-is-long-enough-to-be-safe';
const env = {
  CUPIDZ_API_TOKEN: token,
  AI_API_KEY: 'test-provider-key',
  AI_BASE_URL: 'https://model.example/v1',
  AI_MODEL: 'test-model',
};
let server;
let baseUrl;

before(async () => {
  server = createServer({
    env,
    fetchImpl: async () => new Response(JSON.stringify({
      choices: [{ message: { content: 'A playful hello\nA warm hello\nA witty hello' } }],
    }), { status: 200 }),
  });
  await new Promise((resolve) => server.listen(0, '127.0.0.1', resolve));
  baseUrl = `http://127.0.0.1:${server.address().port}`;
});

after(async () => {
  await new Promise((resolve, reject) => server.close((error) => error ? reject(error) : resolve()));
});

test('health check is public and does not expose configuration', async () => {
  const response = await fetch(`${baseUrl}/health`);
  assert.equal(response.status, 200);
  assert.deepEqual(await response.json(), { status: 'ok' });
});

test('reply generation requires the configured bearer token', async () => {
  const response = await fetch(`${baseUrl}/api/replies`, {
    method: 'POST',
    headers: { 'content-type': 'application/json' },
    body: JSON.stringify({ context: 'Hi there', tone: 'Playful' }),
  });
  assert.equal(response.status, 401);
});

test('reply generation validates tone and context before contacting the model', async () => {
  const response = await fetch(`${baseUrl}/api/replies`, {
    method: 'POST',
    headers: {
      authorization: `Bearer ${token}`,
      'content-type': 'application/json',
    },
    body: JSON.stringify({ context: 'Hello', tone: 'Explicit' }),
  });
  assert.equal(response.status, 400);
});

test('reply generation rejects oversized request bodies', async () => {
  const response = await fetch(`${baseUrl}/api/replies`, {
    method: 'POST',
    headers: {
      authorization: `Bearer ${token}`,
      'content-type': 'application/json',
    },
    body: JSON.stringify({ context: 'x'.repeat(17 * 1024), tone: 'Warm' }),
  });
  assert.equal(response.status, 413);
});

test('authenticated requests return up to three suggestions', async () => {
  const response = await fetch(`${baseUrl}/api/replies`, {
    method: 'POST',
    headers: {
      authorization: `Bearer ${token}`,
      'content-type': 'application/json',
    },
    body: JSON.stringify({ context: 'They said they like hiking.', tone: 'Playful' }),
  });
  assert.equal(response.status, 200);
  assert.deepEqual(await response.json(), {
    replies: ['A playful hello', 'A warm hello', 'A witty hello'],
  });
});
