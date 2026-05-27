# "What's for dinner?" Coding Standards & Style Guide

This document defines the team-specific coding patterns and architectural rules to ensure the codebase remains clean, maintainable, and uniform.

## 1. Core Principles
- **Clarity over Conciseness:** Write code that is easy to read, even if it's slightly longer.
- **Separation of Concerns:** Keep UI, Logic, and Data in their respective layers.
- **Fail Fast:** Use assertions and proper error handling to catch issues early.

## 2. Naming Conventions
- **Classes:** `UpperCamelCase` (e.g., `InventoryManager`).
- **Variables/Functions:** `lowerCamelCase` (e.g., `fetchRecipes()`).
- **Files:** `snake_case.dart` (e.g., `recipe_card_widget.dart`).
- **Private Members:** Prefix with an underscore `_` (e.g., `_isLoaded`).

## 3. Flutter Best Practices
- **Small Widgets:** If a build method exceeds 60 lines, extract parts into separate widgets or helper methods.
- **Prefer `const`:** Always use `const` constructors where possible to optimize performance.
- **Avoid "Fat" Widgets:** Widgets should only handle UI. Move business logic to Services or State Management classes.
- **Naming Widgets:** Use descriptive suffixes like `Screen`, `Dialog`, or `Card`.

## 4. State Management Patterns
- We use the **Provider** package (or similar) for state management.
- UI components should listen to specialized `ChangeNotifier` classes.
- Do NOT perform API calls or complex calculations directly inside `build()` or `onPressed()`.

## 5. Dart-Specific Rules
- **Specify Types:** While Dart has type inference, specify types for public APIs and complex variables to improve readability.
- **Use String Interpolation:** Prefer `'Hello, $name!'` over `'Hello, ' + name + '!'`.
- **Nullable Types:** Be explicit with `?` and avoid the bang operator `!` unless you are 100% sure the value is non-null.

## 6. Architecture Layers
- **UI Layer (`lib/screens`, `lib/widgets`):** Only Flutter code.
- **Logic Layer (`lib/services`, `lib/models`):** Domain models and business logic.
- **Data Layer (`lib/repositories`):** Firebase interactions and API calls.

## 7. Comments & Documentation
- **Docstrings:** Use `///` for documenting public classes and methods.
- **To-dos:** Format as `// TODO(name): description`.
- **Why, not What:** Comments should explain *why* a complex logic exists, not what the code is doing (which should be obvious from the code itself).
