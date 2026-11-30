#!/usr/bin/env bash
# Test: skills find their supporting files once installed.
# Runs reviews from a project outside this repo, the way installed users do,
# and checks that the reviewer reads review-output-format.md from the plugin.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "$SCRIPT_DIR/../test-helpers.sh"
require_claude

echo "=== Test: supporting file paths resolve outside the repo ==="
echo ""

WORK_DIR=$(mktemp -d)
trap 'rm -r "$WORK_DIR"' EXIT
# Set ARXITECT_TEST_LOG_DIR to keep the stream-json logs for inspection.
LOG_DIR="${ARXITECT_TEST_LOG_DIR:-$WORK_DIR}"
mkdir -p "$LOG_DIR"

cat > "$WORK_DIR/order_service.py" <<'EOF'
class OrderService:
    def place_order(self, items, email):
        total = sum(i["price"] * i["qty"] for i in items)
        print(f"Sending receipt to {email}")
        with open("orders.log", "a") as f:
            f.write(f"{email},{total}\n")
        return total
EOF

EXPECTED="${PLUGIN_ROOT}/skills/architect/review-output-format.md"

run_review() {
  local prompt="$1"
  local log_file="$2"
  (cd "$WORK_DIR" && timeout 300 claude -p "$prompt" \
    --plugin-dir "$PLUGIN_ROOT" \
    --model haiku \
    --allowed-tools Skill Agent Read Glob Grep \
    --max-turns 20 \
    --output-format stream-json \
    --verbose \
    > "$log_file" 2>&1) || true
}

assert_read_expected() {
  local log_file="$1"
  local test_name="$2"
  local attempts wrong
  attempts=$(grep -oE '"file_path":"[^"]*review-output-format\.md"' "$log_file" | sort -u || true)
  wrong=$(echo "$attempts" | grep -vF "\"file_path\":\"${EXPECTED}\"" | grep . || true)

  if [[ -n "$wrong" ]]; then
    fail "$test_name" "read review-output-format.md from the wrong path"
    echo "$wrong" | sed 's/^/      /'
  elif [[ -n "$attempts" ]]; then
    pass "$test_name"
  else
    # The model skipped the step. That is a compliance issue, not a path one.
    skip "$test_name" "the reviewer never read review-output-format.md"
  fi
}

echo "Test 1: skill run in the main session..."
LOG1="$LOG_DIR/skill.json"
run_review "Use the arxitect:oo-design-review skill to review order_service.py." "$LOG1"
assert_read_expected "$LOG1" "Skill reads review-output-format.md from the plugin"
echo ""

echo "Test 2: named reviewer agent with the skill preloaded..."
LOG2="$LOG_DIR/agent.json"
run_review "Use the arxitect:oo-design-reviewer agent to review order_service.py." "$LOG2"
assert_read_expected "$LOG2" "Reviewer agent reads review-output-format.md from the plugin"
echo ""

print_summary
