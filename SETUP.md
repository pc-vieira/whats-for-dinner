# Local Development Setup

Follow these steps to set up the "What's for dinner?" project on your machine.

## Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) (stable channel)
- [Docker & Docker Compose](https://docs.docker.com/get-docker/)
- [Dart SDK](https://dart.dev/get-dart)

## 1. Project Initialization

```bash
# Clone the repository
git clone https://github.com/LEIC-ES-2025-26-2LEIC09/2LEIC09T1.git
cd 2LEIC09T1

# Install dependencies
flutter pub get

# Setup pre-commit hooks
./scripts/setup-hooks.sh
```

## 2. Static Analysis (SonarQube)

We use SonarQube for code quality monitoring. To run it locally:

1. **Start the services:**
   ```bash
   docker compose up -d
   ```
2. **One-time setup (generates token):**
   ```bash
   ./scripts/init_sonarqube.sh
   ```
   > [!NOTE]
   > The default admin password is set to `!1!1ADMINadmin`. The script handles this automatically. If you need to access the UI (http://localhost:9000), use `admin` / `!1!1ADMINadmin`.

3. **Run analysis:**
   ```bash
   ./scripts/sonar_analyze.sh
   ```

## 3. Running Tests

```bash
# Run all tests
flutter test

# Run tests with coverage report
./scripts/coverage.sh
```
