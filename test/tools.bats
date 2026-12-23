#!/usr/bin/env bats
# 03-86: the test-weakening check itself.

setup() {
  repo="$BATS_TEST_TMPDIR/repo"
  mkdir -p "$repo/test" "$repo/tools"
  cp "$BATS_TEST_DIRNAME/../tools/check-test-weakening.sh" "$repo/tools/"
  cd "$repo" || return 1
  git init -q
  git config user.email test@example.invalid
  git config user.name test
  printf '@test "a" {\n  [ 1 -eq 1 ]\n  [ 2 -eq 2 ]\n}\n' >test/a.bats
  git add -A
  git commit -qm base
  git tag base
}

@test "03-86: the check passes when nothing changed" {
  run tools/check-test-weakening.sh base
  [ "$status" -eq 0 ]
}

@test "03-86: the check fails when an assertion is removed" {
  printf '@test "a" {\n  [ 1 -eq 1 ]\n}\n' >test/a.bats
  run tools/check-test-weakening.sh base
  [ "$status" -eq 1 ]
  [[ "$output" == *"fewer assertion lines"* ]]
}

@test "03-86: the check fails when a test file is deleted" {
  rm test/a.bats
  run tools/check-test-weakening.sh base
  [ "$status" -eq 1 ]
  [[ "$output" == *"test file deleted: test/a.bats"* ]]
}

@test "03-86: the check fails on a skip marker" {
  printf '@test "a" {\n  skip\n  [ 1 -eq 1 ]\n  [ 2 -eq 2 ]\n}\n' >test/a.bats
  run tools/check-test-weakening.sh base
  [ "$status" -eq 1 ]
  [[ "$output" == *"skip markers"* ]]
}
