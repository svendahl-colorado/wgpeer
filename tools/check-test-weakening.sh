#!/usr/bin/env bash
# Fails when the bats tests are weaker than at a base revision (svendahl 03-86): a test file
# deleted, a .bats file with fewer @test cases or fewer assertion lines than at the base, or a
# skip marker. Files are compared one by one, so a loss in one file can't hide behind a gain in
# another. Stubs and helpers decide what the tests see, so changes to them are listed for review.
# Usage: tools/check-test-weakening.sh [BASE_REF]   (default: origin/main)
set -euo pipefail

base=${1:-origin/main}
git rev-parse --verify --quiet "$base^{commit}" >/dev/null || {
  echo "check-test-weakening: unknown base revision '$base'" >&2
  exit 2
}

# Lines that start a test, lines that assert something ([ ], [[ ]], or a grep check), and skip
# at the start of a line or right after a test's opening brace.
test_re='^@test '
assert_re='^[[:space:]]*(\[|\[\[|grep -q|! )'
skip_re='(^[[:space:]]*|\{[[:space:]]*)skip([[:space:];]|$)'

# count REGEX < text : matching lines; grep's "no match" is 0, any other grep error stops the check.
count() {
  grep -cE "$1" || [[ $? -eq 1 ]]
}

# A failed git call stops the check here instead of looking like "no tests at the base".
base_files=$(git ls-tree -r --name-only "$base" -- test)

fail=0 tests_base=0 asserts_base=0
while IFS= read -r f; do
  [[ "$f" == *.bats ]] || continue
  old=$(git show "$base:$f")
  t0=$(count "$test_re" <<<"$old")
  a0=$(count "$assert_re" <<<"$old")
  tests_base=$((tests_base + t0))
  asserts_base=$((asserts_base + a0))
  if [[ ! -e "$f" ]]; then
    echo "test file deleted: $f"
    fail=1
    continue
  fi
  t1=$(count "$test_re" <"$f")
  a1=$(count "$assert_re" <"$f")
  if ((t1 < t0)); then
    echo "$f: fewer tests than $base ($t0 -> $t1)"
    fail=1
  fi
  if ((a1 < a0)); then
    echo "$f: fewer assertion lines than $base ($a0 -> $a1)"
    fail=1
  fi
done <<<"$base_files"

now=$(cat test/*.bats)
tests_now=$(count "$test_re" <<<"$now")
asserts_now=$(count "$assert_re" <<<"$now")
echo "tests: $tests_base -> $tests_now; assertion lines: $asserts_base -> $asserts_now"
skips=$(count "$skip_re" <<<"$now")
if ((skips > 0)); then
  echo "skip markers need the approver's OK (03-86): $skips"
  fail=1
fi

support=$(
  git diff --name-only "$base" -- test/stubs test/helpers.bash
  git ls-files --others --exclude-standard -- test/stubs test/helpers.bash
)
if [[ -n "$support" ]]; then
  echo "test support changed since $base (review that the tests still test something):"
  sed 's/^/  /' <<<"$support"
fi
exit "$fail"
