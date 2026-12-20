import { ApiError } from '../errors.js';
import { buildMessages, buildResponseSchema } from './prompt.js';
import { validateMealPlan } from './validation.js';

/**
 * Creates the function that turns a validated request into a meal plan.
 *
 * `completeJson` performs the actual AI call. It is injected so that tests
 * can replace the provider with a stub.
 */
export function createMealPlanGenerator({ completeJson }) {
  return async function generateMealPlan(request) {
    const content = await completeJson({
      messages: buildMessages(request),
      schema: buildResponseSchema(request),
    });

    let raw;
    try {
      raw = JSON.parse(content);
    } catch {
      throw new ApiError(
        502,
        'invalid_ai_response',
        'The AI returned an answer that is not valid JSON.',
      );
    }
    return validateMealPlan(raw, request);
  };
}

