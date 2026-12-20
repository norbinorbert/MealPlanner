// Heuristic checks that a generated meal respects the requested diet and the
// excluded ingredients.
//
// The checks work on words, not meaning: they catch literal mentions such as
// "chicken" in a vegetarian plan, and they know a few common plant-based
// phrases ("almond milk", "vegan sausage") so that these are not rejected.
// They are a safety net behind the prompt, not a guarantee.

/** Reduces a word to a form shared by its singular and plural. */
function stem(word) {
  let result = word;
  if (result.endsWith('ies')) {
    result = `${result.slice(0, -3)}y`;
  } else if (result.endsWith('oes')) {
    result = result.slice(0, -2);
  } else if (result.endsWith('s') && !/(ss|us|is)$/.test(result)) {
    result = result.slice(0, -1);
  }
  return result.endsWith('ie') ? `${result.slice(0, -2)}y` : result;
}

/** Splits text into lower-case, accent-free, stemmed words. */
export function tokenize(text) {
  return text
    .toLowerCase()
    .normalize('NFKD')
    .replace(/\p{M}/gu, '')
    .split(/[^\p{L}\p{N}]+/u)
    .filter(Boolean)
    .map(stem);
}

function words(list) {
  return new Set(list.flatMap(tokenize));
}

// A forbidden word is allowed when one of these words follows it, as in
// "dairy free", "egg replacer" or "chicken-style pieces".
const allowedWhenFollowedBy = words([
  'free',
  'replacer',
  'substitute',
  'alternative',
  'style',
]);

// Phrases that start with a forbidden word but are a different food.
const harmlessPhrases = [
  'butter bean',
  'butter lettuce',
  'cream of tartar',
  'cream of coconut',
  'oyster mushroom',
].map(tokenize);

const plantBasedMarkers = ['vegan', 'plant', 'based', 'free'];
const meatFreeMarkers = [
  ...plantBasedMarkers,
  'vegetarian',
  'veggie',
  'meatless',
  'mock',
  'faux',
  // Typical bases of meat substitutes, as in "cauliflower steak".
  'cauliflower',
  'mushroom',
  'portobello',
  'tofu',
  'seitan',
  'tempeh',
  'lentil',
  'bean',
  'chickpea',
  'eggplant',
  'aubergine',
  'beetroot',
  'beet',
  'carrot',
  'walnut',
  'nut',
  'jackfruit',
  'soy',
  'soya',
  'coconut',
  'quorn',
];
const dairyFreeMarkers = [
  ...plantBasedMarkers,
  // "non-dairy milk".
  'dairy',
  // Plant sources, as in "oat milk" or "peanut butter".
  'almond',
  'soy',
  'soya',
  'oat',
  'coconut',
  'rice',
  'cashew',
  'hemp',
  'pea',
  'peanut',
  'nut',
  'hazelnut',
  'walnut',
  'macadamia',
  'pistachio',
  'sesame',
  'sunflower',
  'seed',
  'cocoa',
  'cacao',
  'shea',
  'apple',
  'pumpkin',
  'tofu',
];

const dairyTerms = [
  'milk',
  'cheese',
  'butter',
  'cream',
  'yogurt',
  'yoghurt',
  'ghee',
  'whey',
  'casein',
  'paneer',
  'mozzarella',
  'parmesan',
  'feta',
  'ricotta',
  'cheddar',
  'halloumi',
  'mascarpone',
  'buttermilk',
  'custard',
  'kefir',
  'gouda',
  'brie',
  'camembert',
  'gruyere',
  'pecorino',
  'gorgonzola',
  'burrata',
  'creme fraiche',
];

/**
 * A group of forbidden terms.
 *
 * A match is ignored when the word before it is in `allowedAfter`. Words in
 * `skipped` are stepped over while looking for that word, so that the "vegan"
 * in "vegan cream cheese" also covers "cheese".
 */
function group(terms, allowedAfter = [], skipped = []) {
  return {
    terms: terms.map(tokenize),
    allowedAfter: words(allowedAfter),
    skipped: words(skipped),
  };
}

