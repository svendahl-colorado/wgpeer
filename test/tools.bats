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

@test "03-86: the check fails on a skip right after the opening brace" {
  # The word is passed as an argument, so this file itself holds no skip marker.
  printf '@test "a" { %s; [ 1 -eq 1 ]; }\n  [ 2 -eq 2 ]\n' skip >test/a.bats
  run tools/check-test-weakening.sh base
  [ "$status" -eq 1 ]
  [[ "$output" == *"skip markers"* ]]
}

@test "03-86: an assertion lost in one file is not hidden by a new file" {
  printf '@test "a" {\n  [ 1 -eq 1 ]\n}\n' >test/a.bats
  printf '@test "b" {\n  [ 1 -eq 1 ]\n  [ 2 -eq 2 ]\n}\n' >test/b.bats
  run tools/check-test-weakening.sh base
  [ "$status" -eq 1 ]
  [[ "$output" == *"test/a.bats: fewer assertion lines than base (2 -> 1)"* ]]
}

@test "03-86: an unknown base revision stops the check" {
  run tools/check-test-weakening.sh no-such-revision
  [ "$status" -eq 2 ]
  [[ "$output" == *"unknown base revision"* ]]
}

@test "03-86: changed test helpers are listed for review" {
  printf 'helper() { :; }\n' >test/helpers.bash
  run tools/check-test-weakening.sh base
  [ "$status" -eq 0 ]
  [[ "$output" == *"test support changed since base"* ]]
  [[ "$output" == *"  test/helpers.bash"* ]]
}
