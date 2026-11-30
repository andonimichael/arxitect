#!/usr/bin/env bash
# Validates that every file in agents/ is a well-formed agent definition.
# Clients load every Markdown file in agents/ as an agent, so a helper
# document placed there becomes a bogus agent.

set -euo pipefail
. "$(dirname "$0")/../test-helpers.sh"

AGENTS_DIR="${PROJECT_ROOT}/agents"

begin_suite "Agent Structure"

for agent_file in "${AGENTS_DIR}"/*.md; do
  agent_name=$(basename "$agent_file" .md)

  assert_yaml_frontmatter "$agent_file" "agents/${agent_name}.md has frontmatter"
  assert_yaml_field "$agent_file" "name" "agents/${agent_name}.md has 'name' field"
  assert_yaml_field "$agent_file" "description" "agents/${agent_name}.md has 'description' field"
  assert_equals "$agent_name" "$(yaml_field "$agent_file" "name")" \
    "agents/${agent_name}.md frontmatter name matches filename"
done

print_summary
