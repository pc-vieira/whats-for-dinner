#!/bin/bash

# Exit on error
set -e

# Get the directory of the script
SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

cd "$PROJECT_ROOT"

echo "🧹 Starting deep clean of the project..."

# Flutter clean
echo "🏃 Running flutter clean..."
flutter clean

# Remove derived folders
echo "🗑️ Removing .dart_tool and other derived folders..."
rm -rf .dart_tool
rm -rf .flutter-plugins
rm -rf .flutter-plugins-dependencies
rm -rf build/
rm -rf ios/Pods
rm -rf ios/Podfile.lock

# Optional: Remove pubspec.lock if you want a completely fresh dependency resolution
# rm pubspec.lock

echo "📦 Fetching dependencies..."
flutter pub get

echo "✨ Deep clean complete! Your project is fresh and ready."
