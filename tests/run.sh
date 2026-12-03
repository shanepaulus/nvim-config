#!/usr/bin/env bash
# Run every headless test (tests/*.lua). Use after `:Lazy update`: if anything
# fails, `:Lazy restore` rolls plugins back to lazy-lock.json.
#
#   ./tests/run.sh                         # all tests
#   ./tests/run.sh tests/telescope_preview.lua   # only the named ones
#
# probe.lua is a helper for autoimport.sh, not a standalone test.
# Exits non-zero if any test fails.

set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO" || exit 1

if [ $# -gt 0 ]; then
  tests=("$@")
else
  tests=()
  for t in tests/*.lua; do
    [ "$(basename "$t")" = "probe.lua" ] || tests+=("$t")
  done
fi

failed=0
for t in "${tests[@]}"; do
  out=$(timeout 180 nvim --headless -i NONE -c "luafile $t" 2>&1)
  if [ $? -eq 0 ]; then
    echo "PASS  $t"
  else
    failed=$((failed + 1))
    echo "FAIL  $t"
    echo "$out" | grep -E "FAIL|Error|error" | sed 's/^/      /' | head -10
  fi
done

echo
if [ "$failed" -eq 0 ]; then
  echo "All ${#tests[@]} tests passed."
else
  echo "$failed of ${#tests[@]} tests failed. Roll back plugins with :Lazy restore"
  exit 1
fi
