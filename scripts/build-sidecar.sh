#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

SIDECAR_DIR="$ROOT/apps/macos-sidecar"
TAURI_BIN_DIR="$ROOT/apps/desktop/src-tauri/binaries"

CONFIGURATION="${1:-debug}"

# Compile the Swift executable
swift build \
  --package-path "$SIDECAR_DIR" \
  --configuration "$CONFIGURATION"

# Locate the compiled executable
BIN_DIR="$(swift build \
  --package-path "$SIDECAR_DIR" \
  --configuration "$CONFIGURATION" \
  --show-bin-path)"

# Determine the Rust target architecture
TARGET="$(rustc --print host-tuple 2>/dev/null || rustc -Vv | sed -n 's/^host: //p')"

if [[ -z "$TARGET" ]]; then
  echo "Could not determine Rust target triple"
  exit 1
fi

mkdir -p "$TAURI_BIN_DIR"

# Copy and rename the executable for Tauri
cp "$BIN_DIR/MacOSSidecar" \
   "$TAURI_BIN_DIR/macos-sidecar-$TARGET"

chmod +x "$TAURI_BIN_DIR/macos-sidecar-$TARGET"

echo "Sidecar prepared: macos-sidecar-$TARGET"
