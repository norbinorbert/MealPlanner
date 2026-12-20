import { ApiError } from '../errors.js';

export const diets = ['regular', 'vegetarian', 'vegan'];
export const maxDays = 7;
const maxExcludedIngredients = 20;
const maxIngredientLength = 40;

// Letters (any alphabet), combining marks, spaces, hyphens and apostrophes,
// starting with a letter. Keeping the free-text input this narrow limits what
// can be smuggled into the prompt.
const ingredientPattern = /^\p{L}[\p{L}\p{M}' -]*$/u;

function invalid(message) {
  return new ApiError(400, 'invalid_request', message);
}

/** The meal types that make up a day with `mealsPerDay` meals, in order. */
export function mealTypesFor(mealsPerDay) {
  return mealsPerDay === 2
    ? ['lunch', 'dinner']
    : ['breakfast', 'lunch', 'dinner'];
}

/**
 * Validates the body of a meal plan request and returns a normalised copy.
 *
 * Throws an `ApiError` with status 400 when a rule is broken, so no invalid
 * or oversized request ever reaches the AI provider.
 */
export function parseMealPlanRequest(body) {
  if (body === null || typeof body !== 'object' || Array.isArray(body)) {
    throw invalid('The request body must be a JSON object.');
  }
  const { diet, days, mealsPerDay, excludedIngredients = [] } = body;

  if (!diets.includes(diet)) {
    throw invalid(`"diet" must be one of: ${diets.join(', ')}.`);
  }
  if (!Number.isInteger(days) || days < 1 || days > maxDays) {
    throw invalid(`"days" must be a whole number between 1 and ${maxDays}.`);
  }
  if (mealsPerDay !== 2 && mealsPerDay !== 3) {
    throw invalid('"mealsPerDay" must be 2 or 3.');
  }
  if (
    !Array.isArray(excludedIngredients) ||
    excludedIngredients.length > maxExcludedIngredients
  ) {
    throw invalid(
      `"excludedIngredients" must be a list of at most ${maxExcludedIngredients} names.`,
    );
  }

  const excluded = new Set();
  for (const item of excludedIngredients) {
    if (typeof item !== 'string') {
      throw invalid('Every excluded ingredient must be a string.');
    }
    const name = item.trim().replace(/\s+/g, ' ').toLowerCase();
    if (name === '') {
      continue;
    }
    if (name.length > maxIngredientLength || !ingredientPattern.test(name)) {
      throw invalid(
        'Every excluded ingredient must be a short name made of letters, ' +
          'spaces, hyphens or apostrophes.',
      );
    }
    excluded.add(name);
  }

  return { diet, days, mealsPerDay, excludedIngredients: [...excluded] };
}




