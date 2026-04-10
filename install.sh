#!/usr/bin/env bash
#
# Install Ralph CLI to ~/.local/bin/ralph

set -euo pipefail

RALPH_SOURCE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/ralph.sh"
INSTALL_DIR="${HOME}/.local/bin"
TARGET="${INSTALL_DIR}/ralph"

mkdir -p "$INSTALL_DIR"

if [[ -L "$TARGET" ]]; then
  rm "$TARGET"
fi

ln -s "$RALPH_SOURCE" "$TARGET"
chmod +x "$TARGET"

echo "Ralph installed to ${TARGET}"
