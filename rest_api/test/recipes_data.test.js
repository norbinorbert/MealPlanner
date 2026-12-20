import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { test } from 'node:test';

const recipes = JSON.parse(
  readFileSync(new URL('../data/recipes.json', import.meta.url), 'utf8'),
);

test('the seed file contains recipes with unique ids', () => {
  assert.ok(recipes.length > 0);
  const ids = recipes.map((recipe) => recipe.id);
  assert.equal(new Set(ids).size, ids.length);
});

test('every recipe has the fields the mobile app displays', () => {
  for (const recipe of recipes) {
    const context = `recipe ${recipe.id}`;
    assert.equal(typeof recipe.id, 'string', context);
    assert.ok(recipe.name.trim().length > 0, context);
    assert.ok(recipe.mealType.trim().length > 0, context);
    assert.ok(Number.isInteger(recipe.prepTimeMinutes), context);
    assert.ok(recipe.prepTimeMinutes > 0, context);
    assert.ok(Number.isInteger(recipe.servings) && recipe.servings > 0, context);
    assert.match(recipe.imageUrl, /^https:\/\//, context);

    for (const key of [
      'energyKcal',
      'proteinGrams',
      'carbohydrateGrams',
      'fatGrams',
    ]) {
      const value = recipe.nutrition[key];
      assert.ok(Number.isInteger(value) && value >= 0, `${context} ${key}`);
    }

    assert.ok(recipe.ingredients.length > 0, context);
    for (const ingredient of recipe.ingredients) {
      assert.ok(ingredient.name.trim().length > 0, context);
      assert.equal(typeof ingredient.unit, 'string', context);
      assert.ok(
        ingredient.amount === null ||
          (typeof ingredient.amount === 'number' && ingredient.amount > 0),
        `${context} ${ingredient.name}`,
      );
    }
  }
});

test('energy matches the macronutrients of each recipe', () => {
  for (const { id, nutrition } of recipes) {
    const fromMacros =
      4 * nutrition.proteinGrams +
      4 * nutrition.carbohydrateGrams +
      9 * nutrition.fatGrams;
    assert.equal(nutrition.energyKcal, fromMacros, `recipe ${id}`);
  }
});

