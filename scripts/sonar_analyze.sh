#!/bin/bash

# Exit immediately if a command exits with a non-zero status.
set -e

# Ensure we are in the project root
cd "$(dirname "$0")/.."

echo "Running flutter analyze..."
# We allow this to fail because we want sonar to capture the issues
flutter analyze > flutter_analyze_report.txt || true

echo "Running tests with coverage..."
flutter test --coverage

echo "Running sonar-scanner..."

# Load the automatically generated token if it exists
if [ -f .env.sonar ]; then
    export $(cat .env.sonar | xargs)
fi

# Execute the sonar-scanner CLI via Docker, using host network so it can access localhost:9000
docker run \
    --rm \
    --network host \
    -e SONAR_HOST_URL="http://localhost:9000" \
    -e SONAR_TOKEN="${SONAR_TOKEN}" \
    -v "$(pwd)/scripts/dummy_flutter.sh:/usr/local/bin/flutter" \
    -v "$(pwd):/usr/src" \
    sonarsource/sonar-scanner-cli

echo "📊 Checking coverage threshold..."
if [ -f coverage/lcov.info ]; then
    LF=$(grep "LF:" coverage/lcov.info | awk -F: '{sum+=$2} END {print sum}')
    LH=$(grep "LH:" coverage/lcov.info | awk -F: '{sum+=$2} END {print sum}')
    
    if [ "$LF" -gt 0 ]; then
        COVERAGE=$(echo "scale=2; $LH * 100 / $LF" | bc)
        echo "Current coverage: $COVERAGE%"
        
        THRESHOLD=60.00
        if (( $(echo "$COVERAGE < $THRESHOLD" | bc -l) )); then
            echo "❌ Coverage ($COVERAGE%) is below the threshold of $THRESHOLD%"
            # exit 1 # Uncomment to fail the build on low coverage
        else
            echo "✅ Coverage ($COVERAGE%) meets the threshold of $THRESHOLD%"
        fi
    else
        echo "⚠️  No lines found in lcov.info"
    fi
else
    echo "⚠️  coverage/lcov.info not found. Please run tests with --coverage first."
fi
