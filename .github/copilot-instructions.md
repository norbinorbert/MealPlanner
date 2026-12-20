---
description: 'Dart and Flutter coding instructions combining Effective Dart, Flutter architecture recommendations, and selected course project conventions.'
applyTo: '**/*.dart'
---

# Dart and Flutter

Best practices recommended by the Dart and Flutter teams. These instructions were taken from [Effective Dart](https://dart.dev/effective-dart) and [Architecture Recommendations](https://docs.flutter.dev/app-architecture/recommendations).

## Effective Dart

Over the past several years, we've written a ton of Dart code and learned a lot about what works well and what doesn't. We're sharing this with you so you can write consistent, robust, fast code too. There are two overarching themes:

1.  **Be consistent.** When it comes to things like formatting, and casing, arguments about which is better are subjective and impossible to resolve. What we do know is that being *consistent* is objectively helpful.

    If two pieces of code look different it should be because they *are* different in some meaningful way. When a bit of code stands out and catches your eye, it should do so for a useful reason.

2.  **Be brief.** Dart was designed to be familiar, so it inherits many of the same statements and expressions as C, Java, JavaScript and other languages. But we created Dart because there is a lot of room to improve on what those languages offer. We added a bunch of features, from string interpolation to initializing formals, to help you express your intent more simply and easily.

    If there are multiple ways to say something, you should generally pick the most concise one. This is not to say you should `code golf` yourself into cramming a whole program into a single line. The goal is code that is *economical*, not *dense*.

### The topics

We split the guidelines into a few separate topics for easy digestion:

*   **Style** – This defines the rules for laying out and organizing code, or at least the parts that `dart format` doesn't handle for you. The style topic also specifies how identifiers are formatted: `camelCase`, `using_underscores`, etc.

*   **Documentation** – This tells you everything you need to know about what goes inside comments. Both doc comments and regular, run-of-the-mill code comments.

*   **Usage** – This teaches you how to make the best use of language features to implement behavior. If it's in a statement or expression, it's covered here.

*   **Design** – This is the softest topic, but the one with the widest scope. It covers what we've learned about designing consistent, usable APIs for libraries. If it's in a type signature or declaration, this goes over it.

### How to read the topics

Each topic is broken into a few sections. Sections contain a list of guidelines. Each guideline starts with one of these words:

*   **DO** guidelines describe practices that should always be followed. There will almost never be a valid reason to stray from them.

*   **DON'T** guidelines are the converse: things that are almost never a good idea. Hopefully, we don't have as many of these as other languages do because we have less historical baggage.

*   **PREFER** guidelines are practices that you *should* follow. However, there may be circumstances where it makes sense to do otherwise. Just make sure you understand the full implications of ignoring the guideline when you do.

*   **AVOID** guidelines are the dual to "prefer": stuff you shouldn't do but where there may be good reasons to on rare occasions.

*   **CONSIDER** guidelines are practices that you might or might not want to follow, depending on circumstances, precedents, and your own preference.

Some guidelines describe an **exception** where the rule does *not* apply. When listed, the exceptions may not be exhaustive—you might still need to use your judgement on other cases.

This sounds like the police are going to beat down your door if you don't have your laces tied correctly. Things aren't that bad. Most of the guidelines here are common sense and we're all reasonable people. The goal, as always, is nice, readable and maintainable code.

### Rules

#### Style

##### Identifiers

*   DO name types using `UpperCamelCase`.
*   DO name extensions using `UpperCamelCase`.
*   DO name packages, directories, and source files using `lowercase_with_underscores`.
*   DO name import prefixes using `lowercase_with_underscores`.
*   DO name other identifiers using `lowerCamelCase`.
*   PREFER using `lowerCamelCase` for constant names.
*   DO capitalize acronyms and abbreviations longer than two letters like words.
*   PREFER using wildcards for unused callback parameters.
*   DON'T use a leading underscore for identifiers that aren't private.
*   DON'T use prefix letters.
*   DON'T explicitly name libraries.

##### Ordering

*   DO place `dart:` imports before other imports.
*   DO place `package:` imports before relative imports.
*   DO specify exports in a separate section after all imports.
*   DO sort sections alphabetically.

##### Formatting

*   DO format your code using `dart format`.
*   CONSIDER changing your code to make it more formatter-friendly.
*   PREFER lines 80 characters or fewer.
*   DO use curly braces for all flow control statements.

#### Documentation

##### Comments

*   DO format comments like sentences.
*   DON'T use block comments for documentation.

##### Doc comments

*   DO use `///` doc comments to document members and types.
*   PREFER writing doc comments for public APIs.
*   CONSIDER writing a library-level doc comment.
*   CONSIDER writing doc comments for private APIs.
*   DO start doc comments with a single-sentence summary.
*   DO separate the first sentence of a doc comment into its own paragraph.
*   AVOID redundancy with the surrounding context.
*   PREFER starting comments of a function or method with third-person verbs if its main purpose is a side effect.
*   PREFER starting a non-boolean variable or property comment with a noun phrase.
*   PREFER starting a boolean variable or property comment with "Whether" followed by a noun or gerund phrase.
*   PREFER a noun phrase or non-imperative verb phrase for a function or method if returning a value is its primary purpose.
*   DON'T write documentation for both the getter and setter of a property.
*   PREFER starting library or type comments with noun phrases.
*   CONSIDER including code samples in doc comments.
*   DO use square brackets in doc comments to refer to in-scope identifiers.
*   DO use prose to explain parameters, return values, and exceptions.
*   DO put doc comments before metadata annotations.

##### Markdown

*   AVOID using markdown excessively.
*   AVOID using HTML for formatting.
*   PREFER backtick fences for code blocks.

##### Writing

*   PREFER brevity.
*   AVOID abbreviations and acronyms unless they are obvious.
*   PREFER using "this" instead of "the" to refer to a member's instance.

#### Usage

##### Libraries

*   DO use strings in `part of` directives.
*   DON'T import libraries that are inside the `src` directory of another package.
*   DON'T allow an import path to reach into or out of `lib`.
*   PREFER relative import paths.

##### Null

*   DON'T explicitly initialize variables to `null`.
*   DON'T use an explicit default value of `null`.
*   DON'T use `true` or `false` in equality operations.
*   AVOID `late` variables if you need to check whether they are initialized.
*   CONSIDER type promotion or null-check patterns for using nullable types.

##### Strings

*   DO use adjacent strings to concatenate string literals.
*   PREFER using interpolation to compose strings and values.
*   AVOID using curly braces in interpolation when not needed.

##### Collections

*   DO use collection literals when possible.
*   DON'T use `.length` to see if a collection is empty.
*   AVOID using `Iterable.forEach()` with a function literal.
*   DON'T use `List.from()` unless you intend to change the type of the result.
*   DO use `whereType()` to filter a collection by type.
*   DON'T use `cast()` when a nearby operation will do.
*   AVOID using `cast()`.

##### Functions

*   DO use a function declaration to bind a function to a name.
*   DON'T create a lambda when a tear-off will do.

##### Variables

*   DO follow a consistent rule for `var` and `final` on local variables.
*   AVOID storing what you can calculate.

##### Members

*   DON'T wrap a field in a getter and setter unnecessarily.
*   PREFER using a `final` field to make a read-only property.
*   CONSIDER using `=>` for simple members.
*   DON'T use `this.` except to redirect to a named constructor or to avoid shadowing.
*   DO initialize fields at their declaration when possible.

##### Constructors

*   DO use initializing formals when possible.
*   DON'T use `late` when a constructor initializer list will do.
*   DO use `;` instead of `{}` for empty constructor bodies.
*   DON'T use `new`.
*   DON'T use `const` redundantly.

##### Error handling

*   AVOID catches without `on` clauses.
*   DON'T discard errors from catches without `on` clauses.
*   DO throw objects that implement `Error` only for programmatic errors.
*   DON'T explicitly catch `Error` or types that implement it.
*   DO use `rethrow` to rethrow a caught exception.

##### Asynchrony

*   PREFER async/await over using raw futures.
*   DON'T use `async` when it has no useful effect.
*   CONSIDER using higher-order methods to transform a stream.
*   AVOID using Completer directly.
*   DO test for `Future<T>` when disambiguating a `FutureOr<T>` whose type argument could be `Object`.

#### Design

##### Names

*   DO use terms consistently.
*   AVOID abbreviations.
*   PREFER putting the most descriptive noun last.
*   CONSIDER making the code read like a sentence.
*   PREFER a noun phrase for a non-boolean property or variable.
*   PREFER a non-imperative verb phrase for a boolean property or variable.
*   CONSIDER omitting the verb for a named boolean parameter.
*   PREFER the "positive" name for a boolean property or variable.
*   PREFER an imperative verb phrase for a function or method whose main purpose is a side effect.
*   PREFER a noun phrase or non-imperative verb phrase for a function or method if returning a value is its primary purpose.
*   CONSIDER an imperative verb phrase for a function or method if you want to draw attention to the work it performs.
*   AVOID starting a method name with `get`.
*   PREFER naming a method `to...()` if it copies the object's state to a new object.
*   PREFER naming a method `as...()` if it returns a different representation backed by the original object.
*   AVOID describing the parameters in the function's or method's name.
*   DO follow existing mnemonic conventions when naming type parameters.

##### Libraries

*   PREFER making declarations private.
*   CONSIDER declaring multiple classes in the same library.

##### Classes and mixins

*   AVOID defining a one-member abstract class when a simple function will do.
*   AVOID defining a class that contains only static members.
*   AVOID extending a class that isn't intended to be subclassed.
*   DO use class modifiers to control if your class can be extended.
*   AVOID implementing a class that isn't intended to be an interface.
*   DO use class modifiers to control if your class can be an interface.
*   PREFER defining a pure `mixin` or pure `class` to a `mixin class`.

##### Constructors

*   CONSIDER making your constructor `const` if the class supports it.

##### Members

*   PREFER making fields and top-level variables `final`.
*   DO use getters for operations that conceptually access properties.
*   DO use setters for operations that conceptually change properties.
*   DON'T define a setter without a corresponding getter.
*   AVOID using runtime type tests to fake overloading.
*   AVOID public `late final` fields without initializers.
*   AVOID returning nullable `Future`, `Stream`, and collection types.
*   AVOID returning `this` from methods just to enable a fluent interface.

##### Types

*   DO type annotate variables without initializers.
*   DO type annotate fields and top-level variables if the type isn't obvious.
*   DON'T redundantly type annotate initialized local variables.
*   DO annotate return types on function declarations.
*   DO annotate parameter types on function declarations.
*   DON'T annotate inferred parameter types on function expressions.
*   DON'T type annotate initializing formals.
*   DO write type arguments on generic invocations that aren't inferred.
*   DON'T write type arguments on generic invocations that are inferred.
*   AVOID writing incomplete generic types.
*   DO annotate with `dynamic` instead of letting inference fail.
*   PREFER signatures in function type annotations.
*   DON'T specify a return type for a setter.
*   DON'T use the legacy typedef syntax.
*   PREFER inline function types over typedefs.
*   PREFER using function type syntax for parameters.
*   AVOID using `dynamic` unless you want to disable static checking.
*   DO use `Future<void>` as the return type of asynchronous members that do not produce values.
*   AVOID using `FutureOr<T>` as a return type.

##### Parameters

*   AVOID positional boolean parameters.
*   AVOID optional positional parameters if the user may want to omit earlier parameters.
*   AVOID mandatory parameters that accept a special "no argument" value.
*   DO use inclusive start and exclusive end parameters to accept a range.

##### Equality

*   DO override `hashCode` if you override `==`.
*   DO make your `==` operator obey the mathematical rules of equality.
*   AVOID defining custom equality for mutable classes.
*   DON'T make the parameter to `==` nullable.

---

## Flutter Architecture Recommendations

This page presents architecture best practices, why they matter, and
whether we recommend them for your Flutter application.
You should treat these recommendations as recommendations,
and not steadfast rules, and you should
adapt them to your app's unique requirements.

The best practices on this page have a priority,
which reflects how strongly the Flutter team recommends it.

* **Strongly recommend:** You should always implement this recommendation if
  you're starting to build a new application. You should strongly consider
  refactoring an existing app to implement this practice unless doing so would
  fundamentally clash with your current approach.
* **Recommend**: This practice will likely improve your app.
* **Conditional**: This practice can improve your app in certain circumstances.

### Separation of concerns

You should separate your app into a UI layer and a data layer. Within those layers, you should further separate logic into classes by responsibility.

#### Use clearly defined data and UI layers.
**Strongly recommend**

Separation of concerns is the most important architectural principle.
The data layer exposes application data to the rest of the app, and contains most of the business logic in your application.
The UI layer displays application data and listens for user events from users. The UI layer contains separate classes for UI logic and widgets.

#### Use the repository pattern in the data layer.
**Strongly recommend**

The repository pattern is a software design pattern that isolates the data access logic from the rest of the application.
It creates an abstraction layer between the application's business logic and the underlying data storage mechanisms (databases, APIs, file systems, etc.).
In practice, this means creating Repository classes and Service classes.

#### Use ViewModels and Views in the UI layer. (MVVM)
**Strongly recommend**

Separation of concerns is the most important architectural principle.
This particular separation makes your code much less error prone because your widgets remain "dumb".

#### Use `ChangeNotifiers` and `Listenables` to handle widget updates.
**Conditional**

> There are many options to handle state-management, and ultimately the decision comes down to personal preference.

The `ChangeNotifier` API is one possible way to expose ViewModel changes. For projects following the conventions below, use Riverpod as the default state-management solution instead. Do not mix state-management frameworks without a concrete requirement.

#### Do not put logic in widgets.
**Strongly recommend**

Logic should be encapsulated in methods on the ViewModel. The only logic a view should contain is:
* Simple if-statements to show and hide widgets based on a flag or nullable field in the ViewModel
* Animation logic that relies on the widget to calculate
* Layout logic based on device information, like screen size or orientation.
* Simple routing logic

#### Use a domain layer.
**Conditional**

> Use in apps with complex logic requirements.

A domain layer is only needed if your application has exceeding complex logic that crowds your ViewModels,
or if you find yourself repeating logic in ViewModels.
In very large apps, use-cases are useful, but in most apps they add unnecessary overhead.

### Handling data

Handling data with care makes your code easier to understand, less error prone, and
prevents malformed or unexpected data from being created.

#### Use unidirectional data flow.
**Strongly recommend**

Data updates should only flow from the data layer to the UI layer.
Interactions in the UI layer are sent to the data layer where they're processed.

#### Use `Commands` to handle events from user interaction.
**Recommend**

Commands prevent rendering errors in your app, and standardize how the UI layer sends events to the data layer.

#### Use immutable data models.
**Strongly recommend**

Immutable data is crucial in ensuring that any necessary changes occur only in the proper place, usually the data or domain layer.
Because immutable objects can't be modified after creation, you must create a new instance to reflect changes.
This process prevents accidental updates in the UI layer and supports a clear, unidirectional data flow.

#### Use freezed or built_value to generate immutable data models.
**Recommend**

You can use packages to help generate useful functionality in your data models, `freezed` or `built_value`.
These can generate common model methods like JSON ser/des, deep equality checking and copy methods.
These code generation packages can add significant build time to your applications if you have a lot of models.

#### Create separate API models and domain models.
**Default for projects following the conventions below**

Represent external API payloads with DTOs and map them into immutable domain models. This keeps API field names and serialization concerns out of application logic and the UI. For a small throwaway app with a single stable data source, a single model may be acceptable when the reduced complexity is worth the tighter coupling.

### App structure

Well organized code benefits both the health of the app itself, and the team working on the code.

#### Use dependency injection.
**Strongly recommend**

Dependency injection prevents your app from having globally accessible objects, which makes your code less error prone.
For projects following the conventions below, use Riverpod providers for dependency injection. Avoid globally accessible objects and manually managed service singletons. `provider` remains a valid alternative only when a project has explicitly chosen it.

#### Use `go_router` for navigation.
**Recommend**

Go_router is the preferred way to write 90% of Flutter applications.
There are some specific use-cases that go_router doesn't solve,
in which case you can use the `Flutter Navigator API` directly or try other packages found on `pub.dev`.

#### Use standardized naming conventions for classes, files and directories.
**Recommend**

We recommend naming classes for the architectural component they represent.
For example, you may have the following classes:

* HomeViewModel
* HomeScreen
* UserRepository
* ClientApiService

For clarity, we do not recommend using names that can be confused with objects from the Flutter SDK.
For example, you should put your shared widgets in a directory called `ui/core/`,
rather than a directory called `/widgets`.

#### Use abstract repository classes
**Strongly recommend**

Repository classes are the sources of truth for all data in your app,
and facilitate communication with external APIs.
Creating abstract repository classes allows you to create different implementations,
which can be used for different app environments, such as "development" and "staging".

### Testing

Good testing practices makes your app flexible.
It also makes it straightforward and low risk to add new logic and new UI.

#### Test architectural components separately, and together.
**Strongly recommend**

* Write unit tests for every service, repository and ViewModel class. These tests should test the logic of every method individually.
* Write widget tests for views. Testing routing and dependency injection are particularly important.

#### Make fakes for testing (and write code that takes advantage of fakes.)
**Strongly recommend**

Fakes aren't concerned with the inner workings of any given method as much
as they're concerned with inputs and outputs. If you have this in mind while writing application code,
you're forced to write modular, lightweight functions and classes with well defined inputs and outputs.

---

## Course-specific Flutter implementation conventions

These conventions apply the selected defaults from the Flutter course presentations to the projects covered by these instructions. They supplement the general recommendations above and take precedence when a general recommendation describes an alternative technology.

### Engineering workflow and requirements

* DO clarify the problem, user flows, constraints, and acceptance criteria before implementation.
* DO record unresolved product or design questions instead of silently guessing.
* DO plan the component structure, data flow, state transitions, and error cases before writing substantial UI or networking code.
* DO keep the implementation understandable and maintainable; a working screen is not sufficient if its responsibilities are mixed together.
* DO use AI-generated code only as a draft that must be understood, reviewed, tested, and justified. Do not accept generated code merely because it compiles or looks correct.

### Figma, design systems, and reusable components

* DO audit supplied Figma screens before implementation. Identify the main UI elements, component hierarchy, reusable components, assets, and user interactions.
* DO record open questions about behavior that a static design cannot answer, such as what is tappable, which screen opens, what data is passed, whether a selection persists, and how loading or failure is shown.
* DO create semantic design tokens for colors, typography roles, spacing, and corner radii. Name tokens by purpose (for example, `primary`, `surface`, `bodyMedium`, or `spacing.md`), not by their current visual value (for example, `purple`).
* DO centralize shared styling in the app theme and design-system classes. Avoid scattering raw colors, text styles, and repeated spacing values across screens.
* DO build shared components such as buttons, recipe cards, section headers, chips, and favorite controls when they are reused, have a distinct responsibility, improve readability, or encapsulate their own interaction.
* DON'T create a custom widget for every trivial piece of markup. Excessive fragmentation makes the tree harder to understand.
* DO make reusable widgets configurable through constructor parameters and independent of a specific screen where practical.
* DO optimize image assets for their displayed size and memory use. Declare assets in `pubspec.yaml`; use the appropriate rendering package for formats such as SVG.

For a Figma implementation plan, document at least the design tokens, the simplified widget tree for each key screen, reusable component candidates, important interactions, and unresolved questions. The course audit exercise uses at least three colors, three typography styles, three spacing values, two corner radii, five reusable components, and three documented interactions as a useful completeness check.

### Widgets, state, and responsive layout

* DO describe the UI declaratively as a function of the current state: `UI = f(State)`. Let Flutter rebuild the affected widgets; do not manually mutate already-rendered UI elements to represent a new state.
* DO use `StatelessWidget` when a widget has no private mutable state. Use `StatefulWidget` for short-lived state that belongs only to that widget, such as a local disclosure toggle or animation state.
* DO keep state local when only one widget or screen needs it. Use Riverpod for state shared across widgets, screens, or features.
* DON'T use `setState()` as the source of truth for application-wide data such as favorites shared by Home, Recipe Details, and Favorites screens.
* DO use `Row`, `Column`, `Stack`, `Expanded`, `Flexible`, and scrolling widgets according to the layout relationship being expressed. Use `ListView.builder` for long or dynamic lists rather than creating every item manually.
* DO use the design system's spacing scale consistently. A four-point base scale (for example, 8, 16, and 24 logical pixels) is a useful default when it matches the design.
* DO implement responsive layouts as well as visual fidelity to the design. Avoid fixed screen widths copied from one Figma frame.
* DO use `MediaQuery` when a decision depends on the overall screen and `LayoutBuilder` when it depends on the constraints available to a component.
* DO prefer constraints, flexible sizing, and adaptive arrangements over hardcoded dimensions. Test narrow and wide supported screen sizes and orientations where relevant.
* DO distinguish padding (space inside an element's bounds) from margin-like external spacing.

### Project architecture and feature-based structure

* DO keep presentation, state management, repositories, and data sources in separate responsibilities.
* DO keep business and data-access logic out of widget `build()` methods. A screen should request data and render state; it should not construct HTTP requests, parse raw JSON, or decide which storage engine to use.
* DO use the repository pattern as the boundary between application features and data sources. A repository coordinates remote APIs, local storage, and cache behavior and provides a stable source of truth to the rest of the app.
* DO keep API services focused on executing remote requests. The repository, not the screen, decides whether data comes from the API, a local database, or a cache.
* DO use dependency injection. Supply repositories, services, and other dependencies through Riverpod providers so they can be replaced in tests and different environments.
* DO define repository contracts where they help isolate domain logic from implementations. Keep concrete API and storage implementations behind those contracts.
* DO introduce a separate domain/use-case layer only when business logic is complex, repeated, or makes state controllers difficult to understand. Do not add architectural layers without a clear benefit.
* DO use descriptive architectural names such as `HomeScreen`, `RecipeNotifier`, `RecipeRepository`, and `RecipeApiService`.
* DO place shared infrastructure and cross-feature UI in `core/` (or a clearly named shared location). Keep feature-specific code inside its feature.

Use feature-based organization by default. A typical structure is:

```text
lib/
  core/
    network/
      dio_client.dart
    routing/
      app_router.dart
    theme/
      app_theme.dart
    ui/
      ...shared_widgets.dart
  features/
    recipes/
      data/
        datasources/
          recipe_api_service.dart
        models/
          recipe_dto.dart
        mappers/
          recipe_mapper.dart
        repositories/
          recipe_repository_impl.dart
      domain/
        models/
          recipe.dart
        repositories/
          recipe_repository.dart
      presentation/
        providers/
          recipes_provider.dart
        screens/
          home_screen.dart
          recipe_details_screen.dart
        widgets/
          recipe_card.dart
    favorites/
      data/
      domain/
      presentation/
    onboarding/
    notifications/
    ai_chat/
```

Adapt this structure to the actual features. Do not create empty directories or placeholder layers just to match the example. Keep files close to the feature that owns them; move a component to `core/` only when it is genuinely shared.

### State management: Riverpod

* DO use Riverpod as the default state-management and dependency-injection solution for these projects.
* DO initialize the application with `ProviderScope` and define providers near the feature or dependency they expose.
* DO use `ref.watch()` in reactive UI and provider code when the UI or dependent provider must rebuild when a value changes.
* DO use `ref.read()` for one-off access, especially when invoking a command from an event handler. Do not use `ref.read()` in place of `ref.watch()` for values that must keep the UI reactive.
* DO use `FutureProvider` for straightforward asynchronous reads and `Notifier`/`AsyncNotifier` when state requires explicit commands or mutations. Use the provider type that matches the behavior rather than adding unnecessary layers.
* DO model asynchronous state with Riverpod's `AsyncValue` and handle loading, data, and error explicitly. A successful response containing an empty collection is a distinct empty UI state, not a loading state or an error.
* DO keep shared state in one authoritative provider. For example, favorite recipe IDs should be shared by Home, Recipe Details, and Favorites rather than copied into independent screen variables.
* DO keep state updates predictable and immutable. Prefer exposing intent-revealing methods such as `addFavorite`, `removeFavorite`, or `refresh` rather than allowing widgets to mutate provider state directly.
* DO use `setState()` only for truly local ephemeral UI state that does not need to be shared or persisted.
* DON'T store derived values independently when they can be calculated from the source state.
* DON'T mix Riverpod with Provider/ChangeNotifier or BLoC for the same state-management responsibility unless there is a documented integration requirement.

### Navigation: go_router

* DO use `go_router` as the default navigation solution.
* DO centralize route definitions, names, path parameters, and redirects in the app routing configuration rather than scattering route construction across screens.
* DO use path parameters for stable resource identifiers (for example, a recipe ID) so a screen can be opened directly and its data can be loaded from the repository.
* DO use route extras for transient objects only when appropriate; do not make essential screen data depend exclusively on an object that cannot be reconstructed from the route.
* DO handle unknown routes and required redirects explicitly when the application needs them.
* CONSIDER Flutter's `Navigator` API for narrow cases that `go_router` does not handle cleanly. Do not maintain two competing application-wide routing systems.

### Networking and asynchronous programming: Dio

* DO use Dio as the default HTTP client.
* DO create and configure the Dio client centrally (for example, in `core/network/dio_client.dart`). Configure the base URL, headers, connection timeout, receive timeout, and any shared interceptors in one place.
* DON'T create a new independently configured Dio instance in each screen or feature.
* DO put endpoint-specific HTTP operations in API service/data-source classes. Return typed DTOs or decoded payloads to the repository; do not expose Dio response handling to widgets.
* DO use `async`/`await` for readable asynchronous control flow. Use `Future<T>` for a single eventual result and `Stream<T>` for a sequence of asynchronous values.
* DO handle expected network and parsing failures and translate them into errors the application can present meaningfully. Avoid broad catches that silently discard the original error.
* DO use Dio's `CancelToken` when a request is no longer useful, such as an obsolete search or a screen-scoped request whose owner is disposed. Treat cancellation separately from an ordinary user-facing failure.
* DON'T cancel every request automatically on navigation. Background refreshes and operations whose result is still needed may continue; client cancellation must not be mistaken for undoing a server-side operation.
* DO prevent stale asynchronous responses from overwriting newer state. Use cancellation or request identifiers/versioning as appropriate.
* DO debounce text search when requests should wait until the user pauses typing. Debouncing reduces request volume but does not, by itself, prevent every race condition.
* DO offer a manual retry for recoverable failures. Use bounded automatic retries only for suitable transient failures, with backoff (and jitter where appropriate); avoid retry loops and blindly retrying non-idempotent operations.
* DO remember that a device reporting network connectivity does not guarantee that the remote API is reachable.

### API DTOs, domain models, null safety, and validation

* DO keep API DTOs separate from domain models by default.
* DO make DTOs reflect the external JSON contract and keep serialization/deserialization there. Map DTOs into immutable domain models before exposing data to presentation code.
* DO make screens, widgets, and application logic depend on domain models rather than raw JSON keys or API-specific field names.
* DO validate values received from external systems. A successful JSON decode does not guarantee that values have the types or meaning the application expects.
* DO use nullable fields when the data may genuinely be absent. Decide whether missing data should be represented as `null`, replaced with a meaningful default, or rejected as invalid according to the feature's requirements.
* DO reject or safely handle records that lack essential identifiers. Use a placeholder for a missing image when appropriate. Represent unknown numeric information as unavailable rather than silently converting it to a misleading zero.
* DO parse numeric and enum-like values defensively; do not assume that an API always sends the expected type or a known category.
* DO keep user-specific state, such as favorite IDs, separate from the underlying recipe data model when it represents a user's relationship to a recipe rather than an intrinsic recipe property.
* DO keep domain models immutable and avoid leaking mutable API maps or lists into application state.

### Repository behavior, cache, and offline operation

* DO treat the repository as the feature's single source of truth. It coordinates remote and local data sources and exposes a consistent result to Riverpod and the UI.
* DO keep caching policy inside the repository/data layer, not inside screens or reusable widgets.
* DO distinguish cache from persistent user data. Cache entries are generally reproducible or can be downloaded again; favorites, meal plans, and offline user changes may need durable persistence.
* CONSIDER `Cache First` when fast display and offline access are more important than immediate freshness: return valid cached data and refresh according to an explicit policy.
* CONSIDER `Stale-While-Revalidate` when the UI should display cached data immediately and fetch fresh data in the background. Update the displayed data when the refresh succeeds and preserve usable cached data when it fails.
* CONSIDER `Network First` when freshness takes priority: try the server first and fall back to valid cached data when the request fails.
* DO define cache freshness, invalidation, and refresh behavior for each data type. Do not assume that every response can be cached indefinitely.
* DO provide an offline fallback when the feature promises offline behavior. Show cached data when available, indicate when content may be stale, and define how pending local changes are synchronized after connectivity returns.
* DO handle synchronization conflicts and failed pending changes explicitly when offline edits are supported.

Choose the caching strategy according to data freshness and user experience requirements. `Cache First` and `Stale-While-Revalidate` are options, not universal rules.

### Local persistence and security

Choose storage according to the shape, volume, access patterns, and sensitivity of the data:

* PREFER `SharedPreferences` for small, simple key-value settings such as theme, language, onboarding completion, or a small list of favorite IDs.
* PREFER SQLite for structured or larger datasets, relationships, filtering, sorting, complex queries, transactions, substantial offline data, or pending changes that must be synchronized.
* CONSIDER a local NoSQL/object store when the data model and access patterns make it a better fit than relational storage. Do not add another storage technology without a concrete need.
* DO use platform-backed secure storage (for example, `flutter_secure_storage`) for secrets such as authentication tokens. NEVER treat `SharedPreferences` as secure secret storage.
* DO define token lifetime, refresh, access control, and logout cleanup. Secure storage reduces exposure but does not replace correct server-side authentication and authorization.
* DO keep persistence behind repository or data-source interfaces so that presentation and state-management code do not depend directly on the storage package.
* DO load persisted favorites when the application starts and keep Riverpod's in-memory state synchronized with the durable source.

For favorites specifically, use `SharedPreferences` when only a small collection of recipe IDs is needed and no complex queries are required. Use SQLite when favorites are part of a larger structured offline dataset, need relationships or querying, or must participate in transactional updates. Riverpod state management and persistent storage solve different problems and should work together when persistence is required.

### UI states and error recovery

* DO design the UI for at least the relevant loading, success, empty, and error states of every asynchronous feature.
* DO provide a clear recovery path for recoverable errors, such as a Retry action.
* DO retain previously loaded data during refresh when that produces a better experience and is safe for the feature.
* DO provide an offline indicator or stale-data cue when the user needs to know that displayed content may not be current.
* CONSIDER optimistic updates for interactions that should feel immediate, such as toggling a favorite. Apply the change locally, persist it remotely or locally, and roll back or clearly surface the pending failure if the operation is rejected.
* DON'T apply optimistic updates without a defined rollback/reconciliation strategy.
* DO prevent an older request from replacing a newer search result and test the ordering of concurrent requests.

### Testing and completion criteria

* DO write unit tests for API services, DTO parsing/mapping, repositories, and Riverpod providers/notifiers.
* DO write widget tests for screens and reusable components, including loading, success, empty, and error states.
* DO test navigation and provider/dependency overrides, not only the happy-path rendering.
* DO use fakes for remote and local data sources so repository and state tests do not depend on a live backend.
* DO test persistence across application restarts when a feature promises durable favorites or other user data.
* DO verify responsive layouts at more than one supported screen size when the design is intended to adapt.
* DO run `dart format`, static analysis, and the relevant test suite after changes.
* DO define feature-specific acceptance criteria. For an API-backed list with persistent favorites, verify data loading and mapping, loading/error/empty states, retry, consistent shared favorites, persistence after restart, and separation of UI from data access.
