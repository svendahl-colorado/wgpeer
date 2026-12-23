#!/usr/bin/env bash
# Fails when the bats tests are weaker than at a base revision (svendahl 03-86): a test file
# deleted, fewer @test cases, fewer assertion lines, or a skip marker.
# Usage: tools/check-test-weakening.sh [BASE_REF]   (default: origin/main)
set -euo pipefail

base=${1:-origin/main}
git rev-parse --verify --quiet "$base^{commit}" >/dev/null || {
  echo "check-test-weakening: unknown base revision '$base'" >&2
  exit 2
}

# Lines that start a test, and lines that assert something ([ ], [[ ]], or a grep check).
test_re='^@test '
assert_re='^[[:space:]]*(\[|\[\[|grep -q|! )'
skip_re='^[[:space:]]*skip([[:space:]]|$)'

base_files=$(git ls-tree -r --name-only "$base" -- test | grep '\.bats$' || true)

count_base() {
  local f n=0
  for f in $base_files; do
    n=$((n + $(git show "$base:$f" | grep -cE "$1" || true)))
  done
  echo "$n"
}

count_now() {
  local f n=0
  for f in test/*.bats; do
    [[ -e "$f" ]] || continue
    n=$((n + $(grep -cE "$1" "$f" || true)))
  done
  echo "$n"
}

fail=0
for f in $base_files; do
  if [[ ! -e "$f" ]]; then
    echo "test file deleted: $f"
    fail=1
  fi
done

tests_base=$(count_base "$test_re")
tests_now=$(count_now "$test_re")
asserts_base=$(count_base "$assert_re")
asserts_now=$(count_now "$assert_re")
skips_now=$(count_now "$skip_re")

echo "tests: $tests_base -> $tests_now; assertion lines: $asserts_base -> $asserts_now; skip markers: $skips_now"
if ((tests_now < tests_base)); then
  echo "fewer tests than $base"
  fail=1
fi
if ((asserts_now < asserts_base)); then
  echo "fewer assertion lines than $base"
  fail=1
fi
if ((skips_now > 0)); then
  echo "skip markers need the approver's OK (03-86)"
  fail=1
fi
exit "$fail"
