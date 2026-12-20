import { ApiError } from '../errors.js';
import { dietaryRulesFor, findViolation } from './dietary_rules.js';
import { mealTypesFor } from './request.js';

const maxCaloriesPerMeal = 5000;

function unusable(reason) {
  return new ApiError(
    502,
    'invalid_ai_response',
    `The AI returned a meal plan that cannot be used: ${reason}`,
  );
}

function isObject(value) {
  return value !== null && typeof value === 'object' && !Array.isArray(value);
}

function toText(value) {
  return typeof value === 'string' ? value.trim() : '';
}

/**
 * Reads a number that may have arrived as a numeric string such as "400".
 *
 * Returns `null` for anything that is not unambiguously a number, for example
 * "about 350".
 */
function toNumber(value) {
  if (typeof value === 'number') {
    return Number.isFinite(value) ? value : null;
  }
  if (typeof value === 'string' && value.trim() !== '') {
    const parsed = Number(value);
    return Number.isFinite(parsed) ? parsed : null;
  }
  return null;
}

function parseIngredient(raw, mealName) {
  const name = isObject(raw) ? toText(raw.name) : '';
  if (name === '') {
    throw unusable(`"${mealName}" has an ingredient without a name.`);
  }
  const amount = toNumber(raw.amount);
  return {
    name,
    // Quantities such as "to taste" have no amount.
    amount: amount !== null && amount > 0 ? amount : null,
    unit: toText(raw.unit),
  };
}

function parseMeal(raw, dayNumber, rules) {
  const name = isObject(raw) ? toText(raw.name) : '';
  if (name === '') {
    throw unusable(`a meal on day ${dayNumber} has no name.`);
  }
  const calories = toNumber(raw.calories);
  if (calories === null || calories <= 0 || calories > maxCaloriesPerMeal) {
    throw unusable(`"${name}" has no plausible calorie value.`);
  }
  if (!Array.isArray(raw.ingredients) || raw.ingredients.length === 0) {
    throw unusable(`"${name}" has no ingredients.`);
  }
  const ingredients = raw.ingredients.map((ingredient) =>
    parseIngredient(ingredient, name),
  );

  // Business validation: the structure is fine, but is the content allowed?
  const violation = findViolation(
    [name, ...ingredients.map((ingredient) => ingredient.name)],
    rules,
  );
  if (violation) {
    throw unusable(violation);
  }

  return {
    type: toText(raw.type).toLowerCase(),
    name,
    calories: Math.round(calories),
    ingredients,
  };
}

/**
 * Checks a meal plan produced by the AI against `request` and returns a
 * cleaned copy.
 *
 * Structural validation makes sure the expected fields, types and counts are
 * present. Business validation makes sure the meals respect the diet and the
 * excluded ingredients. Values that are clearly convertible, such as a
 * numeric string, are repaired; everything else is rejected with a 502
 * `ApiError`, because a successful AI call does not mean a usable result.
 */
export function validateMealPlan(raw, request) {
  if (!isObject(raw) || !Array.isArray(raw.days)) {
    throw unusable('it has no list of days.');
  }
  if (raw.days.length !== request.days) {
    throw unusable(
      `it has ${raw.days.length} days instead of ${request.days}.`,
    );
  }

  const mealTypes = mealTypesFor(request.mealsPerDay);
  const rules = dietaryRulesFor(request);

  const days = raw.days.map((rawDay, index) => {
    const dayNumber = index + 1;
    if (!isObject(rawDay) || toNumber(rawDay.day) !== dayNumber) {
      throw unusable(`day ${dayNumber} is missing or misnumbered.`);
    }
    if (
      !Array.isArray(rawDay.meals) ||
      rawDay.meals.length !== mealTypes.length
    ) {
      throw unusable(
        `day ${dayNumber} does not have exactly ${mealTypes.length} meals.`,
      );
    }
    const meals = rawDay.meals.map((meal) => parseMeal(meal, dayNumber, rules));
    const ordered = mealTypes.map((type) =>
      meals.find((meal) => meal.type === type),
    );
    if (ordered.includes(undefined)) {
      throw unusable(
        `day ${dayNumber} does not have one meal each for ` +
          `${mealTypes.join(', ')}.`,
      );
    }
    return { day: dayNumber, meals: ordered };
  });

  return { diet: request.diet, days };
}

