# Changelog

All notable changes to this project will be documented in this file.

## [v3.0.0] - 2026-05-26
### Added
- **Missing Ingredient Analysis:** Interactive tool comparing recipe requirements against pantry inventory, highlighting available, low quantity, and missing ingredients.
- **Automated Shopping List:** Direct recipe-to-shopping-list integration, automatically adding low stock and missing ingredients.
- **Pantry Form Predefined Units:** Replaced free-text unit field with a predefined dropdown of units (g, kg, L, ml, units) for consistency.
- **Profile Editing & Customization:** Screen to update username and profile picture, and change user password with validation.
- **Push Notifications:** Real-time push notifications to warn users when food items are close to expiring or drop below minimum inventory thresholds.
- **ML-Based Receipt Parsing:** Integrated a TFLite model and Naive Bayes classifier to identify product names, prices, and categories from scanned receipts.
- **Multilingual Support:** Implemented app-wide translation capabilities, including localized OCR feedback and rating review messages.
- **Quantity Monitor:** Real-time inventory counter that updates stock levels as the user logs consumption, enabling precise tracking of individual item quantities.

### Fixed
- **Unit Conversions:** Enhanced pantry and recipe logic to properly handle unit equivalences (kg/g and L/ml) in startCooking deductions.
- **Validation Before Cooking:** Enforced checks to validate low quantity ingredients before starting cooking.
- **Theme Navigation Bug:** Prevented navigation reset and unexpected screen pops when toggling light/dark mode.
- **UI & Layout Polish:**
  - Matched scan button height and alignment with other navigation bar items.
  - Fixed textfield and dropdown overflows in the receipt OCR form.
  - Preserved original category, threshold, and creation date (`createdAt`) when editing pantry items.
  - Corrected recipe image loading to display the actual images.
  - Restored "Change Password" functionality to update database records successfully.
  - Ensured the review form remains visible after submission and live-updates recipe ratings.
- **Web Compatibility:** Replaced unconditional `tflite_flutter` imports with conditional imports to prevent web deployment build failures.

### Changed
- **Database Logic:** Enhanced Firestore query logic to return all database recipes in the suggestion list, removing empty pantry checks.

### Quality & Testing
- **Coverage Expansion:** Boosted total code coverage to **68.76%** through extensive unit and widget testing.
- **Notification & Translation Tests:** Wrote 51 new unit, widget, and integration tests covering language switching and push notifications.
- **PBI Traceability:** Added PBI cross-references to all integration test files.
- **CI/CD Enhancements:** Configured an Android emulator in the CI workflow for automated integration test execution and release APK generation.

## [v2.0.0] - 2026-05-13
### Added
- **Dynamic Theme System:** Support for Light and Dark modes with persistent user preferences and refined UI elements.
- **Community Recipe Reviews:** Real-time rating (1-5 stars) and commenting system for recipes with half-star support.
- **Guest-Count Scaling:** Dynamic ingredient availability tracking that adjusts status (Available/Low Quantity) based on the number of guests.
- **OCR Receipt Scanning:** Automated pantry entry from physical receipts using Google ML Kit for product extraction.
- **Advanced UI Components:** Added "Use First" badges for expiring ingredients and modernized the Intelligent Recipe Finder layout.
- **Project Style Guide:** Comprehensive coding standards and strict linting enforcement (`always_specify_types`).

### Fixed
- **Code Standards:** Resolved over 90 static analysis issues and improved project-wide linting compliance.
- **Camera Stability:** Fixed background camera bugs and improved scanner interface layout.
- **UI Polish:** Refined navigation bar consistency and moved theme toggle to the user profile.
- **Service Mocks:** Resolved type-safety issues and warnings in Firestore service mocks.

### Changed
- **Documentation Overhaul:** Restructured the project documentation into specialized files (Architecture, Requirements, Project Management) to improve maintainability.
- **Recipe Engine Refactor:** Migrated Recipe Detail components to stateful widgets to support real-time data streams and user interactions.
- **Infrastructure:** Optimized CI/CD workflows and enhanced SonarQube analysis pipelines for better quality tracking.

### Quality
- **Coverage Milestone:** Achieved the target 60% code coverage threshold across the entire application.
- **Integration Testing:** Implemented comprehensive end-to-end tests for the OCR scanning flow and community review cycle.

## [v1.0.0] - 2026-04-22
### Added
- **Smart Inventory Management:** Automated pantry updates via barcode scanning using the Open Food Facts API and `mobile_scanner`.
- **Intelligent Recipe Finder:** A smart UI that suggests meals based on the ingredients currently available in the user's digital pantry.
- **Expiration Date Tracking:** Algorithm to prioritize and highlight ingredients that are close to expiring.
- **Allergy Safe Recipe Finder:** Filtering system to automatically exclude recipes containing user-defined dietary allergens.
- **Service Layer Testing:** Comprehensive unit tests for `AuthService`, `FirestoreService`, and `RealCameraService` using `mocktail` and `FakeFirebaseFirestore`.
- **API Edge-Case Testing:** Mocked HTTP response tests for `OpenFoodFactsService` ensuring graceful handling of network drops, 404s, and malformed JSON.
- **Model Testing:** Unit tests for `Food` and `ScannedItem` models verifying immutability, default state assignments, and Firestore serialization.
- **Infrastructure:** Pre-commit hooks installed to automate code formatting and prevent dirty commits.
- **Database:** Initial population of the Firestore database with real recipe data for accurate testing.
- **Debugging:** Added a "discard food" button to easily dispatch pantry items during development.

### Fixed
- **Merge Conflicts**: Resolved severe merge conflicts, syntax errors, and duplicated code block issues in `DatabaseScreen` and `HomeScreen`.
- **Navigation Flow**: Added routing for the new Preferences and Scan Food screens in `main.dart`.
- **Syntax & Duplication**: Fixed errors and redundant code blocks following major branch merges.
- **UML Documentation**: Corrected physical architecture diagrams based on teacher feedback to accurately represent client-cloud interactions.

### Changed
- **UI Refinement**: Removed redundant "missing list" balloons in the Recipe Finder to declutter the interface.
- **Architecture**: Refined `FirestoreService` to use streams for real-time allergy preference updates.

### Removed
- Redundant logic for manual food logging that was superseded by the Smart Inventory barcode scanner.

---

## [v0-prototype] - 2026-04-08
### Added
- **Functional Prototype**: Initial vertical slice integrating Flutter with Firebase Authentication and Cloud Firestore.
- **Pantry Prototype**: Basic "My Foods" screen with manual entry capabilities.
- **Camera Integration**: Initial implementation of the camera interface for future scanning features.
- **Project Documentation**: Defined product vision, target audience, and initial domain model.