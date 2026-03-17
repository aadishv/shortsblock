#!/usr/bin/env bash

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

cd "$REPO_ROOT"

xcrun swift build -c release
sudo env "PATH=$PATH" "$REPO_ROOT/.build/release/shortsblock" install --repository-root "$REPO_ROOT"
