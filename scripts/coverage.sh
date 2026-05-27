#!/bin/bash

# Exit on error
set -e

# Get the directory of the script
SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

cd "$PROJECT_ROOT"

echo "🧪 Running tests with coverage..."

# Create coverage directory if it doesn't exist
mkdir -p coverage

# Run tests with coverage
flutter test --coverage

if command -v genhtml &> /dev/null; then
    echo "📊 Generating HTML coverage report..."
    genhtml coverage/lcov.info -o coverage/html
    
    echo "✅ Coverage report generated at coverage/html/index.html"
    
    # Check if we are on macOS
    if [[ "$OSTYPE" == "darwin"* ]]; then
        open coverage/html/index.html
    # Check if we are on Linux
    elif [[ "$OSTYPE" == "linux-gnu"* ]]; then
        if command -v xdg-open &> /dev/null; then
            xdg-open coverage/html/index.html
        else
            echo "ℹ️  HTML report generated, but could not open automatically. Open it manually at: coverage/html/index.html"
        fi
    fi
else
    echo "⚠️  'lcov' (genhtml) not found. Skipping HTML report generation."
    echo "💡 To install on macOS: brew install lcov"
    echo "💡 To install on Ubuntu: sudo apt-get install lcov"
    echo "📄 LCOV info still available at coverage/lcov.info"
fi
