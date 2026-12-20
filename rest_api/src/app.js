import express from 'express';
import { rateLimit } from 'express-rate-limit';

import { ApiError, errorHandler } from './errors.js';
import { parseMealPlanRequest } from './meal_plans/request.js';

function logRequests(req, res, next) {
  const startedAt = Date.now();
  res.on('finish', () => {
    const elapsed = Date.now() - startedAt;
    console.log(`${req.method} ${req.originalUrl} ${res.statusCode} ${elapsed}ms`);
  });
  next();
}

/**
 * Creates the Express application.
 *
 * `recipes` is the list served by `GET /recipes`. `generateMealPlan` turns a
 * validated request into a meal plan. At most `generationsPerMinute` plans
 * can be requested per client each minute, which protects the AI quota from
 * repeated or accidental requests.
 */
export function createApp({
  recipes,
  generateMealPlan,
  generationsPerMinute = 5,
}) {
  const app = express();
  app.use(logRequests);
  app.use(express.json({ limit: '10kb' }));

  // All recipes. Searching and filtering happen in the mobile app.
  app.get('/recipes', (req, res) => {
    res.json(recipes);
  });

  const generationLimit = rateLimit({
    windowMs: 60_000,
    limit: generationsPerMinute,
    standardHeaders: true,
    legacyHeaders: false,
    handler: (req, res, next) => {
      next(
        new ApiError(
          429,
          'rate_limited',
          'Too many meal plans were requested. Try again in a minute.',
        ),
      );
    },
  });

  app.post('/meal-plans/generate', generationLimit, async (req, res) => {
    const request = parseMealPlanRequest(req.body);
    res.json(await generateMealPlan(request));
  });

  app.use((req, res, next) => {
    next(new ApiError(404, 'not_found', 'This route does not exist.'));
  });
  app.use(errorHandler);
  return app;
}

