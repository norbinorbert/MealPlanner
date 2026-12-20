import assert from 'node:assert/strict';
import { test } from 'node:test';

import { ApiError } from '../src/errors.js';
import { dietaryRulesFor, findViolation } from '../src/meal_plans/dietary_rules.js';
import { mealTypesFor } from '../src/meal_plans/request.js';
import { validateMealPlan } from '../src/meal_plans/validation.js';

function request(overrides = {}) {
  return {
    diet: 'regular',
    days: 2,
    mealsPerDay: 3,
    excludedIngredients: [],
    ...overrides,
  };
}

function meal(type, overrides = {}) {
  return {
    type,
    name: `Rice bowl for ${type}`,
    calories: 450,
    ingredients: [{ name: 'Rice', amount: 80, unit: 'g' }],
    ...overrides,
  };
}

/** A plan that satisfies `forRequest`; `change` can then break it. */
function plan(forRequest, change = () => {}) {
  const days = [];
  for (let day = 1; day <= forRequest.days; day++) {
    days.push({
      day,
      meals: mealTypesFor(forRequest.mealsPerDay).map((type) => meal(type)),
    });
  }
  const result = { days };
  change(result);
  return result;
}

function assertUnusable(raw, forRequest, messagePattern) {
  assert.throws(
    () => validateMealPlan(raw, forRequest),
    (error) =>
      error instanceof ApiError &&
      error.status === 502 &&
      error.code === 'invalid_ai_response' &&
      (messagePattern === undefined || messagePattern.test(error.message)),
  );
}

test('accepts a plan with the requested days and meals', () => {
  const forRequest = request({ diet: 'vegan' });
  const result = validateMealPlan(plan(forRequest), forRequest);

  assert.equal(result.diet, 'vegan');
  assert.deepEqual(
    result.days.map((day) => day.day),
    [1, 2],
  );
  for (const day of result.days) {
    assert.deepEqual(
      day.meals.map((entry) => entry.type),
      ['breakfast', 'lunch', 'dinner'],
    );
  }
});

test('rejects answers that are not a plan', () => {
  for (const raw of [null, [], 'plan', {}, { days: 'two' }]) {
    assertUnusable(raw, request());
  }
});

test('rejects a plan with the wrong number of days', () => {
  const raw = plan(request({ days: 1 }));
  assertUnusable(raw, request({ days: 3 }), /1 days instead of 3/);
});

test('rejects misnumbered days', () => {
  const raw = plan(request(), (result) => {
    result.days[1].day = 5;
  });
  assertUnusable(raw, request(), /day 2/);
});

test('rejects a day with too few meals', () => {
  const raw = plan(request(), (result) => {
    result.days[0].meals.pop();
  });
  assertUnusable(raw, request(), /day 1 does not have exactly 3 meals/);
});

test('rejects a day that repeats a meal type', () => {
  const raw = plan(request(), (result) => {
    result.days[0].meals[0].type = 'lunch';
  });
  assertUnusable(raw, request(), /one meal each/);
});

test('puts the meals of a day into the expected order', () => {
  const raw = plan(request(), (result) => {
    result.days[0].meals.reverse();
  });
  const result = validateMealPlan(raw, request());
  assert.deepEqual(
    result.days[0].meals.map((entry) => entry.type),
    ['breakfast', 'lunch', 'dinner'],
  );
});

test('repairs calories sent as a numeric string', () => {
  const raw = plan(request(), (result) => {
    result.days[0].meals[1].calories = '400';
  });
  const result = validateMealPlan(raw, request());
  assert.equal(result.days[0].meals[1].calories, 400);
});

test('rejects calories that are not a number', () => {
  for (const calories of ['about 350', null, -20, 0, 90000]) {
    const raw = plan(request(), (result) => {
      result.days[0].meals[0].calories = calories;
    });
    assertUnusable(raw, request(), /calorie/);
  }
});

test('rejects meals without a name or ingredients', () => {
  assertUnusable(
    plan(request(), (result) => {
      result.days[0].meals[0].name = '  ';
    }),
    request(),
    /no name/,
  );
  assertUnusable(
    plan(request(), (result) => {
      result.days[0].meals[0].ingredients = [];
    }),
    request(),
    /no ingredients/,
  );
});

test('keeps ingredients without a quantity', () => {
  const raw = plan(request(), (result) => {
    result.days[0].meals[0].ingredients = [
      { name: 'Salt', amount: null, unit: 'to taste' },
      { name: 'Oats', amount: '60', unit: 'g' },
    ];
  });
  const result = validateMealPlan(raw, request());
  assert.deepEqual(result.days[0].meals[0].ingredients, [
    { name: 'Salt', amount: null, unit: 'to taste' },
    { name: 'Oats', amount: 60, unit: 'g' },
  ]);
});

