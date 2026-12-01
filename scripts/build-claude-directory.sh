#!/usr/bin/env bash
# Builds the Arxitect plugin for Anthropic's plugin directory.
#
# Usage:
#   ./scripts/build-claude-directory.sh <output-dir>
#
# The directory installs the folder it tracks as the plugin root, and it
# refuses hooks, scripts, symlinks, and other restricted files from
# organizations that aren't Verified. This copies plugins/arxitect/ without
# its hooks, adds the README, license, and README images, and checks that
# every file is one the directory accepts.
#
# The release workflow commits the result to the claude-directory branch.
# Every other client installs from main.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
PLUGIN_ROOT="${PROJECT_ROOT}/plugins/arxitect"

OUT="${1:?Usage: build-claude-directory.sh <output-dir>}"

if [[ -e "$OUT" && -n "$(ls -A "$OUT")" ]]; then
  echo "Error: ${OUT} is not empty" >&2
  exit 1
fi
mkdir -p "$OUT"

# ── Copy the plugin, without hooks ───────────────────────────────────────────

for entry in "${PLUGIN_ROOT}"/.claude-plugin "${PLUGIN_ROOT}"/*; do
  name=$(basename "$entry")
  if [[ "$name" == "hooks" ]]; then
    continue
  fi
  cp -R "$entry" "$OUT/"
done

# ── Add the listing files ────────────────────────────────────────────────────

cp "${PROJECT_ROOT}/README.md" "${PROJECT_ROOT}/LICENSE" "$OUT/"
mkdir -p "$OUT/assets/images"
cp "${PROJECT_ROOT}"/assets/images/*.png "$OUT/assets/images/"

# ── Check every file is one the directory accepts ────────────────────────────

problems=0
while IFS= read -r file; do
  rel="${file#"${OUT}/"}"
  if [[ -L "$file" ]]; then
    echo "Not allowed (symlink): ${rel}" >&2
    problems=$((problems + 1))
    continue
  fi
  case "$rel" in
    LICENSE|*.md|*.json|*.png) ;;
    *)
      echo "Not allowed (file type): ${rel}" >&2
      problems=$((problems + 1))
      continue
      ;;
  esac
  if [[ "$(head -c 2 "$file")" == "#!" ]]; then
    echo "Not allowed (starts with #!): ${rel}" >&2
    problems=$((problems + 1))
  fi
done < <(find "$OUT" -mindepth 1 \( -type f -o -type l \) | sort)

# The directory refuses frontmatter keys outside its allowed list, and a
# model that isn't a model name. These are the keys it has refused before.
while IFS= read -r match; do
  echo "Not allowed (frontmatter): ${match#"${OUT}/"}" >&2
  problems=$((problems + 1))
done < <(grep -rnE '^(permissionMode:|model: *inherit)' "$OUT" --include='*.md' || true)

if [[ -d "$OUT/hooks" ]]; then
  echo "Not allowed (hooks folder): hooks/" >&2
  problems=$((problems + 1))
fi

if [[ $problems -gt 0 ]]; then
  echo "Directory build failed: ${problems} problem(s) the directory would refuse" >&2
  exit 1
fi

echo "Directory build written to ${OUT}"
