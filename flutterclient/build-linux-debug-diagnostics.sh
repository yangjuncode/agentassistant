#!/bin/bash
# Build a standalone Linux Debug bundle used for crash diagnostics.
# The output stays in the regular debug directory and never touches the
# release bundle or ../bin.

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
BUNDLE_DIR="$SCRIPT_DIR/build/linux/x64/debug/bundle"
EXECUTABLE="$BUNDLE_DIR/agentassistant-flutter"

cd "$SCRIPT_DIR" || exit 1

BUILD_TIME=$(date "+%Y-%m-%d %H:%M:%S")

echo "Starting Linux Debug build with BUILD_TIME=$BUILD_TIME"

if flutter build linux --debug --dart-define=BUILD_TIME="$BUILD_TIME"; then
    echo "--------------------------------------------------------"
    echo "Debug build successful."
    echo "Bundle: $BUNDLE_DIR"
    echo "Executable: $EXECUTABLE"
    echo ""
    echo "Run it with diagnostics collection:"
    echo "    $SCRIPT_DIR/run-linux-debug-diagnostics.sh"
    echo ""
    echo "Or run it directly:"
    echo "    $EXECUTABLE"
    echo "--------------------------------------------------------"
else
    EXIT_CODE=$?
    echo "--------------------------------------------------------"
    echo "Error: Flutter debug build failed with exit code $EXIT_CODE."
    echo "Suggestion:"
    echo "If the build failed due to plugin issues, try running:"
    echo ""
    echo "    flutter clean && flutter pub get"
    echo ""
    echo "Then try building again."
    echo "--------------------------------------------------------"
    exit $EXIT_CODE
fi
