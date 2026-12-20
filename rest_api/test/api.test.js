import assert from 'node:assert/strict';
import { after, before, test } from 'node:test';

import { createApp } from '../src/app.js';
import { createMealPlanGenerator } from '../src/meal_plans/generator.js';
import { createGroqClient } from '../src/meal_plans/groq_client.js';

const recipes = [{ id: '1', name: 'Test recipe' }];
const validBody = {
  diet: 'vegan',
  days: 1,
  mealsPerDay: 2,
  excludedIngredients: ['Mushrooms'],
};
const validPlan = {
  days: [
    {
      day: 1,
      meals: [
        {
          type: 'lunch',
          name: 'Lentil soup',
          calories: 420,
          ingredients: [{ name: 'Red lentils', amount: 90, unit: 'g' }],
        },
        {
          type: 'dinner',
          name: 'Vegetable curry',
          calories: 560,
          ingredients: [{ name: 'Chickpeas', amount: 120, unit: 'g' }],
        },
      ],
    },
  ],
};

const servers = [];

/** Starts the app on a free port and returns its base URL. */
async function start(options) {
  const app = createApp({ recipes, generationsPerMinute: 100, ...options });
  const server = await new Promise((resolve) => {
    const listening = app.listen(0, '127.0.0.1', () => resolve(listening));
  });
  servers.push(server);
  return `http://127.0.0.1:${server.address().port}`;
}

function post(baseUrl, body) {
  return fetch(`${baseUrl}/meal-plans/generate`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: typeof body === 'string' ? body : JSON.stringify(body),
  });
}

/** A generator whose AI provider always answers with `content`. */
function generatorAnswering(content) {
  return createMealPlanGenerator({ completeJson: async () => content });
}

// The error log of the app is expected noise in these tests.
const originalConsole = { log: console.log, error: console.error };
before(() => {
  console.log = () => {};
  console.error = () => {};
});
after(() => {
  Object.assign(console, originalConsole);
  for (const server of servers) {
    server.close();
  }
});

test('GET /recipes returns every recipe', async () => {
  const baseUrl = await start({ generateMealPlan: async () => validPlan });

  const response = await fetch(`${baseUrl}/recipes`);

  assert.equal(response.status, 200);
  assert.deepEqual(await response.json(), recipes);
});

test('unknown routes answer with a JSON 404', async () => {
  const baseUrl = await start({ generateMealPlan: async () => validPlan });

  const response = await fetch(`${baseUrl}/recipes/1`);

  assert.equal(response.status, 404);
  assert.equal((await response.json()).error.code, 'not_found');
});

test('POST /meal-plans/generate returns the validated plan', async () => {
  const baseUrl = await start({
    generateMealPlan: generatorAnswering(JSON.stringify(validPlan)),
  });

  const response = await post(baseUrl, validBody);

  assert.equal(response.status, 200);
  assert.deepEqual(await response.json(), { diet: 'vegan', ...validPlan });
});

test('the generator receives the normalised request', async () => {
  let received;
  const baseUrl = await start({
    generateMealPlan: async (request) => {
      received = request;
      return validPlan;
    },
  });

  await post(baseUrl, validBody);

  assert.deepEqual(received, {
    diet: 'vegan',
    days: 1,
    mealsPerDay: 2,
    excludedIngredients: ['mushrooms'],
  });
});

test('invalid preferences are rejected before the AI is called', async () => {
  let calls = 0;
  const baseUrl = await start({
    generateMealPlan: async () => {
      calls++;
      return validPlan;
    },
  });

  const tooLong = await post(baseUrl, { ...validBody, days: 365 });
  const malformed = await post(baseUrl, '{"diet": ');

  assert.equal(tooLong.status, 400);
  assert.equal((await tooLong.json()).error.code, 'invalid_request');
  assert.equal(malformed.status, 400);
  assert.equal(calls, 0);
});

test('an AI answer that is not JSON becomes a 502', async () => {
  const baseUrl = await start({
    generateMealPlan: generatorAnswering('Here is your plan: ...'),
  });

  const response = await post(baseUrl, validBody);

  assert.equal(response.status, 502);
  assert.equal((await response.json()).error.code, 'invalid_ai_response');
});

test('an AI plan that breaks the diet becomes a 502', async () => {
  const withCheese = structuredClone(validPlan);
  withCheese.days[0].meals[0].ingredients.push({
    name: 'Feta',
    amount: 40,
    unit: 'g',
  });
  const baseUrl = await start({
    generateMealPlan: generatorAnswering(JSON.stringify(withCheese)),
  });

  const response = await post(baseUrl, validBody);
  const { error } = await response.json();

  assert.equal(response.status, 502);
  assert.match(error.message, /Feta.*not vegan/);
});

test('generation answers 503 when no API key is configured', async () => {
  const completeJson = createGroqClient({
    apiKey: '',
    baseUrl: 'http://127.0.0.1:9',
    model: 'test-model',
    timeoutMs: 1000,
  });
  const baseUrl = await start({
    generateMealPlan: createMealPlanGenerator({ completeJson }),
  });

  const response = await post(baseUrl, validBody);

  assert.equal(response.status, 503);
  assert.equal((await response.json()).error.code, 'ai_not_configured');
});

test('too many generation requests are rate limited', async () => {
  const baseUrl = await start({
    generationsPerMinute: 2,
    generateMealPlan: async () => validPlan,
  });

  const statuses = [];
  for (let attempt = 0; attempt < 3; attempt++) {
    statuses.push((await post(baseUrl, validBody)).status);
  }
  const recipesResponse = await fetch(`${baseUrl}/recipes`);

  assert.deepEqual(statuses, [200, 200, 429]);
  assert.equal(recipesResponse.status, 200);
});

