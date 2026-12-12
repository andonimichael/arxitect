#!/usr/bin/env bash
# Validates the build for Anthropic's plugin directory.
# The directory refuses hooks, scripts, and symlinks from organizations that
# aren't Verified, so the build must contain none of them.

set -euo pipefail
. "$(dirname "$0")/../test-helpers.sh"

begin_suite "Directory Build"

BUILD_PARENT=$(mktemp -d)
trap 'rm -r "$BUILD_PARENT"' EXIT
OUT="${BUILD_PARENT}/claude-directory"

assert_command_succeeds "build-claude-directory.sh succeeds" \
  "${PROJECT_ROOT}/scripts/build-claude-directory.sh" "$OUT"

assert_file_exists "${OUT}/.claude-plugin/plugin.json" "Build has plugin.json at its root"
assert_file_exists "${OUT}/README.md" "Build has README.md"
assert_file_exists "${OUT}/LICENSE" "Build has LICENSE"
assert_file_exists "${OUT}/skills/architect/SKILL.md" "Build has the skills"
assert_file_exists "${OUT}/agents/architect.md" "Build has the agents"

if [[ ! -e "${OUT}/hooks" ]]; then
  pass "Build has no hooks"
else
  fail "Build has no hooks" "hooks/ is present"
fi

links=$(find "$OUT" -type l | wc -l | tr -d ' ')
assert_equals "0" "$links" "Build has no symlinks"

# The directory refuses text changes to a plugin that ships images.
images=$(find "$OUT" -type f \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' \
  -o -iname '*.gif' -o -iname '*.webp' -o -iname '*.svg' \) | wc -l | tr -d ' ')
assert_equals "0" "$images" "Build has no images"

image_refs=$(grep -ciE '<img|!\[' "${OUT}/README.md" || true)
assert_equals "0" "$image_refs" "README shows no images"

print_summary
