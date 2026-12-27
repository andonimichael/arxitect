#!/usr/bin/env bash
# Runs the Grok Build (formerly Cursor) directory's own scanner on this
# checkout and checks that it finds every skill and agent.
#
# Usage:
#   ./tests/grok-build-directory/run-scan.sh
#
# Needs network access, git, and npx. The scanner has no license file, so this
# downloads it at a pinned commit instead of keeping a copy here. To test
# against a newer scanner, update SCANNER_COMMIT.

set -euo pipefail

SCANNER_REPO="https://github.com/cursor/community-plugins.git"
SCANNER_COMMIT="3fc94aabe4ff641fa1a76768f7f283cc65455bdb"

TEST_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_ROOT="$(cd "${TEST_DIR}/../.." && pwd)"

SCANNER_DIR=$(mktemp -d)
trap 'rm -r "$SCANNER_DIR"' EXIT

git init -q "$SCANNER_DIR"
git -C "$SCANNER_DIR" fetch -q --depth 1 "$SCANNER_REPO" "$SCANNER_COMMIT"
git -C "$SCANNER_DIR" -c advice.detachedHead=false checkout -q FETCH_HEAD

npx --yes tsx@4 "${TEST_DIR}/scan.mjs" \
  "${SCANNER_DIR}/packages/plugins/src/github.ts" "$PROJECT_ROOT"
