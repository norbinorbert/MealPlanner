# Meal Planner – Technical Documentation

## Figma Link

https://www.figma.com/design/dpqSJqSrWNiEkJKe2o6pWe/Meal-Planner-App-UI-Kit--Community-?node-id=2-2&p=f&t=Y3EGBHprZDsXNxLR-0

The Figma file is a visual guideline. New screens reuse the app's existing
design tokens (`core/theme/`) rather than copying frames one to one.

## 1. Overview

Meal Planner is a Flutter app for Android and iOS with a small Node.js backend
in `rest_api/`.

| Tab | What it does |
| --- | --- |
| Today | Lists recipes from the REST API. Search by name; filter by favorites, meal type and preparation time. A card opens the recipe details. Favorites are kept across restarts. |
| Meal Plan | Generates an AI meal plan from a diet, a number of days (1, 3, 7), meals per day (2, 3) and excluded ingredients. Plans are shown by day and meal, can be saved, reopened and deleted. |
| Shopping List | Holds the ingredients of a meal plan plus items added by hand. Items can be checked off and removed. |
| Preferences | Stores the defaults of the generator. They are loaded automatically at start. |

The self-designed feature is **offline recipes**: recipes are cached on the
device, shown without a connection and refreshed in the background (section 4).

### Running

```sh
# Backend (Node 22.9 or newer)
cd rest_api
npm install
cp .env.example .env      # then put a Groq API key into AI_API_KEY
npm start                 # http://localhost:3000

# App
flutter pub get
flutter run
```

Without an API key the recipes work and meal plan generation answers with an
error that the app displays.

The app reads the backend address from `--dart-define=API_BASE_URL=...`. When
it is not set, the Android emulator uses `http://10.0.2.2:3000` and other
platforms use `http://localhost:3000`. A physical device needs the address of
the development machine, for example
`flutter run --dart-define=API_BASE_URL=http://192.168.1.20:3000`.

## 2. Architecture and decisions

### Structure

```text
lib/
  main.dart                    # ProviderScope and MaterialApp.router
  core/
    components/                # shared widgets: toolbar, progress card, bottom navigation, ErrorView
    formatting/quantity.dart   # "150 g", "2", "to taste"
    network/                   # Dio client, ApiException, defensive JSON readers
    routing/                   # route table, route locations, tab shell
    storage/                   # SQLite database and SharedPreferences providers
    theme/                     # colors, dimensions, typography
  features/
    home/                      # Today screen, recipe card, filter bar, freshness notice
    recipes/        data/ domain/ presentation/
    meal_plan/      data/ domain/ presentation/
    shopping_list/  data/ domain/ presentation/
    preferences/    data/ domain/ presentation/
rest_api/
  data/recipes.json            # recipe dataset
  src/                         # Express app, meal plan pipeline
  test/                        # backend tests
test/                          # unit and widget tests, shared fakes in test/support/
integration_test/              # end-to-end tests for a device or emulator
```

Every feature has the same three layers:

- `domain/` – immutable models and the repository contract
  (`abstract interface class`).
- `data/` – the repository implementation and its data sources: an API
  service (Dio), SQLite, or SharedPreferences. DTOs and JSON live here.
- `presentation/` – Riverpod providers and notifiers, screens and widgets.

Data flows in one direction: **data source → repository → Riverpod → UI**.
User actions go the other way as method calls on a notifier. Widgets never
build requests, parse JSON or touch storage.

### Decisions

**Riverpod for state and dependency injection.** Favorites are needed by the
list, the details screen and the favorites filter, so they live in one
provider (`favoriteProvider`). `AsyncValue` gives every screen explicit
loading, data and error states. Repositories are provided through providers,
which is what lets the tests replace them with fakes.

**Automatic retry is switched off.** Riverpod 3 retries a failing provider up
to ten times on its own. `main.dart` disables this, because a request should
never be repeated without the user knowing; that matters most for AI calls,
which cost quota. Every error state has a visible Retry action instead.

**go_router with a stateful shell route.** All routes are defined in
`core/routing/app_router.dart`. The four tabs are branches of one
`StatefulShellRoute`, so each keeps its state (search text, form input)
while another is shown. Screens for a single item receive only an ID
(`/recipes/:recipeId`, `/meal-plan/saved/:planId`) and load the item
themselves, so they can be opened from anywhere. Unknown locations and
unknown IDs have their own screens. System back returns to Today before
leaving the app.

**One Dio client, errors translated at the edge.** `DioClient` holds the base
URL and timeouts. API services convert every `DioException` into an
`ApiException` with a message that can be shown as is, so nothing above the
data layer knows about HTTP.

**DTO and domain model are separate for recipes.** `RecipeDto` mirrors the
API JSON and is also what the cache stores. It reads values defensively
(`core/network/json_values.dart`): a number sent as `"45"` is converted, an
unusable value becomes `null`. A recipe without an ID or a name is rejected.
Unknown numbers stay unknown: the UI omits them or shows a dash instead of a
misleading `0`.

