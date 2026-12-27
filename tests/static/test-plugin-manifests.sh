#!/usr/bin/env bash
# Validates plugin manifests and package configuration.

set -euo pipefail
. "$(dirname "$0")/../test-helpers.sh"

# ── Plugin manifests are valid JSON with required fields ─────────────────────

begin_suite "Claude Code Plugin Manifest"

CLAUDE_MANIFEST="${PLUGIN_ROOT}/.claude-plugin/plugin.json"

assert_file_exists "$CLAUDE_MANIFEST" "plugins/arxitect/.claude-plugin/plugin.json exists"
assert_valid_json "$CLAUDE_MANIFEST" "plugins/arxitect/.claude-plugin/plugin.json is valid JSON"
assert_json_field "$CLAUDE_MANIFEST" "name" "plugin.json has 'name'"
assert_json_field "$CLAUDE_MANIFEST" "version" "plugin.json has 'version'"
assert_json_field "$CLAUDE_MANIFEST" "description" "plugin.json has 'description'"

begin_suite "Claude Marketplace Manifest"

MARKETPLACE="${PROJECT_ROOT}/.claude-plugin/marketplace.json"

assert_file_exists "$MARKETPLACE" ".claude-plugin/marketplace.json exists"
assert_valid_json "$MARKETPLACE" ".claude-plugin/marketplace.json is valid JSON"
assert_json_field "$MARKETPLACE" "name" "marketplace.json has 'name'"
assert_json_field "$MARKETPLACE" "plugins" "marketplace.json has 'plugins'"

begin_suite "Cursor Plugin Manifest"

CURSOR_MANIFEST="${PROJECT_ROOT}/.cursor-plugin/plugin.json"

assert_file_exists "$CURSOR_MANIFEST" ".cursor-plugin/plugin.json exists"
assert_valid_json "$CURSOR_MANIFEST" ".cursor-plugin/plugin.json is valid JSON"

# The Grok Build (formerly Cursor) directory reads GitHub's file tree. It does
# not follow symlinks or the paths in the root manifest, but it scans every
# folder with its own .cursor-plugin/plugin.json.
NESTED_CURSOR_MANIFEST="${PLUGIN_ROOT}/.cursor-plugin/plugin.json"

assert_file_exists "$NESTED_CURSOR_MANIFEST" "plugins/arxitect/.cursor-plugin/plugin.json exists"
assert_valid_json "$NESTED_CURSOR_MANIFEST" "plugins/arxitect/.cursor-plugin/plugin.json is valid JSON"
assert_json_field "$NESTED_CURSOR_MANIFEST" "name" "nested Cursor manifest has 'name'"

begin_suite "Package Configuration"

PKG="${PROJECT_ROOT}/package.json"

assert_file_exists "$PKG" "package.json exists"
assert_valid_json "$PKG" "package.json is valid JSON"
assert_json_field "$PKG" "name" "package.json has 'name'"
assert_json_field "$PKG" "version" "package.json has 'version'"

# ── Version consistency across manifests ─────────────────────────────────────

begin_suite "Version Consistency"

if command -v python3 &>/dev/null; then
  pkg_version=$(python3 -c "import json; print(json.load(open('${PKG}'))['version'])")
  plugin_version=$(python3 -c "import json; print(json.load(open('${CLAUDE_MANIFEST}'))['version'])")
  marketplace_version=$(python3 -c "import json; print(json.load(open('${MARKETPLACE}'))['plugins'][0]['version'])")

  assert_equals "$pkg_version" "$plugin_version" \
    "package.json and plugin.json versions match"
  assert_equals "$pkg_version" "$marketplace_version" \
    "package.json and marketplace.json versions match"

  nested_cursor_version=$(python3 -c "import json; print(json.load(open('${NESTED_CURSOR_MANIFEST}'))['version'])")
  assert_equals "$pkg_version" "$nested_cursor_version" \
    "package.json and nested Cursor manifest versions match"
else
  skip "Version consistency" "python3 not available"
fi

# ── Gemini extension config ──────────────────────────────────────────────────

begin_suite "Gemini Extension"

GEMINI="${PROJECT_ROOT}/gemini-extension.json"

assert_file_exists "$GEMINI" "gemini-extension.json exists"
assert_valid_json "$GEMINI" "gemini-extension.json is valid JSON"

# ── Cross-platform layout ────────────────────────────────────────────────────
# Claude Code installs only plugins/arxitect/. Gemini and Codex read skills/
# and agents/ from the repo root, which are symlinks into the plugin. There is
# no root hooks/ link: Gemini cannot run the Claude hook format.
# Cursor reads its root manifest, whose paths point into the plugin.

begin_suite "Cross-Platform Layout"

if command -v python3 &>/dev/null; then
  marketplace_source=$(python3 -c "import json; print(json.load(open('${MARKETPLACE}'))['plugins'][0]['source'])")
  assert_file_exists "${PROJECT_ROOT}/${marketplace_source}/.claude-plugin/plugin.json" \
    "marketplace.json source contains a plugin manifest"

  for field in skills agents hooks; do
    cursor_path=$(python3 -c "import json; print(json.load(open('${CURSOR_MANIFEST}'))['${field}'])")
    if [[ -e "${PROJECT_ROOT}/${cursor_path}" ]]; then
      pass "Cursor manifest '${field}' path exists: ${cursor_path}"
    else
      fail "Cursor manifest '${field}' path exists: ${cursor_path}" "not found"
    fi
  done

  cursor_hook=$(python3 -c "import json; print(json.load(open('${PLUGIN_ROOT}/hooks/hooks-cursor.json'))['hooks']['sessionStart'][0]['command'])")
  assert_file_exists "${PROJECT_ROOT}/${cursor_hook}" "Cursor hook command resolves from the repo root"
else
  skip "Cross-platform manifest paths" "python3 not available"
fi

for dir in skills agents; do
  link="${PROJECT_ROOT}/${dir}"
  if [[ -L "$link" && "$(readlink "$link")" == "plugins/arxitect/${dir}" && -d "$link" ]]; then
    pass "Root ${dir}/ is a relative symlink to plugins/arxitect/${dir}"
  else
    fail "Root ${dir}/ is a relative symlink to plugins/arxitect/${dir}" \
      "Gemini and Codex installs read ${dir}/ from the repo root"
  fi
done

print_summary
