# Changelog

All notable changes to this project will be documented in this file.

## [Unreleased]
### Added
- Missing Ingredient Analysis tool (planned)
- Push notifications for expiring food items (planned)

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