const groups = {
  meat: group(
    [
      'meat',
      'beef',
      'pork',
      'chicken',
      'turkey',
      'bacon',
      'ham',
      'sausage',
      'lamb',
      'veal',
      'duck',
      'goose',
      'venison',
      'salami',
      'pepperoni',
      'prosciutto',
      'chorizo',
      'pancetta',
      'steak',
      'mince',
      'meatball',
      'brisket',
      'mutton',
      'rabbit',
      'gelatin',
      'gelatine',
      'lard',
    ],
    meatFreeMarkers,
  ),
  fish: group(
    [
      'fish',
      'salmon',
      'tuna',
      'cod',
      'anchovy',
      'sardine',
      'trout',
      'tilapia',
      'mackerel',
      'haddock',
      'halibut',
      'herring',
      'bass',
      'caviar',
      'pollock',
      'snapper',
      'swordfish',
      'eel',
    ],
    meatFreeMarkers,
  ),
  shellfish: group(
    [
      'shellfish',
      'shrimp',
      'prawn',
      'crab',
      'lobster',
      'mussel',
      'clam',
      'oyster',
      'scallop',
      'squid',
      'calamari',
      'octopus',
      'crayfish',
      'langoustine',
    ],
    meatFreeMarkers,
  ),
  dairy: group(dairyTerms, dairyFreeMarkers, [
    ...dairyTerms.filter((term) => !term.includes(' ')),
    'ice',
    'sour',
    'whipped',
    'whipping',
    'heavy',
    'double',
    'cottage',
    'grated',
    'shredded',
    'greek',
    'plain',
    'unsweetened',
    'sweetened',
    'vanilla',
    'chocolate',
    'style',
  ]),
  egg: group(
    ['egg', 'mayonnaise', 'mayo', 'meringue'],
    [...plantBasedMarkers, 'flax', 'flaxseed', 'chia', 'aquafaba'],
  ),
  honey: group(['honey'], plantBasedMarkers),
  nut: group([
    'nut',
    'almond',
    'walnut',
    'cashew',
    'pecan',
    'hazelnut',
    'pistachio',
    'macadamia',
    'peanut',
  ]),
};

const forbiddenGroupsByDiet = {
  regular: [],
  vegetarian: ['meat', 'fish', 'shellfish'],
  vegan: ['meat', 'fish', 'shellfish', 'dairy', 'egg', 'honey'],
};

// Excluded "ingredients" that name a whole food group.
const groupsByExclusion = {
  nut: ['nut'],
  'tree nut': ['nut'],
  dairy: ['dairy'],
  lactose: ['dairy'],
  egg: ['egg'],
  meat: ['meat'],
  fish: ['fish'],
  shellfish: ['shellfish'],
  seafood: ['fish', 'shellfish'],
};

/**
 * Builds the rules a meal plan for the given request must respect.
 *
 * Each rule is a term group plus the `reason` a match is not allowed.
 */
export function dietaryRulesFor({ diet, excludedIngredients }) {
  const rules = forbiddenGroupsByDiet[diet].map((name) => ({
    ...groups[name],
    reason: `is not ${diet}`,
  }));

  for (const excluded of excludedIngredients) {
    const tokens = tokenize(excluded);
    if (tokens.length === 0) {
      continue;
    }
    const key = tokens.join(' ');
    const reason = `contains the excluded ingredient "${excluded}"`;
    const groupNames = groupsByExclusion[key];
    if (groupNames) {
      for (const name of groupNames) {
        rules.push({ ...groups[name], reason });
      }
      continue;
    }
    // A single known food keeps the exceptions of its group, so excluding
    // "milk" still allows "almond milk".
    const owner = Object.values(groups).find((candidate) =>
      candidate.terms.some((term) => term.join(' ') === key),
    );
    rules.push({
      terms: [tokens],
      allowedAfter: owner?.allowedAfter ?? new Set(),
      skipped: owner?.skipped ?? new Set(),
      reason,
    });
  }
  return rules;
}

function matchesAt(tokens, sequence, index) {
  return sequence.every((token, offset) => tokens[index + offset] === token);
}

function isAllowed(tokens, index, term, rule) {
  if (allowedWhenFollowedBy.has(tokens[index + term.length])) {
    return true;
  }
  const startsHarmlessPhrase = harmlessPhrases.some(
    (phrase) =>
      phrase.length > term.length && matchesAt(tokens, phrase, index),
  );
  if (startsHarmlessPhrase) {
    return true;
  }
  let before = index - 1;
  while (before >= 0 && rule.skipped.has(tokens[before])) {
    before--;
  }
  return before >= 0 && rule.allowedAfter.has(tokens[before]);
}

function breaksRule(tokens, rule) {
  return rule.terms.some((term) => {
    for (let index = 0; index <= tokens.length - term.length; index++) {
      if (
        matchesAt(tokens, term, index) &&
        !isAllowed(tokens, index, term, rule)
      ) {
        return true;
      }
    }
    return false;
  });
}

/**
 * Returns a sentence describing the first rule that one of `texts` breaks,
 * or `null` when all of them are acceptable.
 */
export function findViolation(texts, rules) {
  for (const text of texts) {
    const tokens = tokenize(text);
    const broken = rules.find((rule) => breaksRule(tokens, rule));
    if (broken) {
      return `"${text}" ${broken.reason}.`;
    }
  }
  return null;
}