**Storage by data shape.**

| Data | Storage | Why |
| --- | --- | --- |
| Favorite IDs, preferences | SharedPreferences | A few simple values, no queries. |
| Cached recipes, saved meal plans, shopping list | SQLite (`sqflite`) | Structured data, row-level updates (check off one item), transactions (replace the whole cache atomically). |

All tables are in one database (`core/storage/app_database.dart`). A saved
plan never changes and is always read whole, so its days are stored as one
JSON document; only what the list needs (date, diet) has its own column.

**Search and filters run on the device.** The API returns all recipes, as
requested. `RecipeFilter.applyTo` is a pure function, so it is easy to test
and works offline. Filter options for meal types come from the data.

**Avoiding needless rebuilds.** A `RecipeCard` watches only its own favorite
flag (`select`), so marking one recipe rebuilds one card. The favorites set
is watched by the list only while the Favorites filter is on. Lists are built
lazily (`SliverList`, `ListView.builder`).

### Backend

One Express server provides both endpoints.

- `GET /recipes` returns all recipes with exactly the fields the UI shows:
  `id`, `name`, `mealType`, `prepTimeMinutes`, `servings`, `imageUrl`,
  `nutrition` (`energyKcal`, `proteinGrams`, `carbohydrateGrams`, `fatGrams`,
  per serving) and `ingredients` (`name`, `amount`, `unit`).
- `POST /meal-plans/generate` takes
  `{diet, days, mealsPerDay, excludedIngredients}` and returns
  `{diet, days: [{day, meals: [{type, name, calories, ingredients}]}]}`.

The app never calls the AI provider directly. The backend keeps the API key,
and a request passes these steps in order:

1. **Rate limit** – five generations per minute per client.
2. **Input validation** (`request.js`) – known diet, 1–7 days, 2 or 3 meals,
   at most 20 excluded ingredients, each a short name made of letters.
3. **Prompt** (`prompt.js`) – fixed system instructions written by the
   backend; the user's preferences are sent separately as JSON data.
4. **AI call** (`groq_client.js`) – Groq's OpenAI-compatible API, model
   `openai/gpt-oss-120b`, with a strict JSON Schema so the answer always has
   the expected fields and types. This is the only file that knows the
   provider.
5. **Validation of the answer** (`validation.js`) – structure (day and meal
   counts, numbering, one meal per meal type) and content
   (`dietary_rules.js`: no excluded ingredient, nothing that breaks the
   diet). A clearly convertible value such as calories `"400"` is repaired;
   anything else is rejected with status 502.

Errors use one format, `{"error": {"code", "message"}}`, and the app shows
the message.

Prompt injection is limited in three ways: free text is restricted to short
names before it reaches the prompt, it is passed as data rather than as an
instruction, and the model has no tools or data to misuse; its answer is only
ever parsed, validated and displayed.

## 3. Data flow of one feature: generating a meal plan

1. The user taps **Generate Meal Plan** in `MealPlanGeneratorScreen`. The
   screen calls `MealPlanNotifier.generate` with the form values.
2. The notifier ignores the call if a generation is already running, sets
   its state to loading and calls `MealPlanRepository.generate`. The button
   is disabled and a progress text is shown while the state is loading.
3. `MealPlanRepositoryImpl` asks `RemoteAiMealPlanService`, which sends
   `POST /meal-plans/generate` with a 60-second timeout.
4. The backend validates the request, calls Groq, validates the answer and
   returns the plan (section 2).
5. The repository turns the JSON into `MealPlan`, `MealPlanDay` and
   `PlannedMeal` objects (`meal_plan_json.dart`) and checks that the number
   of days and meals is what was asked for. A wrong structure becomes a
   `FormatException`, a failed request an `ApiException`.
6. The notifier stores the result as data or error. The screen shows the
   plan by day and meal through `MealPlanView`, or the error message with
   Retry.
7. **Save plan** calls `SavedMealPlansNotifier.save`, which writes the plan
   to SQLite. **Add to shopping list** calls
   `ShoppingListNotifier.addMealPlan`: `shoppingItemsForMealPlan` adds up
   ingredients with the same name and unit, and the entries are written to
   the `shopping_items` table.

Leaving the tab during a generation does not cancel it; the result is there
when the user returns.

## 4. Own feature: offline recipes

**Goal.** Recipes that were loaded once stay usable without a connection, and
the user can tell when they may be out of date.

**Strategy.** Stale-while-revalidate with an offline fallback, implemented in
`RecipeRepositoryImpl.watchRecipes`, which returns a stream:

1. Read the cache. If it has recipes, emit them at once, marked
   `refreshing`.
2. Download the recipes from the API.
3. On success, replace the cache in one transaction and emit the new list,
   marked `fresh`.
4. On failure, emit the cached list again, marked `stale`. If there is no
   cache, the stream fails and the screen shows an error with Retry.

