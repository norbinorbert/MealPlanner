import { readFileSync } from 'node:fs';

import { createApp } from './app.js';
import { createMealPlanGenerator } from './meal_plans/generator.js';
import { createGroqClient } from './meal_plans/groq_client.js';

const port = Number(process.env.PORT) || 3000;
const apiKey = process.env.AI_API_KEY ?? '';

const recipes = JSON.parse(
  readFileSync(new URL('../data/recipes.json', import.meta.url), 'utf8'),
);

const completeJson = createGroqClient({
  apiKey,
  baseUrl: process.env.AI_BASE_URL || 'https://api.groq.com/openai/v1',
  model: process.env.AI_MODEL || 'openai/gpt-oss-120b',
  timeoutMs: 45_000,
});

const app = createApp({
  recipes,
  generateMealPlan: createMealPlanGenerator({ completeJson }),
});

app.listen(port, () => {
  console.log(`Meal Planner API listening on http://localhost:${port}`);
  if (!apiKey) {
    console.warn(
      'AI_API_KEY is not set: recipes work, meal plan generation returns 503.',
    );
  }
});

