#!/usr/bin/env bats
# AC-19: --version.

setup() {
  load helpers
  setup_wg
}

@test "AC-19: --version prints the version and exits 0" {
  run "$WGPEER" --version
  [ "$status" -eq 0 ]
  [[ "$output" =~ ^wgpeer\ [0-9]+\.[0-9]+\.[0-9]+$ ]]
}

@test "AC-19: --version works even when the settings would be refused" {
  write_conf 'MTU=70000'
  run "$WGPEER" --version
  [ "$status" -eq 0 ]
  [[ "$output" == wgpeer* ]]
}

@test "AC-19: the script's version matches the newest release in CHANGELOG.md" {
  version=$(sed -n 's/^VERSION="\(.*\)"$/\1/p' "$WGPEER_SRC")
  grep -q "^## \[$version\]" "$BATS_TEST_DIRNAME/../CHANGELOG.md"
}
