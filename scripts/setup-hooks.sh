#!/bin/bash

# Exit on error
set -e

echo "🚀 Setting up pre-commit hooks..."

# Check if pre-commit is installed
if ! command -v pre-commit &> /dev/null; then
    echo "⚠️ pre-commit not found. Attempting to install via pip..."
    if command -v pip3 &> /dev/null; then
        pip3 install pre-commit --user || true
    elif command -v python3 &> /dev/null; then
        python3 -m pip install pre-commit --user || true
    fi
    # Add local bin to PATH for the current session
    export PATH="$PATH:$HOME/.local/bin"
fi

# Try to install hooks using pre-commit tool
if command -v pre-commit &> /dev/null; then
    pre-commit install
    echo "✅ Pre-commit hooks installed successfully!"
else
    echo "⚠️ pre-commit tool still not found."
    echo "🔄 Falling back to a simple git hook script..."
    mkdir -p .git/hooks
    cat <<EOF > .git/hooks/pre-commit
#!/bin/bash
echo "Running pre-commit checks..."
dart format . --set-exit-if-changed && flutter analyze && flutter test
EOF
    chmod +x .git/hooks/pre-commit
    echo "✅ Manual git hook created as a fallback in .git/hooks/pre-commit"
fi

echo "🚀 Setup complete! Try running 'git commit' to test the hooks."

echo "Done!"