The whole policy is in the repository. `RecipeCatalogNotifier` only forwards
the stream, and the UI only reads `RecipeCatalog.freshness`.

**Parts.**

- `RecipeLocalDataSource` – tables `cached_recipes` (one row per recipe, the
  API JSON as payload, in list order) and `cache_info` (download time). A row
  that can no longer be decoded is skipped.
- `RecipeCatalog` / `RecipeFreshness` – the list plus `fresh`, `refreshing`
  or `stale`, and the time of the download.
- `RecipeFreshnessNotice` – a thin progress bar while refreshing; when stale,
  "You are offline. Showing recipes saved on …" with Retry.
- Pull-to-refresh and Retry call `RecipeCatalogNotifier.refresh`. Recipes on
  screen stay visible during a refresh.

**Overlapping refreshes.** Two refreshes can run at once (pulling twice). The
repository numbers them, and only the latest may write the cache, so an
older, slower response never replaces newer data.

**What else works offline.** Search and filters (they run on the loaded
list), favorites, saved meal plans, the shopping list and preferences, since
all of them are stored on the device. Generating a new plan needs the
backend.

**Limits.** Recipe images are not stored; offline, a card whose image is not
in memory shows the bundled placeholder. The app does not watch connectivity,
so a refresh happens at start, on pull-to-refresh or on Retry.

## 5. Testing

**Strategy.** Each layer is tested at the cheapest level that can prove it:

- **Unit tests** for logic: DTO parsing, filtering, the repositories (with
  fake data sources), the API services (with a fake HTTP transport), the
  SQLite code (real SQLite in memory), notifiers, and persistence across a
  simulated restart.
- **Widget tests** for screens and components in their loading, data, empty
  and error states, at a normal and a small phone size, plus tests of the
  whole app with its real router and in-memory repositories.
- **Integration tests** on a device with the real SQLite and
  SharedPreferences plugins. Only the two remote services are faked, so the
  tests are repeatable.
- **Backend tests** (`node:test`) for input validation, the validation of AI
  answers, the HTTP endpoints, and the Groq client against a fake provider.

AI output is not deterministic, so no test compares generated text. The tests
check the structure, the rules and the error handling instead.

**How to run.**

```sh
cd rest_api && npm test
flutter test
flutter test integration_test -d <device id>   # erases the app's data on that device
```

**Results** (20 December 2026, Flutter 3.50.1, Node 26.10):

| Suite | Tests | Result |
| --- | --- | --- |
| Backend (`rest_api/test`) | 89 | all passed |
| Flutter unit and widget tests (`test/`) | 115 | all passed |
| Integration tests (`integration_test/`, Android 17 emulator) | 3 | all passed |

The integration tests cover: recipes staying available offline after one
successful load; a first start without a connection; and favorites,
preferences, a saved meal plan and the shopping list surviving a restart.

Checked by hand on the Android emulator against the running backend: the
recipe list loads over HTTP, the stale notice appears after the backend is
stopped and the app restarted, and a failed generation shows the backend's
message with Retry.

**Not tested.** The live call to Groq, because no API key was available when
this was written: the Groq client is only tested against a fake provider.
The app has not been run on iOS.

## 6. Use of AI tools

GitHub Copilot in agent mode was used for the final project. It read the
course slides, asked the author to decide the open points, and then wrote the
backend, the new app features, the tests and this document. The author
decided: the own feature (offline recipes), the AI provider (Groq), one
backend server, SQLite for plans and the shopping list, the move to
go_router, and a Preferences tab with favorites as a filter.

The generated code was checked with the tests in section 5 and by running the
app on an emulator.

AI tools used in the earlier sprints are not covered here and should be
added by the author.

## 7. Known limits

- **Recipe data.** The 24 recipes are based on TheMealDB (names,
  ingredients, images, which still load from TheMealDB and should be
  credited). Preparation time, servings and nutrition were estimated when the
  dataset was written; they are not measured values. A few source quantities
  that were missing were filled in.
- **Diet check.** The backend's content validation matches words. It catches
  "chicken" in a vegetarian plan and knows common plant-based phrases
  ("almond milk"), but it cannot judge meaning, so it can miss an unusual
  ingredient or reject a harmless one. A rejected plan shows the reason and
  Retry.
- **Backend protection.** There are no user accounts. Rate limiting is per
  client address and kept in memory.
- **AI quota.** Groq's free plan allowed 10 requests per minute, 100 per day
  and 8,000 tokens per minute when this was written. A 7-day plan is
  estimated at about 3,000 tokens; this was not measured.
- **Android release builds.** `INTERNET` permission is declared only in the
  debug and profile manifests, so a release build cannot reach the backend
  until it is added to the main manifest.
- **Placeholders from the design.** The progress card shows fixed numbers,
  and the toolbar menu, "View more", "Start cooking" and the serving buttons
  on the details screen have no behavior yet.


