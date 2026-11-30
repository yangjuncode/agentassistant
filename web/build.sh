#!/usr/bin/env bash
# Build script for the web frontend (Quasar)
# Output goes to ../www/dist (embedded by agentassistant-srv via go:embed)

set -euo pipefail

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )"
cd "$SCRIPT_DIR"

if [ ! -d "$SCRIPT_DIR/node_modules" ]; then
    echo "Installing web dependencies (pnpm install)..."
    pnpm install --frozen-lockfile
fi

echo "Building web frontend (quasar build)..."
pnpm run build

echo "Web build successful! Output in ../www/dist"
