#!/bin/bash
#
# Checks .github/workflows/docker-publish.yml builds both platforms (ADR-025).
# The Oracle VM is Arm, so every image needs linux/arm64 next to linux/amd64.
#
# It reads the workflow text only. Comment lines are dropped first, so a
# commented-out step does not count. test-oci-images.sh checks the real images.
#
# Run: infrastructure/scripts/test-docker-publish-platforms.sh [workflow-file]

set -u

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WORKFLOW="${1:-$SCRIPT_DIR/../../.github/workflows/docker-publish.yml}"

failures=0

# Prints PASS/FAIL for one check. $1 is the name, $2 is "true" or "false".
check() {
  if [ "$2" = "true" ]; then echo "PASS  $1"; else echo "FAIL  $1"; failures=$((failures + 1)); fi
}

# Prints true when the workflow (comments removed) matches extended regex $1.
has() {
  if grep -Ev '^[[:space:]]*#' "$WORKFLOW" | grep -Eq "$1"; then echo true; else echo false; fi
}

[ -f "$WORKFLOW" ] || { echo "FAIL  workflow not found: $WORKFLOW"; exit 1; }

check "sets up QEMU" "$(has 'uses:[[:space:]]*docker/setup-qemu-action@')"
check "sets up Buildx" "$(has 'uses:[[:space:]]*docker/setup-buildx-action@')"
check "builds linux/amd64,linux/arm64" \
  "$(has '^[[:space:]]*platforms:[[:space:]]*linux/amd64,linux/arm64[[:space:]]*$')"

[ "$failures" -eq 0 ] && echo "All checks passed." || echo "$failures check(s) failed."
[ "$failures" -eq 0 ]
