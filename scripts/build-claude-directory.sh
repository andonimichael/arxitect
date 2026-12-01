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

# The directory refuses the agents' `memory` key. Main keeps it, and the
# reviewer skills already work without memory.
for agent in "$OUT"/agents/*.md; do
  grep -v '^memory:' "$agent" > "$agent.tmp"
  mv "$agent.tmp" "$agent"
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

# The directory refuses frontmatter keys outside a list it doesn't publish,
# and frontmatter that isn't plain `key: value` lines. It has refused
# `skills`, `memory`, `model: inherit` and `permissionMode` here. These are
# the keys this plugin uses that it accepts. Add a key only after the
# portal's Validate step accepts it.
ALLOWED_KEYS=" name description tools argument-hint user-invocable "

while IFS= read -r file; do
  rel="${file#"${OUT}/"}"
  [[ "$(head -n 1 "$file")" == "---" ]] || continue
  line_no=1
  while IFS= read -r line; do
    line_no=$((line_no + 1))
    [[ "$line" == "---" ]] && break
    if [[ "$line" =~ ^([A-Za-z][A-Za-z0-9_-]*):([[:space:]]|$) ]]; then
      key="${BASH_REMATCH[1]}"
      if [[ "$ALLOWED_KEYS" != *" ${key} "* ]]; then
        echo "Not allowed (frontmatter key): ${rel}:${line_no} ${key}" >&2
        problems=$((problems + 1))
      fi
    else
      echo "Not allowed (frontmatter line, not key: value): ${rel}:${line_no}" >&2
      problems=$((problems + 1))
    fi
  done < <(tail -n +2 "$file")
done < <(find "$OUT" -name '*.md' -type f | sort)

if [[ -d "$OUT/hooks" ]]; then
  echo "Not allowed (hooks folder): hooks/" >&2
  problems=$((problems + 1))
fi

if [[ $problems -gt 0 ]]; then
  echo "Directory build failed: ${problems} problem(s) the directory would refuse" >&2
  exit 1
fi

echo "Directory build written to ${OUT}"
