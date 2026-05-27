# Quality Assurance

To maintain a consistent development environment and high code quality, we follow strict engineering standards and leverage automated infrastructure.

## Engineering Standards
- **Style Guide:** We follow the [Official Dart Style Guide](https://dart.dev/guides/language/effective-dart/style) and our own **[Team Style Guide](STYLE_GUIDE.md)** for project-specific patterns.
- **Enforcement:** Code standards are enforced via `analysis_options.yaml` and verified by `flutter analyze` in our CI pipeline.
- **Architecture:** We follow a **Layered Architecture** (Presentation, Business Logic, Data Access) to ensure modularity and testability.
- **Contribution:** All team members must follow the rules defined in [CONTRIBUTING.md](../CONTRIBUTING.md), including pair programming and the Definition of Done.
- **Setup:** Follow the "zero-to-code" guide in [SETUP.md](../SETUP.md) for local environment initialization.

## Automation & Development Tools

To simplify development and maintain high code quality, we have implemented several automation scripts:

- **Deep Clean & Setup:** `scripts/clean_up.sh`
  - Resets the project state by running `flutter clean`, removing derived folders (e.g., `.dart_tool`, `ios/Pods`), and re-fetching dependencies. Useful for resolving build inconsistencies.
- **Test Coverage Reporting:** `scripts/coverage.sh`
  - Runs all tests with coverage enabled and generates a detailed HTML report in `coverage/html/index.html`.
- **Pre-commit Hooks:** Managed via `.pre-commit-config.yaml` and `scripts/setup-hooks.sh`
  - Automatically runs formatting, analysis, and tests before every commit to ensure no broken code is pushed.

## CI/CD Pipeline (GitHub Actions)

We have split our CI/CD pipelines into specialized workflows for better clarity and performance:

1. **CI Pipeline (`.github/workflows/ci.yml`):**
   - Triggered on push to any branch and all Pull Requests.
   - Performs formatting, linting, and automated unit/integration tests with coverage.
   - Executes **SonarQube Scan** to ensure code quality standards.
   - Runs **Security Audit** (`dep_audit`).

2. **Build Pipeline (`.github/workflows/main.yml`):**
   - Triggered on push to `main` and Pull Requests.
   - Generates release APKs for distribution.

3. **Release Pipeline (`.github/workflows/release.yml`):**
   - Triggered on push to `main`.
   - Automatically generates version tags and creates a GitHub Release with changelogs.

## Static Analysis (SonarQube)

To maintain the highest engineering and code quality standards, we use SonarQube for static analysis. This helps us identify code smells, vulnerabilities, and maintain a high level of technical debt control.

- **Local Analysis:** Automated scripts are provided to start the infrastructure and run scans locally. Detailed instructions are available in [SETUP.md](../SETUP.md).
- **Automation:** The analysis is also part of our CI pipeline, ensuring every Pull Request meets our quality threshold before merging.

*Tip: After starting the services, the local dashboard is available at http://localhost:9000.*

## Test Coverage

We track code coverage across sprints to ensure continuous quality improvement:

| Sprint | Tests | Line Coverage | Key Additions |
|--------|-------|---------------|---------------|
| Sprint 0 | ~20 | Baseline | Auth service, UI component tests |
| Sprint 1 | ~80 | ~40% | Service layer, API mocks, model serialization |
| Sprint 2 | ~200 | 60% | Widget tests, recipe review flow, guest count |
| Sprint 3 | 409 | **68.76%** | Notifications, translations, ML classifier, edit profile, OCR |
| Sprint 3 (Post) | 578 | **81.71%** | Auto-delete on zero stock, UI simplification, swipe-to-delete pantry |

Coverage is measured via `scripts/coverage.sh`, which runs `flutter test --coverage` and generates LCOV reports.

### Sprint 3 Testing Highlights
- **51 new tests** for notification scheduling and multilingual support.
- **ML classifier unit tests** validating Naive Bayes and TFLite prediction accuracy.
- **Quantity Monitor tests** verifying consumption logging, real-time stock deduction, low-stock threshold triggers, **auto-deletion on zero stock**, and the **simplified detail UI** (removed circular progress ring, quick-log buttons).
- **31 additional tests** covering the Food Detail Screen, Firestore Service, and Quantity Monitor database interactions — including transaction atomicity, restock undo, consumption undo, stream emissions, and edge cases (non-existent items, clamping).
- **3 integration tests** covering start-cooking, notification settings, and edit-profile flows.
- **PBI traceability** added to all integration test files for requirements mapping.
- **Android emulator** configured in CI for automated integration test execution.

## User Research

To complement automated testing, we conducted structured user interviews during Sprint 3. The interview guide and two transcribed sessions are available in [INTERVIEWS.md](INTERVIEWS.md).
