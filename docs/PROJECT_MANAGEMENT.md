# Project Management

This document records the management activities of the _"What's for dinner?"_ project, including backlog management, release management, and detailed logs for each sprint.

* **Backlog management:** Product backlog and Sprint backlog in a [Github Projects board](https://github.com/orgs/LEIC-ES-2025-26-2LEIC09/projects/1/views/1);
* **Release management:** [v0](https://github.com/LEIC-ES-2025-26-2LEIC09/2LEIC09T1/releases/tag/v0-prototype), [v1](https://github.com/LEIC-ES-2025-26-2LEIC09/2LEIC09T1/releases/tag/v1), [v2](https://github.com/LEIC-ES-2025-26-2LEIC09/2LEIC09T1/releases/tag/v2), [v3](https://github.com/LEIC-ES-2025-26-2LEIC09/2LEIC09T1/releases/tag/v3);

---

## Sprint 0

**Dates:** 25/03/2026 to 08/04/2026
**Release Target:** [v0 (Prototype)](https://github.com/LEIC-ES-2025-26-2LEIC09/2LEIC09T1/releases/tag/v0-prototype)

### Sprint Planning & Progress
* **Beginning of Sprint:**
  ![Sprint 0 Start Board](board/sprint0begin.png)

* **End of Sprint:**
  ![Sprint 0 End Board](board/sprint0end.png)

### Sprint Retrospective

* **Did well:**
  * Brainstormed a solid project vision and drafted a good set of initial user stories.
  * Got our logical and physical architectures mapped out early so everyone knows how the pieces actually fit together.
  * Got the full-stack setup running — the Flutter app is reliably communicating with Firebase.
  * Setup Firestore collections with mock data, which made testing the models way easier.
  * Managed to get the camera and audio plugins working in the app right out of the gate.
  * Setup Firebase for authentication and as a real-time database.
  * Implemented Login and Sign Up screens with proper validation and error handling.

* **Do differently:**
  * We need to finalize the database schemas and API responses *before* building the Flutter UI. We wasted time rewriting the frontend models every time the backend changed.

* **Puzzles:**
  * Still evaluating if our OCR approach for the real-life receipts scanner will meet the 90% accuracy goal defined in the acceptance test.
  * Still unsure exactly how the external TheMealDB API limits will affect our data populations if the application grows.

* **Improvements for next Sprint:** 
  1. Standardize our error handling in Flutter to gracefully manage network issues and backend timeouts.
  2. Set up some basic UI tests for Flutter before the codebase gets too messy.
  3. Refactor the `DatabaseScreen` prototype into smaller, reusable widget components to prepare for further UI implementation.

### Testing

  We prioritize quality through a combination of unit, widget, and integration testing.

  #### Unit & Widget Testing
  We use the standard Flutter test framework to verify the behavior of individual components and widgets.
  - **Auth Service Tests:** Verify that login/registration logic interacts correctly with Firebase.
  - **UI Component Tests:** Ensure that input validation and error messages are displayed correctly in the Login and Register screens.

  #### Integration Testing
  We use `integration_test` to verify complete user flows on real devices or emulators.
  - **Add Food Flow:** Verifies the complete process of adding an item to the inventory, from camera scanning to database update.

  #### Known Bugs & Issues

  1. **ADB Permissions:** Some Linux environments may require manual UDEV rule configuration for Android device recognition.
  2. **OCR Accuracy:** The receipt scanning feature currently has variable accuracy depending on lighting conditions and receipt font.
  3. **Firebase Initialization:** In rare cases, the app may fail to initialize if there's no internet connection on first boot.

---

## Sprint 1

**Dates:** 08/04/2026 to 22/04/2026
**Release Target:** [v1](https://github.com/LEIC-ES-2025-26-2LEIC09/2LEIC09T1/releases/tag/v1)

### Sprint Planning & Progress
* **Beginning of Sprint:** ![Sprint 1 Start Board](board/sprint1begin.png)

* **End of Sprint:** ![Sprint 1 End Board](board/sprint1end.png)

### Sprint Retrospective

* **Did well:**
  * **Core Feature Delivery:** Fully implemented the "Must Have" features: **Allergy Safe Recipe Finder**, **Intelligent Recipe Finder**, and **Expiration Date Tracking**.
  * **Automated Inventory:** Successfully integrated the **Smart Inventory Management** using the Open Food Facts API and the `mobile_scanner` package for automatic pantry updates via barcode scanning.
  * **Infrastructure & Quality:** Introduced **pre-commit hooks** to automate linting and formatting, and created a robust suite of **unit tests** for the Auth, Firestore, Camera, and Receipt Scan services.
  * **Database Readiness:** Initially populated the Firestore database with real recipes, allowing us to test the filtering algorithms under realistic conditions.
  * **Architecture Refinement:** Refined our **Physical Architecture diagram** based on professor feedback to accurately reflect our client-cloud model and secure HTTPS communication.

* **Do differently:**
  * We experienced severe merge conflicts in shared files (specifically `DatabaseScreen` and `HomeScreen`), which led to syntax errors and duplicated code. We must improve coordination on shared UI files.
  * Establish a more consistent, daily schedule for merging feature branches into the `main` branch to avoid massive integration headaches at the end of the sprint.

* **Puzzles:**
  * Optimizing the performance of the Intelligent Recipe Finder as the remote recipe database grows.
  * Determining the best UI/UX pattern for displaying multiple expiration warnings simultaneously without cluttering the screen.
  * Addressing the lack of navigation flow between specialized screens (e.g., inability to navigate directly from Preferences back to the Intelligent Recipe Finder).
  * Ensuring our extensive service mocks remain accurate if the live Firebase database structure evolves.

* **Improvements for next Sprint:** 1. Finalize the Missing Ingredient Analysis tool.
  2. Implement push notifications for expiring food items.
  3. Expand our integration testing, as our current test suite relies heavily on isolated mocks.

### Testing

We prioritize quality through a combination of unit, widget, and integration testing. During this sprint, we heavily focused on isolating and testing our core logic.

#### Unit & Widget Testing
* **Service Layer Tests:** Implemented comprehensive unit tests for `AuthService`, `RealCameraService`, and `FirestoreService`. We successfully isolated these tests from external hardware and live databases using the `mocktail` package and `FakeFirebaseFirestore`.
* **API & Mock HTTP Tests:** Verified the `OpenFoodFactsService` by mocking HTTP responses to ensure graceful handling of API failures (network issues, missing products, invalid JSON) and correct display name formatting.
* **Model Serialization Tests:** Verified the parsing logic of the `Food` and `ScannedItem` models. Assured that varying date formats do not cause silent failures and that default scanning values function correctly.
* **Filter Logic Tests:** Verified that the Allergy Safe Recipe Finder correctly excludes recipes containing user-defined allergens.

#### Integration Testing
* **Recipe Discovery Flow:** Tested the complete flow from updating the pantry inventory to receiving accurate, safe meal suggestions via the Intelligent Recipe Finder.

#### Known Bugs & Issues
1. **Navigation Bug:** Users are currently forced to return to the home menu to navigate between the Preferences and Intelligent Recipe Finder screens.
2. **UI Clutter:** Displaying more than three expiration warnings at once causes slight UI overlapping on smaller device screens.

---

## Sprint 2

**Dates:** 22/04/2026 to 13/05/2026
**Release Target:** [v2](https://github.com/LEIC-ES-2025-26-2LEIC09/2LEIC09T1/releases/tag/v2)

### Sprint Planning & Progress
* **Beginning of Sprint:** ![Sprint 2 Start Board](board/sprint2begin.png)

* **End of Sprint:** ![Sprint 2 End Board](board/sprint2end.png)

### Sprint Retrospective

* **Did well:**
  * **Coverage Milestone:** Achieved the target **60% code coverage** across the entire Flutter test suite.
  * **Community Interaction:** Fully implemented the **Community Recipe Reviews** feature, allowing real-time ratings and comments via Firestore.
  * **UX Refinement:** Refactored the **Intelligent Recipe Finder** and **Recipe Detail** screens with a more modern design, including "Use First" badges for expiring ingredients.
  * **Architecture Quality:** Refactored the **Scan Receipt Screen** to eliminate code duplication and improve state management, making the OCR flow more robust.
  * **Dynamic Scaling:** Implemented the **Guest Count** logic, which dynamically updates ingredient availability statuses based on the number of people.

* **Do differently:**
  * **Linting Management:** We addressed linting warnings late in the sprint; integrating `flutter analyze` earlier in the local workflow would have prevented the final rush.
  * **Mock Complexity:** Some widget tests became overly complex due to heavy Firestore mocking. We should explore more streamlined testing patterns for data-heavy widgets.

* **Puzzles:**
  * **Firestore Type Safety:** Navigating the specific type requirements of `QueryDocumentSnapshot` and `DocumentSnapshot` in mocks remains a minor challenge.
  * **User Privacy:** Balancing the display of user names in reviews while ensuring privacy (e.g., using display names vs. anonymous fallbacks).

* **Improvements for next Sprint:** 
  1. Finalize the **Missing Ingredient Analysis** tool's UI.
  2. Implement **Push Notifications** for expiring items.
  3. Explore advanced OCR enhancements for low-light receipt scanning.
  4. Increas **Code coverage** to 80%+.

### Testing

We achieved a significant milestone by reaching **60% code coverage**. Our testing strategy focused on both stability and feature completeness.

#### Unit & Widget Testing
* **Service Layer Hardening:** Updated tests for `FirestoreService` and `InventoryService` to handle complex data types and edge cases in receipt scanning.
* **UI Stability:** Implemented widget tests for `IntelligentRecipeFinderScreen`, `RecipeDetailScreen`, and `FoodDetailScreen`, ensuring that dynamic UI elements (like guest count adjustments) behave correctly.
* **Mocktail & Fakes:** Leveraged `mocktail` and `FakeFirebaseFirestore` to achieve high coverage without requiring a live backend, ensuring fast and reliable CI runs.

#### Integration Testing
* **End-to-End Review Flow:** Verified the full cycle of submitting a recipe review and seeing it appear in real-time for other users.
* **Inventory Update Cycle:** Validated that receipt scanning correctly triggers inventory updates and subsequently affects recipe suggestions.

#### Known Bugs & Issues
1. **Mock Type Inconsistency:** Occasional `subtype_of_sealed_class` warnings in generated Firestore mocks require manual suppression.
2. **Flaky Widget Finders:** Some widget tests occasionally fail in headless environments due to specific timing in animation transitions.

### AI Prompts
- **UI/UX Improvements:** "Act as a Flutter UI/UX expert. I want to refactor the `IntelligentRecipeFinderScreen` and `RecipeDetailScreen` to use a modern, visually appealing design system. The app uses a dark theme with a primary accent color. Please refactor the code to implement the following changes: 1. Use rounded image cards for recipes with better aspect ratio handling. 2. Add a "USE FIRST" badge to recipes that use expiring ingredients. 3. Improve the overall visual hierarchy and spacing. 4. Maintain the existing functionality and data flow. 5. Provide the complete refactored code for both screens." 

- **Changing product_names in the recipe list:** "Act as a Flutter developer. I want to refactor the `IntelligentRecipeFinderScreen` to display the product names in the recipe list. Please refactor the code to implement the following changes: 1. Display the product names in the recipe list. 2. Maintain the existing functionality and data flow. 3. Provide the complete refactored code for the screen." 

- **Community Recipe Reviews Implementation:** "Act as a Flutter developer. I want to implement the 'Community Recipe Reviews' feature. Please refactor the code to implement the following changes: 1. Refactor the `RecipeDetailScreen` to be a stateful widget. 2. Allow users to rate recipes (1-5 stars) and leave comments, making comments optional and supporting half-star ratings. 3. Use a StreamBuilder to load community reviews from Firestore in real-time. 4. Write unit, widget, and integration tests to ensure code quality. 5. Fix the `BottomNavigationBar` layout to properly dock the Scan button and prevent the camera from starting automatically in the background. 6. Provide the complete refactored code and run the tests."

- **Community Recipe Reviews PR Corrections:** "Act as a Flutter developer. I need to address PR feedback on the 'Community Recipe Reviews' feature. Please implement the following corrections: 1. Update the Firestore service to enforce a single review per user, updating the existing review if they submit again. 2. Improve privacy by using the user's `displayName` or 'Anonymous Cook' instead of their email prefix. 3. Make the star-rating tap threshold dynamic based on the icon size instead of hard-coding 10px. 4. Improve performance on the `RecipeDetailScreen` by rendering the list of reviews using `ListView.builder` instead of an eager mapping. 5. Improve accessibility by wrapping the `GestureDetector` of the main scan button with `InkWell` and `Semantics`. 6. Display the average rating on the recipe cards inside the `IntelligentRecipeFinderScreen`."

- **Test Coverage and Linting Fixes:** "Act as a Flutter developer and testing expert. Help me reach 60% code coverage. 1. Identify untested logic in `InventoryService` and `FoodDetailScreen`. 2. Generate widget tests for these screens using `mocktail` for dependency injection. 3. Help me resolve `subtype_of_sealed_class` linting warnings in Firestore mocks by adding appropriate `@proxy` or `// ignore` annotations. 4. Ensure all tests pass and coverage is correctly reported by `scripts/coverage.sh`."

- **Guest Count Implementation:** "Act as a Flutter developer. I want to implement the 'Amount of people on the meal' feature. Please refactor the `IntelligentRecipeFinderScreen` to include a guest count selector (1-10 people). The logic should dynamically update the ingredient availability status: if the available quantity in the inventory is less than the required amount (original amount * guest count), mark it as 'Low Quantity' with an orange badge; otherwise, mark it as 'Available' with a green badge. Ensure the UI updates instantly when the guest count changes."

- **Theme Implementation (Light/Dark Mode):** "Act as a Flutter developer. I want to implement a dynamic theme switching system (Light/Dark mode). 1. Create a `ThemeProvider` using `ChangeNotifier` to manage the theme state. 2. Define a modern `ThemeData` for both modes, using a primary deep teal color and consistent spacing. 3. Update the `main.dart` to use the `ThemeProvider`. 4. Add a theme toggle in the `PreferencesScreen`. 5. Ensure all custom widgets (like recipe cards and badges) adapt their colors and shadows based on the active theme."

- **OCR Scanning Optimization:** "Act as a Flutter developer and Computer Vision expert. I want to optimize the receipt scanning flow in `ScanReceiptScreen`. 1. Refactor the scanner to use the `google_ml_kit` for text recognition. 2. Implement a filtering algorithm to extract only product names and prices from the raw OCR text, ignoring headers, dates, and tax information. 3. Optimize the camera viewfinder for better focus and contrast to improve accuracy in low-light conditions. 4. Ensure the results are correctly mapped to the `ScannedItem` model and displayed for user confirmation."

## Sprint 3

**Dates:** 13/05/2026 to 26/05/2026
**Release Target:** [v3](https://github.com/LEIC-ES-2025-26-2LEIC09/2LEIC09T1/releases/tag/v3

### Sprint Planning & Progress

* **End of Sprint:** ![Sprint 3 End Board](board/sprint3end.png)

### Sprint Retrospective

* **Did well:**
  * **Feature Completion:** Delivered all planned "Should Have" features: the **Missing Ingredient Analysis** tool and its automated **Shopping List** integration are fully operational.
  * **Push Notifications:** Successfully activated push notifications to alert users about expiring food items, fulfilling a multi-sprint goal.
  * **ML Integration:** Integrated a **TFLite-backed Naive Bayes classifier** into the receipt scanning pipeline for automatic product categorisation.
  * **Multilingual Support:** Achieved full app-wide translation coverage, including localized OCR feedback and community review messages, with language-independent test keys.
  * **Profile Management:** Implemented a complete Edit Profile flow (username, profile picture, and password change) with dedicated unit, widget, and integration tests.
  * **Quantity Monitor:** Delivered the real-time inventory counter that updates stock levels as the user logs consumption, closing a long-standing "Should Have" backlog item.
  * **Test Suite Growth:** Expanded the unit test suite significantly — adding 51 tests for notifications and translations alone.
  * **Auto-Deletion on Zero Stock:** Refactored the Quantity Monitor logic to automatically delete pantry items when their stock reaches zero, keeping the pantry clean. Removed the circular progress ring and quick-log buttons from the detail screen for a cleaner UI.
  * **Swipe-to-Delete on Pantry List:** Preserved the swipe-to-delete gesture on the pantry list while passing Firestore/Auth services through the widget tree, enabling the detail screen to work without global singletons.

* **Did differently:**
  * Several bug fixes (recipe suggestions, unit conversions, ingredient deductions) were concentrated at the end of the sprint. Introducing stricter PBI acceptance criteria earlier would have surfaced these issues sooner.
  * The edit profile integration test was flaky due to widget-finder timing issues. We should adopt a more robust pattern for awaiting async state updates in tests.
  * The Calorie Tracker feature was evaluated and deliberately omitted as it did not align with core product goals.

* **Could have done differently:**
  * **Earlier feature scoping decisions:** The Calorie Tracker was carried forward on the backlog across multiple sprints before being dropped. Conducting a formal cost-benefit analysis during Sprint 2 planning would have freed up capacity sooner for higher-priority items.
  * **Dedicated code-review slots:** Most pull requests were reviewed in large batches at the end of the sprint, which led to rushed feedback. Scheduling shorter, more frequent review sessions throughout the week would improve code quality and reduce last-minute rework.
  * **Test-first approach for bug fixes:** Several critical bugs (unit conversions, empty pantry edge cases) were discovered late and patched without corresponding regression tests being written first. Adopting a strict test-driven bugfix workflow — write the failing test, then fix — would have strengthened confidence in the corrections.
  * **Documentation throughout the sprint:** Sprint documentation was largely written at the end rather than incrementally. Updating the `PROJECT_MANAGEMENT.md` and `CHANGELOG.md` alongside each merged PR would have reduced the documentation burden and improved accuracy.
  * **User testing earlier in the cycle:** The user interviews were conducted after development was complete. Running lightweight usability sessions mid-sprint (e.g., with paper prototypes or early builds) would have caught UX issues like the edit-profile picture flow before they were fully implemented.


### Testing

We achieved a code coverage of **68.76%** this sprint (later reaching **81.71%** post-sprint), a solid improvement over the Sprint 2 milestone of 60%. Our strategy expanded across all testing layers.

#### Unit & Widget Testing
* **Notification Tests:** Verified notification scheduling logic and preference toggling, covering both the enabled and disabled states.
* **Translation & Localisation Tests:** Confirmed that all localised strings render correctly in both supported languages and that language-independent keys are used in tests.
* **ML Classifier Tests:** Unit-tested the `NaiveBayesClassifier` service to verify category predictions against labelled product samples.
* **OCR Service Tests:** Tested `OcrService.extractLines` for correct text extraction, trimming, Unicode preservation (accented characters, emojis), and graceful exception handling.
* **Ingredient Scaler Tests:** Validated the `IngredientScaler` logic that adjusts recipe quantities per guest count, including unit-equivalent conversions (kg/g, L/ml).
* **Edit Profile Tests:** Widget tests for all `EditProfileScreen` scenarios (display name update, password change, cancel), plus additional edge cases for photo loading failures.
* **Shopping List Screen Tests:** Verified list rendering, item deletion, and the add-to-cart flow in isolation.
* **Theme Integration Tests:** Confirmed that theme toggling does not reset the navigation stack and that all custom widgets adapt their styling correctly.

#### Integration Testing
* **Start Cooking Flow:** End-to-end test verifying that starting a recipe correctly deducts pantry quantities, respects unit equivalences, and blocks cooking when key ingredients are insufficient.
* **Notification Settings Flow:** Tested the complete preference toggle cycle — enabling notifications, triggering a pantry state change, and verifying the notification is dispatched.
* **Edit Profile Flow:** Integration test covering the full journey from opening the profile screen, editing the display name, confirming the change, and verifying the UI reflects the updated value.

#### Known Bugs & Issues
1. **Edit Profile Widget Finder:** One widget test (`EditProfileScreen - Scenario: User successfully updates display name`) is intermittently flaky due to a Navigator history assertion in certain test harness configurations.
2. **Profile Screen Tap Warning:** The "Sign Out" button tap in `profile_screen_test.dart` produces an off-screen offset warning in headless test environments.
3. **Sealed Class Warnings:** Several Firestore mock classes trigger `subtype_of_sealed_class` warnings that are suppressed with `// ignore` annotations rather than resolved structurally.

### AI Prompts

- **Missing Ingredient Analysis:** "Act as a Flutter developer. I want to implement the 'Missing Ingredient Analysis' feature. Given a selected recipe and the current user pantry from Firestore, display a breakdown of ingredients into three categories: Available (green), Low Quantity (orange), and Missing (red). Include a responsive search bar to filter the recipe list. Provide the complete widget and service code."

- **Automated Shopping List Integration:** "Act as a Flutter developer. I want to integrate the shopping list with the recipe detail screen. When a user taps 'Add missing to Shopping List', the system should automatically add all missing or low-quantity ingredients from the current recipe to the Firestore shopping list collection. Include unit tests and an integration test for the complete flow."

- **ML Classifier for Receipt Parsing:** "Act as a Flutter/ML developer. I want to integrate a TFLite model and a Naive Bayes text classifier into the receipt scanning pipeline. The classifier should take raw OCR text lines as input and output a predicted category (e.g., Dairy, Meat, Vegetable). Provide the service class, the Dart model loading code, the unit tests for the classifier, and the conditional import stub to prevent web build failures."

- **Push Notifications Implementation:** "Act as a Flutter developer. I want to implement push notifications for the 'What's for dinner?' app. 1. Use `flutter_local_notifications` to trigger notifications when a pantry item's quantity drops below its minimum threshold or its expiration date is within 3 days. 2. Create a `NotificationService` class that can be toggled on/off from the Preferences screen. 3. Write 51 unit and integration tests for the service and the settings toggle. 4. Ensure notifications work both in foreground and background."

- **Profile Editing Feature:** "Act as a Flutter developer. I want to implement a full Edit Profile screen. 1. Allow the user to update their `displayName` and profile picture (from gallery or camera). 2. Implement a Change Password flow with current-password verification and a confirmation field. 3. Persist changes to Firebase Auth and Firestore. 4. Add unit tests for each validation scenario and an integration test for the end-to-end flow."

- **Multilingual & Language Switch:** "Act as a Flutter developer. I want to add language switching support to the app. 1. Implement a `LanguageProvider` using `ChangeNotifier`. 2. Create `.arb` localisation files for English and Portuguese. 3. Update the `ScanReceiptScreen` and `RecipeReviewScreen` to use localised strings. 4. Add a language selector in the Preferences screen. 5. Use language-independent test keys so widget tests pass regardless of the active locale."

- **Bug Fixes – Recipe Suggestions & Unit Conversions:** "Act as a Flutter developer and debugging expert. The recipe suggestion engine has three bugs: 1. Recipes with zero pantry matches are not shown at all. 2. An empty pantry prevents any recipes from being suggested. 3. kg/g and L/ml are not treated as equivalent units when checking pantry availability. Please fix all three issues in the `FirestoreService.getSuggestedRecipes` method and the `startCooking` deduction logic, and add regression tests for each fix."

- **Quantity Monitor Feature:** "Act as a Flutter developer. I want to implement the 'Quantity Monitor' feature for the pantry. Add portion deduction with `logConsumption` transactions tracking `quantity` and `totalQuantity`, a restock dialog, customizable `servingSize` and `dinnerPrep` per food item, a reset total button, and undo logic for both consumption and restock logs. Fix UI bugs (overlapping cards, text overflow) and localization gaps in Portuguese and Ukrainian, abbreviating long unit names and normalizing to lowercase. Merge updates from main resolving conflicts in translations and firestore_service. Add 31 unit and integration tests using `FakeFirebaseFirestore` covering all transaction types, streams, and error paths."

- **Auto-Delete on Zero Stock & UI Simplification:** "Act as a Flutter developer. When a pantry item's quantity reaches 0 after a deduction, automatically delete the document from Firestore instead of keeping it with quantity 0. Update `logConsumption` and `startCooking` to use `transaction.delete()` when the new quantity is 0. Also simplify the food detail screen: remove the circular progress ring, quick-log buttons (serving/dinner prep), and empty stock button — keep only the quantity number, custom deduction dialog, and restock dialog. Update all widget and unit tests to reflect the deletion behavior and simplified UI."

## Final Release

The final release of _"What's for dinner?"_ (v3) represents the culmination of four development sprints. The application delivers a comprehensive food management experience with the following capabilities:

### Delivered Features
| Feature | Priority | Sprint |
|---------|----------|--------|
| Smart Inventory Management | Must Have | 0–1 |
| Barcode & OCR Scanning | Should Have | 0–1 |
| Expiration Date Tracking | Must Have | 1 |
| Intelligent Recipe Finder | Must Have | 1 |
| Allergy Safe Recipe Finder | Must Have | 1 |
| Community Recipe Reviews | Could Have | 2 |
| Amount of People on the Meal | Could Have | 2 |
| Missing Ingredient Analysis | Should Have | 3 |
| Automated Shopping List | Could Have | 3 |
| Push Notifications | Should Have | 3 |
| ML-Based Receipt Classification | Should Have | 3 |
| Profile Editing & Customization | Should Have | 3 |
| Multilingual Support (EN/PT) | Should Have | 3 |
| Quantity Monitor | Should Have | 3 |
| Light/Dark Theme | Could Have | 2–3 |

### Excluded Features
| Feature | Priority | Reason |
|---------|----------|--------|
| Calorie & Nutrition Tracker | Could Have | After evaluation during Sprint 3, the team concluded this feature does not align with the application's core value proposition of inventory management and recipe discovery. It was deliberately excluded from the final release and will not be implemented. |

### Quality Summary
- **Test suite:** 578 tests (unit, widget, and integration) — all passing across 56 test files.
- **Code coverage:** 81.71% line coverage (4614 lines hit out of 5647).
- **Static analysis:** Clean `flutter analyze` — zero issues found.
- **CI/CD:** Fully automated pipeline with formatting, linting, testing, SonarQube analysis, and release APK generation.

### User Research
Structured user interviews were conducted post-release to gather qualitative feedback. The interview guide and two transcribed sessions are documented in [INTERVIEWS.md](INTERVIEWS.md).