test('rejects a meal whose name contains an excluded ingredient', () => {
  const forRequest = request({ excludedIngredients: ['mushrooms'] });
  const raw = plan(forRequest, (result) => {
    result.days[1].meals[0].name = 'Mushroom omelette';
  });
  assertUnusable(raw, forRequest, /Mushroom omelette.*excluded.*mushrooms/);
});

test('rejects a meal that uses an excluded ingredient', () => {
  const forRequest = request({ excludedIngredients: ['tomato'] });
  const raw = plan(forRequest, (result) => {
    result.days[0].meals[2].ingredients.push({
      name: 'Cherry tomatoes',
      amount: 100,
      unit: 'g',
    });
  });
  assertUnusable(raw, forRequest, /Cherry tomatoes/);
});

test('rejects a vegetarian plan that contains meat', () => {
  const forRequest = request({ diet: 'vegetarian' });
  const raw = plan(forRequest, (result) => {
    result.days[0].meals[1].name = 'Chicken salad';
  });
  assertUnusable(raw, forRequest, /Chicken salad.*not vegetarian/);
});

// The table below documents what the word-based check accepts and rejects.
const cases = [
  // Vegetarian: meat, fish and seafood are rejected.
  ['vegetarian', [], 'Grilled salmon', false],
  ['vegetarian', [], 'Prawn curry', false],
  ['vegetarian', [], 'Fish sauce', false],
  ['vegetarian', [], 'Bacon', false],
  ['vegetarian', [], 'Cheddar cheese', true],
  ['vegetarian', [], 'Scrambled eggs', true],
  ['vegetarian', [], 'Cauliflower steak', true],
  ['vegetarian', [], 'Vegetarian sausages', true],
  ['vegetarian', [], 'Plant-based chicken pieces', true],
  ['vegetarian', [], 'King oyster mushrooms', true],
  ['vegetarian', [], 'Eggplant', true],
  // Vegan: all animal products are rejected.
  ['vegan', [], 'Butter', false],
  ['vegan', [], 'Unsalted butter', false],
  ['vegan', [], 'Greek yogurt', false],
  ['vegan', [], 'Honey', false],
  ['vegan', [], 'Eggs', false],
  ['vegan', [], 'Ice cream', false],
  ['vegan', [], 'Milk chocolate', false],
  ['vegan', [], 'Crème fraîche', false],
  ['vegan', [], 'Peanut butter', true],
  ['vegan', [], 'Unsweetened almond milk', true],
  ['vegan', [], 'Coconut milk yogurt', true],
  ['vegan', [], 'Vegan cream cheese', true],
  ['vegan', [], 'Dairy-free cheese', true],
  ['vegan', [], 'Butter beans', true],
  ['vegan', [], 'Butternut squash', true],
  ['vegan', [], 'Flax egg', true],
  ['vegan', [], 'Egg replacer', true],
  ['vegan', [], 'Honeydew melon', true],
  ['vegan', [], 'Creamy tomato soup', true],
  // Regular: nothing is forbidden by the diet.
  ['regular', [], 'Beef burger with cheese', true],
  // Excluded ingredients: singular and plural forms match whole words.
  ['regular', ['mushrooms'], 'Mushroom risotto', false],
  ['regular', ['mushroom'], 'Oyster mushrooms', false],
  ['regular', ['tomatoes'], 'Tomato soup', false],
  ['regular', ['berries'], 'Mixed berry bowl', false],
  ['regular', ['peanut butter'], 'Peanut butter toast', false],
  ['regular', ['mushrooms'], 'Chicken soup', true],
  // Excluded food groups cover the foods in the group.
  ['regular', ['nuts'], 'Walnut bread', false],
  ['regular', ['nuts'], 'Peanut butter', false],
  ['regular', ['nuts'], 'Coconut rice', true],
  ['regular', ['nuts'], 'Nutmeg', true],
  ['regular', ['nuts'], 'Nut-free granola', true],
  ['regular', ['dairy'], 'Parmesan', false],
  ['regular', ['dairy'], 'Oat milk', true],
  ['regular', ['seafood'], 'Tuna steak', false],
  ['regular', ['seafood'], 'Shrimp tacos', false],
  ['regular', ['eggs'], 'Mayonnaise', false],
  // A single known food keeps its plant-based exceptions.
  ['regular', ['milk'], 'Whole milk', false],
  ['regular', ['milk'], 'Soy milk', true],
];

for (const [diet, excludedIngredients, text, allowed] of cases) {
  const exclusions = excludedIngredients.length
    ? ` without ${excludedIngredients.join(', ')}`
    : '';
  test(`${diet}${exclusions}: "${text}" is ${allowed ? 'allowed' : 'rejected'}`, () => {
    const rules = dietaryRulesFor({ diet, excludedIngredients });
    const violation = findViolation([text], rules);
    assert.equal(violation === null, allowed, violation ?? 'no violation');
  });
}

